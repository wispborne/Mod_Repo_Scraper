## Context

The catalog joins source posts into mods and gives each a catalog id. It never sees the mod itself, so it does not know the id the game uses (`id` in `mod_info.json`). TriOS needs that id to tell which catalog mod an installed mod is. Today it guesses from names.

On 6 December 2026 a throwaway script measured every catalog mod's first download (1,211 mods). The script was `measure.mjs`, kept with its output in `trial-results/read-game-mod-ids/` (not in git). These numbers drive the decisions below:

| What | Count |
|---|---|
| Downloads that give an archive | 748 (615 zip, 71 rar, 59 7z, 3 other) |
| Of those, on a host that answers byte-range requests | 705 |
| Zips read in part, `mod_info.json` found and read | 572 read, 559 with an id |
| Cost of those 572 partial reads | 29 MB, against 6.7 GB whole (median 17 KB a mod) |
| Files that need a whole download (rar, 7z, zips with no range support) | 173, 1.4 GB for the 133 of known size, median 1.2 MB. The 130 rar and 7z files alone are 1.3 GB |
| Largest file | 627 MB |
| Downloads that give a web page | 280 (93 GitHub, 71 of them release pages; 92 MediaFire; 46 Google Drive; 13 mega.nz; 5 Proton Drive; about 15 on one-off sites) |
| Downloads that fail | 182 (Sendspace 404 ×48, Patreon 403 ×30, link shorteners behind bot checks, scattered dead links) |
| Files with an ETag or last-modified date | all but 1 |
| Zips with a Version Checker file | 329 of 572 |
| `mod_info.json` that needed lenient reading | 27 |
| Zips with several `mod_info.json` / none | 13 / 13 (none: almost all tools) |
| `mod_info.json` name agrees with the catalog name (simple check) | 480 of 559 |
| TriOS link id agrees with the file | 40 of 41 (the other link names `35899`) |
| Mod ids on two catalog mods | 14 (mostly old and new threads; a few wrong downloads) |

The 13 files with several `mod_info.json` fall into four groups. Packs the catalog already splits: the Fever Dream archive is one file with three mods, and two of them are catalog mods of their own; Everybody Loves the Ko Combine also holds Angry Periphery. Packs the catalog keeps as one mod: StarSector AI Overhaul (15) and Unbalance Patch 2 (5). Two builds of one mod: Extra salvage/boarding (SS+ and noSS+), Emergent Threats (Vice and IX Revival), Pirate Mini Mod (PMMM and PMMMVE), Arma Armatura (with its optional `armaa_anime`). And files that are not mods: `__MACOSX` copies (Exerelin, Legacy Waving Banners), language folders inside Automated Commands, a test mod in RTSAssist's "FOR MODDERS!!!" folder, and Emergent Threats' Nexerelin switch folders.

Two host problems were found and are designed around. GitHub's file storage answers 501 to "the last N bytes", but accepts exact byte positions. Dropbox's redirected address starts answering 403 after a couple of requests, but the original link keeps working.

## Goals / Non-Goals

**Goals:**
- A mod id for every catalog mod whose download can be read, kept up to date automatically. A mod's file is fetched only when the mod has changed.
- Never publish an id that was not checked. A wrong id would make TriOS treat one mod as another.
- Full control from the viewer: run all, changed or chosen mods; watch it; see the results by status; see how each file was found; fix them with pending changes.
- Keep only a few KB per file on disk, and never run anything from an archive.

**Non-Goals:**
- Using `mod_info.json` dependencies as the site's requirements. The data is kept for this, but it is a later change.
- Update checks or "new version" notices from Version Checker files.
- Reading mega.nz, Proton Drive, Patreon or Sendspace downloads, or downloads behind link shorteners. Mega and Proton encrypt the file in the browser; Patreon refuses programs; the Sendspace links are dead. These mods get hand entries.
- Reading Discord attachment files. Their signed addresses stop working about a day after a Discord scrape, and they are not in the site's downloads.
- Changing the site's download buttons with a file found behind a second-step page. That changes what TriOS installs from, and is its own change.
- Seeding from mods installed on a PC. Measured against TriOS's records on 6 December, it would save about 300 MB once and cover about 18 mods we cannot read otherwise.
- Changing `ModRepo.json` or `forum-data-bundle.json`.
- TriOS's side of it.

## Decisions

### 1. Reading and deciding are two separate steps
The read job fetches files and saves what it found in `mod-files.json`, keyed by `downloadKey`. Every catalog build then decides each mod's mod id from that file, with no network. This follows the same split as LLM answers (`llm-extraction-cache.json`) against the catalog.
- *Why:* a file can belong to several mods, and the catalog's mods change between builds (joins, takedowns, renames). Decisions stay current without fetching anything. Hand entries take effect on the next build, through the usual `saveCorrections` rebuild.
- *Alternative:* store the id on the mod's `mod-ids.json` entry. Rejected, because that file is about addresses and must never be put at risk by a network job.

### 2. Which downloads to try come from the last site build
The job reads each mod's `downloads` from `outputs/site/mods/<id>.json`, in the order `download_order.dart` gave them, plus the TriOS link's own file address. It reads the first one that gives an archive, trying at most three. The job ends with a catalog and site rebuild, so the next run's input is always current. When no site build exists yet, the job fails with a plain message: "Build the website first ('Rebuild from saved')".
- *Why:* that is the only place a mod's downloads are already resolved, ordered and cleaned (forum-only links and Discord attachments removed). Computing them again in the job would copy `public_data_builder.dart`'s logic, and the two copies would drift.
- *Alternative:* build `PublicSiteData` in memory at the start of the job. It is correct but slow (it builds the whole site), and it ties the job to the site builder's internals. Kept as a fallback if reading the output files turns out to be fragile.

### 3. A mod is read when it changed, by the same rule that sends a post to the LLM
A mod's file is read when: it has never been read; one of its source posts' fingerprints differs from the one saved when its file was last read; the address its chosen download resolves to has changed (this catches a new GitHub release behind an unchanged release page); the record was written by an older reader version; or its last try failed for a reason that may pass. A mod whose posts and download address are the same is never contacted.
- The fingerprint is the one `LlmExtractionStore` keeps: a hash of the user message the extractor builds for the post, without picture descriptions, and with Discord's address signatures taken off. It is calculated by the extractor's own prompt-building code, with no model call, so this works whether the LLM is on or off. A Nexus-only mod has no fingerprint; only its download address is compared.
- When a post changed but the download address did not, a one-byte request (`Range: bytes=0-0`) to the original address comes first. When its ETag, last-modified date and size (from `Content-Range`) match the record, the file is not read again; only the saved fingerprints are updated. Some hosts answer HEAD differently from GET, which is why this is a one-byte GET.
- A file that failed for a lasting reason (a 4xx other than a rate limit, a web page, not an archive, too big, no `mod_info.json`) is tried again only when one of the rules above fires. A file that failed for a reason that may pass (5xx, 429, a GitHub rate-limit 403, a time-out, a dropped connection, 7-Zip missing) is tried again on the next run.
- *Why:* the user asked for files to be fetched only when a mod changed. The post's fingerprint is already what the pipeline trusts to say a post changed.
- *Alternative:* a one-byte check on every file every run, or weekly. Rejected: about 600 small requests to catch an author swapping a file without editing the post, which is rare.

### 4. A failed read never takes away a good one
A record keeps its last good read (the `mod_info.json` and Version Checker entries, when and how it was read) apart from its last try. A failed try updates only the last try. Publishing always uses the last good read.
- *Why:* a host being down for a day must not take a mod's id off the site and out of TriOS.

Each mod's entry also keeps its **last five good reads**, newest first: when, the file key, the file's name and size, and the mod ids found (with skipped entries left out). A new good read is added only when the file or the ids found differ from the newest one, so a read that finds the same file again adds nothing. Failed tries are not added. The viewer's Mod file section lists them.
- *Why:* the user wants to see when a mod's id changed. Only the newest merge snapshot is kept (because of the rule about Discord post text), and bundle snapshots are kept per forum topic, not per catalog mod, so neither What changed nor the mod page's History can show it.
- *Alternative:* every read, kept for ever. Rejected: five is enough to see a change and what came before it, and the file stays small.

### 5. Second-step pages: fixed rules first, then the LLM
- **GitHub release pages:** the download resolver's saved answer (`resolvedUrl`, `otherFiles` in `assumed-downloads-cache.json`) is used first, and GitHub's API only when there is none. A 403 with `x-ratelimit-remaining: 0` is a rate limit and counts as a failure that may pass. `modfiles_github_token`, when set, is sent to the API, raising its limit from 60 to 5,000 requests an hour.
- **MediaFire:** the page holds the file's address in its HTML (the download button's link). A fixed rule reads it.
- **Google Drive:** a `/file/d/<id>/view` or `open?id=` address becomes `https://drive.usercontent.google.com/download?id=<id>&export=download`. When Drive answers with its "can't scan this file for viruses" page, the rule sends the form on that page once.
- **Any other web page:** when `llm_enabled` is on, the model is asked which link is the mod's file (decision 6). With the LLM off, the page is recorded as "Web page, not a file".
- *Why:* fixed rules are free and right every time for the hosts that make up most of the pages. An LLM reads text; it cannot press a button or run a page's script, so it only helps on one-off pages whose HTML holds the link.

### 6. The LLM picks a link on a page it does not know
- **What it sees:** the page's title and a numbered list of its links (address and words), in the same format as the extraction prompt's link list. Never the whole HTML or the page's text. The fixed instructions come first and the page last, so the LLM server can reuse its cached copy of the instructions on every call.
- **What it answers:** one link number, or "none".
- **Two pages at most:** when the picked link gives another web page, that page is asked about once more. A third page counts as a failure.
- **A pick only counts when it is proven:** the file it leads to must be an archive with a `mod_info.json`. Otherwise the answer is saved as "none".
- **Saved:** each answer goes in `<qb_data_path>/download-page-picks.json`, keyed by the page's address, with a fingerprint of the page's links, the model, the endpoint (cut the same way as `endpointLabel`), the prompt version and the time. The page is asked about again only when its links change or `DownloadPagePicker.promptVersion` is raised. The file is saved after every call, written through `.tmp`.
- **Cost:** each call counts against `llm_max_topics` and uses the same client and fallback rules as post reads. Calls are counted in the run's `llmCalls`.
- *Why:* only proven picks are used, so a wrong guess costs one download and publishes nothing.

### 7. Our own small zip reader over byte ranges
`lib/modfiles/zip_index.dart` reads the end record, the zip64 record and the file list from bytes, through a `ByteSource` interface. One version fetches byte ranges over HTTP. Another reads from a list in memory, for tests. Entries are unpacked with `dart:io`'s `ZLibDecoder(raw: true)` (deflate) or copied as they are (stored). Other compression methods count as a failed read. Test zips are built by a small zip writer in the tests (`zip_builder.dart`), so no package is added.
- *Why:* the `archive` package wants the whole file or a local file it can seek in. The measuring script showed that about 150 lines cover every zip in the catalog.

### 8. 7-Zip for rar and 7z, reading into memory
Whole files go to `<qb_data_path>/mod-file-downloads/`. A whole zip is read from the file by our own zip reader, so 7-Zip is needed only for rar and 7z. For those, the job runs `7z l -slt <file>` to list them, and `7z e -so <file> <entry>` to read each wanted entry from standard output, with a 1 MB cap. Nothing is unpacked to disk.
- *Why:* no Dart library reads rar and 7z well, and `p7zip` is one package on the host. Reading through standard output means a hostile path inside an archive is never used as a path on disk.
- *Alternative:* `unrar` and `7zr` separately. More programs to install, and no gain.

### 9. Only checked ids are published, one per mod
An id goes out only when the names match (`modNamesMatch`), the Version Checker file's `modThreadId` is one of the mod's forum topics, a TriOS link names the same id, or a hand entry gives it. Everything else goes to review.
- Before checking, `mod_info.json` files under `__MACOSX/`, files whose name starts with `._`, and any `mod_info.json` inside another `mod_info.json`'s folder are skipped. That last rule covers language folders, test mods and option folders. Skipped files are kept in the record and shown in the viewer as skipped.
- Each catalog mod gets one `gameModId`. In a file with several mods left, the one that passes a check is used. When none or more than one passes, the mod goes to review. Packs the catalog splits into several mods work this way: each mod takes the id that matches its own name.
- *Why:* the measurement found wrong downloads (Political Map's file is KMU's), and a wrong id in TriOS is worse than none. The forum-topic check rescues most mods whose game name differs from the catalog name, without a person looking at them. One id per mod fits how TriOS links a catalog entry to one installed mod.
- *Alternative:* publish every id with a confidence. Rejected, because TriOS would have to decide what to trust, and the site must not publish confidences.

### 10. Hand entries are one small file, saved through `saveCorrections`
`game-mod-ids.json` holds `{mod, gameModId | null, checkedId, on}` entries. The viewer adds `setGameModId` and `resetGameModId` pending changes. The existing corrections job checks them, saves the file and rebuilds once.
- A hand entry always wins. When a newly checked id differs from the hand entry's id, the mod is still published with the hand entry's id, and also goes to Needs review with the reason "Your id differs from the file's id". "Keep mine" saves the checked id it was confirmed against as `checkedId`, which takes it out of review until the checked id changes again. "Use <id>" removes the hand entry, so the checked id is published.
- `null` means "publish no id". That covers both "this download is the wrong mod" and "this mod has no mod id".
- *Why:* this is the same pattern as takedowns, author aliases and dependency matching, so the viewer's pending-changes list, refusals and rebuild all work as they are.

### 11. Shared ids are published on both mods
Two catalog mods with the same checked mod id both carry it. Most are a mod's old thread and its new one, where the id is right on both. They are listed under Shared ids in the viewer. TriOS already shows both entries as installed when two match one mod; for TriOS's own change later, it should prefer the entry with the newest thread.

### 12. Where the id is published
`gameModId` goes in `mod-catalog.json`, in `mods/<id>.json`, in `mod-catalog-extras.json`'s `modFile`, and in `mods.json`. `mods.json` grows by about 30 KB, inside its 2 MB limit; its worst-case size test gains the field. Starmodder's mod page shows a "Catalog id" row under Details with a copy button. Typing an id in the search box finds the mod, and `id:` is a search term that takes any text, with no list of values to suggest.
- `gameModId` in `mod-catalog.json` is for TriOS, which reads that file. It does not give the viewer a history of ids, because only the newest merge snapshot is kept. The history is the read list in decision 4.

### 13. Counters
`RunCounters` gains `filesChecked`, `partialReads`, `wholeDownloads`, `bytesDownloaded` and `filesFailed`. Each defaults to 0 and is reported through `RunReporter.progress`. The run panel shows them only for runs that read mod files. `errors` keeps its meaning: failures logged at error level. A dead link is not an error. It is a result, counted in `filesFailed` and logged at info level, so a normal run does not show hundreds of "errors". LLM page picks count in `llmCalls`.

### 14. Manners
The job makes at most one request at a time per host, with `modfiles_delay_ms` (500 ms) between them, and works on at most four hosts at once. It sends a generic user agent that names no person.

### 15. Reader version
`ModFileReader.version` is saved on every record. Raising it makes every file count as due, the way `captionVersion` works for picture descriptions. Raise it when the reader starts keeping a new field or reads files differently.

### 16. Where it runs
- **Cron:** when `modfiles_enabled` is on, the command-line run runs a `readModFiles` job in the `changed` scope after its other pipelines.
- **Fetch and update:** the viewer's panel gets a "Mod files" section with a "Read new and changed mod files" box, ticked when `modfiles_enabled` is on (`JobRequest.readModFiles`). `JobRouter._runBoth` runs the read after the rebuild and before publishing.
- **On its own:** "Read mod files" under Control's More (new and changed, or every file), ticked rows on the Mod files page, and "Read mod file again" on a mod's viewer page.

### 17. Names
`CONTEXT.md` gets two terms. **Mod file**: the archive a mod's download gives. **Mod id**: the `id` in a mod's `mod_info.json`. Use it instead of "catalog id", which the glossary already bans as a name for the catalog id. Code uses `gameModId` and `ModFile…`.

## Risks / Trade-offs

- [An author swaps the file at the same address without editing the post] → Not noticed until the post or the address changes, or someone presses "Read mod file again". Authors nearly always edit the post when they release.
- [A host starts refusing range requests or blocks the job] → The file is downloaded whole instead, within the size and run limits. Failures are listed by reason on the Mod files page.
- [MediaFire or Google Drive change their pages] → The fixed rule fails with a reason, the page goes to the LLM when it is on, and the viewer lists the failures by host.
- [The LLM picks the wrong link] → The pick is used only when the file it leads to holds a `mod_info.json`, and the id still has to pass the checks.
- [GitHub's API limit without a token] → The resolver's saved answer is used first, so the API is rarely needed; a rate limit is retried next run; a token raises the limit.
- [Google Drive rate limits (503)] → Retried on the next run. One request at a time to Drive.
- [A big first pass on a small host disk] → Only one archive is on disk at a time, at most `modfiles_max_file_mb` (default 1024 MB). The folder is emptied at the start of each job.
- [A hostile archive: zip bomb, path tricks] → Only three kinds of small file are read, each capped at 1 MB unpacked and read into memory. Archive paths are only compared as text. Nothing is run.
- [Names differ for most review cases, so the review list could be long] → The forum-topic and TriOS checks clear many of them. The first run will show the real count. "Use <id>" is one click.
- [A Version Checker `modThreadId` that is wrong (copied from another mod)] → It only clears a check when it equals one of this mod's own topics, so a copied number can't attach a mod to the wrong id.
- [The site output is the input] → If `outputs/site/mods/` is from another data folder, the job reads the wrong downloads. Servers already get their own outputs folders (`--outputs-dir`), and the job reads from the same `outputs` folder the services write.

## Migration Plan

1. Install `p7zip-full` on the host and check that `7z` is on the service user's path. Optionally set `modfiles_github_token`.
2. Deploy. Nothing changes until a read runs: with no `mod-files.json`, no mod has a mod id.
3. From the viewer, run "Read mod files" with "Every mod". It takes about 1.5 GB and maybe an hour. Look through Needs review and Shared ids, and fix what's wrong.
4. Publish. TriOS ignores fields it does not know, so old installs are unaffected.
5. Set `modfiles_enabled=true` so the twice-daily run and Fetch and update keep the ids current.

Rollback: set `modfiles_enabled=false`. To take the ids out of the outputs, move `mod-files.json` and `game-mod-ids.json` aside and rebuild from saved.

## Open Questions

- Should a Discord attachment be read straight after the Discord scrape that fetched it, while its address still works? That would cover Discord-only mods with no other download.
- Should the site's download buttons use a file found behind a Google Drive page? Drive's file addresses keep working; MediaFire's stop within hours.
