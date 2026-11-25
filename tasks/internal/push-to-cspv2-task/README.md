# push-to-cspv2-task

Internal task for CSPv2 signing and push. Currently, it restores the fetched
Trusted Artifact and checks that README.md exists and every file listed in
SHA256SUM is present.

## Parameters

| Name               | Description                                                                 | Optional | Default value |
|--------------------|-----------------------------------------------------------------------------|----------|---------------|
| sourceDataArtifact | Trusted Artifact produced by fetch-cspv2-artifacts                          | No       | -             |
| orasOptions        | oras options to pass to Trusted Artifacts calls                             | Yes      | ""            |
| taskGitUrl         | The repository URL used to resolve the use-trusted-artifact StepAction      | No       | -             |
| taskGitRevision    | The repository revision used to resolve the use-trusted-artifact StepAction | No       | -             |
