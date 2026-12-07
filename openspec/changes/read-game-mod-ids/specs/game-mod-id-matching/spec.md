## ADDED Requirements

### Requirement: Every catalog build decides each mod's mod id
Every catalog build SHALL decide each mod's mod id from the last good read of each file in `mod-files.json`, `game-mod-ids.json` and the catalog itself, with no network call. A missing `mod-files.json` SHALL mean no file has been read. A `mod-files.json` that exists but cannot be read SHALL be logged, and the build SHALL go on with no file read. Changing which mod id a mod has SHALL NOT change its catalog id or any other part of the merge.

#### Scenario: No files read yet
- **WHEN** the catalog is built and `mod-files.json` does not exist
- **THEN** no mod has a `gameModId`, and everything else in `mod-catalog.json` is as it was

### Requirement: Which mod_info.json in a file is the mod's
Entries under `__MACOSX/`, entries whose file name starts with `._`, and any `mod_info.json` that sits inside the folder of another `mod_info.json` in the same file SHALL be skipped. Skipped entries SHALL be listed in the build report as skipped, with the reason. When one `mod_info.json` is left, it SHALL be the mod's. When several are left, the mod's SHALL be the one whose `name` or `id` matches one of the mod's names (its name, shown name, LLM names and nicknames) by `modNamesMatch`. When none matches by name, it SHALL be the one whose Version Checker file's `modThreadId` is one of the mod's forum topics, and failing that the one whose `id` is the id the mod's TriOS link names. When none or more than one fits, the mod SHALL go to review, listing every `mod_info.json` in the file.

#### Scenario: Mac junk files
- **WHEN** Exerelin's zip lists `Exerelin_0.644/mod_info.json` and `__MACOSX/Exerelin_0.644/._mod_info.json`
- **THEN** the first is the mod's and the second is ignored

#### Scenario: Folders inside a mod
- **WHEN** Automated Commands' zip lists `AutomatedCommands/mod_info.json`, `AutomatedCommands/locality/english/mod_info.json` and `AutomatedCommands/locality/chinese/mod_info.json`
- **THEN** the first is the mod's, and the other two are skipped as being inside another mod's folder

#### Scenario: A pack the catalog splits
- **WHEN** the catalog mods "Starsector HORRIBLE WEAPONS pack" and "Starsector PROCGEN overhaul Fringe Worlds" both offer the Fever Dream archive, which holds three mods
- **THEN** each takes the `mod_info.json` whose name matches its own

#### Scenario: A file with two mods
- **WHEN** Arma Armatura's zip lists `armaa/mod_info.json` (id `armaa`) and `armaa_anime/mod_info.json`, and the catalog mod is named "Arma Armatura"
- **THEN** the mod's `mod_info.json` is the one with id `armaa`

### Requirement: An id is published only when it is checked
A mod id taken from a file SHALL be published only when at least one of these holds: the `mod_info.json` name or id matches one of the mod's names by `modNamesMatch`; the Version Checker file's `modThreadId` is one of the mod's forum topics; or one of the mod's TriOS links names the same id. When the file could not be read and a TriOS link names an id, that id SHALL be published, checked by the TriOS link. When the file was read and a TriOS link names a different id, the mod SHALL go to review. A mod whose id fails every check SHALL go to review and SHALL NOT be published with an id.

#### Scenario: Names agree
- **WHEN** the catalog mod "Adjustable S-Mods" has a file whose `mod_info.json` name is "Adjustable S-Mods" and id is `adjustablesmods`
- **THEN** the mod is published with `gameModId` `adjustablesmods`, checked by name

#### Scenario: Names differ but the forum topic agrees
- **WHEN** the catalog mod "13th Battlegroup Player Portraits" has a file whose name is "Portraits - XIII Battlegroup" and whose Version Checker file's `modThreadId` is the mod's forum topic
- **THEN** the mod is published with `gameModId` `kfp_port_xiii`, checked by forum topic

#### Scenario: A wrong TriOS link
- **WHEN** Colony Threats Tweaks' TriOS link names the id `35899` and its file's `mod_info.json` says `colony_threats_tweaks`
- **THEN** the mod goes to review with both ids shown, and no id is published until it is decided

#### Scenario: Nothing agrees
- **WHEN** the catalog mod "Political Map" has a file whose `mod_info.json` name is "KMU" and id is `kmu`, with no Version Checker file and no TriOS link
- **THEN** the mod goes to review and is published with no `gameModId`

### Requirement: Hand entries win
`<qb_data_path>/game-mod-ids.json` SHALL hold a list of hand entries, each with a catalog id, a mod id or `null`, the day it was made, and optionally `checkedId`: the checked id it was confirmed against. An entry with a mod id SHALL be published for that mod whatever the file says. When the mod's file gives a checked id that differs from the entry's id and from its `checkedId`, the mod SHALL still be published with the entry's id, and SHALL also go to review with the reason "Your id differs from the file's id". An entry with `null` SHALL mean the mod is published with no mod id. A missing file SHALL mean no entries. A file that exists but cannot be read SHALL fail the job before any output is written. The file SHALL be written to a `.tmp` file and renamed over the old one. An entry whose mod is no longer in the catalog SHALL be kept and reported.

#### Scenario: Confirming a different name
- **WHEN** a hand entry gives "Citadel Fleet" the id `Citadel`
- **THEN** the mod is published with `gameModId` `Citadel`, even though its `mod_info.json` name is "Citadel Conglomerate"

#### Scenario: The file changes under a hand entry
- **WHEN** a hand entry gives a mod `old_id`, and a new read checks the id `new_id` by name
- **THEN** the mod is published with `old_id`, and the report gives it status `review` with both ids and the reason "Your id differs from the file's id"

#### Scenario: Keeping a hand entry
- **WHEN** that entry is saved again with `checkedId` `new_id`
- **THEN** the mod is published with `old_id` and does not go to review, until a read checks an id other than `new_id`

#### Scenario: A wrong download
- **WHEN** a hand entry gives a mod `null`
- **THEN** the mod is published with no `gameModId`, and does not go to review

### Requirement: One mod id may belong to several mods
Two or more catalog mods SHALL be allowed to have the same mod id, because a mod's old forum topic and its new one are kept apart. Each SHALL be published with it. The build report SHALL list each such group.

#### Scenario: An old thread and a new one
- **WHEN** two catalog mods named "Kadur Remnant" both have files with the id `kadur_remnant` that pass the checks
- **THEN** both are published with `gameModId` `kadur_remnant`, and the report lists them as a shared id

### Requirement: The build report
Each catalog build SHALL write `<qb_data_path>/game-mod-ids-report.json`, with `builtAt` equal to the catalog's. For each catalog mod it SHALL hold a status (`matched`, `handEntry`, `review`, `noModInfo`, `notRead`, `cannotRead` or `noDownload`), the published mod id if any, what checked it (`name`, `forumTopic`, `triosLink` or `handEntry`), the checked id when a hand entry differs from it, the file key, every `mod_info.json` found in the file (skipped ones marked with their reason), the TriOS link's id if any, and a short reason when it went to review or could not be read. A mod whose last try failed but which has a good read SHALL keep the status of its good read, and the report SHALL also carry the failed try's reason and time. It SHALL also list shared ids and hand entries whose mod is gone. The report SHALL NOT be published.

#### Scenario: A mod in review
- **WHEN** a mod goes to review because its file holds two `mod_info.json` files that both match its names
- **THEN** the report gives it status `review`, both entries, and the reason "More than one mod in the file matches"

### Requirement: What is published
`mod-catalog.json` SHALL give each mod with status `matched` or `handEntry`, and each mod in review because its hand entry differs from the checked id, a `gameModId`, and give no other mod one. Each mod's site file (`mods/<id>.json`) and its record in `mods.json` SHALL carry the same `gameModId`. The `mods.json` size test's worst case SHALL include it. Collections, moved ids and taken-down mods SHALL carry none. Starmodder's mod page SHALL show it in the Details card on a "Catalog id" row, with a button that copies it, and the page text for search engines SHALL include it. A mod with no mod id SHALL have no such row.

#### Scenario: A checked mod
- **WHEN** Adversary is matched to the id `adversary`
- **THEN** its records in `mod-catalog.json`, `mods.json` and `mods/adversary.json` all have `gameModId` `adversary`, and its Starmodder page shows "Catalog id: adversary" in Details
