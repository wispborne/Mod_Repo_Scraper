## Why

Discord refused the bot's request to keep the Message Content intent (October 16, 2026). Section 5(b) of Discord's Developer Terms does not allow sharing API data with third parties unless the user asks for it. We publish the whole first message of each mod's Discord thread on Starmodder, in `mod-catalog-extras.json`, and as the `description` in `mod-catalog.json` and `ModRepo.json`. That is the clearest case of sharing. This change stops publishing the post's text, and keeps only the latest copy of it on disk. It is a first step before applying again, and it may not be enough alone.

## What Changes

- The Discord reader no longer puts the post's text in a mod's `description`. The first two lines stay as the summary. A `discord_cache.json` saved before this change is cleaned as it is read, by the merge and by the catalog.
- **BREAKING** (for TriOS): `mod-catalog.json` and `ModRepo.json` no longer have a `description` for mods whose text came from Discord. TriOS shows no description for them.
- **BREAKING** (for TriOS): `mod-catalog-extras.json` no longer has `discordPostHtml`. TriOS reads it as optional. `schemaVersion` stays 1, because no field was renamed or reformatted.
- The site build no longer writes `discordPostHtml` to a mod's file. The mod page no longer has a "Discord post" section or a "Discord post" entry under "On this page". A mod with no forum post shows the AI paragraph, or "no description" with AI summaries set to Never.
- The reader's log line names a message by its id, not its first line, so run logs no longer collect post text.
- **BREAKING** (config): only the newest merge snapshot is kept, and the `modrepo_merges_to_keep` key is removed. The viewer's What changed (Mods tab) and Catalog explorer can then only show the latest merge.
- Still published: the summary under the mod's name, the quotes the LLM copies from the post (changelog entries, save answers, conflicts, AI-use statements), the thread title, the author's name, picture links, download links and the link to the thread.

## Capabilities

### New Capabilities
- `discord-post-text`: what may be published from a Discord post's text, and how many copies of it are kept on disk.

### Modified Capabilities
- `catalog-extras-file`: the record no longer has `discordPostHtml`, and the file carries no Discord post text.
- `merge-run-history`: only the newest snapshot is kept, with no setting.
- `scraper-configuration`: `modrepo_merges_to_keep` is removed.
- `modrepo-jobs`: the service's guardrails no longer include a snapshot limit.

## Impact

- Reader and merge: `lib/bot/scraper/discord_reader.dart` (`withoutDiscordPost`), `lib/manager/modrepo_service.dart`, `lib/catalog/catalog_inputs.dart`.
- Site: `lib/site/public_data_builder.dart`, `lib/site/catalog_extras.dart`, the `PublicModDetail` and `CatalogExtrasMod` models and their mappers, `lib/site/discord_markdown.dart` (`sameWords` removed), `site/views/mod.js`, `site/style.css`, `site/sample-data/mods/nexerelin.json`.
- Settings: `lib/bot/common.dart`, `lib/manager/scraper_settings.dart`, `lib/manager/settings_catalog.dart`, `lib/manager/merge_snapshot_store.dart`, `config.example.properties`.
- Production: `config.properties` on the server should drop `modrepo_merges_to_keep`; the first merge after the update deletes the other nineteen snapshots.
- Not changed: the old copies in the published repository's git history, and in `qb_data/publish-clone`, which is a clone of it. `discord_raw_cache.json`, a recording only made by dev runs with `modrepo_use_cached=true`, is not changed either.
