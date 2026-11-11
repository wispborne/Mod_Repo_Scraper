## MODIFIED Requirements

### Requirement: Only the newest snapshots are kept
The snapshot store SHALL keep only the newest snapshot and SHALL drop the rest when it saves a new one, because each snapshot holds every mod as its merge saw it and only the latest copy of a Discord mod may stay on disk. A snapshot belonging to a run that has not ended SHALL never be dropped. The store SHALL delete a file only when its name ends in `.json.gz` and it sits directly inside `merges/`. There is no setting for this.

#### Scenario: Old snapshot is dropped
- **WHEN** one snapshot is on disk and a new merge finishes
- **THEN** the older snapshot file is deleted and only the new one remains

#### Scenario: Nothing but snapshots is ever deleted
- **WHEN** the trim runs
- **THEN** no file outside `merges/`, no file whose name does not end in `.json.gz`, and no scraped data, cache or output file is touched

#### Scenario: Twenty snapshots from before this change
- **WHEN** twenty snapshots are on disk and a merge finishes
- **THEN** all twenty are deleted, leaving only the new one
