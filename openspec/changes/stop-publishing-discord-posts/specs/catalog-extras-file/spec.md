## MODIFIED Requirements

### Requirement: Record fields
Each record SHALL use the site's own field names and shapes, taken from the mod's `PublicMod` and `PublicModDetail`:
- `displayName`, only when it differs from the name
- `categories` (the 13 public categories) and `rawCategories`
- `otherAuthorNames`
- `addedOn`, `editedOn`, `lastReleaseDate`
- `releases`
- `needs` and `optionalNeeds`, each entry `{name, id}`
- `conflicts`, each entry `{name, id, quote, kind}`. `kind` is `technical` or `gameplay` (the two mods are incompatible), `withNotes` (they work together, with a note from the author) or `other`. It is left out when unknown.
  `fromOtherMod` is true when an incompatibility is copied from the other mod's post. The quote is that author's words. The field is left out otherwise.
- `isTool`, `saveCompatible`
- `canAdd`, `canUpdate`, `canRemove`, with `saveCompatibilityText`, `updateCompatibilityText` and `removalCompatibilityText`
- `aiUse`
- `sameNameMods`
- `gallery`

Null values and empty lists SHALL be left out. A record SHALL NOT carry downloads, the best download, the summary, the description, the images or a Discord post's text.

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

## REMOVED Requirements

### Requirement: Discord text only here
**Reason**: Discord's Developer Terms (section 5(b)) do not allow sharing API data with third parties unless the user asks for it, so no published file may carry a Discord post's text. The rule that this file carries nothing internal moves to the new requirement below.
**Migration**: TriOS reads `discordPostHtml` as optional; with the field gone it shows no Discord post. `schemaVersion` stays 1.

## ADDED Requirements

### Requirement: Nothing internal and no Discord post text
The file SHALL carry no Discord message text beyond the summary the site shows, and nothing internal: no config value, token, local path or run id.

#### Scenario: Details file unchanged
- **WHEN** the extras file is written
- **THEN** neither it nor `mod-catalog-details.json` contains a Discord post's text
