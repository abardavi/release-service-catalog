# push-to-cspv2 pipeline

Internal pipeline for the CSPv2 signing and push workflow. Currently, it checks
that README.md exists and every file listed in SHA256SUM is present in the Trusted Artifact.

## Parameters

| Name               | Description                                                                           | Optional | Default value                                             |
|--------------------|---------------------------------------------------------------------------------------|----------|-----------------------------------------------------------|
| taskGitUrl         | The url to the git repo where the release-service-catalog tasks to be used are stored | Yes      | https://github.com/konflux-ci/release-service-catalog.git |
| taskGitRevision    | The revision in the taskGitUrl repo to be used                                        | No       | -                                                         |
| sourceDataArtifact | Trusted Artifact produced by fetch-cspv2-artifacts                                    | No       | -                                                         |
| orasOptions        | oras options to pass to Trusted Artifacts calls                                       | Yes      | ""                                                        |
