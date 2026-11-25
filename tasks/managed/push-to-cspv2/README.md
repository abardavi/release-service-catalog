# push-to-cspv2

Task that creates an InternalRequest for the CSPv2 signing and push workflow.
Currently, it checks that the required files are present in the Trusted Artifact.

## Parameters

| Name               | Description                                                                                           | Optional | Default value |
|--------------------|-------------------------------------------------------------------------------------------------------|----------|---------------|
| pipelineRunUid     | The uid of the current pipelineRun. Used as a label value when creating internal requests             | No       | -             |
| taskGitUrl         | The url to the git repo where the release-service-catalog tasks and stepactions to be used are stored | No       | -             |
| taskGitRevision    | The revision in the taskGitUrl repo to be used                                                        | No       | -             |
| sourceDataArtifact | Trusted Artifact produced by fetch-cspv2-artifacts                                                    | No       | -             |
| orasOptions        | oras options to pass to Trusted Artifacts calls                                                       | Yes      | ""            |
| requestTimeout     | InternalRequest timeout                                                                               | Yes      | 1800          |
