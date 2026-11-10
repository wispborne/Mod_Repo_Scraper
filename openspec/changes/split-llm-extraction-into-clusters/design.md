## Context

Today one prompt asks for every fact about a source post. The whole answer uses one prompt version: `ExtractionPrompt.promptVersion`, now 34, for forum topics, and `discordPromptVersion`, now 12, for Discord threads. A saved answer is fresh when its fingerprint and that version both match. Raising the version makes every post be read again.

What the saved answers show (1,878 posts, measured on November 8, 2026):

- A typical call spends about 2 seconds reading the prompt and about 20 seconds writing the answer.
- The instructions are about 8,700 of a typical 11,300 prompt tokens. The post is the small part.
- The local server already reuses about 90% of each prompt from the call before it, because the instructions come first and are the same every time.
- 198 posts have no mods, 1,582 have one, and 98 have two or more entries. Of those 98, 34 have two or more main mods (Collections) and 64 have one main mod with add-ons, variants or `separate` mods.
- One full read takes about 12 hours with calls one at a time.

The conflicts rules for prompt version 34 were committed on November 9, 2026 (`5bc03ca`). No saved answer uses these rules yet. Every forum answer is still on version 33 and every Discord answer on 11.

Several open changes (`changelog-anchors`, `scrape-author-opening-posts`, `unify-mod-catalog`, `starmodder-4-public-site`) include unarchived updates to `qb-llm-post-extraction`. The main spec does not yet describe most fields as the code implements them. This change defines the whole answer format in a new spec. It edits only the old requirements that name a field.

## Goals / Non-Goals

**Goals:**

- A change to one group of fields re-reads only that group.
- A new or edited post costs the same one call it costs today.
- Answers are never matched to mods by name across calls.
- One answer format, with one set of names, in the model's answer, the saved answers and the published files.
- No post is read again because of the new format or names.

**Non-Goals:**

- Changing what any field means, or what the model is asked. The rules move; their wording stays.
- Reading Nexus pages with the LLM.
- A per-cluster "re-read this now" button in the viewer. "Run LLM: Only changed" already picks up out-of-date clusters.
- Sending a smaller user message for small clusters (for example leaving the picture list out of a conflicts call). It would save little, since the post is the small part of the prompt.
- Changing `mod-catalog.json`. It holds none of these fields.
- Rewriting saved snapshot files.
- Changing how `&nbsp;` is handled. The post text sent to the model keeps the literal `&nbsp;`. Full and partial answers both keep the November 9, 2026 fix in `plain_spaces.dart`, which treats it as a space everywhere after the prompt.

## Decisions

### 1. Eleven clusters

| Id | Fields |
|---|---|
| `mods` | `isRelease`, and for each mod `name`, `role`, `parentMod`, `types`, `downloads` |
| `nicknames` | `nicknames` |
| `image` | `imageUrl` |
| `release` | `release.version`, `release.changelog` |
| `saveCompat` | `saveCompat.adding`, `saveCompat.removing`, `saveCompat.updateNotes` |
| `requirements` | `requirements.required`, `requirements.optional` |
| `conflicts` | `conflicts` |
| `aiUse` | `aiUse` |
| `sourceCode` | `sourceCode.url`, `sourceCode.license` |
| `supportLinks` | `supportLinks` |
| `description` | `description.startsWith`, `description.endsWith`, `description.summary` |

Fields share a cluster when a rule checks them together. The three save questions must not reuse the same words, so they share a cluster. `required` and `optional` must not contain the same mod, so they share a cluster. Conflicts have a separate cluster because their rules change most often.

*Alternative considered:* three clusters (main, other mods, AI use). Rejected because the user asked for smaller groups. With one call per post (decision 2), more clusters do not add calls for a new post.

### 2. One call per post, holding every out-of-date cluster

For each post, the extractor works out which clusters are out of date and sends one call that asks for exactly those. A new or edited post has all eleven out of date, so it gets the same single call as today.

*Alternative considered:* one call per cluster. Rejected because a new one-mod post would take about 40 to 55 seconds instead of 23. A full re-read would take about 23 hours instead of 12. `llm_max_topics` would cover a tenth as many posts per run.

### 3. The saved number of mods decides what a call may hold

A partial read only happens on a post that has not changed, so its saved answer already says how many mods it has.

| Saved answer has | A cluster other than `mods` is out of date | `mods` is out of date |
|---|---|---|
| No mods | No call. The other clusters do not apply. | One call with `mods` only. |
| One mod | One call with just the out-of-date clusters. | One call with `mods` and any other out-of-date clusters. |
| Two or more entries | One call with all eleven clusters. | One call with all eleven clusters. |

After a call that included `mods` but omitted other clusters, the extractor compares the new number of entries with the saved count. If the count changed (none to one, one to several, and so on), the post gets a second call with all eleven clusters. If the post still has one mod and only its name changed, the extractor keeps the other clusters' saved answers. Those answers still belong to the same mod.

This is why answers never need matching by name. Saved answers for clusters other than `mods` are only ever kept for a post with one mod.

*Alternative considered:* give later calls the saved mod list and ask the model to identify each mod by its position in that list. Rejected as more complicated than reading all clusters for the 98 multi-entry posts. Re-reading all 98 takes under an hour.

### 4. The prompt is put together from cluster definitions

Each cluster is defined once, in code, with:

- its id and version number,
- its part of the answer shape (the text the prompt shows),
- its guidance rules,
- its part of the JSON schema,
- the function that checks its part of an answer against the post,
- which other clusters provide fields used by its checks (decision 7).

The answer shape and JSON schema include only the requested clusters' fields, in a fixed order. Requesting all eleven produces the full prompt. Each rule is defined once.

The shared opening, the hard rules and the user message format have their own version, `sharedVersion`. Discord keeps a separate `discordSharedVersion` for its own line in the user message. Raising either makes every cluster out of date for those posts, which is today's behaviour.

When a call holds `mods`, the answer is `{ "isRelease": …, "mods": [ … ] }` as today. When it does not, the answer is one object holding only the asked clusters' fields, with no `mods` list, because the post has exactly one mod.

#### The instructions of a partial call: decided by a test

Two ways to write a partial call's instructions are tried side by side (task 8.2):

- **Full instructions.** Every call includes the instructions for all eleven clusters. The answer shape and schema include only the requested fields. A line after the instructions names the clusters to answer. The model receives the same rules as in a full call, including rules for fields outside the requested clusters. Every call starts with the same text, so the server can reuse that text regardless of which clusters are requested. Production uses structured output, so the schema prevents the model from answering fields outside the request.
- **Asked clusters only.** The call includes the shared opening and hard rules, followed by the instructions for the requested clusters. The prompt is shorter. When the next call requests different clusters, the server can reuse only the shared opening.

The measurements in Context show that writing the answer takes about 20 of a call's 22 seconds. The server already reuses about 90% of the instructions. A partial call saves most of its time by producing a shorter answer, so the two instruction formats may take about the same time. The test compares their runtimes.

Choose the instruction format whose conflicts-only answers are closest to the full answers. If both are equally close, choose the faster format. Full instructions are preferred because the rules about two clusters (below) can stay in their existing sections.

#### Rules about two clusters

Some rules in today's `prompt.dart` decide which of two fields a mod goes in. Today's prompt still uses the old names:

- `needs` lists only mods from another source post. When a mod needs another mod from the same source post, it is an add-on and names its parent in `requires`. With the new names, this rule determines whether the needed mod belongs in `requirements` or in `parentMod` within the `mods` cluster.
- A mod in `needs` or `optionalNeeds` must not also appear in `conflicts`. With the new names, this rule applies to `conflicts` and `requirements`.

Each rule refers to fields in different clusters. Full instructions include both rules in every call. Asked-clusters-only instructions would omit the requirements guidance from a conflicts-only call. The model could then put LazyLib in `conflicts` after reading "Requires LazyLib", because its answer has no `requirements` field. With asked-clusters-only instructions, both rules therefore move to the shared instructions included in every call. For either instruction format, the check run when reading an answer (decision 7) drops any conflict whose mod is in `requirements`.

### 5. What makes a cluster out of date

A cluster's saved answer is fresh when all of these hold:

- The post's fingerprint matches. It is worked out as today: from the user message, without picture descriptions, and for Discord without attachment signatures.
- The saved shared version matches.
- The saved version for that cluster matches.
- For `description`, the summary switch (`generateSummaries`) matches. It replaces today's "field set" part of the fingerprint.

The post's fingerprint no longer includes any version number. Versions are compared separately, so raising one cluster's version does not make another cluster out of date.

"Run LLM: All" (`llmRereadAll`) still reads every cluster of every post. It orders posts by the oldest answer time among each post's clusters.

### 6. The saved format

`llm-extraction-cache.json` goes to `schemaVersion` 7. One entry:

```jsonc
{
  "schemaVersion": 7,
  "postFingerprint": "5487ca94…",
  "sharedVersion": 1,
  "isRelease": true,
  "clusters": {
    "mods":      { "version": 1, "answeredAt": "2026-11-06T07:07:38Z", "model": "scraper", "endpoint": "https://llm.wispborne.com/v1/chat/completions" },
    "conflicts": { "version": 2, "answeredAt": "2026-11-12T03:10:02Z", "model": "scraper", "endpoint": "…" }
    // one record per cluster that has been read
  },
  "mods": [ /* the answer, in the format of decision 8 */ ],
  "stats": { /* from the latest call */ }
}
```

A cluster with no record has not been read for this post. A cluster with a record but no value in `mods` was read, but the post states nothing about its fields. This distinguishes "not read yet" from "nothing stated" for every cluster, as `aiUse` already does.

Nothing in `clusters`, and no `stats`, is ever published.

### 7. Checks inside a cluster run before saving. Checks between clusters run on reading.

Each cluster's own checks run when the answer arrives, as today. These include checking that quotes and addresses appear in the post. The checked result is saved.

Three checks compare one field with another:

- A mod in `requirements.required` is taken out of `requirements.optional`. (Same cluster, so it stays a save-time check.)
- A conflict whose mod is in `requirements` is dropped.
- A conflict whose quote is in one of the mod's own changelog entries and says the problem was fixed is dropped.

The last two compare two clusters. They move to a single function that runs whenever a saved answer is read. The other part of today's `_saysFixed`, which drops a quote ending in "(Fixed)", reads only the conflict and stays a save-time check. The saved `conflicts` therefore keep every conflict that passed its own checks. If a later re-read takes a mod out of `requirements`, its conflict shows again at once, with no call.

*Alternative considered:* keep running them at save time against the saved answer. Rejected because a dropped conflict would be lost until conflicts were next re-read.

One existing rule compares mods, not clusters, and stays as it is: `withoutFilesGuessedForAnotherMod` (added November 9, 2026). When a mod and its add-on or variant link the same GitHub releases page, it gives each mod the release file whose name matches its own. A mod with no matching file keeps the page link. It changes the saved downloads, when an answer arrives, when the store is loaded and in `useReleaseFiles` before the catalog is built. It only acts on a post with two or more entries, and those are always read in full, so it never meets a partial answer. It only touches `downloads`, which are in the `mods` cluster.

### 8. The answer format

One mod, with every field:

```jsonc
{
  "name": "Industrial.Evolution",
  "role": "main",                  // main | addon | separate | variant
  "parentMod": null,               // the mod on this post an add-on is for
  "types": ["mod"],                // mod | tool, at least one
  "downloads": [
    { "linkNumber": 2, "url": null, "type": "direct" }   // direct | mirror | trios
  ],
  "nicknames": ["IndEvo"],
  "imageUrl": "https://i.imgur.com/7k1QAas.png",
  "release": {
    "version": "4.1.b",
    "changelog": {
      "url": "https://github.com/SirHartley/Industrial.Evolution/releases",
      "entries": [
        { "version": "4.1.b", "quote": "Fixed a crash in the pet shop.", "startsWith": null, "endsWith": null }
      ]
    }
  },
  "saveCompat": {
    "adding":   { "quote": "Needs a new game", "answer": "no" },   // yes | no | depends
    "removing": { "quote": "Breaks saves if removed", "answer": "no" },
    "updateNotes": [ { "version": "4.1.b", "quote": "Save compatible with 4.1.a", "answer": "yes" } ]
  },
  "requirements": {
    "required": ["MagicLib", "LazyLib"],
    "optional": ["Grand.Colonies"]
  },
  "conflicts": [
    { "name": "AoTD Governments", "quote": "Limited compatibility with AoTD Governments", "type": "withNotes" }
  ],
  "aiUse": {
    "quote": null,
    "startsWith": "The following assets in this mod",
    "endsWith": "(scheduled for replacement)",
    "usesAi": true,
    "uses": [ { "area": "portraits", "how": "generated", "extent": "some", "isOptional": false } ],
    "tools": ["Midjourney"]
  },
  "sourceCode": { "url": "https://github.com/SirHartley/Industrial.Evolution", "license": "CC BY-NC-ND 4.0" },
  "supportLinks": [ { "url": "https://ko-fi.com/sirhartley", "label": "Ko-Fi" } ],
  "description": {
    "startsWith": "This mod is a massive content expansion",
    "endsWith": "impossible to cover everything!",
    "summary": { "sentence": "Adds…", "paragraph": "Introduces…" }
  }
}
```

Naming rules, so later fields stay consistent:

- The author's words, copied exactly, are always `quote`.
- A longer passage is always identified by its first and last words in `startsWith` and `endsWith`.
- An address is `url` inside an object named for the thing, and `<thing>Url` when it stands alone.
- The field that says which sort an item belongs to is `type` (or `types` for a list). Never `kind`.
- A yes/no field starts with `is` or `uses`.
- A list has a plural name.

A cluster with several fields is one object, and the whole object is `null` when the post says nothing. `nicknames`, `imageUrl`, `conflicts` and `supportLinks` are single fields and stay unwrapped.

`saveCompat.adding` and `saveCompat.removing` hold the words and the short answer in one object. When the words are missing or cannot be found in the post, the code drops the whole object, so a short answer is never saved without its words.

Old names to new:

| Old | New |
|---|---|
| `isMod` | `isRelease` |
| `isTool` (yes/no) | `types` (`["mod"]`, `["tool"]` or both) |
| `requires` | `parentMod` |
| `downloads[].link` | `downloads[].linkNumber` (still counted from 1) |
| `downloads[].kind`, `conflicts[].kind` | `type` |
| `image` | `imageUrl` |
| `extras.version`, `extras.changelog` | `release.version`, `release.changelog` |
| `changelog.link` | `changelog.url` |
| changelog entry `text` | `quote` |
| `saveCompatibility`, `canAdd` | `saveCompat.adding.quote`, `.answer` |
| `removalCompatibility`, `canRemove` | `saveCompat.removing.quote`, `.answer` |
| `updateNotes` | `saveCompat.updateNotes` |
| `needs`, `optionalNeeds` | `requirements.required`, `requirements.optional` |
| `aiUse.uses[].optional` | `isOptional` |
| `license`, `sourceCode` | `sourceCode.license`, `sourceCode.url` |
| `descriptionAnchors`, `summary` | `description.startsWith`, `description.endsWith`, `description.summary` |

Where the saved and published copies hold more than the model's answer:

| Part | Model's answer | Saved and published |
|---|---|---|
| A download | `linkNumber`, or `url` for an address typed out in the post | The address, its label, the file name, the resolved address, and the resolver's other fields |
| A changelog entry | `quote`, or `startsWith` and `endsWith` | A map from version to the author's full notes, as today |
| `aiUse` | `quote`, or `startsWith` and `endsWith` | The author's full statement in `quote` |
| A support link | `url`, `label` | Also `type` (patreon, kofi and so on) |
| `imageUrl` | The address | The address with today's `ext:` prefix |

### 9. Links are still numbered from 1

The `=== LINKS IN THE POST ===` list still starts at `[1]`. The answer field is renamed from `link` to `linkNumber`, so its name says it is a number from that list. A number outside the list is dropped, as today.

*Alternative considered:* number from 0 and call the field `linkIndex`. Rejected because the name is the only benefit, while the change increases the risk of choosing the wrong link. Models tend to count from 1, so a list numbered from 0 is more likely to produce an answer that is one off. Such an answer can point at the next link in the list. The range check cannot catch that error, so the mod gets the wrong download.

### 10. Converting the saved answers

Today `LlmExtractionStore.load` skips any entry whose `schemaVersion` does not match the current version. Raising the version without conversion would therefore skip every saved answer. To keep those answers:

- An entry at `schemaVersion` 6 is converted to 7 in memory as it is loaded, and saved in the new format on the next save.
- Before the first save in the new format, the old file is copied once to `llm-extraction-cache.v6.json` so it can be restored if needed.
- The converter maps each field by the table in decision 8. It is a plain function from an old mod map to a new mod map, with no model call.
- The store already does two things to each entry as it loads: it turns `&nbsp;` into a plain space (`withoutNonBreakingSpacesInside`), and it applies `withoutFilesGuessedForAnotherMod`. The converter runs between them: clean the spaces, convert, then apply the release-file rule on the new model.
- Each converted entry gets a record for every cluster, with the entry's old `answeredAt`, `model` and `endpoint`.
- Cluster versions all start at 1. The record's version is set from the old prompt version:

| Old prompt version (forum / Discord) | Converted clusters |
|---|---|
| 34 / 12 | All at version 1 (fresh). |
| 33 / 11 | All at version 1, except `conflicts` at version 0 (out of date). Version 34 only changed conflicts rules. |
| Anything older | All at version 0. The post is read in full. |

On November 9, 2026, all 1,209 forum answers are at 33 and all 678 Discord answers are at 11. Without this, finishing the version 34 re-read costs a full pass. With it, the first run reads conflicts only.

The new post fingerprint leaves out the prompt version and the list of requested fields, so it cannot be compared directly with an old fingerprint. Conversion follows the existing `moveFingerprint` pattern. A small function keeps the old way of building the user message and its fingerprint, used only for this. When the extractor first checks a converted entry, it works out the old fingerprint from the current post. If that matches the saved fingerprint, the post has not changed, and the entry takes the new fingerprint without a call. Otherwise the post has changed and is read in full, as before. The old function can be deleted once the log shows that no converted entry still needs a new fingerprint.

### 11. Old snapshots and bundles are read as the new format

Up to 500 bundle snapshots are on disk in the old format, and the published repository's history has more. They are not rewritten. The same converter from decision 10 is applied wherever old data is read:

- `bundle_views.dart` (the Facts tab of What changed, and one topic's history),
- `mod_views.dart` (a mod's history),
- `release_detector.dart` and `bin/backfill_releases.dart`,
- `bin/import_bundle_history.dart`.

A snapshot is recognised as old by the shape of its LLM mods (an `extras` object). New snapshots are saved in the new format. Comparing an old snapshot with a new one then shows only real changes.

### 12. The published files

The new format is published under the existing names: `mod-catalog-details.json` and `mod-catalog-extras.json`. No released version of TriOS reads these files yet, so the format change does not affect existing installs. `ModRepo.json` contains no LLM fields and stays unchanged.

- **`forum-data-bundle.json` keeps the old format.** It is still written and published until production switches to `mod-catalog.json` and `mod-catalog-details.json`. `BundlePublisher.writeLocal` writes it on every run from the same bundle as `mod-catalog-details.json`, and the cron script publishes it (`tool/update-mod-repo.sh`). Old TriOS installs read its LLM fields, such as `saveCompatibility` and `isTool`.

  Before writing this file, the publisher passes each LLM mod through a **reverse converter**. This function converts a new mod map to an old one using the table in decision 8 backwards. Conversion happens after the checks in decision 7 run on the saved answer, so the file contains the same answers as today. The converter writes `isTool: true` when `types` contains `tool` but not `mod`. TriOS reads `isTool` to avoid installing a program as a mod. An entry that is both a tool and a mod should still be installed. The converter does not add fields absent from the old file, such as `isRelease` and `saveCompat.latestUpdateNote`.

  Two tests check this conversion. Each saved entry in a copy of the real store must equal its original after conversion from old to new and back. The old bundle built from the same data before and after this change must be identical.

- `mod-catalog-details.json`: each `index` item's `llm.mods` and each `discordThreads[].mods` use the format of decision 8, as saved. `isRelease`, the cluster records, models, endpoints, times and download confidence for Discord are left out, as today.
- `mod-catalog-extras.json`: `schemaVersion` 2. `isTool` becomes `types`. `needs` and `optionalNeeds` become `requirements.required` and `requirements.optional`. Each conflict's `kind` becomes `type`. The save fields become `saveCompat` (below). The flag for an optional AI use is `aiUse.uses[].isOptional`.
- **Save answers in the site's files and the extras file.** A post can contain several update notes, one per release. The saved answer keeps them all in `saveCompat.updateNotes`. The builder already uses `updateNoteFor` to pick the note for the version the mod is on now. That note is published as `saveCompat.latestUpdateNote`. It holds `quote` and `answer`, like `adding` and `removing`. "Latest" means the mod's latest version. If that version has no note, there is no `latestUpdateNote`, even when an older release has one. Each release in `releases` keeps its own note as today.
- **`saveCompatible` is removed.** It is not part of the model's answer. The site build works it out from the answer to "can it be added to a save" (`yes` gives true, `no` gives false, `depends` gives nothing) and writes it to `mods.json` and the extras file for the "Safe to add mid-game" badge and filter. It duplicates the information in `saveCompat.adding.answer`. Of 585 mods with text about adding, 584 have the short answer. For the remaining mod, the builder keeps today's `readSaveCompatibility` fallback. This fills in `adding.answer` from the text when the model supplied no short answer. The site and TriOS read `saveCompat.adding.answer`. In `mods.json`, which is near its size limit, the list record carries only `saveCompat.adding.answer`, with the words in the mod's own file.
- The site's own files (`mods.json`, `mods/<id>.json`, `conflicts.json`) use the same field names as the builder and the extras file. `mods.json` has a 2 MB limit and is currently about 1.35 MB. The nested objects add an estimated 30 to 40 KB. The size test must still pass.
- The site's address keys (`needs=` in a Browse link, saved filters) do not change. They are part of shared links, not of the data.
- A reader treats a missing `types` as `["mod"]`. It is missing on a mod the LLM has not read.

### 13. Limits and reporting

- `llm_max_topics` still counts calls. Nearly every post is still one call.
- The coverage pass reads one-mod posts first and multi-entry posts after. Calls that ask for the same clusters then run back to back, and the server keeps reusing the instructions.
- The end-of-run report says, for each cluster, how many posts were read for it, beside today's totals.
- The viewer's source post page shows each cluster's version and time behind the info button beside "LLM results", and marks a cluster that is out of date. Any mark is drawn with `icon()` from `web/icons.js`, and new wording follows the viewer's rules ("Unable to", not "Could not").
- Anything the new code counts as a run error is logged with `RunReporter.error`. The run page's error list reads the log's error level, so an error logged below that level is counted but cannot be found.

## Risks / Trade-offs

- **A field may be read differently alone than with the others.** After a full re-read, some answers could change even though the rules have not changed. → Sending the full instructions on every call (decision 4) is meant to reduce these differences. The live tests read each checked post twice: once with all clusters, once with only the cluster under test. Partial re-reads are allowed for a cluster only after both runs pass.
- **Old TriOS installs read the old bundle.** If the reverse converter left out a field, it would disappear from `forum-data-bundle.json` without an error. → The two tests in decision 12: converting the real store from old to new and back, and comparing the old bundle before and after the change.
- **A conflicts-only call may misread a compatibility statement.** The model may report a conflict where the post says "works with X". Quote checks catch invented words, but not a real quote read the wrong way. → Before partial re-reads are allowed for `conflicts`, a conflicts-only pass over the live-test posts is compared with their full answers.
- **The model may answer `null` for an object it should fill.** `aiUse` already allows `null` for the whole object, but it is only one object. → The same live tests check this. Every post that fills an object today must still fill it.
- **A wrong count of mods.** If the model reads a Collection as one mod, every download goes to that mod. This already happens today, and the change does not make it worse. → The live tests keep their Collection posts.
- **Many files read the renamed fields.** A reader still using an old name would show an empty field, not an error. → The converter and the new models are added first, with tests that check each old field's new place. The sample-data test and the extras field-name test check the published files.
- **The specs do not yet describe the current code.** Other open changes hold unarchived edits to the same spec. → This change defines the full format in new specs. Its edits to old requirements copy each requirement in full, so the changes can be archived in any order.

## Migration Plan

1. If this change will be released soon, postpone the version 34 re-read until then. Before this change, the re-read requests every field from every post. After this change, it requests conflicts only.
2. Add the new models, the converter, the reverse converter and their tests. Nothing reads them yet.
3. Switch the saved store to schema 7 with conversion on load and the one-time copy of the old file.
4. Switch every reader of the saved answer to the new models, then the publishers, the site and the viewer. The old bundle is written through the reverse converter from this step on.
5. Rebuild the prompt from cluster definitions with every cluster in every call. Regenerate the golden prompt. At this point behaviour is the same as today, in the new format.
6. Add checks for out-of-date clusters and support for partial calls. Give each cluster a switch controlling whether it may be read alone. All switches start off.
7. Compare full instructions with asked-clusters-only instructions on conflicts-only calls. Choose the format using decision 4's comparison rule.
8. Run the live tests both ways. Switch on partial reads cluster by cluster as each passes, `conflicts` first.
9. Release with the TriOS build that reads the new names.

To return to the previous version, restore `llm-extraction-cache.v6.json` and the previous build. The published repository keeps the old files in its history.

## Settled Questions

The first draft raised five questions. They were settled on November 9, 2026.

1. **File names.** The new format goes out under the existing names. No released TriOS reads `mod-catalog-details.json` or `mod-catalog-extras.json` yet. (Decision 12.)
2. **The update note in the site's files.** The list of every note is `saveCompat.updateNotes`. The one note for the current version is `saveCompat.latestUpdateNote`. (Decision 12.)
3. **`saveCompatible`.** Removed. Readers use `saveCompat.adding.answer`. (Decision 12.)
4. **`parentMod` on variants.** Not asked. The saved answers have 13 variants, and every one is on a post with exactly one main mod, so the parent is never in doubt. If a post with two main mods and a variant turns up, this can be added then.
5. **The copy limits.** Left as they are. They differ only because each was set when its feature was added. Nothing is wrong with them, and changing them would re-read those clusters for no gain.

## Open Questions

- Of the 90 add-ons that name a parent, 32 name one that is not spelled the same as any entry on their post. The name mismatches were found while checking question 4 and have not been investigated. They may be spelling differences ("Nexerelin" against "Nexerelin 0.11"), or references to mods from other source posts that belong in `requirements`. These mismatches do not block this change. When the nested answer is read, `parentMod` should be checked against the post's own entries.