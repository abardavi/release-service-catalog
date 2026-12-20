# push-to-cspv2 test
## Setup
### Dependencies
* The test does not create a Component or run a build pipeline. It releases a Snapshot
  containing a pinned OCI artifact from Quay.
* `oras` installed on the integration-test runner, with access to the
  Trusted Artifact registry.
* `GITHUB_TOKEN` is required by the shared integration-test runner; this suite does not
  use it for repository operations.
* The password to the vault files. (Contact a member of the Release team should you
  want to run this test suite.)
* Access to the target cluster and tenant and managed namespaces
  * This test uses stg-rh01 and the dev-release-team-tenant and managed-release-team-tenant
    namespaces.

### Required Environment Variables
- GITHUB_TOKEN
  - Required by the shared integration-test runner; this suite does not use it for
    repository operations.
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
  file, checks the expected ZIP is present, and verifies that its SHA-256 matches the
  pinned artifact layer digest.

### Secrets
- Secrets needed for testing are stored in ansible vault files:
  - [vault/tenant-secrets.yaml](vault/tenant-secrets.yaml) — tenant namespace credentials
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
calculate their SHA256 checksums and write them to a file named `SHA256SUM`, fetch the provenance-and-verification README, sign
`SHA256SUM`, and push the resulting package to CSPv2. Currently, the pipeline fetches
and prepares the files, while the push task checks that `README.md` and every file listed
in `SHA256SUM` are present. The integration test retrieves the Trusted Artifact and
checks the checksums, README, expected ZIP filename, and pinned artifact digest directly.
