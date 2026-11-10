## MODIFIED Requirements

### Requirement: LLM results are stored on disk as cache, source of truth, and resume point
The system SHALL keep one on-disk store keyed by topicId (and by `discord:<thread id>` for a Discord thread) with a fingerprint over the input sent to the model (reduced post content + rule-link hints) and a schema version, reusing the resolver's cache pattern. Each entry SHALL hold the finished per-post result (the mods with their downloads and facts), so the bundle publisher reads from this store. Each entry SHALL also hold the shared prompt version it was read with and, for each cluster that has been read, that cluster's version and the time, model and endpoint of the call that read it. A cluster whose saved versions and fingerprint match SHALL skip the network call for that cluster. The store SHALL be written as the run progresses (not only at the end), through a single serialized writer, so that an interrupted run resumes and only unfinished work calls the LLM on restart. An entry saved under an older schema version that the system knows how to convert SHALL be converted on load and SHALL NOT be skipped.

#### Scenario: Repeat run uses the store
- **WHEN** a topic's post content and every prompt version are unchanged since the last run
- **THEN** the stored result is used and no LLM network call is made for that topic

#### Scenario: Interrupted run resumes
- **WHEN** a run is interrupted after some topics finished but before all did, and is started again
- **THEN** the finished topics are served from the store and only the unfinished topics make LLM calls

#### Scenario: Changed post invalidates cache
- **WHEN** a topic's post content changes (its fingerprint differs)
- **THEN** the LLM is called again for every cluster of that topic and the cache entry is replaced

#### Scenario: One cluster's version bump re-runs that cluster
- **WHEN** one cluster's version is increased
- **THEN** that cluster is treated as stale on every entry and re-run on the next live run, and the other clusters' saved results are kept

#### Scenario: Shared version bump re-runs everything
- **WHEN** the shared prompt version is increased
- **THEN** every cluster of every affected entry is treated as stale and re-run on the next live run

#### Scenario: An entry in the previous format
- **WHEN** the store file holds entries saved under the previous schema version
- **THEN** they are converted and kept, and no entry is dropped for its schema version
