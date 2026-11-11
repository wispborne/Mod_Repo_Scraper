## Context

Today one prompt asks for all the extracted info about a source post. The whole answer uses one prompt version: `ExtractionPrompt.promptVersion`, now 34, for forum topics, and `discordPromptVersion`, now 12, for Discord threads. A saved answer is fresh when its fingerprint and that version both match. Raising the version makes every post be read again.

What the saved answers show:

- A typical call spends about 2 seconds reading the prompt and about 20 seconds writing the answer (measured November 8, 2026).
- The instructions are about 8,700 of a typical 11,300 prompt tokens. The post is the small part.
- The local server already reuses about 90% of each prompt from the call before it, because the instructions come first and are the same every time.
- On November 9, 2026 there were 1,887 saved posts: 1,209 forum topics and 678 Discord threads. 197 have no mods, 1,589 have one, and 101 have two or more entries. Of those 101, 36 have two or more main mods (Collections) and 65 have one main mod with add-ons, variants or `separate` mods.
- One full read of every post takes about 2 hours.

The conflicts rules for prompt version 34 were committed on November 9, 2026 (`5bc03ca`). No saved answer uses these rules yet. Every forum answer is still on version 33 and every Discord answer on 11.

Several open changes (`changelog-anchors`, `scrape-author-opening-posts`, `unify-mod-catalog`, `starmodder-4-public-site`) include unarchived updates to `qb-llm-post-extraction`. The main spec does not yet describe most fields as the code implements them. This change defines the whole answer format in a new spec. It edits only the old requirements that name a field.

## Goals / Non-Goals

**Goals:**

- A change to one group of fields re-reads only that group.
- A new or edited post costs the same one call it costs today.
- Answers are never matched to mods by name across calls.
- One answer format, with one set of names, in the model's answer, the saved answers and the published files.
- The switch loses no extracted info. Saved answers are converted, so the site keeps showing them until each post has been read again.

**Non-Goals:**

- Changing what any field means, or what the model is asked. The rules move; their wording stays. The one exception is `types` (decision 8), which can say that an entry is both a mod and a tool.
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

*Alternative considered:* one call per cluster. Rejected because a new one-mod post would take about 40 to 55 seconds instead of 23. A full read would take about twice as long. `llm_max_topics` would cover a tenth as many posts per run.

### 3. The saved number of mods decides what a call may hold

A partial read only happens on a post that has not changed, so its saved answer already says how many mods it has.

| Saved answer has | A cluster other than `mods` is out of date | `mods` is out of date |
|---|---|---|
| No mods | No call. The other clusters do not apply. | One call with `mods` only. |
| One mod | One call with just the out-of-date clusters. | One call with `mods` and any other out-of-date clusters. |
| Two or more entries | One call with all eleven clusters. | One call with all eleven clusters. |

**Counting the mods.** After a call that asked for `mods` but not for every cluster, the extractor counts the mods the model named. It counts them before any mod is dropped for having nothing in it. If that count differs from the saved count (none to one, one to several, and so on), the post gets a second call with all eleven clusters. Counting before the drop matters for a post with no mods: the model may name a mod with no download, which the drop would remove before the count, so the full call would never happen.

If the post still has one mod and only its name changed, the extractor keeps the other clusters' saved answers. Those answers still belong to the same mod.

**Which mods are kept.** Today `_CheckedMod.isEmpty` drops a mod that has no download and no other extracted info: no version, changelog, requirements, conflicts, save words, license, support links or summary. Those fields come from seven clusters, and a `mods`-only answer has none of them. So the drop runs only once every cluster is in: on the new answer merged with the saved clusters, or on the answer of a full call. On the saved answers, 46 one-mod posts have a mod with no downloads. Without this rule, a `mods`-only call would drop each of them and cause a second call.

**When the second call cannot run.** The call limit, a stop or a failed call can prevent the second call. Then the first call's answer is not saved. The saved answer stays as it was, and `mods` stays out of date, so the next run reads the post in full.

**Posts with no mods.** On a post whose saved answer has no mods, the clusters other than `mods` do not apply. They are not out of date, they are not counted as still to read, and the viewer shows them as not applying.

This is why answers never need matching by name. Saved answers for clusters other than `mods` are only ever kept for a post with one mod.

*Alternative considered:* give later calls the saved mod list and ask the model to identify each mod by its position in that list. Rejected as more complicated than reading all clusters for the 101 multi-entry posts. Reading all 101 in full takes under an hour.

### 4. The prompt is put together from cluster definitions

Each cluster is defined once, in code, with:

- its id and version number,
- its part of the answer template (the example JSON object the prompt shows the model, for it to fill in),
- its guidance rules,
- its part of the JSON schema,
- the function that checks its part of an answer against the post,
- which other clusters provide fields used by its checks (decision 7).

The answer template and JSON schema include only the requested clusters' fields, in a fixed order. Requesting all eleven produces the full prompt. Each rule is defined once.

The shared opening, the hard rules and the user message format have their own version, `sharedVersion`. Discord keeps a separate `discordSharedVersion` for its own line in the user message. Raising either makes every cluster out of date for those posts, which is today's behaviour.

When a call holds `mods`, the answer is `{ "isRelease": …, "mods": [ … ] }` as today. When it does not, the answer is one object holding only the asked clusters' fields, with no `mods` list, because the post has exactly one mod.

The reader keeps only the fields of the clusters it asked for, and ignores any other field in the answer. The JSON schema does not always stop extra fields: structured output is off by default, and `config.example.properties` says to keep it off for the fallback endpoint.

#### The instructions of a partial call: decided by a test

Two ways to write a partial call's instructions are tried side by side (task 8.2):

- **Full instructions.** Every call includes the instructions for all eleven clusters. The answer template and schema include only the requested fields. A line after the instructions names the clusters to answer. The model receives the same rules as in a full call, including rules for fields outside the requested clusters.
- **Asked clusters only.** The call includes the shared opening and hard rules, followed by the instructions for the requested clusters. The prompt is shorter. When the next call requests different clusters, the server can reuse only the shared opening.

In today's prompt the answer template comes before `Guidance:` (`prompt.dart`, about line 118). With full instructions, the answer template therefore moves after the guidance, next to the line naming the clusters. Then every call starts with the same text, whatever clusters it asks for, and the server can reuse all of it. Left where it is, the template would differ from call to call before most of the instructions, and the reuse would stop there.

The measurements in Context show that writing the answer takes about 20 of a call's 22 seconds. The server already reuses about 90% of the instructions. A partial call saves most of its time by producing a shorter answer, so the two instruction formats may take about the same time. The test compares their runtimes.

Choose the instruction format whose conflicts-only answers are closest to the full answers. If both are equally close, choose the faster format. Full instructions are preferred because the rules about two clusters (below) can stay in their existing sections.

#### Rules about two clusters

Some rules in today's `prompt.dart` refer to a field in another cluster. Today's prompt still uses the old names:

- `needs` lists only mods from another source post. When a mod needs another mod from the same source post, it is an add-on and names its parent in `requires`. With the new names, this rule decides whether the needed mod belongs in `requirements` or in `parentMod` within the `mods` cluster.
- A mod in `needs` or `optionalNeeds` must not also appear in `conflicts`. With the new names, this rule applies to `conflicts` and `requirements`.
- A conflict's `name` is written "the same way as `needs`". With the new names, the conflicts guidance points at the `requirements` guidance.

Full instructions include all three rules in every call. Asked-clusters-only instructions would omit the requirements guidance from a conflicts-only call. The model could then put LazyLib in `conflicts` after reading "Requires LazyLib", because its answer has no `requirements` field. With asked-clusters-only instructions, these rules therefore move to the shared instructions included in every call, and the conflicts rule spells out how to write a name instead of pointing at `needs`. For either instruction format, the check run when reading an answer (decision 7) drops any conflict whose mod is in `requirements`.

### 5. What makes a cluster out of date

A cluster's saved answer is fresh when all of these hold:

- The post's fingerprint matches. It is worked out from the user message, without picture descriptions, and for Discord without attachment signatures, as today. It no longer includes any version number or field list.
- The saved shared version matches.
- The saved version for that cluster matches.
- For `description`, the summary switch (`generateSummaries`) matches. It replaces today's "field set" part of the fingerprint.

Versions are compared separately from the fingerprint, so raising one cluster's version does not make another cluster out of date. A post is fully up to date when its fingerprint matches and every cluster that applies to it is fresh.

A cluster that does not apply to a post (decision 3: every cluster but `mods` on a post with no mods) is never out of date.

"Run LLM: All" (`llmRereadAll`) still reads every cluster of every post. Every call then asks for all eleven clusters, so the calls form one group (decision 13), and posts are taken oldest first by the oldest answer time among each post's clusters.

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

These checks compare one field with another:

- A mod in `requirements.required` is taken out of `requirements.optional`. Both are in one cluster, so this stays a save-time check.
- A conflict whose mod is in `requirements` is dropped.
- A conflict whose quote is in one of the mod's own changelog entries and says the problem was fixed is dropped.
- A nickname, requirement or conflict that is the mod's own `name` is dropped. Today `_groundNicknames`, `_groundNeeds` and `_groundConflicts` each do this. The name is in the `mods` cluster.

The last three compare two clusters. They move to a single function that runs whenever a saved answer is read. The other part of today's `_saysFixed`, which drops a quote ending in "(Fixed)", reads only the conflict and stays a save-time check. The saved lists therefore keep everything that passed its own cluster's checks. If a later read takes a mod out of `requirements`, its conflict shows again at once, with no call. If a later read changes the mod's name, the lists are checked against the new name.

*Alternative considered:* keep running them at save time against the saved answer. Rejected because a dropped item would be lost until its cluster was next read, and a renamed mod would keep lists checked against its old name.

The rule that drops a mod with nothing in it is not one of these. It runs once, after every cluster of a call is in (decision 3), and its result is saved.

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

A cluster with several fields is one object, and the whole object is `null` in the model's answer when the post says nothing. Saved and published copies leave a `null` object out. `aiUse` is the one exception: a post read with nothing stated about AI use keeps an empty `aiUse` (`{}`) in the saved and published copies, as today. The site, the extras file and `chooseExtractedInfo` (decision 14) tell "read, nothing stated" from "not read yet" this way, and the cluster records that also tell them apart are never published. `nicknames`, `imageUrl`, `conflicts` and `supportLinks` are single fields and stay unwrapped.

`saveCompat.adding` and `saveCompat.removing` hold the words and the short answer in one object. When the words are missing or cannot be found in the post, the code drops the whole object, so a short answer is never saved without its words.

**`types`.** An entry has `tool` when it is a program run beside the game, such as a mod manager or an editor. It has `mod` when it is loaded into the game. It has both when one download is both: for example a mod whose download also has its own editor program. Today's `isTool` cannot say "both", so this adds one sentence to the guidance. A reader shows the Tool badge, and the site files the mod under Utilities, when `types` holds `tool`. TriOS offers to install an entry only when `types` holds `mod`. A missing `types` reads as `["mod"]`.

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
| changelog entry `text` (the model's answer only) | `quote` |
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

Today `LlmExtractionStore.load` skips any entry whose `schemaVersion` does not match the current version. Raising the version without conversion would therefore skip every saved answer, and the site would lose its extracted info until each post was read again. To keep those answers:

- An entry at `schemaVersion` 6 is converted to 7 in memory as it is loaded, and saved in the new format on the next save.
- Before the first save in the new format, the old file is copied once to `llm-extraction-cache.v6.json` so it can be restored if needed.
- The converter maps each field by the table in decision 8. It is a plain function from an old mod map to a new mod map, with no model call.
- The store already does two things to each entry as it loads: it turns `&nbsp;` into a plain space (`withoutNonBreakingSpacesInside`), and it applies `withoutFilesGuessedForAnotherMod`. The converter runs between them: clean the spaces, convert, then apply the release-file rule on the new model.
- Each converted entry gets a record for every cluster, with the entry's old `answeredAt`, `model` and `endpoint`, and version 0. Cluster versions start at 1, so every cluster of every converted entry is out of date. The entry keeps its old fingerprint, which never matches a new one.

The first run after the switch therefore reads every post in full, once, as it would after any prompt version increase today. That takes about 2 hours. Until a post has been read, readers use its converted answer, so the site keeps its extracted info.

*Alternative considered:* work out each entry's old fingerprint from the current post, with the old field list and the entry's saved prompt version, and mark an unchanged version 34 entry fresh (or a version 33 entry fresh except for `conflicts`). Rejected: it needs a frozen copy of the old user message and fingerprint code, kept until every entry has moved, to save about 2 hours once.

### 11. Old snapshots and bundles are read as the new format

Up to 500 bundle snapshots are on disk in the old format, and the published repository's history has more. They are not rewritten. The same converter from decision 10 is applied wherever old data is read:

- `bundle_views.dart` (the Extracted info tab of What changed, and one topic's history),
- `mod_views.dart` (a mod's history),
- `release_detector.dart` and `bin/backfill_releases.dart`,
- `bin/import_bundle_history.dart`.

Every bundle in the new format carries `meta.llmFormat: 2`. A bundle or snapshot without it is in the old format. The fields on the mods are not a reliable sign: each August snapshot has 4 mods with no `extras` object, in 3 topics where no mod has one, and those mods still carry old-format fields such as `kind` on their downloads. Comparing an old snapshot with a new one then shows only real changes.

### 12. The published files

The new format is published under the existing names: `mod-catalog-details.json` and `mod-catalog-extras.json`. No stable release of TriOS reads these files. TriOS previews do, and a preview is expected to change with the data. `ModRepo.json` contains no LLM fields and stays unchanged.

- **`forum-data-bundle.json` keeps the old format.** It is still written and published until production switches to `mod-catalog.json` and `mod-catalog-details.json`. `BundlePublisher.writeLocal` writes it on every run from the same bundle as `mod-catalog-details.json`, and the cron script publishes it (`tool/update-mod-repo.sh`). Stable TriOS (1.7.0) reads it, including its `saveCompatibility` field.

  Before writing this file, the publisher passes each LLM mod through a **reverse converter**. This function converts a new mod map to an old one using the table in decision 8 backwards. Conversion happens after the checks in decision 7 run on the saved answer, so the file contains the same answers as today. The converter writes `isTool: true` when `types` contains `tool` but not `mod`, which gives today's value for every saved entry. No stable TriOS reads `isTool`; it is written so the file stays the same. The converter does not add fields absent from the old file, such as `isRelease`, `saveCompat.latestUpdateNote` and `meta.llmFormat`.

  Two tests check this conversion. Each saved entry in a copy of the real store must equal its original after conversion from old to new and back. The old bundle built from the same data before and after this change must be identical.

- `mod-catalog-details.json`: each `index` item's `llm.mods` and each `discordThreads[].mods` use the format of decision 8, after the checks in decision 7, so the file never holds a conflict the site hides. `isRelease`, the cluster records, models, endpoints, times and download confidence for Discord are left out, as today.
- `mod-catalog-extras.json`: `schemaVersion` 2. `isTool` becomes `types`. `needs` and `optionalNeeds` become `requirements.required` and `requirements.optional`, each entry keeping `name`, `id`, `via` and `oneOf`. Each conflict's `kind` becomes `type`. The save fields become `saveCompat` (below). The flag for an optional AI use is `aiUse.uses[].isOptional`. `summary` stays as it is.
- **Save answers in the site's files and the extras file.** A post can contain several update notes, one per release. The saved answer keeps them all in `saveCompat.updateNotes`. The builder already uses `updateNoteFor` to pick the note for the version the mod is on now. That note is published as `saveCompat.latestUpdateNote`. It holds `quote` and `answer`, like `adding` and `removing`. "Latest" means the mod's latest version. If that version has no note, there is no `latestUpdateNote`, even when an older release has one.
- **Each release's update note.** Today each release in `releases` carries `updateCompatibilityText` and `canUpdate`. These become `updateNote`, an object with `quote` and `answer`, in the site's files and the extras file. The site's release badges and the release feed read it.
- **`saveCompatible` is removed.** It is not part of the model's answer. The site build works it out from the answer to "can it be added to a save" (`yes` gives true, `no` gives false, `depends` gives nothing) and writes it to `mods.json` and the extras file for the "Safe to add mid-game" badge and filter. It duplicates the information in `saveCompat.adding.answer`. Of 585 mods with words about adding, 584 have the short answer. For the remaining mod, the builder keeps today's `readSaveCompatibility` fallback. This fills in `adding.answer` from the words when the model supplied no short answer. The site and TriOS read `saveCompat.adding.answer`. In `mods.json`, which is near its size limit, the list record carries only `saveCompat.adding.answer`, with the words in the mod's own file.
- **Download type.** `bestDownload.kind` in `mods.json` and each download's `kind` in a mod's own file become `type`, so a download's type has one name in every file.
- The site's own files (`mods.json`, `mods/<id>.json`, `conflicts.json`) use the same field names as the builder and the extras file. `mods.json` has a 2 MB limit and is currently about 1.35 MB. The nested objects add an estimated 30 to 40 KB. `types` is left out of `mods.json` when it is `["mod"]`. The size test must still pass.
- The site's address keys (`needs=` in a Browse link, saved filters) do not change. They are part of shared links, not of the data.
- A reader treats a missing `types` as `["mod"]`. It is missing on a mod the LLM has not read.

### 13. Limits, order of calls and reporting

- `llm_max_topics` still counts calls. Nearly every post is still one call.
- **Calls asking for the same clusters run together.** The server keeps the last prompt each of its slots handled, and a new call is fast only for the part of its prompt that matches. So the coverage pass groups posts by the set of clusters each call will ask for, and finishes one group before starting the next. With 3 calls at a time, each change of group costs at most one slow start per slot. Inside a group, posts keep today's order: forum topics, then Discord threads, for "Only changed"; oldest answer first for "All", where every call asks for all eleven clusters and there is only one group. With full instructions and the answer template after them (decision 4), every call starts with the same text, and the grouping matters much less.
- Reads started during a scrape (`onTopicSaved`) are not reordered. They are new or edited posts and ask for all eleven clusters anyway.
- The end-of-run report says, for each cluster, how many posts were read for it, beside today's totals.
- The viewer's source post page shows each cluster's version and time behind the info button beside "LLM results", and marks a cluster that is out of date. A cluster that does not apply is shown as such. Any mark is drawn with `icon()` from `web/icons.js`, and new wording follows the viewer's rules ("Unable to", not "Could not").
- Anything the new code counts as a run error is logged with `RunReporter.error`. The run page's error list reads the log's error level, so an error logged below that level is counted but cannot be found.

### 14. "Extracted info", not "facts"

The code, files and screens call what the LLM reads out of a post "facts". That word is replaced with "extracted info" everywhere, in this change, because most of those places are being edited anyway:

- `lib/catalog/fact_choice.dart` becomes `extracted_info_choice.dart`. `chooseFacts` and `chooseFactsWithSources` become `chooseExtractedInfo` and `chooseExtractedInfoWithSources`.
- `lib/site/fact_sources_file.dart` becomes `extracted_info_sources_file.dart`, with `FactSourcesFile` and `FactOrigin` renamed to match. The file it writes, `<qb_data_path>/fact-sources.json`, becomes `extracted-info-sources.json`. Every site build writes it again and it is never published, so the old file is deleted, not converted.
- The viewer: the What changed page's "Facts" tab becomes "Extracted info", and an old address with the Facts tab in it opens the new tab. The mod page's "Where each fact came from" becomes "Where each piece of extracted info came from", and the `facts` and `factsStatus` fields of `GET /api/mods/<id>` are renamed to match.
- `CLAUDE.md`, `test/llm_live/README.md` and code comments.

## Risks / Trade-offs

- **A field may be read differently alone than with the others.** After a full read, some answers could change even though the rules have not changed. → Sending the full instructions on every call (decision 4) is meant to reduce these differences. The live tests read each checked post twice: once with all clusters, once with only the cluster under test. Partial reads are allowed for a cluster only after both runs pass.
- **The model gives different answers from run to run.** A single comparison of partial answers against full answers on a few posts cannot tell a real difference from this. → Task 8.2 first compares two full reads of the same posts, to measure how much answers change on their own, and repeats each partial run.
- **Old TriOS installs read the old bundle.** If the reverse converter left out a field, it would disappear from `forum-data-bundle.json` without an error. → The two tests in decision 12: converting the real store from old to new and back, and comparing the old bundle before and after the change.
- **A conflicts-only call may misread a compatibility statement.** The model may report a conflict where the post says "works with X". Quote checks catch invented words, but not a real quote read the wrong way. → Before partial reads are allowed for `conflicts`, a conflicts-only pass over the live-test posts is compared with their full answers.
- **The model may answer `null` for an object it should fill.** `aiUse` already allows `null` for the whole object, but it is only one object. → The same live tests check this. Every post that fills an object today must still fill it.
- **A wrong count of mods.** If the model reads a Collection as one mod, every download goes to that mod. This already happens today, and the change does not make it worse. → The live tests keep their Collection posts.
- **Names on Collections are still read on every change.** A post with two or more entries is always read in full, so any cluster's version increase reads its names again. A name that changes between reads can cost a mod its permanent id; topic 12535 ("BDS Bismarck" and "BSP Peenemunde") is such a post. → `_renamedEntry` in `ModIdStore` still keeps an id across a plain rename. This change protects names only on the 1,589 one-mod posts.
- **Many files read the renamed fields.** A reader still using an old name would show an empty field, not an error. → The converter and the new models are added first, with tests that check each old field's new place. The sample-data test and the extras field-name test check the published files.
- **The specs do not yet describe the current code.** Other open changes hold unarchived edits to the same spec. → This change defines the full format in new specs. Its edits to old requirements copy each requirement in full, brought up to date with the code, so the changes can be archived in any order.

## Migration Plan

1. Postpone the version 34 re-read until this change is released. The first run after the switch reads every post in full anyway (decision 10), so a version 34 read before then would be done twice.
2. Add the new models, the converter, the reverse converter and their tests. Nothing reads them yet.
3. Switch the saved store to schema 7 with conversion on load and the one-time copy of the old file.
4. Switch every reader of the saved answer to the new models, then the publishers, the site and the viewer. The old bundle is written through the reverse converter from this step on.
5. Rebuild the prompt from cluster definitions with every cluster in every call. Regenerate the golden prompt. At this point behaviour is the same as today, in the new format.
6. Add checks for out-of-date clusters and support for partial calls. Give each cluster a switch controlling whether it may be read alone. All switches start off.
7. Compare full instructions with asked-clusters-only instructions on conflicts-only calls. Choose the format using decision 4's comparison rule.
8. Run the live tests both ways. Switch on partial reads cluster by cluster as each passes, `conflicts` first.
9. Release with the TriOS build that reads the new names. The first run reads every post in full, about 2 hours. The release does not depend on any cluster being allowed to be read alone: those switches only matter for later version increases.

To return to the previous version:

- Restore `llm-extraction-cache.v6.json` and the previous build.
- Move every bundle snapshot that carries `meta.llmFormat` out of `<qb_data_path>/bundles/`. The previous build would misread them in What changed, topic histories and the release detector.
- The published repository keeps the old files in its history.

## Settled Questions

The first draft raised five questions. They were settled on November 9, 2026.

1. **File names.** The new format goes out under the existing names. (Decision 12.)
2. **The update note in the site's files.** The list of every note is `saveCompat.updateNotes`. The one note for the current version is `saveCompat.latestUpdateNote`. (Decision 12.)
3. **`saveCompatible`.** Removed. Readers use `saveCompat.adding.answer`. (Decision 12.)
4. **`parentMod` on variants.** Not asked. The saved answers have 13 variants, and every one is on a post with exactly one main mod, so the parent is never in doubt. If a post with two main mods and a variant turns up, this can be added then.
5. **The copy limits.** Left as they are. They differ only because each was set when its feature was added. Nothing is wrong with them, and changing them would re-read those clusters for no gain.

A review on November 10, 2026 settled five more:

6. **Converting the saved answers.** Every converted cluster is out of date, and the first run reads every post in full. A full read takes about 2 hours, which does not justify keeping the old fingerprint code. (Decision 10.)
7. **Which mods are kept.** Decided only once every cluster of a call is in. The mod count that decides a second call is taken before that. (Decision 3.)
8. **TriOS previews.** They read the details and extras files, but a preview is expected to change with the data. No stable TriOS reads them.
9. **Order of calls.** Calls are grouped by the clusters they ask for, so the server can reuse the prompt. This replaces "one-mod posts first". (Decision 13.)
10. **Wording.** The info the LLM reads out of a post is called "extracted info" everywhere: in this change's text, and in the code, files and screens that call it "facts" today. (Decision 14.)

## Open Questions

- Of the 90 add-ons that name a parent, 32 name one that is not spelled the same as any entry on their post. The name mismatches were found while checking question 4 and have not been investigated. They may be spelling differences ("Nexerelin" against "Nexerelin 0.11"), or references to mods from other source posts that belong in `requirements`. These mismatches do not block this change. When the nested answer is read, `parentMod` should be checked against the post's own entries.
- None of a partial read's prompt was reused on Notus (measured November 10, 2026, on a copy of the data). Strata reuses the system message on its own only when it is at least about 2,048 tokens long, whatever `--conversation-cache-min-tokens` says (tested at 8,192, 2,048 and 1,024). The `conflicts`-only instructions are 2,041 tokens, and those for `sourceCode` or `supportLinks` alone about 1,300, so none of them is reused. With one line added the conflicts instructions were reused, but that saved only about 0.8 s of a call's 3.1 s of prompt reading, so padding the prompt to pass the floor is not worth raising a version for. In the first pass after conversion, the full reads (about 11,900 tokens) had 83% of their prompt reused. The `conflicts`-only pass therefore sent 6.7 million new prompt tokens, against 4.1 million for the full pass. It still took 1 h 59 min, against 3 h 25 min, because its answers were about 11 tokens long instead of about 560. Grouping calls by cluster does nothing for short prompts unless that setting is lowered.
- Topic 35919 (Finer Ship Collisions) lists 46 mods, and its full answer needs about 16,300 output tokens, more than `llm_max_tokens` (12,000 in production). Every pass tried it three times and failed, which took about 25 minutes. Its converted old answer is kept. An answer that runs out of room is no longer retried, so it now costs one try of about 8 minutes per pass, until `llm_max_tokens` is raised.
- The saved `imageUrl` holds the address with the `ext:` prefix, so it is not a plain address as the naming rule says. `PublicMod.imageUrl` in `mods.json` is the card picture, which is a different thing under the same name. Renaming either is left for later.
