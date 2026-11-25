# push-to-cspv2 pipeline

Tekton pipeline to fetch release artifacts, calculate SHA256 checksums, fetch the
provenance README, sign SHA256SUM, and push the resulting package to CSPv2.
Currently, it fetches and prepares the files, while the push task checks that the
required files are present.

## Parameters

| Name                  | Description                                                                                            | Optional | Default value                                             |
|-----------------------|--------------------------------------------------------------------------------------------------------|----------|-----------------------------------------------------------|
| release               | The namespaced name (namespace/name) of the Release custom resource initiating this pipeline execution | No       | -                                                         |
| releasePlan           | The namespaced name (namespace/name) of the releasePlan                                                | No       | -                                                         |
| releasePlanAdmission  | The namespaced name (namespace/name) of the releasePlanAdmission                                       | No       | -                                                         |
| releaseServiceConfig  | The namespaced name (namespace/name) of the releaseServiceConfig                                       | No       | -                                                         |
| snapshot              | The namespaced name (namespace/name) of the snapshot                                                   | No       | -                                                         |
| taskGitUrl            | The url to the git repo where the release-service-catalog tasks to be used are stored                  | Yes      | https://github.com/konflux-ci/release-service-catalog.git |
| taskGitRevision       | The revision in the taskGitUrl repo to be used                                                         | No       | -                                                         |
| ociStorage            | The OCI repository where the Trusted Artifacts are stored                                              | Yes      | quay.io/konflux-ci/release-service-trusted-artifacts      |
| orasOptions           | oras options to pass to Trusted Artifacts calls                                                        | Yes      | ""                                                        |
| trustedArtifactsDebug | Flag to enable debug logging in trusted artifacts. Set to a non-empty string to enable                 | Yes      | ""                                                        |
| dataDir               | The location where data will be stored                                                                 | Yes      | /var/workdir/release                                      |
