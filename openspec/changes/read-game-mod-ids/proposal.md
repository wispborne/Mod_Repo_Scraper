## Why

The catalog knows each mod by its catalog id and by names, but not by the id the game uses: the `id` in the mod's own `mod_info.json`. Without it, TriOS has to guess which catalog mod an installed mod is, from names that often differ ("Fluff's Ship Pack" in the catalog, "Fluff Ship Pack" in the game). The id is in every mod's download. On 6 December 2026 we measured what reading it would cost: for zips, a partial download costs about 17 KB per mod instead of the whole file, and a first full pass downloads about 1.5 GB in all. That makes it affordable to do automatically.

## What Changes

- A new job reads each catalog mod's **mod file**: the archive its download gives. It reads `mod_info.json` and the mod's Version Checker file, keeps a few KB from each, and throws away the rest. Nothing from the archive is run or unpacked to disk.
- For a zip on a host that allows partial downloads, only the zip's file list and the two small files are fetched. Other archives (rar, 7z, and zips on hosts that don't allow partial downloads) are downloaded to one temporary file, read with 7-Zip, and deleted.
- What was read is saved in `<qb_data_path>/mod-files.json`, as the job goes. A mod's file is read only when the mod changed: it was never read, one of its source posts' fingerprints changed (the same rule that sends a post to the LLM again), or its download resolves to a new address. A mod that has not changed is never contacted. A failed read never replaces a good one.
- Download pages that need a second step: GitHub release pages go through the resolver's saved answer or GitHub's API, MediaFire and Google Drive pages through fixed rules, and any other page, when the LLM is on, through the LLM, which picks the link to the file. A pick is used only when the file it leads to holds a `mod_info.json`. Picks are saved in `download-page-picks.json`.
- Every catalog build joins each mod to its mod file and decides its **mod id**, with no network. An id is published only when it is checked: the names agree, or the Version Checker file names the mod's forum topic, or the mod's TriOS link names the same id, or someone confirmed it by hand. Anything else goes to review and is not published.
- Hand entries go in `<qb_data_path>/game-mod-ids.json`: use this id for this mod, or publish no id for this mod. A hand entry always wins.
- `mod-catalog.json` and `mods.json` gain `gameModId` on each checked mod. `mod-catalog-extras.json` gains a `modFile` record with the mod id, the version, the game version and the dependencies (by mod id) from `mod_info.json`, and the Version Checker master file address. These are added fields, so `schemaVersion` stays the same. Each mod's page file (`mods/<id>.json`) carries the mod id, the mod page shows it under Details with a copy button, and the site's search finds a mod by it (plain text, or the `id:` term).
- The job runs from the viewer (new and changed files, every file, or chosen mods), from a mod's page, as a step of Fetch and update, and in the scheduled run when `modfiles_enabled` is on. It shows live counts: files checked, partial reads, whole downloads, MB downloaded and failures.
- The viewer gets a **Mod files** page under Correct, listing every mod by result: needs review, matched, entered by hand, no `mod_info.json`, could not read (by reason), not read yet, no download, and one mod id on several mods. Each mod shows how its file was found (directly, by a fixed rule, or by the LLM's pick) and why it was last read. Fixes are pending changes saved by the existing `saveCorrections` job. The mod page gets a Mod file section, which lists the last five reads so a changed id can be seen, the Mods list a mod id column and filter, the search box finds mod ids, the Settings page the new keys, and Needs attention a count of mods to review.
- New config keys under a new `modfiles_` prefix, including an optional GitHub token.
- Not in this change: using `mod_info.json` dependencies as the site's requirements, update checks from Version Checker files, reading Discord attachment files, reading mega.nz, Proton Drive or Patreon downloads, and changing the site's download buttons. The first two are planned as later changes that build on this data.

## Capabilities

### New Capabilities
- `mod-file-reading`: the read job, which download is read for each mod, partial and whole reads, what is kept, when a file is read again, limits, and `mod-files.json`.
- `game-mod-id-matching`: how a catalog build decides each mod's mod id, the checks, hand entries in `game-mod-ids.json`, the build report, and what is published.
- `mod-files-viewer`: the Mod files page, the mod page's Mod file section, the job buttons, the corrections, and the read-only API.

### Modified Capabilities
- `catalog-extras-file`: records gain the `modFile` field.
- `scraper-configuration`: `modfiles_` becomes a key prefix, with the new keys.
- `scraper-jobs`: a new job kind, a mod files step in Fetch and update, and new correction types for `saveCorrections`.
- `viewer-v2-control`: a "Read mod files" job under More, a Mod files section in Fetch and update, and the new counters in the run panel.
- `viewer-v2-mod-page`: the Mod file section and its buttons.
- `site-search`: the mod id becomes a search term, and `id:` a field key.

## Impact

- New code: `lib/modfiles/` for the reader (zip file list, partial reads, the 7-Zip call, the lenient JSON reader, the Version Checker file), the rules for second-step pages, the LLM link picker and its store (`download-page-picks.json`), the store, and `ModFileService`, a new `JobRunner` routed by `JobRouter`.
- Catalog: `lib/catalog/mod_catalog.dart` and `catalog_step.dart` join mods to mod files and write `gameModId`. New `game-mod-ids.json` store and `game-mod-ids-report.json` build report (never published).
- Site: `public_data_builder.dart`, `catalog_extras.dart`, `models/catalog_extras.dart`, `site/views/mod.js`, `site/search.js`; mapper files regenerated.
- Manager: `job.dart` (new kind, request fields, counters, correction types; regenerate `job.mapper.dart`), `corrections_service.dart`, `modrepo_service.dart` (`JobRouter`), `main_repo_scraper.dart` (scheduled step), `settings_catalog.dart`, `scraper_settings.dart`, `common.dart`, `config.example.properties`.
- Viewer: `lib/viewer/` routes, `mod_views.dart`, `search_views.dart`, `search_match.dart` and `attention.dart`; `web/views/mod_files.js`, `web/views/mod.js`, `web/views/mods.js`, `web/views/control.js`, `web/jobs.js`, `web/pending.js`, `web/routes.js`.
- Host: needs 7-Zip (`p7zip-full` on Linux) for rar and 7z files, and free disk for one archive at a time (up to `modfiles_max_file_mb`). Without 7-Zip, those files are skipped with a reason and everything else still works.
- Network: about 1.5 GB for the first full pass. After that, only mods that changed. One request at a time per host.
- LLM: one short call per unknown download page, saved and asked again only when the page's links change. None when `llm_enabled` is off.
- Docs: `CLAUDE.md`, `CONTEXT.md` (new terms "mod file" and "mod id"), and `site/privacy.html`, which lists every place data is collected from and gains mod downloads.
- TriOS: reads `gameModId` and `modFile` from the catalog files. That is a TriOS change, outside this repo.
