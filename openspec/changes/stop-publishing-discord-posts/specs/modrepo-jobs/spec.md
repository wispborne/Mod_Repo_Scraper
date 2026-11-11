## MODIFIED Requirements

### Requirement: The ModRepo service is told what to do, never asked to look it up
The ModRepo service SHALL be built once with its environment (where the source caches, outputs and snapshots live; the Discord and Nexus tokens and ids) and its guardrails (per-source scrape timeout). Everything about what one job does — which sources, how many forum pages, whether to replay the Discord raw cache, whether to keep all game versions from one source, whether to collect merge debug data — SHALL arrive on the job request. The service MUST NOT read `config.properties`.

#### Scenario: A request cannot change the environment
- **WHEN** a job request is submitted over the web API
- **THEN** it can say which sources to scrape but cannot name a token, a data folder, or an output path

#### Scenario: Config keys are read in one place
- **WHEN** the CLI runs its ModRepo pipeline
- **THEN** the `modrepo_*` job-shape keys are read only where the request is built, and the service is handed the same environment whichever side started the job
