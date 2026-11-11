## MODIFIED Requirements

### Requirement: LLM results are stored on disk as cache, source of truth, and resume point
The system SHALL keep one on-disk store keyed by topicId (and by `discord:<thread id>` for a Discord thread) with a fingerprint of the post as sent to the model (the reduced post content and the rule-link hints, without picture descriptions or Discord address signatures) and a schema version, reusing the resolver's cache pattern. Each entry SHALL hold the finished per-post result (the mods with their downloads and extracted info), so the bundle publisher reads from this store. Each entry SHALL also hold the shared prompt version used to read it. For each cluster that has been read, the entry SHALL hold that cluster's version and the time, model and endpoint of the call that read it. The system SHALL skip the network call for a cluster whose saved versions and fingerprint match. The system SHALL save the store as the run progresses, using one writer that finishes each write before starting the next. After an interruption, the restarted run SHALL call the LLM only for unfinished work. An entry saved under an older schema version that the system knows how to convert SHALL be converted on load and SHALL NOT be skipped.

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
- **THEN** they are converted and kept, no entry is dropped for its schema version, and every cluster of every converted entry is out of date
