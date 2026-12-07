## ADDED Requirements

### Requirement: A record carries the mod file
A record SHALL carry `modFile` when the mod is published with a mod id. `modFile` SHALL hold `gameModId`, and, from the `mod_info.json` that id was taken from: `version`, `gameVersion` and `dependencies`. Each dependency SHALL hold `id`, its `name` and `version` when the file gives them, and `catalogId`: the catalog id of the one catalog mod published with that mod id, left out when none or several are. When the mod has a Version Checker file, `modFile` SHALL hold its `masterVersionFile` as `versionFileUrl`. A mod whose id comes from a hand entry or a TriOS link with no file read SHALL carry only `gameModId`. Fields with no value SHALL be left out. Adding `modFile` SHALL NOT change `schemaVersion`.

#### Scenario: A mod with dependencies
- **WHEN** a mod's `mod_info.json` lists `lw_lazylib` and `MagicLib` as dependencies, and each is the mod id of exactly one catalog mod
- **THEN** its record's `modFile.dependencies` holds both, each with the `catalogId` of that mod

#### Scenario: Entered by hand
- **WHEN** a mod's mod id comes from a hand entry and no file was read
- **THEN** its record's `modFile` holds only `gameModId`
