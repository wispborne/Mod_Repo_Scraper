## ADDED Requirements

### Requirement: Reading mod files from the Control page
While the manager is on, the Control page's "More" menu SHALL offer "Read mod files". It SHALL open a confirmation dialog with a choice of "New and changed" (the default) and "Every mod", and a "Publish when done" box, and SHALL send a `readModFiles` job with that scope. The dialog SHALL say that "Every mod" downloads about 1.5 GB. While a `readModFiles` job runs, the run panel SHALL show its counters: files checked, read in part, downloaded whole, megabytes downloaded and failed.

#### Scenario: Reading every file
- **WHEN** the user picks "Every mod"
- **THEN** the dialog says it downloads about 1.5 GB, and the job is sent with scope `all`

#### Scenario: The default read
- **WHEN** the user picks "Read mod files" from More and confirms with the defaults
- **THEN** a `readModFiles` job is sent with scope `changed` and no `publishAfter`

#### Scenario: Watching a read
- **WHEN** a `readModFiles` job is running
- **THEN** the run panel shows its five counters, updated about once a second

### Requirement: Fetch and update can read mod files
The "Fetch and update" options panel SHALL have a "Mod files" section, before "When done", with a "Read new and changed mod files" box. It SHALL be ticked when the server says `modfiles_enabled` is on, and SHALL send `readModFiles` on the request when ticked. The confirmation sentence SHALL mention it when it is ticked. The run panel SHALL show the read's counters during that step.

#### Scenario: Reading with Fetch and update
- **WHEN** `modfiles_enabled` is on and the user presses "Fetch and update" with the defaults
- **THEN** the request carries `readModFiles`, and the confirmation says mod files that changed will be read
