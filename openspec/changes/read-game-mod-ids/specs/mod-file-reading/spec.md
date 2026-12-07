## ADDED Requirements

### Requirement: Which download is read for a mod
For each catalog mod, the reader SHALL go through the mod's downloads in the order the last site build gave them (`download_order.dart`) and read the first one that gives an archive. It SHALL try at most three downloads per mod in one run. A TriOS link SHALL be read through the file address inside it: the link's `mod.url`, or, when that is a `.version` file, that file's `directDownloadURL`. Downloads that are Discord attachments SHALL be skipped. A file SHALL be known by its `downloadKey`, and a file several mods offer SHALL be read once per run. When no site build exists, the job SHALL fail before fetching anything, with the message "Build the website first ('Rebuild from saved')".

#### Scenario: A TriOS link
- **WHEN** a mod's first download is a TriOS link whose `mod.url` is `https://github.com/edeback/SiC-Administration/releases/latest/download/SiCAdminXO.zip`
- **THEN** that zip is read

#### Scenario: The first download is a web page nothing can read
- **WHEN** a mod's first download answers with a web page that no rule reads, the LLM is off, and its second download is a zip on Dropbox
- **THEN** the Dropbox zip is read, and "Web page, not a file" is recorded as the reason the first was skipped

#### Scenario: A file two mods offer
- **WHEN** two catalog mods have the same download address
- **THEN** the file is fetched once in that run and its record serves both mods

### Requirement: Second-step pages are read by fixed rules
A download that answers with a web page SHALL be turned into a file address by these rules, in this order, before it counts as a web page:
- A GitHub release page SHALL use the download resolver's saved file for it (`resolvedUrl` in `assumed-downloads-cache.json`). Only when there is none SHALL the reader ask GitHub's API, sending `modfiles_github_token` when it is set, and pick an archive the same way the resolver does.
- A MediaFire page SHALL use the file address in the page's download button.
- A Google Drive `/file/d/<id>/…` or `open?id=<id>` address SHALL become `https://drive.usercontent.google.com/download?id=<id>&export=download`. When Drive answers with its page saying it cannot scan the file for viruses, the reader SHALL send that page's form once.

The record SHALL say which rule found the file.

#### Scenario: A MediaFire page
- **WHEN** a mod's download is `http://www.mediafire.com/?vek64rkvrujrxw2` and the page's download button links to a zip
- **THEN** that zip is read, and the record says it was found by the MediaFire rule

#### Scenario: A GitHub release the resolver already knows
- **WHEN** a mod's download is a GitHub release page and `assumed-downloads-cache.json` holds its resolved zip
- **THEN** that zip is read and GitHub's API is not asked

#### Scenario: A large Google Drive file
- **WHEN** Google Drive answers a file's download address with its virus-scan page
- **THEN** the reader sends that page's form once and reads the file it gives

### Requirement: The LLM picks the link on a page no rule knows
When `llm_enabled` is on and a download answers with a web page no fixed rule reads, the reader SHALL ask the LLM which of the page's links is the mod's file. The prompt SHALL hold the fixed instructions first, then the page's title and a numbered list of its links (address and the link's words), and nothing else from the page. The model SHALL answer with one link number or "none". When the picked link gives another web page, that page SHALL be asked about once; a third page SHALL count as a failure. A pick SHALL be used only when the file it leads to is an archive holding a `mod_info.json`; otherwise the answer SHALL be saved as "none". The record SHALL say the file was found by the LLM's pick and on which page.

Each answer SHALL be saved in `<qb_data_path>/download-page-picks.json`, keyed by the page's address, with a fingerprint of the page's links, the numbered links the model was shown, the picked address or none, the model, the endpoint (with any user name, password or query cut off), the prompt version and the time. The file SHALL be saved after every call, written to a `.tmp` file and renamed. A page SHALL be asked about again only when its links' fingerprint changes, its prompt version is older than `DownloadPagePicker.promptVersion`, or the user asks again from the viewer. Each call SHALL count against `llm_max_topics`, use the same client and fallback rules as post reads, and be counted in the run's LLM calls. With `llm_enabled` off, no call SHALL be made and saved picks SHALL still be used.

#### Scenario: A one-off download site
- **WHEN** a mod's download is a page on `ashesofthedomain.info` and the model answers link 4, a zip holding a `mod_info.json`
- **THEN** that zip is read, the record says it was found by the LLM's pick on that page, and the pick is saved

#### Scenario: A wrong pick
- **WHEN** the model picks a link that leads to an image
- **THEN** no id comes from it, "none" is saved for that page, and the page is not asked about again until its links change

#### Scenario: Nothing changed on the page
- **WHEN** a mod is read again and its download page has the same links as when it was saved
- **THEN** the saved pick is used and no call is made

### Requirement: Zips are read in part where the host allows it
For a zip on a host that answers byte-range requests with status 206, the reader SHALL fetch only: the first 512 bytes (to learn the file type and total size), the end of the file (4 KB, then 64 KB when the end record is not in the first 4 KB), the zip's file list when it is not already in the fetched end, each `mod_info.json`, and each Version Checker file named by that mod's `data/config/version/version_files.csv`. It SHALL send every request to the download's original address, not the address a redirect led to, because some hosts refuse repeated requests to the redirected address. It SHALL handle zip64 files. Range requests SHALL name exact byte positions, because some hosts (GitHub's file storage) refuse a request for "the last N bytes".

#### Scenario: A GitHub release zip
- **WHEN** the reader reads `AdvancedGunneryControl-1.20.0.zip` (1.35 MB) from GitHub
- **THEN** it fetches well under 100 KB, and records the id `advanced_gunnery_control_dbeaa06e` and the version 1.20.0

#### Scenario: Dropbox refuses the redirected address
- **WHEN** Dropbox answers 403 to a second request sent to its `dl.dropboxusercontent.com` address
- **THEN** no such request is sent, because every request goes to the `dropbox.com` link

### Requirement: Other archives are downloaded whole and deleted
A rar or 7z file, a zip on a host that does not answer byte-range requests, and a file whose type cannot be told from its first bytes SHALL be downloaded whole to one temporary file in `<qb_data_path>/mod-file-downloads/`. A zip SHALL be read from that file with the same zip reader used for byte ranges. A rar or 7z file SHALL be listed with 7-Zip, and the named files read with 7-Zip into memory. It SHALL delete the temporary file as soon as it has been read, and also when the read fails or the job is stopped. The folder SHALL be emptied when each job starts. Only one archive SHALL be on disk at a time. When 7-Zip cannot be run, these files SHALL be recorded as not read with the reason "7-Zip not installed", and the job SHALL go on with the rest.

#### Scenario: A 7z file
- **WHEN** the reader reads Audio Plus, a 184 MB 7z file
- **THEN** the file is downloaded to the temporary folder, `mod_info.json` is read from it, and the file is deleted before the next download starts

#### Scenario: Stopped during a download
- **WHEN** the job is stopped while a 400 MB file is downloading
- **THEN** the download is ended and the partial file is deleted

#### Scenario: No 7-Zip
- **WHEN** 7-Zip is not installed and a mod's download is a rar file
- **THEN** that mod's file is recorded as not read with the reason "7-Zip not installed", and the zips are still read

### Requirement: Nothing in an archive is run or unpacked
The reader SHALL NOT run, load or unpack anything from an archive to disk, apart from saving the downloaded archive itself as one file. It SHALL read only `mod_info.json`, `version_files.csv` and the `.version` files that `version_files.csv` names, each into memory. It SHALL NOT read any of these that is larger than 1 MB unpacked. Paths inside an archive SHALL only be compared as text and never used to build a path on disk.

#### Scenario: A huge mod_info.json
- **WHEN** an archive lists a `mod_info.json` of 50 MB unpacked
- **THEN** it is not read, and the file is recorded as not read with that reason

### Requirement: mod_info.json is read as leniently as the game reads it
The reader SHALL accept what the game accepts in `mod_info.json` and `.version` files: comments (`#`, `//` and `/* */`), trailing commas, a byte order mark, and words without quotes. A version given as an object (`{"major": 2, "minor": 0, "patch": 0}`) SHALL be stored as text ("2.0.0"). When the file still cannot be read, the reader SHALL take `id`, `name` and `version` from it by pattern and mark the record as read loosely.

#### Scenario: A version object
- **WHEN** a `mod_info.json` has `"version": {"major": 8, "minor": 0, "patch": 0}`
- **THEN** the stored version is "8.0.0"

#### Scenario: A comment and a trailing comma
- **WHEN** a `mod_info.json` has a `#` comment line and a comma after its last field
- **THEN** it is read in full, not loosely

### Requirement: What is kept for each file
`<qb_data_path>/mod-files.json` SHALL hold one record per file, keyed by its `downloadKey`. A record SHALL hold its **last try**: when, the address tried, the address the file was read from, how that file was found (`direct`, `triosLink`, `githubRelease`, `mediafire`, `googleDrive` or `llmPick`, with the page for the last four), the result (`read`, `noModInfo`, `webPage`, `notArchive` or `failed`) with a reason, the HTTP status when there was one, and the version of the reader. It SHALL hold its **last good read** separately: when, the file type, the size, the ETag and last-modified date when the host sent them, whether it was read in part or whole, how many bytes the read fetched, and what was read. For each `mod_info.json` in the file it SHALL hold the path, `id`, `name`, `version`, `gameVersion`, `author`, `dependencies` (each with `id` and, when present, `name` and `version`), `utility` and `totalConversion`, and whether it was read loosely. For each Version Checker file it SHALL hold the path, `masterVersionFile`, `modThreadId`, `modNexusId`, `directDownloadURL` and `modVersion`. Nothing else from the archive SHALL be kept.

`mod-files.json` SHALL also hold, for each catalog id whose file was read, the file key, the resolved download address and the fingerprint of each of its source posts at the time of that read, and why it was read (`new`, `postChanged`, `addressChanged`, `readerVersion`, `retry`, `chosen` or `all`). It SHALL also hold the mod's last five good reads, newest first, each with when, the file key, the file's name and size, and the mod ids found, leaving out skipped entries. A good read SHALL be added only when its file key, size or ids differ from the newest one in the list. A failed try SHALL NOT be added. When a sixth is added, the oldest SHALL be dropped.

#### Scenario: A mod with a Version Checker file
- **WHEN** Absolute Movement's zip is read
- **THEN** its record holds the id `AbsoluteMovement`, the version 1.1.0, and the Version Checker file's master address and forum topic

#### Scenario: A mod's id changes
- **WHEN** a mod's file was read on 1 December with the id `foo`, and its new release read on 6 December has the id `foo_core`
- **THEN** the mod's read list holds the 6 December read first and the 1 December read second

#### Scenario: The same file read again
- **WHEN** a mod's file is read because its post changed, and the file key, size and ids are the same as the newest read in its list
- **THEN** nothing is added to the list

### Requirement: A failed read never replaces a good one
When reading a file fails, the reader SHALL update only the record's last try. The last good read SHALL stay as it was, and the catalog build SHALL keep using it.

#### Scenario: A host is down for a day
- **WHEN** Nexerelin's post changed, its file was read on 1 December, and today's read gets status 503
- **THEN** the last try says 503, and the mod id from the 1 December read is still published

### Requirement: A mod's file is read only when the mod changed
In the default scope (`changed`), a run SHALL read a mod's file when: the mod has no read saved; the fingerprint of one of its source posts differs from the one saved at its last read; its chosen download resolves to a different address from the one saved; the record was written by an older reader version; or the last try failed for a reason that may pass. The fingerprint SHALL be the one the LLM extractor keeps for that post (the user message without picture descriptions, with Discord address signatures taken off), calculated by the extractor's own code without a model call, so it works whether the LLM is on or off. A mod with no forum topic or Discord thread SHALL be compared by its download address alone. A mod none of these apply to SHALL NOT be contacted.

When only a source post's fingerprint changed, the reader SHALL first send a request for the file's first byte to its original address. When the ETag, last-modified date and size all match the last good read (any the host does not send being ignored, and at least one being sent), the file SHALL NOT be read again, and only the saved fingerprints SHALL be updated.

#### Scenario: Nothing changed
- **WHEN** a run starts and a mod's posts and download address are the same as at its last read
- **THEN** no request is sent for that mod's file

#### Scenario: A new GitHub release with no edit to the post
- **WHEN** a mod's download is a GitHub release page, its post is unchanged, and the resolver now resolves it to `Mod-1.21.0.zip` where the saved address was `Mod-1.20.0.zip`
- **THEN** the new zip is read

#### Scenario: The post was edited but the file is the same
- **WHEN** a mod's post fingerprint changed, and the one-byte request gives the same ETag and size as its last good read
- **THEN** the archive is not fetched, and the saved fingerprint is updated

### Requirement: Failed reads are tried again by reason
A file that failed for a reason that may pass (a server error, status 429, a 403 from GitHub's API with no requests left, a time-out, a dropped connection, or 7-Zip missing) SHALL be tried again on the next run. A file that failed for a lasting reason (another 4xx status, a web page, not an archive, too big, no `mod_info.json`) SHALL be tried again only when the rules for a changed mod say so.

#### Scenario: A rate limit
- **WHEN** Google Drive answers 503 to a file
- **THEN** the next run tries that file again

#### Scenario: A dead link
- **WHEN** a Sendspace link answers 404
- **THEN** it is not tried again until the mod's post or download address changes

### Requirement: Limits and manners
The reader SHALL send at most one request at a time to each host, waiting `modfiles_delay_ms` between requests to one host, and SHALL fetch from at most four hosts at once. It SHALL NOT start a whole download larger than `modfiles_max_file_mb`, and SHALL stop one whose size was not known when it passes that size. It SHALL stop starting whole downloads once the run has downloaded `modfiles_max_download_mb` in all, record that the limit was reached, and keep reading zips in part. Requests SHALL carry a generic user agent that names no person. `modfiles_github_token` SHALL be sent only to `api.github.com`.

#### Scenario: A file over the limit
- **WHEN** `modfiles_max_file_mb` is 500 and Star Trek Across Dimensions' file is 627 MB
- **THEN** it is not downloaded, and it is recorded with the reason "larger than 500 MB"

#### Scenario: The run limit
- **WHEN** a run has downloaded 3,000 MB of whole files and `modfiles_max_download_mb` is 3000
- **THEN** no further whole download starts in that run, partial zip reads go on, and the run record says the limit was reached

### Requirement: Saved as the job goes
`mod-files.json` SHALL be saved after every 10 files and at the end of the job, including when the job fails or is stopped. It SHALL be written to a `.tmp` file and renamed over the old one. A file that exists but cannot be read SHALL fail the job before anything is fetched.

#### Scenario: Stopped part-way
- **WHEN** a job is stopped after reading 237 files
- **THEN** `mod-files.json` holds those 237 records, and the next run does not fetch them again
