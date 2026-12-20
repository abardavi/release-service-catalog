#!/usr/bin/env bash
#
# --- Global Script Variables (Defaults) ---
CLEANUP="true"
# This suite releases a manually-created Snapshot and does not build Components.
PTSV_COMPONENTS=""

post_create_kubernetes_resources() {
    local release_name="${snapshot_name}-release"
    local release_file="${tmpDir}/${release_name}.yaml"

    envsubst '$snapshot_name $tenant_namespace $release_plan_name $originating_tool $uuid' \
        < "${SUITE_DIR}/resources/tenant/release.yaml" > "${release_file}"

    kubectl apply -f "${release_file}" -n "${tenant_namespace}"
    echo "✅ Created Release ${release_name} for pinned Quay artifact Snapshot"
}

wait_for_releases() {
    export RELEASE_NAME="${snapshot_name}-release"
    export RELEASE_NAMESPACE="${tenant_namespace}"
    export RELEASE_NAMES="${RELEASE_NAME}"

    "${SUITE_DIR}/../scripts/wait-for-release.sh"
}

verify_cspv2_trusted_artifact() (
    local pipelinerun_name="$1"
    local namespace="$2"
    local artifact_dir checksum_file artifact_file failures=0

    artifact_dir=$(mktemp -d)
    trap 'rm -rf "${artifact_dir}"' EXIT
    if "${SUITE_DIR}/../scripts/get-trusted-artifact-content.sh" \
        "${pipelinerun_name}" "fetch-cspv2-artifacts" "sourceDataArtifact" \
        "${namespace}" "${artifact_dir}" > /dev/null; then
        echo "✅ Retrieved the fetch-cspv2-artifacts Trusted Artifact"
    else
        echo "🔴 Could not retrieve the fetch-cspv2-artifacts Trusted Artifact"
        return 1
    fi

    checksum_file="${artifact_dir}/SHA256SUM"
    if [ -f "${checksum_file}" ] && [ -s "${checksum_file}" ] && \
        (cd "${artifact_dir}" && sha256sum --check "${checksum_file}"); then
        echo "✅ all SHA256SUM entries match their files"
    else
        echo "🔴 SHA256SUM is missing, empty, or has entries that do not match their files"
        failures=$((failures+1))
    fi

    if [ -f "${artifact_dir}/README.md" ]; then
        echo "✅ provenance README.md is present"
    else
        echo "🔴 Trusted Artifact is missing README.md"
        failures=$((failures+1))
    fi

    artifact_file="${artifact_dir}/artifacts/${expected_artifact_filename}"
    if [ -s "${artifact_file}" ]; then
        echo "✅ ${expected_artifact_filename} is present"
    else
        echo "🔴 Trusted Artifact is missing ${expected_artifact_filename}"
        failures=$((failures+1))
    fi

    if grep -Fqx "${expected_artifact_sha256}  artifacts/${expected_artifact_filename}" "${checksum_file}"; then
        echo "✅ SHA256SUM contains the pinned artifact digest"
    else
        echo "🔴 SHA256SUM does not contain the expected digest for ${expected_artifact_filename}"
        failures=$((failures+1))
    fi

    [ "${failures}" -eq 0 ]
)

verify_pipeline_taskrun() {
    local taskruns_json="$1"
    local pipeline_task_name="$2"
    local result_name="$3"
    local expected_result="$4"
    local matching_taskruns taskrun_count taskrun_name taskrun_status taskrun_result failures=0

    matching_taskruns=$(jq -c --arg task_name "${pipeline_task_name}" \
        '[.items[] | select(.metadata.labels["tekton.dev/pipelineTask"] == $task_name)]' \
        <<< "${taskruns_json}")
    taskrun_count=$(jq 'length' <<< "${matching_taskruns}")
    if [ "${taskrun_count}" -eq 1 ]; then
        taskrun_name=$(jq -r '.[0].metadata.name' <<< "${matching_taskruns}")
        echo "✅ Found exactly one TaskRun for ${pipeline_task_name}: ${taskrun_name}"
    else
        echo "🔴 Expected exactly 1 TaskRun for ${pipeline_task_name}, got ${taskrun_count}"
        return 1
    fi

    taskrun_status=$(jq -r \
        '([.[0].status.conditions[]? | select(.type == "Succeeded") | .status] | first) // ""' \
        <<< "${matching_taskruns}")
    if [ "${taskrun_status}" = "True" ]; then
        echo "✅ ${pipeline_task_name} TaskRun succeeded: ${taskrun_name}"
    else
        echo "🔴 ${pipeline_task_name} TaskRun did not succeed: ${taskrun_name} (status=${taskrun_status})"
        failures=$((failures+1))
    fi

    taskrun_result=$(jq -r --arg result_name "${result_name}" \
        '([.[0].status.results[]? | select(.name == $result_name) | .value] | first) // ""' \
        <<< "${matching_taskruns}")
    if [ -n "${taskrun_result}" ] && \
        { [ -z "${expected_result}" ] || [ "${taskrun_result}" = "${expected_result}" ]; }; then
        echo "✅ ${pipeline_task_name} produced result ${result_name}"
    else
        echo "🔴 ${pipeline_task_name} produced a missing or unexpected ${result_name}: '${taskrun_result}'"
        failures=$((failures+1))
    fi

    [ "${failures}" -eq 0 ]
}

# Function to verify Release contents
# Relies on global variables: RELEASE_NAME, RELEASE_NAMESPACE, SUITE_DIR, managed_namespace
verify_release_contents() {
    echo "Verifying Release contents for ${RELEASE_NAME} in namespace ${RELEASE_NAMESPACE}..."
    local release_json
    if release_json=$(kubectl get release/"${RELEASE_NAME}" -n "${RELEASE_NAMESPACE}" -ojson) && \
        [ -n "${release_json}" ]; then
        echo "✅ Retrieved Release JSON for ${RELEASE_NAME}"
    else
        echo "🔴 Could not retrieve Release JSON for ${RELEASE_NAME}"
        return 1
    fi

    local failures=0
    local released_status
    released_status=$(jq -r '([.status.conditions[]? | select(.type=="Released") | .status] | first) // ""' \
        <<< "${release_json}")

    echo "Checking Released=True..."
    if [ "${released_status}" = "True" ]; then
        echo "✅️ Released=True"
    else
        echo "🔴 Released was not True (found: '${released_status}')"
        failures=$((failures+1))
    fi

    local managed_plr_full managed_plr_name
    managed_plr_full=$(jq -r '.status.managedProcessing.pipelineRun // ""' <<< "${release_json}")
    if [ -n "${managed_plr_full}" ]; then
        managed_plr_name=$(basename "${managed_plr_full}")
        echo "✅ Managed PipelineRun: ${managed_plr_name}"
    else
        echo "🔴 managedProcessing.pipelineRun is empty for ${RELEASE_NAME}"
        return 1
    fi

    local taskruns_json
    if taskruns_json=$(kubectl get taskrun -n "${managed_namespace}" \
        -l "tekton.dev/pipelineRun=${managed_plr_name}" -o json); then
        echo "✅ Retrieved TaskRuns for ${managed_plr_name}"
    else
        echo "🔴 Could not retrieve TaskRuns for ${managed_plr_name}"
        return 1
    fi

    local fetch_artifact_ready="false"
    if verify_pipeline_taskrun "${taskruns_json}" "fetch-cspv2-artifacts" "sourceDataArtifact" ""; then
        fetch_artifact_ready="true"
        echo "✅ fetch-cspv2-artifacts checks passed"
    else
        echo "🔴 fetch-cspv2-artifacts checks failed"
        failures=$((failures+1))
    fi

    if [ "${fetch_artifact_ready}" = "true" ] && \
        verify_cspv2_trusted_artifact "${managed_plr_name}" "${managed_namespace}"; then
        echo "✅ Trusted Artifact checks passed"
    elif [ "${fetch_artifact_ready}" = "true" ]; then
        echo "🔴 Trusted Artifact checks failed"
        failures=$((failures+1))
    else
        echo "ℹ️ Skipping Trusted Artifact checks because the fetch task did not pass"
    fi

    if verify_pipeline_taskrun "${taskruns_json}" "push-to-cspv2" "pushResult" "Success"; then
        echo "✅ push-to-cspv2 TaskRun checks passed"
    else
        echo "🔴 push-to-cspv2 TaskRun checks failed"
        failures=$((failures+1))
    fi

    if [ "${failures}" -eq 0 ]; then
        echo "✅ All release checks passed. Success!"
    else
        echo "🔴 Test has FAILED with ${failures} failure(s)!"
        return 1
    fi
}
