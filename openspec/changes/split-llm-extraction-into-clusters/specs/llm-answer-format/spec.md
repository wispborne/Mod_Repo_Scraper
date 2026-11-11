## ADDED Requirements

### Requirement: One format in the answer, the saved answers and the published files
The model's answer, the entries in `llm-extraction-cache.json`, the LLM mods in `mod-catalog-details.json` and the fields the site and `mod-catalog-extras.json` take from them SHALL use the same field names and the same nesting. Each piece of extracted info SHALL use the same field name wherever it appears. The one exception is `forum-data-bundle.json`, which keeps the old format for stable TriOS installs.

#### Scenario: A requirement
- **WHEN** a post says a mod requires LazyLib
- **THEN** the model's answer, the saved answer and the published files all carry it under `requirements.required`

#### Scenario: A download's type
- **WHEN** a mod's best download is an "Install with TriOS" link
- **THEN** the LLM's download, the mod's own file and its record in `mods.json` all say `type` `trios`, and none says `kind`

### Requirement: The fields of a mod
Each mod SHALL have `name`, `role` (`main`, `addon`, `separate` or `variant`), `parentMod`, `types`, `downloads`, `nicknames`, `imageUrl`, `release`, `saveCompat`, `requirements`, `conflicts`, `aiUse`, `sourceCode`, `supportLinks` and `description`. The top level of an answer SHALL have `isRelease` and `mods`.

- `release` SHALL hold `version` and `changelog`. `changelog` SHALL hold `url` and `entries`.
- `saveCompat` SHALL hold `adding`, `removing` and `updateNotes`.
- `requirements` SHALL hold `required` and `optional`.
- `sourceCode` SHALL hold `url` and `license`.
- `description` SHALL hold `startsWith`, `endsWith` and, when summaries are on, `summary`.

When the post says nothing for a cluster, its object SHALL be `null` in the model's answer. Saved and published copies SHALL leave that object out, except `aiUse`. A mod read with a prompt that asks about AI use, whose post says nothing usable about it, SHALL keep an empty `aiUse` in the saved and published copies. A missing `aiUse` SHALL mean the mod has not been read for it yet.

#### Scenario: A post that says nothing about saves
- **WHEN** a post has no statement about saves
- **THEN** the model answers `"saveCompat": null`, and the saved mod has no `saveCompat`

#### Scenario: A post that says nothing about AI use
- **WHEN** a post has no statement about AI use and the model answers `"aiUse": null`
- **THEN** the saved mod and the published files hold an empty `aiUse`

#### Scenario: An add-on
- **WHEN** a post offers a mod and an add-on that needs it
- **THEN** the add-on has `role` `addon` and `parentMod` set to the mod's name, and the mod has no `parentMod`

### Requirement: Field names follow fixed rules
New fields SHALL follow these rules:
- The author's words copied exactly are named `quote`.
- A longer passage is identified by its first words in `startsWith` and its last words in `endsWith`.
- An address is `url` inside an object named for the thing, and `<thing>Url` when it stands alone.
- The field that says which sort an item belongs to is `type`, or `types` for a list. `kind` SHALL NOT be used.
- A yes/no field starts with `is` or `uses`.

#### Scenario: The type of a download and of a conflict
- **WHEN** a download is a mirror and a conflict is technical
- **THEN** the download has `type` `mirror` and the conflict has `type` `technical`

#### Scenario: An optional AI part
- **WHEN** a post says its AI portraits can be left out
- **THEN** that use has `isOptional` true

### Requirement: A mod's types are a list
`types` SHALL be a list holding `mod`, `tool` or both, and SHALL hold at least one. A program run beside the game SHALL have `tool`. Anything loaded into the game SHALL have `mod`. A download that is both SHALL have both. A reader SHALL treat a missing `types` as `["mod"]`. The site SHALL show the Tool badge and file the mod under Utilities when `types` holds `tool`. `mods.json` SHALL leave `types` out when it is `["mod"]`.

#### Scenario: A mod manager
- **WHEN** a post offers a mod manager
- **THEN** its entry has `types` `["tool"]`

#### Scenario: An empty list
- **WHEN** the model answers `types` as an empty list
- **THEN** the entry is saved with `types` `["mod"]`

#### Scenario: A mod that is also a tool
- **WHEN** an entry has `types` `["mod", "tool"]`
- **THEN** the site shows the Tool badge and files it under Utilities

### Requirement: Save answers hold their words
`saveCompat.adding` and `saveCompat.removing` SHALL each be an object with `quote` (the author's words) and `answer` (`yes`, `no` or `depends`), or absent. `saveCompat.updateNotes` SHALL be a list of notes about updating, each with `version`, `quote` and `answer`. A short answer SHALL NOT exist without its `quote`. In the site's files and `mod-catalog-extras.json`, the one note that applies to the mod's current version SHALL be published as `saveCompat.latestUpdateNote`, an object with `quote` and `answer`. When no note applies to the current version, there SHALL be no `latestUpdateNote`, even if an older release has a note. Each release in `releases` SHALL carry its own note as `updateNote`, an object with `quote` and `answer`, in place of `updateCompatibilityText` and `canUpdate`.

#### Scenario: Adding and removing in one sentence
- **WHEN** a post says "Can be added to a running game, and can be taken out again at any time"
- **THEN** `adding.quote` is "Can be added to a running game" and `removing.quote` is "can be taken out again at any time", each with `answer` `yes`

#### Scenario: Words that are not in the post
- **WHEN** the model's `adding.quote` cannot be found in the post
- **THEN** the mod has no `saveCompat.adding` at all

#### Scenario: Two update notes and one current version
- **WHEN** a post has a note for 4.1.b and a note for 4.1.a, and the mod is on 4.1.b
- **THEN** the saved answer holds both in `saveCompat.updateNotes`, and the mod's site file holds the 4.1.b note as `saveCompat.latestUpdateNote`

#### Scenario: Only an older release has a note
- **WHEN** a post's only update note is for 4.1.a, and the mod is on 4.1.b
- **THEN** the saved answer holds that note in `saveCompat.updateNotes`, and the mod's site file has no `saveCompat.latestUpdateNote`

#### Scenario: A release's own note
- **WHEN** the mod's 4.1.a release has an update note
- **THEN** that release in `releases` holds it as `updateNote`, with `quote` and `answer`, and has no `updateCompatibilityText` or `canUpdate`

### Requirement: Short text is copied and long text is pointed at
For a changelog entry or the AI-use statement, the model SHALL copy a short passage into `quote`. It SHALL identify a longer passage by its first words in `startsWith` and its last words in `endsWith`. The saved and published copies SHALL hold the author's full words: a changelog as a map from version to notes, and the AI-use statement in `aiUse.quote`.

#### Scenario: A long AI-use statement
- **WHEN** the model answers `aiUse` with `startsWith` and `endsWith`
- **THEN** the saved `aiUse.quote` is the author's words cut from the post between them, and the saved answer has no `startsWith` or `endsWith`

### Requirement: A download names its link by number
The list of the post's links in the prompt SHALL number its first link 1. The model SHALL name a download by `linkNumber`. A `linkNumber` outside the list SHALL be dropped and logged.

#### Scenario: The first link
- **WHEN** the model answers a download with `linkNumber` 1
- **THEN** the saved download carries the first link's address and text

#### Scenario: A number past the end
- **WHEN** a post has three links and the model answers `linkNumber` 4
- **THEN** that download is dropped and the drop is logged

### Requirement: The old bundle keeps the old format
`forum-data-bundle.json` SHALL be written in the format it has today, by passing each LLM mod through a reverse converter from the new format to the old one. The reverse converter SHALL be given the mods after the checks between clusters have run. It SHALL set `isTool` to true when `types` holds `tool` and does not hold `mod`, and SHALL otherwise write no `isTool`. It SHALL NOT add a field the old file does not carry today, including the format marker.

#### Scenario: Converting an entry to the new format and back
- **WHEN** every entry of a copy of the real saved store is converted from the old format to the new one and back
- **THEN** each entry equals the original

#### Scenario: The old bundle does not change
- **WHEN** the old bundle is built from the same data before and after this change
- **THEN** the two files are the same

#### Scenario: A mod and a tool in one entry
- **WHEN** an entry has `types` `["mod", "tool"]`
- **THEN** the old bundle carries no `isTool` for it

### Requirement: The details file holds checked answers
`mod-catalog-details.json` SHALL be built from the LLM mods after the checks between clusters have run, so it never holds an item those checks remove.

#### Scenario: A conflict that is also a requirement
- **WHEN** a mod's saved answer names MagicLib under both `conflicts` and `requirements.required`
- **THEN** that mod in `mod-catalog-details.json` has no conflict with MagicLib

### Requirement: Saved answers in the old format are converted
An entry in `llm-extraction-cache.json` saved in the old format SHALL be converted to the new format when the file is loaded, with no LLM call, and SHALL NOT be discarded. Before the file is first saved in the new format, the old file SHALL be copied once to `llm-extraction-cache.v6.json`. Every piece of extracted info in an old entry SHALL be present under its new name after conversion.

Each converted entry SHALL get a record for every cluster. Each record SHALL contain the entry's old time, model and endpoint, and a version that makes it out of date. Until a converted post is read again, readers SHALL use its converted answer.

#### Scenario: The first run after the switch
- **WHEN** the store holds converted entries and an LLM run starts
- **THEN** every converted post is read in full, once

#### Scenario: Before the post is read again
- **WHEN** a converted post has not been read again yet
- **THEN** the site and the published files show its converted answer

#### Scenario: Nothing is lost
- **WHEN** an old entry with a version, a changelog, save notes, requirements, conflicts and an AI-use statement is converted
- **THEN** each of those is in the new entry under its new name, with the same values

#### Scenario: A mod and its add-on that share a releases page
- **WHEN** an old entry holds a mod and an add-on that link one GitHub releases page, each already given its own file
- **THEN** after conversion each still has its own file

#### Scenario: A backup before the first save
- **WHEN** the store first saves in the new format
- **THEN** `llm-extraction-cache.v6.json` holds the file as it was before

### Requirement: Old snapshots are read in the new format
Every bundle written in the new format SHALL carry `meta.llmFormat` set to 2. A bundle or snapshot without it SHALL be read as the old format. Saved bundle snapshots, and old bundles read from the published repository's history, SHALL stay on disk as they are. Code that compares them or reads through them SHALL convert their LLM mods to the new format as it reads them. A comparison across the switch SHALL report only real changes.

#### Scenario: The run before and the run after the switch
- **WHEN** the last snapshot in the old format is compared with the first in the new one, and a topic's extracted info did not change
- **THEN** that topic is not reported as changed

#### Scenario: An old mod with no extras
- **WHEN** an old snapshot without `meta.llmFormat` holds a mod with no `extras` object and a download with `kind`
- **THEN** the mod is converted, and its download has `type`

#### Scenario: Release history
- **WHEN** the release backfill walks an old snapshot
- **THEN** it reads each mod's version from the converted `release.version`

### Requirement: The bookkeeping is never published
The per-cluster records (version, time, model, endpoint), the post fingerprint, the shared version, the call statistics and `isRelease` SHALL NOT appear in any published file.

#### Scenario: The details file
- **WHEN** `mod-catalog-details.json` is built
- **THEN** no LLM mod in it carries a cluster record, a model name, an endpoint or a time
