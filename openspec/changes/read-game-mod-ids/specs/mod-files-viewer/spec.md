## ADDED Requirements

### Requirement: Mod files API
`GET /api/mod-files` SHALL list every catalog mod with its status from `game-mod-ids-report.json`, its published mod id, what checked it, its file's address, host, result and reason, how the file was found (directly, through a TriOS link, by a fixed rule, or by the LLM's pick, with the page), why it was last read, when it was last read and last tried, the last failed try when it came after the last good read, and the `mod_info.json` entries found, with skipped ones marked. It SHALL take a status filter, a search text and paging, and SHALL return counts per status over every mod whatever the filter. When the report's `builtAt` does not match the catalog's, the answer SHALL say so, and the counts SHALL come from the report. `GET /api/mods/<id>` SHALL add a `modFile` part with the same fields for that mod, plus its list of the last five good reads, and, when the file was found by the LLM's pick, the saved pick: the page, the numbered links the model was shown, the link it picked or none, the model, the endpoint and when. Both routes SHALL only read.

#### Scenario: Counting
- **WHEN** the page asks for mods in review
- **THEN** the answer lists those mods and gives the count of every status

### Requirement: Mod files page
The viewer SHALL have a Mod files page at `#/mod-files`, under Correct in the navigation. It SHALL show each status as a count that filters the list: Needs review, Matched, Entered by hand, No mod_info.json, Unable to read, Not read yet, and No download. It SHALL also offer Shared ids, listing groups of mods with the same mod id. Each row SHALL show the catalog mod (linked to its mod page), the download's host, how the file was found, the mod id or ids found, the `mod_info.json` name, and the reason when there is one. Unable to read SHALL be split by reason and by host. A mod whose last try failed but which still has a good read SHALL be marked, with the failure on hover. The filter, search and page SHALL be kept in the address. The page's help SHALL sit behind an info button beside its heading.

#### Scenario: Looking at failed reads
- **WHEN** the user picks Unable to read
- **THEN** the list shows those mods with their reasons, such as "Web page, not a file" and "404 Not Found"

#### Scenario: A file found by the LLM
- **WHEN** a mod's file was found by the LLM's pick on a download page
- **THEN** its row says "Found by LLM" with the page's host

### Requirement: Fixing a mod id
While the manager is on, each row on the Mod files page and the mod page's Mod file section SHALL offer: "Use <id>" for each mod id found in the file (and the TriOS link's id when it differs), "No id" to publish none, "Enter id…" to type one, and "Reset" when there is a hand entry. A mod in review because its hand entry differs from the checked id SHALL show both ids and offer "Keep mine", which saves the hand entry again with that checked id, and "Use <checked id>", which removes the hand entry. Each SHALL add a pending change and SHALL NOT start a job. An entered id SHALL be refused on the page when it is empty after trimming or longer than 100 characters. Rows with a pending change SHALL be marked and offer Undo. With the manager off, the page SHALL be read-only.

#### Scenario: Confirming a match
- **WHEN** the user presses "Use Citadel" on the row for "Citadel Fleet"
- **THEN** a pending change "Use mod id Citadel for Citadel Fleet" is added, and the row is marked

#### Scenario: A mod that cannot be read
- **WHEN** a mod's only download is on Patreon and the user enters `aegis_combat_system`
- **THEN** a pending change sets that id for the mod

#### Scenario: Keeping a hand entry
- **WHEN** a mod's hand entry is `old_id`, a new read checked `new_id`, and the user presses "Keep mine"
- **THEN** a pending change keeps `old_id` for the mod, confirmed against `new_id`

### Requirement: Reading again from the viewer
While the manager is on, the Mod files page SHALL let the user tick rows and start a read of those mods' files, and the mod page SHALL offer "Read mod file again". Both SHALL send the read job for the chosen catalog ids after a confirmation dialog. A read for chosen mods SHALL read their files whether or not they changed. When a mod's file was found by the LLM's pick, or its page got "none", the mod page SHALL also offer "Ask again", which sends the read with `askAgain`.

#### Scenario: Reading one mod again
- **WHEN** the user presses "Read mod file again" on Nexerelin's mod page and confirms
- **THEN** a read job is sent for `nexerelin`, and its file is fetched even though nothing changed

#### Scenario: Asking the LLM again
- **WHEN** the user presses "Ask again" on a mod whose download page got "none"
- **THEN** a read job is sent for that mod with `askAgain`, and the page is sent to the LLM again

### Requirement: Needs attention
`GET /api/attention` SHALL include `modFilesToReview`: the number of mods with status `review` in the current report. The Control page's Needs attention panel SHALL show it, linked to the Mod files page filtered to Needs review. It SHALL be left out when the report is missing or unreadable.

#### Scenario: Mods to review
- **WHEN** the last build put 12 mods in review
- **THEN** Needs attention shows "Catalog ids to check" with 12, linking to the Mod files page

### Requirement: Mod ids in the Mods list and search
`GET /api/mods` SHALL carry each mod's mod id and mod file status, and SHALL take a mod file status filter (`modFile=<status>`). The Mods page SHALL show a mod id column and the filter, kept in the address. The Mods list's search and `GET /api/search` SHALL match a mod by its mod id, ranked like an exact id when the text is the whole mod id.

#### Scenario: Searching by mod id
- **WHEN** the user types `lw_lazylib` in the search box at the top
- **THEN** LazyLib appears under Mods

#### Scenario: Filtering by status
- **WHEN** the user picks "Needs review" in the Mods page's mod file filter
- **THEN** only mods in review are listed, and the address keeps the filter
