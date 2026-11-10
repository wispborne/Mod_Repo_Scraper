## 1. Before starting

- [ ] 1.1 Copy `qb_data` to a scratch folder for every test run in this change (a test server needs its own data, outputs and root folders)

## 2. New models and the converter

- [ ] 2.1 Add the nested mod model in `lib/bot/scraper/qb/models/post_extraction.dart` (`release`, `saveCompat`, `requirements`, `sourceCode`, `description`, `types`, `parentMod`, `imageUrl`, `type` on downloads and conflicts, `isOptional`), keeping the old classes for now
- [ ] 2.2 Regenerate the mapper files with `dart run build_runner build --delete-conflicting-outputs`
- [ ] 2.3 Write the converter: a plain function from an old mod map to a new mod map, following the old-to-new table in `design.md`
- [ ] 2.4 Test the converter with one test per row of that table, plus one old entry that fills every field
- [ ] 2.5 Test that the converter leaves a new-format mod unchanged, and tells old from new by the `extras` object
- [ ] 2.6 Run the converter over a copy of the real `llm-extraction-cache.json` and check that no field is lost: count each fact before and after
- [ ] 2.7 Write the reverse converter: a plain function from a new mod map to an old one, following the same table backwards. `types` gives `isTool: true` only when it does not hold `mod`
- [ ] 2.8 Test the round trip: every entry of a copy of the real store, converted old to new and back, equals the original

## 3. The saved store

- [ ] 3.1 Add the new entry shape to `extraction_store.dart`: `postFingerprint`, `sharedVersion`, `isRelease`, `clusters` (version, time, model, endpoint per cluster), `mods`, `stats`; set `schemaVersion` to 7
- [ ] 3.2 Convert schema 6 entries on load instead of skipping them, seeding cluster versions from the old prompt version (34/12 all fresh; 33/11 all fresh except `conflicts`; older all out of date). Order on load: clean `&nbsp;` as today, convert, then `withoutFilesGuessedForAnotherMod`
- [ ] 3.3 Copy the old file to `llm-extraction-cache.v6.json` once, before the first save in the new format
- [ ] 3.4 Replace `isFresh` / `isFreshKey` with a per-cluster check that returns the set of out-of-date clusters for a post
- [ ] 3.5 Replace `put` with a save that merges a partial answer into the saved entry and updates only the asked clusters' records
- [ ] 3.6 Keep the old way of building the user message and its fingerprint as one small function, and use it with `moveFingerprint` to give a converted entry its new fingerprint with no call
- [ ] 3.7 Log how many converted entries still wait for their new fingerprint, so the old function can be deleted later
- [ ] 3.8 Test: conversion on load, the backup copy, a version 33 entry with only `conflicts` out of date, a fingerprint moved with no call, a changed post read in full
- [ ] 3.9 Update `useReleaseFiles`, `dropTopics` and `dropDiscordThreads` for the new entry shape. `useReleaseFiles` rewrites saved downloads and must leave every cluster record as it was

## 4. Readers of the saved answer

- [ ] 4.1 Add the read-time function that applies the checks between clusters (a conflict that is a requirement; a conflict a changelog entry says was fixed), and make every reader get mods through it
- [ ] 4.2 Take those two checks out of `_groundConflicts` in `post_extractor.dart`; keep the checks that read conflicts alone
- [ ] 4.3 Test that a dropped conflict comes back when the requirement goes away, with no call
- [ ] 4.4 Switch `lib/catalog/` (`catalog_inputs`, `fact_choice`, `source_post_listings`, `download_key`, `id_linking`) to the new model
- [ ] 4.5 Switch `post_guide_check.dart` and `guessed_release_file.dart`
- [ ] 4.6 Switch `lib/site/release_detector.dart` and `bin/backfill_releases.dart`, reading old snapshots through the converter
- [ ] 4.7 Switch `lib/site/public_data_builder.dart` and the public models (`PublicMod`, `PublicModDetail`, `PublicNeededMod`, the conflict model) to the new names, and regenerate the mappers
- [ ] 4.8 Remove `saveCompatible` from the public models; publish the current version's update note as `saveCompat.latestUpdateNote`; keep `readSaveCompatibility` only to fill in `adding.answer` when the model gave words and no answer
- [ ] 4.9 Switch `lib/site/catalog_extras.dart` and its model; set `schemaVersion` to 2; update the test that pins the record's field names
- [ ] 4.10 Switch `lib/viewer/` (`api`, `bundle_views`, `working_bundle`, `mod_views`, `post_views`, `search_match`), reading old bundle snapshots through the converter
- [ ] 4.11 Switch `bin/import_bundle_history.dart` and `bin/compare_catalog.dart`
- [ ] 4.12 In `BundlePublisher.writeLocal`, write `forum-data-bundle.json` through the reverse converter, after the read-time checks. Test that the old bundle built from a copy of the real data is the same file before and after this change
- [ ] 4.13 Delete the old model classes and regenerate the mappers. The reverse converter works on maps, so it does not need them
- [ ] 4.14 Test: compare an old-format snapshot with the same data in the new format and expect no changed topic; one topic's history across the switch shows no entry for it

## 5. The site and the viewer

- [ ] 5.1 Update `site/` to the new names: `filter_set.js`, `search.js`, `ai_filter.js`, `lib.js`, `views/browse.js`, `views/mod.js`, `views/home.js`, `views/favorites.js`, `views/reports.js`; leave the address keys (`needs=`) as they are
- [ ] 5.2 Update `site/sample-data/` and `test/site/search_fixture.json`, and the tests that read them
- [ ] 5.3 Check `mods.json` is still under 2 MB on real data and that the size test passes
- [ ] 5.4 Update `web/`: `post_parts.js`, `diff_parts.js`, `diff_words.js` (plain names for the new field names), `mod_words.js`, `views/mod.js`, `views/changes.js`, `views/post_history.js`
- [ ] 5.5 Show each cluster's version and time behind the info button beside "LLM results" on the source post page, and mark a cluster that is out of date, using `icon()` from `web/icons.js`
- [ ] 5.6 Open both sites against the copied data and check a one-mod page, a Collection page, a mod with conflicts and a mod with an AI-use statement
- [ ] 5.7 List every new or changed piece of wording in the viewer and on the site for the user to review ("Unable to", not "Could not")

## 6. The prompt, from cluster definitions

- [ ] 6.1 Define the eleven clusters in code: id, version, answer-shape text, guidance, schema part, check function, and whether the cluster may be read alone (all off to start)
- [ ] 6.2 Move each rule of today's prompt into its cluster's definition, changing only the field names; put the opening and the hard rules in the shared part with `sharedVersion` and `discordSharedVersion`
- [ ] 6.3 Build the answer shape and schema for any set of clusters, in a fixed order. Build the instructions both ways: every cluster's guidance with a line naming the clusters to answer, and the asked clusters' guidance only
- [ ] 6.4 Rename the answer field `link` to `linkNumber`. The links list stays numbered from 1
- [ ] 6.5 Read the nested answer in `post_extractor.dart` (`_parseAnswer` and the checks), including `types` defaulting to `["mod"]`. Keep `withoutNonBreakingSpacesInside` on the whole answer, for partial answers too
- [ ] 6.6 Regenerate `test/catalog/golden/forum_prompt.txt` and update `forum_prompt_unchanged_test.dart`
- [ ] 6.7 Test that the prompt for all eleven clusters holds every cluster's guidance once, that a `conflicts`-only call's answer shape and schema hold no other cluster's fields, and that the asked-clusters-only instructions still hold the rules about two clusters (design decision 4)
- [ ] 6.8 Update `test/qb_llm_post_extractor_test.dart` and the other canned-answer tests to the new answer shape
- [ ] 6.9 Run the live-model tests with every cluster in every call; fix any name the prompt and the reader disagree on

## 7. Reading a post for some clusters only

- [ ] 7.1 In `extractForTopic` and the Discord path, work out the out-of-date clusters and choose the call by the saved number of entries (none, one, two or more), as the table in `design.md` says
- [ ] 7.2 Send a partial call (the instructions chosen in 8.2, and the answer shape and schema for the asked clusters), read the answer object with no `mods` list, and merge it into the saved entry
- [ ] 7.3 After a call that asked for `mods` but not everything, compare the number of entries and make the second, full call when it changed
- [ ] 7.4 Make "Run LLM: All" read every cluster and order posts by their oldest cluster time
- [ ] 7.5 Make the coverage pass read one-mod posts before multi-entry posts
- [ ] 7.6 Add the per-cluster counts to the end-of-run report. Log anything counted as a run error with `RunReporter.error`, so the run page's error list finds it
- [ ] 7.7 Tests with a fake client: a new post asks for all clusters; one stale cluster on a one-mod post asks for it alone; a multi-entry post is read in full; a post with no mods makes no call for `conflicts`; a changed count makes a second call; a changed name alone does not; a cluster not allowed alone causes a full read
- [ ] 7.8 Test that `llm_max_topics` counts each call once

## 8. Checking it against the real model

- [ ] 8.1 Make each live-model check able to run two ways: with all clusters, and with only the cluster it tests
- [ ] 8.2 Run a `conflicts`-only pass over the live-test posts twice, once with full instructions and once with the asked clusters' instructions only. Compare each with the full answers, listing every conflict that appears or disappears, and time each call. Keep the way whose answers differ less; if they are equally close, keep the faster one. Delete the other way's code
- [ ] 8.3 Switch on reading alone for `conflicts` if 8.2 shows no false conflicts; otherwise tighten the conflicts wording first
- [ ] 8.4 Repeat for each other cluster, switching each on only when both runs pass
- [ ] 8.5 On a copy of the data, run the first coverage pass after conversion and confirm it reads `conflicts` only for one-mod posts at version 33, and time it
- [ ] 8.6 Check the server's request log for how much of each partial prompt was reused

## 9. Release

- [ ] 9.1 Update `CLAUDE.md`: the LLM sections, the cluster rules, the field names throughout, and the rule that a new field goes in a cluster and follows the naming rules
- [ ] 9.2 Update `test/llm_live/README.md` and `CONTEXT.md` if a term changed
- [ ] 9.3 Run `dart test` and `dart analyze`
- [ ] 9.4 Run `bin/compare_catalog.dart` on a copy of the data and confirm no published id stops working
- [ ] 9.5 Agree the release day with the TriOS build that reads the new names
- [ ] 9.6 On the host, back up `qb_data` before the first run with the new build
