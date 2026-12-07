## 1. Names and settings

- [x] 1.1 Add "Mod file" and "Mod id" to `CONTEXT.md`, with what to avoid
- [x] 1.2 Add the six `modfiles_` keys (including the secret `modfiles_github_token`) to `BotConfig`, `Common._recognizedKeys`, `scraper_settings.dart` (environment, limits and secrets), `settings_catalog.dart` and `config.example.properties`, with plain notes; check the settings catalogue test passes and the Settings page shows the token only as set or not set
- [x] 1.3 Add `modfiles_` to the key naming rule in `CLAUDE.md`

## 2. Reading files (`lib/modfiles/`)

- [x] 2.1 `ByteSource` interface with an HTTP version (exact byte ranges, original address every time, generic user agent, time-out) and a version over bytes in memory for tests
- [x] 2.2 `zip_index.dart`: end record (4 KB then 64 KB), zip64 record and extra fields, file list, reading one entry (stored or deflate) with a 1 MB cap; tests with zips built by the tests' own zip writer (`zip_builder.dart`), including zip64, a zip comment, and Mac junk entries
- [x] 2.3 Lenient JSON reader for `mod_info.json` and `.version` files, a port of TriOS's reader (`starsector_json/`) (comments, trailing commas, byte order mark, bare words, version objects to text, loose fallback by pattern); tests from real files that needed it
- [x] 2.4 Version Checker reading: find `data/config/version/version_files.csv` next to each `mod_info.json`, read the `.version` files it names, keep the five fields
- [x] 2.5 `seven_zip.dart`: run `7z l -slt` and `7z e -so` with the configured path, parse the listing, cap each read at 1 MB, report "7-Zip not installed" when the program can't be run; tests skip themselves when 7-Zip is missing
- [x] 2.6 Whole downloads into `<qb_data_path>/mod-file-downloads/`: empty the folder at job start, stream with the size limit, delete in `finally`, end the download on cancel
- [x] 2.7 `ModFileReader.read(address)`: first 512 bytes, then partial zip read or whole download, giving the last try and, when it worked, a good read; record bytes fetched

## 3. Second-step pages

- [x] 3.1 GitHub release pages: use `resolvedUrl` from `assumed-downloads-cache.json` first; otherwise the resolver's API lookup with `modfiles_github_token` when set (only to `api.github.com`); a 403 with no requests left counts as a failure that may pass; tests
- [x] 3.2 MediaFire rule: read the download button's address from the page; tests from a saved MediaFire page
- [x] 3.3 Google Drive rule: `/file/d/<id>` and `open?id=` to the `drive.usercontent.google.com` download address, and one pass through the virus-scan page's form; tests from saved Drive pages
- [x] 3.4 `DownloadPagePicker`: the prompt (fixed instructions first, then the title and numbered links), the answer (a number or none), at most two pages, the proof check (archive with a `mod_info.json`), `promptVersion`; calls counted by the read job and capped at `llm_max_topics`, same client and fallback rules, counted in `llmCalls`; only when `llm_enabled`
- [x] 3.5 `download-page-picks.json` store: keyed by page address, with the links' fingerprint, the numbered links, the pick, model, endpoint label, prompt version and time; saved after every call through `.tmp`; dropped per page for `askAgain`; tests with a fake LLM client (a right pick, a wrong pick saved as none, an unchanged page making no call)
- [x] 3.6 Record on each try how the file was found (`direct`, `triosLink`, `githubRelease`, `mediafire`, `googleDrive`, `llmPick`) and the page

## 4. The store and change checks

- [x] 4.1 `ModFileRecord` (last try and last good read kept apart) and `ModFileStore` (`dart_mappable`) for `mod-files.json`, keyed by `downloadKey`, plus the per-mod part (file key, resolved address, post fingerprints, why read, last five good reads); write to `.tmp` and rename; fail the job on an unreadable file; regenerate mappers
- [x] 4.2 Which address to read per mod: read `outputs/site/mods/<id>.json` downloads in order, unwrap TriOS links (including `.version` targets), skip Discord attachments, apply the second-step rules, try up to three; fail with a plain message when no site build exists
- [x] 4.3 Post fingerprints with the LLM off: make the extractor's user-message and fingerprint code callable without a model call, for forum topics and Discord threads; check it gives the same fingerprint `llm-extraction-cache.json` holds
- [x] 4.4 Due rules: never read, a post fingerprint changed, the resolved address changed, older reader version, a failure that may pass; a one-byte request when only a post changed, skipping the read when ETag, last-modified date and size match; lasting failures wait for a change; a failed try never touches the last good read; tests for each rule
- [x] 4.5 Per-host queue: one request at a time per host, `modfiles_delay_ms` between them, four hosts at once; run download limit (`modfiles_max_download_mb`) stops whole downloads only
- [x] 4.6 Read history: add a good read to the mod's list only when the file key, size or ids differ from the newest; drop the oldest past five; failed tries never added; tests

## 5. The job

- [x] 5.1 Add `readModFiles` to `JobKind`; the scope, `modIds`, `askAgain` and `readModFiles` to `JobRequest`; the five counters to `RunCounters`; regenerate `job.mapper.dart`
- [x] 5.2 `ModFileService` as a `JobRunner`: read due files, report progress and counters, save every 10 files and at the end (including failure and cancel)
- [x] 5.3 `JobRouter`: run `readModFiles`, then the catalog and site rebuild from saved files, then publish when `publishAfter` is set; no rebuild when stopped
- [x] 5.4 `JobRouter._runBoth`: when a `fetchAndUpdate` request has `readModFiles`, run the read after the QB step and before the publish; not when stopped earlier
- [x] 5.5 `MainRepoScraper.main`: when `modfiles_enabled`, run a `readModFiles` job in the `changed` scope after the other pipelines
- [x] 5.6 Manager API accepts the new kind and fields; refuse `modIds` that are not catalog mods; `GET /api/manager/sources` says whether `modfiles_enabled` is on
- [x] 5.7 Test with a fake HTTP client: a full run, a run where nothing changed (no request for any file), a post edit with the same file (one-byte request only), a new GitHub release with no post edit, a cancel mid-download (temp file gone, records saved), a failed re-read keeping the good read

## 6. Deciding mod ids (`lib/catalog/game_mod_ids.dart`)

- [x] 6.1 `GameModIdHandEntries` for `game-mod-ids.json` (with `checkedId`): read (missing is empty, unreadable fails the job), write via `.tmp`
- [x] 6.2 Pick the mod's `mod_info.json` in a file: skip `__MACOSX/`, `._` names and any `mod_info.json` inside another's folder, with reasons; several left → match by `modNamesMatch` against the mod's names, LLM names and nicknames
- [x] 6.3 Checks: names, Version Checker `modThreadId` against the mod's forum topics, TriOS link id; the TriOS id alone when the file was not read; review on disagreement; a hand entry that differs from a new checked id stays published and goes to review
- [x] 6.4 Call it from `ModCatalog.build` after takedowns and ids, using each file's last good read; write `gameModId` in `mod-catalog.json`; nothing for Collections, moved ids or taken-down mods
- [x] 6.5 Write `game-mod-ids-report.json` (statuses, entries with skipped ones marked, reasons, checked id beside a differing hand entry, the last failed try, shared ids, entries whose mod is gone) with the catalog's `builtAt`
- [x] 6.6 Tests from the measured cases: Exerelin's Mac junk, Automated Commands' language folders, Arma Armatura's two mods, the Fever Dream archive on two catalog mods, the 13th Battlegroup forum-topic check, Colony Threats Tweaks' wrong TriOS link, Political Map's wrong download, Kadur Remnant's shared id, a hand entry with `null`, a hand entry that differs from a new read and "Keep mine"

## 7. Publishing

- [x] 7.1 `gameModId` on `PublicMod` (`mods.json`) and `PublicModDetail` (`mods/<id>.json`); add it to the `mods.json` size test's worst case and check it still passes (the limit was raised from 2 MB to 3 MB)
- [x] 7.2 `modFile` on the catalog extras record (mod id, version, game version, dependencies with `catalogId`, `versionFileUrl`); update `catalog_extras` field-name test and the spec's field list
- [x] 7.3 Starmodder mod page: "Catalog id" row in Details with a copy button; add it to the page text for search engines; update `site/sample-data/` and its test
- [x] 7.4 Starmodder search: the mod id as a search term, ranked like a whole name on an exact match, and the `id:` field key in `search.js` with no value suggestions; cases in `test/site/search_test.mjs` and the fixture
- [x] 7.5 `site/privacy.html`: add "From mod downloads" under What is collected (the files mods offer for download are read for `mod_info.json` and the Version Checker file, and a few KB of those are kept; the rest is deleted), add the mod id under What is published, and change its date; list the new words for the user to review

## 8. Corrections

- [x] 8.1 Add `setGameModId` (with optional checked id) and `resetGameModId` to `CorrectionKind` and `Correction`; regenerate the mapper
- [x] 8.2 `CorrectionsService`: apply to an in-memory copy of `game-mod-ids.json`, refuse unknown mods and bad ids, include it in `refusalOf`, save only when changed; tests

## 9. Viewer

- [x] 9.1 `GET /api/mod-files` (statuses, counts, filter, search, paging, out-of-date flag, how found, why read, last failed try, skipped entries) and the `modFile` part of `GET /api/mods/<id>`, with the saved LLM pick and the last five good reads; tests
- [x] 9.2 `modFilesToReview` in `GET /api/attention` and the Needs attention panel, linked to the filtered page
- [x] 9.3 `web/views/mod_files.js` under Correct: status counts as filters, Shared ids, rows with how the file was found, failures split by reason and host, a mark for a failed try after a good read, info button, address state, ticked rows and "Read again"
- [x] 9.4 Pending changes for "Use <id>", "No id", "Enter id…" (checked on the page), "Reset", "Keep mine" and "Use <checked id>" in `web/pending.js`, with one-line descriptions and Undo; tests in `test/web/pending_test.mjs`
- [x] 9.5 Mod page Mod file section: how found, why read, skipped entries greyed out, a failed try after a good read, the LLM pick behind a fold, both ids for a differing hand entry, the last five reads with changed ids marked (not drawn for one read or none), its fixes, "Read mod file again" and "Ask again"
- [x] 9.6 Mods list: mod id column and mod file status filter (`GET /api/mods` and `web/views/mods.js`), kept in the address
- [x] 9.7 Viewer search: match mod ids in `search_match.dart`, so both the Mods list and `GET /api/search` find them; tests
- [x] 9.8 Control page: "Read mod files" under More with its dialog ("about 1.5 GB" for every file); the "Mod files" section in Fetch and update, ticked from `GET /api/manager/sources`; `web/jobs.js` requests and sentences (tested); run panel shows the five counters during a read
- [x] 9.9 Check every new icon beside words for vertical alignment in the browser

## 10. Docs and rollout

- [x] 10.1 `CLAUDE.md`: a section on mod files and mod ids (store, job, change rule, second-step pages and the LLM picker, decisions, viewer, outputs), plus `mod-files.json` and `download-page-picks.json` under derived caches and the save-as-you-go list
- [x] 10.2 List every new piece of UI text for the user to review
- [x] 10.3 Run `dart analyze` and `dart test`
- [x] 10.4 Try a full read on a copy of `qb_data` with its own outputs folder, and compare the counts with the 6 December measurement
- [x] 10.5 Note for the host: install `p7zip-full`, optionally set `modfiles_github_token`, run "Every mod" once from the viewer, review, publish, then set `modfiles_enabled=true`
