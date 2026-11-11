## 1. Reader and merge

- [x] 1.1 Discord reader: leave `description` empty in `parseAsSingleMessage` and `parseAsThread`, and log the message id instead of the first line
- [x] 1.2 Add `withoutDiscordPost` and apply it to Discord mods in `ModRepoService._merge` and `CatalogInputs.read`

## 2. Site and TriOS extras

- [x] 2.1 Remove `discordPostHtml` from `PublicModDetail` and `CatalogExtrasMod`, the builder, the fact sources and `buildCatalogExtras`; regenerate the mappers
- [x] 2.2 Remove the "Discord post" section, its jump link and its style from the mod page
- [x] 2.3 Remove `discordPostHtml` from the sample data, and `sameWords`, which nothing uses any more

## 3. Merge snapshots

- [x] 3.1 `MergeSnapshotStore` keeps only the newest snapshot by default
- [x] 3.2 Remove `modrepo_merges_to_keep` from `BotConfig`, the recognised keys, the guardrails, the settings catalogue and `config.example.properties`

## 4. Tests and docs

- [x] 4.1 Update the reader, builder, extras, catalog, snapshot and merge-view tests; add tests for a cleaned Discord cache and for keeping one snapshot
- [x] 4.2 Update CLAUDE.md
- [x] 4.3 Run `dart test` and `dart analyze`, and check a mod page in the browser
- [ ] 4.4 Remove `modrepo_merges_to_keep` from the production `config.properties` after deploying
