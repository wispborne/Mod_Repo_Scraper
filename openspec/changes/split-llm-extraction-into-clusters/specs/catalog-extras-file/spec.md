## MODIFIED Requirements

### Requirement: Record fields
Each record SHALL use the same field names and structure as the mod's `PublicMod` and `PublicModDetail`:
- `displayName`, only when it differs from the name
- `summary`, only the author's own words, left out where the site shows only the AI summary
- `categories` (the 13 public categories) and `rawCategories`
- `otherAuthorNames`
- `addedOn`, `editedOn`, `lastReleaseDate`
- `releases`, each release's update note as `updateNote` (`{quote, answer}`)
- `requirements`, holding `required` and `optional`, each entry `{name, id}` with `via` (the requirement on the same list that needs it) and `oneOf` (a number shared by mods of which any one is enough) when set
- `conflicts`, each entry `{name, id, quote, type}`. `type` is `technical` or `gameplay` (the two mods are incompatible), `withNotes` (they work together, with a note from the author) or `other`. It is left out when unknown.
  `fromOtherMod` is true when an incompatibility is copied from the other mod's post. The quote is that author's words. The field is left out otherwise.
- `types`, a list holding `mod`, `tool` or both, left out when the LLM has not read the mod
- `saveCompat`, holding `adding`, `removing` and `latestUpdateNote`. Each is `{quote, answer}` and is left out when the author says nothing. `latestUpdateNote` is the update note that applies to the mod's current version. The record SHALL NOT carry `saveCompatible`: a reader uses `saveCompat.adding.answer`.
- `aiUse`, whose uses carry `isOptional`
- `sameNameMods`
- `gallery`

Null values and empty lists SHALL be left out. An object with nothing in it SHALL be left out, except `aiUse`. A record SHALL NOT carry downloads, the best download, the AI summary, the description, the images or a Discord post's text.

#### Scenario: Same values as the site
- **WHEN** a mod's site file has a release history and a gallery
- **THEN** its record holds the same `releases` and `gallery`

#### Scenario: A mod on Discord
- **WHEN** a mod has a Discord thread
- **THEN** its record has no `discordPostHtml`

#### Scenario: AI use states
- **WHEN** a mod was read and the author said nothing about AI
- **THEN** its record holds an empty `aiUse`
- **WHEN** a mod has not been read yet
- **THEN** its record has no `aiUse`

#### Scenario: Requirements
- **WHEN** a mod requires LazyLib and names Nexerelin as optional
- **THEN** its record holds `requirements.required` with LazyLib and `requirements.optional` with Nexerelin, and has no `needs` or `optionalNeeds`

#### Scenario: A tool
- **WHEN** a mod's post offers a mod manager
- **THEN** its record holds `types` `["tool"]` and has no `isTool`

#### Scenario: Save answers
- **WHEN** a mod's author says "Needs a new game" and nothing about removing or updating
- **THEN** its record holds `saveCompat.adding` with that quote and `answer` `no`, and no `removing` or `latestUpdateNote`

## ADDED Requirements

### Requirement: Schema version 2 marks the renamed fields
The file's `schemaVersion` SHALL be 2 from the first build that writes the field names above. A build SHALL NOT write a file that mixes the old names with the new.

#### Scenario: The first build after the change
- **WHEN** the site build runs with the new field names
- **THEN** `schemaVersion` is 2 and no record holds `needs`, `optionalNeeds`, `isTool`, `saveCompatible`, `canAdd`, `canRemove`, `canUpdate`, `saveCompatibilityText`, `removalCompatibilityText`, `updateCompatibilityText` or a conflict `kind`, at the top level or on a release
