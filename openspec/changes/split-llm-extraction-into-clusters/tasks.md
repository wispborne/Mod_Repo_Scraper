## 1. Before starting

- [x] 1.1 Copy `qb_data` to a temporary folder for every test run in this change. Give each test server its own data, outputs and root folders

## 2. New models and the converter

- [x] 2.1 Add the nested mod model in `lib/bot/scraper/qb/models/post_extraction.dart` (`release`, `saveCompat`, `requirements`, `sourceCode`, `description`, `types`, `parentMod`, `imageUrl`, `type` on downloads and conflicts, `isOptional`), keeping the old classes for now
- [x] 2.2 Regenerate the mapper files with `dart run build_runner build --delete-conflicting-outputs`
- [x] 2.3 Write the converter: a plain function from an old mod map to a new mod map, following the old-to-new table in `design.md`. An empty `aiUse` stays an empty `aiUse`
- [x] 2.4 Test the converter with one test per row of that table, plus one old entry that fills every field
- [x] 2.5 Test that the converter leaves a new-format mod unchanged
- [x] 2.6 Run the converter over a copy of the real `llm-extraction-cache.json`. Count each field before and after conversion to check that no extracted info is lost
- [x] 2.7 Write the reverse converter: a plain function from a new mod map to an old one, following the same table backwards. `types` gives `isTool: true` only when it does not hold `mod`
- [x] 2.8 Test the round trip: every entry of a copy of the real store, converted old to new and back, equals the original

## 3. The saved store

- [x] 3.1 Add the new entry format to `extraction_store.dart`: `postFingerprint`, `sharedVersion`, `isRelease`, `clusters` (version, time, model, endpoint per cluster), `mods`, `stats`; set `schemaVersion` to 7
- [x] 3.2 Convert schema 6 entries on load instead of skipping them. Give every cluster a record at version 0 with the entry's old time, model and endpoint, so every cluster is out of date. On load, clean `&nbsp;` as today, convert, then apply `withoutFilesGuessedForAnotherMod`
- [x] 3.3 Copy the old file to `llm-extraction-cache.v6.json` once, before the first save in the new format
- [x] 3.4 Replace `isFresh` / `isFreshKey` with a per-cluster check that returns the set of out-of-date clusters for a post. On a post with no mods, every cluster but `mods` does not apply and is never out of date
- [x] 3.5 Replace `put` with a save that merges a partial answer into the saved entry. Update only the records for the requested clusters
- [x] 3.6 Delete `moveFingerprint` and the older-fingerprint code in `_extract`. A converted entry's old fingerprint never matches, so the post is read in full
- [x] 3.7 Test: conversion on load, the backup copy, a converted entry with every cluster out of date, readers seeing the converted answer before it is read again
- [x] 3.8 Update `useReleaseFiles`, `dropTopics` and `dropDiscordThreads` for the new entry format. `useReleaseFiles` rewrites saved downloads and must leave every cluster record as it was

## 4. Readers of the saved answer

- [x] 4.1 Add a function that checks between clusters when a saved answer is read. It removes a conflict that is a requirement or that a changelog entry says was fixed, and a nickname, requirement or conflict that is the mod's own name. Make every reader use this function to get mods
- [x] 4.2 Take those checks out of `_groundConflicts`, `_groundNeeds` and `_groundNicknames` in `post_extractor.dart`. Keep the checks that use only their own cluster
- [x] 4.3 Test that a dropped conflict comes back when the requirement goes away, with no call. Test that a renamed mod's lists are checked against the new name
- [x] 4.4 Switch `lib/catalog/` (`catalog_inputs`, `fact_choice`, `source_post_listings`, `download_key`, `id_linking`) to the new model
- [x] 4.5 Switch `post_guide_check.dart` and `guessed_release_file.dart`
- [x] 4.6 Switch `lib/site/release_detector.dart` and `bin/backfill_releases.dart`, reading old snapshots through the converter
- [x] 4.7 Switch `lib/site/public_data_builder.dart`, `requirement_names.dart`, `mod_page_html.dart` and the public models (`PublicMod`, `PublicModDetail`, `PublicNeededMod`, `PublicBestDownload`, `ModRelease`, the conflict model) to the new names, and regenerate the mappers. `bestDownload.kind` and each download's `kind` become `type`. Each release's `updateCompatibilityText` and `canUpdate` become `updateNote`
- [x] 4.8 Remove `saveCompatible` from the public models. Publish the current version's update note as `saveCompat.latestUpdateNote`. Keep `readSaveCompatibility` only to fill in `adding.answer` when the model gave words and no answer. Leave `types` out of `mods.json` when it is `["mod"]`
- [x] 4.9 Switch `lib/site/catalog_extras.dart` and its model; set `schemaVersion` to 2; keep `via`, `oneOf` and `summary`; update the test that pins the record's field names
- [x] 4.10 Switch `lib/viewer/` (`api`, `bundle_views`, `working_bundle`, `mod_views`, `post_views`, `search_match`), reading old bundle snapshots through the converter
- [x] 4.11 Switch `bin/import_bundle_history.dart` and `bin/compare_catalog.dart`
- [x] 4.12 Write `meta.llmFormat: 2` on every new bundle (`forum_data_bundle.dart`, `bundle_meta.dart`). Treat a bundle or snapshot without it as the old format
- [x] 4.13 In `BundlePublisher.writeLocal`, write `forum-data-bundle.json` through the reverse converter, after the read-time checks, without `meta.llmFormat`. Write `mod-catalog-details.json` after the read-time checks too. Test that the old bundle built from a copy of the real data is the same file before and after this change
- [x] 4.14 Delete the old model classes and regenerate the mappers. The reverse converter works on maps, so it does not need them
- [x] 4.15 Compare an old-format snapshot with the same data in the new format and test that no topic is marked as changed. Test that one topic's history has no entry caused by the format switch

## 5. The site and the viewer

- [x] 5.1 Update `site/` to the new names: `filter_set.js`, `search.js`, `ai_filter.js`, `lib.js`, `views/browse.js`, `views/mod.js`, `views/home.js`, `views/favorites.js`, `views/reports.js`; leave the address keys (`needs=`) as they are. Show the Tool badge and file under Utilities whenever `types` holds `tool`
- [x] 5.2 Update `site/sample-data/` and `test/site/search_fixture.json`, and the tests that read them
- [x] 5.3 Check `mods.json` is still under 2 MB on real data and that the size test passes
- [x] 5.4 Update `web/`: `post_parts.js`, `diff_parts.js`, `diff_words.js` (plain labels for the new fields), `mod_words.js`, `views/mod.js`, `views/changes.js`, `views/post_history.js`
- [x] 5.5 Show each cluster's version and time behind the info button beside "LLM results" on the source post page. Mark out-of-date clusters, and clusters that do not apply, with `icon()` from `web/icons.js`
- [x] 5.6 Open both sites against the copied data and check a one-mod page, a Collection page, a mod with conflicts and a mod with an AI-use statement
- [ ] 5.7 List all new or changed text in the viewer and on the site for the user to review. Use "Unable to" instead of "Could not"

## 6. The prompt, from cluster definitions

- [x] 6.1 Define the eleven clusters in code: id, version, expected answer format, instructions, part of the schema, check function, and whether the cluster may be read alone. Disable reading alone for every cluster at first
- [x] 6.2 Move each rule of today's prompt into its cluster's definition, changing only the field names. Put the opening and the hard rules in the shared part with `sharedVersion` and `discordSharedVersion`. Add the one sentence that says when an entry's `types` holds both `mod` and `tool`
- [x] 6.3 Build the expected answer format and schema for any set of clusters, in a fixed order. Build two versions of the instructions: all clusters' instructions followed by the answer format and a line naming the requested clusters, and only the requested clusters' instructions. Put the three rules that refer to two clusters (design decision 4) in the shared part of the second version, and write out how a conflict's name is written instead of pointing at the requirements guidance
- [x] 6.4 Rename the answer field `link` to `linkNumber`. The links list stays numbered from 1
- [x] 6.5 Read the nested answer in `post_extractor.dart` (`_parseAnswer` and the checks), including `types` defaulting to `["mod"]`. Keep only the requested clusters' fields and ignore the rest. Keep `withoutNonBreakingSpacesInside` on the whole answer, for partial answers too
- [x] 6.6 Regenerate `test/catalog/golden/forum_prompt.txt` and update `forum_prompt_unchanged_test.dart`
- [x] 6.7 Test that the prompt for all eleven clusters includes each cluster's instructions once. Test that a `conflicts`-only call's answer format and schema include no other cluster's fields. Test that with full instructions every call starts with the same text up to the answer format. Test that instructions for only the requested clusters still include the rules that refer to two clusters
- [x] 6.8 Update `test/qb_llm_post_extractor_test.dart` and the other canned-answer tests to the new answer format
- [ ] 6.9 Run the live-model tests with every cluster in every call. Fix any field names that differ between the prompt and the reader

## 7. Reading a post for some clusters only

- [x] 7.1 In `extractForTopic` and the code that reads Discord threads, determine which clusters are out of date. Use the saved number of entries (none, one, two or more) to choose which clusters to request, following the table in `design.md`
- [x] 7.2 Send a partial call using either instruction format from 6.3, picked by a setting until 8.2 decides. Read the answer as an object with no `mods` list. Merge it into the saved entry
- [x] 7.3 After a call that requested `mods` but not all clusters, count the mods the model named, before any mod is dropped. Make a second call for all clusters if the number differs from the saved one. If the second call cannot run (call limit, stop or failure), save nothing from the first call
- [x] 7.4 Run the rule that drops a mod with nothing in it (`isEmpty`) only on the merged answer, or on a full call's answer
- [x] 7.5 Make "Run LLM: All" read every cluster and order posts by their oldest cluster time
- [x] 7.6 Make the coverage pass group posts by the set of clusters each call will ask for, finishing one group before the next. Inside a group keep today's order
- [x] 7.7 Add the number of posts read for each cluster to the end-of-run report. Log anything counted as a run error with `RunReporter.error`, so it appears in the run page's error list
- [x] 7.8 Tests with a fake client: a new post asks for all clusters; one stale cluster on a one-mod post asks for it alone; a multi-entry post is read in full; a post with no mods makes no call for `conflicts` and counts nothing as still to read; a mod with no download on a post with no mods leads to a full call; a changed count makes a second call; a changed name alone does not; a second call that cannot run leaves the saved answer as it was; a one-mod post whose mod has no downloads keeps it after a `mods`-only call; a cluster not allowed alone causes a full read; calls asking for the same clusters run together
- [x] 7.9 Test that `llm_max_topics` counts each call once

## 8. Checking it against the real model

- [ ] 8.1 Make each live-model check able to run two ways: with all clusters, and with only the cluster it tests
- [ ] 8.2 Read the live-test posts in full twice, and list every conflict that differs between the two reads. That is how much answers change on their own. Then run a `conflicts`-only pass over the same posts three times with full instructions and three times with instructions for only the requested clusters. Compare each set with the full answers, and time each call. Keep the instructions whose answers differ less from the full answers than the full reads differ from each other. If both are equally close, keep the faster instructions. Delete the code and the setting for the other instructions
- [ ] 8.3 Allow `conflicts` to be read alone if 8.2 shows no false conflicts. Otherwise, make the conflicts instructions more specific first
- [ ] 8.4 Repeat for each other cluster, switching each on only when both runs pass
- [ ] 8.5 Run the first coverage pass after conversion on a copy of the data. Confirm that every post is read in full once, and time the pass
- [ ] 8.6 Raise the `conflicts` version on the copy and run again. Confirm that one-mod posts are read for `conflicts` only, and check the server's request log for how much of each prompt was reused

## 9. "Extracted info", not "facts"

- [x] 9.1 Rename `lib/catalog/fact_choice.dart` to `extracted_info_choice.dart`, and `chooseFacts` / `chooseFactsWithSources` to `chooseExtractedInfo` / `chooseExtractedInfoWithSources`
- [x] 9.2 Rename `lib/site/fact_sources_file.dart`, `FactSourcesFile` and `FactOrigin` to match. Write `extracted-info-sources.json` in place of `fact-sources.json`, and delete the old file
- [x] 9.3 In the viewer, rename the What changed page's "Facts" tab to "Extracted info", keeping old addresses working, and "Where each fact came from" on the mod page. Rename the `facts` and `factsStatus` fields of `GET /api/mods/<id>` and the code that reads them
- [x] 9.4 Search the code and comments for "fact" and replace each use that means what the LLM read out of a post

## 10. Release

- [ ] 10.1 Update `CLAUDE.md`: the LLM sections, the cluster rules, the field names throughout, "extracted info" in place of "facts", and the rule that a new field goes in a cluster and follows the naming rules
- [ ] 10.2 Update `test/llm_live/README.md` and `CONTEXT.md` if a term changed
- [ ] 10.3 Run `dart test` and `dart analyze`
- [ ] 10.4 Run `bin/compare_catalog.dart` on a copy of the data and confirm no published id stops working
- [ ] 10.5 Set the release date to match the release of the TriOS build that reads the new names
- [ ] 10.6 On the host, back up `qb_data` before the first run with the new build. Expect that run to read every post in full, about 2 hours
