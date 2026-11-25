# push-to-cspv2 test
## Setup
### Dependencies
* GitHub repo: https://github.com/hacbs-release-tests/e2e-base
  * Requires a `push-to-cspv2-base` branch containing an `artifacts.lock.yaml` file
    that declares the small, checksum-pinned generic fixture downloaded during the build.
    The component uses `maven-zip-build-oci-ta` to package the prefetched file as a ZIP
    inside a flat OCI artifact.
* `oras` and `unzip` installed on the integration-test runner, with access to the
  Trusted Artifact registry.
* GitHub personal access token (classic) for above repo with **admin:repo_hook**,
  **delete_repo**, **repo** scopes.
* The password to the vault files. (Contact a member of the Release team should you
  want to run this test suite.)
* Access to the target cluster and tenant and managed namespaces
  * This test uses stg-rh01 and the dev-release-team-tenant and managed-release-team-tenant
    namespaces.

### Required Environment Variables
- GITHUB_TOKEN
  - The GitHub personal access token needed for repo operations
- VAULT_PASSWORD_FILE
  - Path to a file that contains the ansible vault password needed to decrypt the
    secrets needed for testing.
- RELEASE_CATALOG_GIT_URL
  - The release service catalog URL to use in the RPA
- RELEASE_CATALOG_GIT_REVISION
  - The release service catalog revision to use in the RPA

### Test Properties
#### [test.env](test.env)
- Contains resource names and configuration values needed for testing. Since this test
  requires internal services, the tenant and managed namespaces should remain as-is.
#### [test.sh](test.sh)
- Verifies the Release reached `Released=True` and that the `push-to-cspv2` TaskRun ran
  exactly once, succeeded, and reported `pushResult=Success`.
- Verifies the `fetch-cspv2-artifacts` TaskRun ran exactly once, succeeded, and returned
  a Trusted Artifact reference.
- Retrieves that Trusted Artifact directly, checks each `SHA256SUM` entry against its
  file, and checks the fixture content inside a ZIP.

### Secrets
- Secrets needed for testing are stored in ansible vault files:
  - [vault/tenant-secrets.yaml](vault/tenant-secrets.yaml) — PaC webhook secret
  - [vault/managed-secrets.yaml](vault/managed-secrets.yaml) — placeholder only; this
    pipeline does not currently need any managed-namespace secrets

### Running the test

```shell
run-test.sh push-to-cspv2
```

### Debugging

Use `--skip-cleanup` to examine resources after the test ends.

### Scope

The `push-to-cspv2` pipeline is intended to download the Snapshot's OCI artifacts,
calculate their SHA256 checksums, fetch the provenance-and-verification README, sign
`SHA256SUM`, and push the resulting package to CSPv2. Currently, the pipeline fetches
and prepares the files, while the push task checks that `README.md` and every file listed
in `SHA256SUM` are present. The integration test retrieves the Trusted Artifact and
checks the checksums and fixture content directly.
