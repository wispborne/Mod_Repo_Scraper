## ADDED Requirements

### Requirement: Reading mod files is a job
The core SHALL support a `readModFiles` job kind. Its request SHALL carry a scope (`modFileScope`): `changed` (the default: mods never read, mods whose source posts or download address changed, and files due to be tried again), `all` (read every mod's file again), or chosen catalog ids (`modIds`, which reads those mods' files whether or not they changed). With `modIds`, `askAgain` SHALL drop the saved LLM picks for those mods' download pages before reading, so the pages are asked about again. When the reads are done and at least one file was tried, the job SHALL build the catalog and the website again from saved files, so the mod ids are published, and SHALL publish when `publishAfter` is set. It SHALL make LLM calls only to pick a link on a download page no fixed rule reads, and only when `llm_enabled` is on. It SHALL be stopped between files, and a download in progress SHALL be ended. Its counters SHALL include files checked, files read in part, files downloaded whole, megabytes downloaded, failed files and LLM calls, reported as the job goes. When `modfiles_enabled` is on, the command-line run SHALL run a `readModFiles` job in the `changed` scope after its other pipelines.

#### Scenario: The scheduled run
- **WHEN** the cron runs the scraper with `qb_enabled` and `modfiles_enabled` on
- **THEN** the QB job runs first, then a `readModFiles` job in the `changed` scope, and the catalog and website are built again at its end

#### Scenario: Fetch and update
- **WHEN** a `fetchAndUpdate` job is sent with `readModFiles` and `publishAfter`
- **THEN** the scrape, merge and rebuild run first, then a read in the `changed` scope with its own rebuild, then the publish

#### Scenario: Chosen mods
- **WHEN** a `readModFiles` job is sent with `modIds` `["nexerelin"]`
- **THEN** only Nexerelin's file is fetched, even though it has not changed

#### Scenario: Stopped
- **WHEN** a `readModFiles` job is stopped
- **THEN** the records read so far are saved, the catalog is not rebuilt, and the run is marked cancelled

### Requirement: Fetch and update can read mod files
`JobRequest` SHALL carry `readModFiles`. When a `fetchAndUpdate` job has it set, `JobRouter` SHALL run a `readModFiles` job in the `changed` scope after the QB step's rebuild and before the publish. A job stopped before that step SHALL NOT start it. `GET /api/manager/sources` SHALL say whether `modfiles_enabled` is on, so the viewer can tick the box by default.

#### Scenario: Stopped during the scrape
- **WHEN** a `fetchAndUpdate` job with `readModFiles` is stopped while scraping
- **THEN** no mod files are read

### Requirement: Corrections can set mod ids
`saveCorrections` SHALL accept two more corrections: `setGameModId` (a catalog id, a mod id or `null` for none, and optionally the checked id it is confirmed against) and `resetGameModId` (a catalog id). Both SHALL change `game-mod-ids.json` only. A `setGameModId` SHALL be refused when the catalog id is not a mod in the current catalog, or when the mod id is empty after trimming or longer than 100 characters. A `resetGameModId` with no entry SHALL be logged, not refused. The checks SHALL run when the job is sent and again when it runs, like the other corrections.

#### Scenario: Setting an id
- **WHEN** a `saveCorrections` job carries `setGameModId` for `citadel-fleet` with `Citadel`
- **THEN** `game-mod-ids.json` holds that entry, and the rebuilt `mod-catalog.json` gives that mod `gameModId` `Citadel`

#### Scenario: An unknown mod
- **WHEN** a `setGameModId` names a catalog id that is not in the catalog
- **THEN** the job is refused, naming that correction, and nothing is saved
