## Context

Today one prompt asks for every fact about a source post, and one version number (`ExtractionPrompt.promptVersion`, now 34, and `discordPromptVersion`, now 12) covers all of it. A saved answer is fresh when its fingerprint and that version both match. Raising the version makes every post be read again.

What the saved answers show (1,878 posts, measured on November 8, 2026):

- A typical call spends about 2 seconds reading the prompt and about 20 seconds writing the answer.
- The instructions are about 8,700 of a typical 11,300 prompt tokens. The post is the small part.
- The local server already reuses about 90% of each prompt from the call before it, because the instructions come first and are the same every time.
- 198 posts have no mods, 1,582 have one, and 98 have two or more entries. Of those 98, 34 have two or more main mods (Collections) and 64 have one main mod with add-ons, variants or `separate` mods.
- One full read takes about 12 hours with calls one at a time.

The conflicts rules for prompt version 34 were committed on November 9, 2026 (`5bc03ca`). No saved answer has been read with them yet: every forum answer is still on version 33 and every Discord answer on 11.

Several open changes (`changelog-anchors`, `scrape-author-opening-posts`, `unify-mod-catalog`, `starmodder-4-public-site`) still hold unarchived spec changes for `qb-llm-post-extraction`. The main spec is behind the code for most fields. This change puts the whole answer format in a new spec, and only edits the old requirements that name a field.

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
- Changing how `&nbsp;` is handled. The post text sent to the model keeps it as it is, and the November 9, 2026 fix that treats it as a space everywhere after the prompt (`plain_spaces.dart`) is kept exactly as it is, for full and partial answers alike.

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

Fields are grouped when a rule ties them together. The three save questions must not reuse the same words, so they are one cluster. `required` and `optional` must not hold the same mod, so they are one cluster. Conflicts are apart from requirements because conflicts are the rules that change most.

*Alternative considered:* three clusters (main, other mods, AI use). Rejected because the user wants a finer split, and with one call per post (decision 2) more clusters cost nothing on a new post.

### 2. One call per post, holding every out-of-date cluster

For each post, the extractor works out which clusters are out of date and sends one call that asks for exactly those. A new or edited post has all eleven out of date, so it gets the same single call as today.

*Alternative considered:* one call per cluster. Rejected: a new one-mod post would take about 40 to 55 seconds instead of 23, a full re-read about 23 hours instead of 12, and `llm_max_topics` would cover a tenth as many posts per run.

### 3. The saved number of mods decides what a call may hold

A partial read only happens on a post that has not changed, so its saved answer already says how many mods it has.

| Saved answer has | A cluster other than `mods` is out of date | `mods` is out of date |
|---|---|---|
| No mods | No call. The other clusters do not apply. | One call with `mods` only. |
| One mod | One call with just the out-of-date clusters. | One call with `mods` and any other out-of-date clusters. |
| Two or more entries | One call with all eleven clusters. | One call with all eleven clusters. |

After a call that held `mods` but not everything, the extractor compares the new number of entries with the saved one. If it changed (none to one, one to several, and so on), the post gets a second call with all eleven clusters. If the post still has one mod and only its name changed, the other clusters' saved answers are kept. They belong to the post's one mod, whatever it is called.

This is why answers never need matching by name. A partial answer only ever goes onto a post with one mod.

*Alternative considered:* give later calls the saved mod list and have them answer by its numbers. Rejected as more complicated than sending the 98 multi-entry posts in full. Re-reading all 98 takes under an hour.

### 4. The prompt is put together from cluster definitions

Each cluster is defined once, in code, with:

- its id and version number,
- its part of the answer shape (the text the prompt shows),
- its guidance rules,
- its part of the JSON schema,
- the function that checks its part of an answer against the post,
- which other clusters its cross-checks read (decision 7).

The answer shape and the JSON schema of a call hold only the clusters that call asks for, in a fixed order. A call with all eleven produces the full prompt. No rule is written in two places.

The shared opening, the hard rules and the user message format have their own version, `sharedVersion`. Discord keeps a separate `discordSharedVersion` for its own line in the user message. Raising either makes every cluster out of date for those posts, which is today's behaviour.

When a call holds `mods`, the answer is `{ "isRelease": …, "mods": [ … ] }` as today. When it does not, the answer is one object holding only the asked clusters' fields, with no `mods` list, because the post has exactly one mod.

#### The instructions of a partial call: decided by a test

Two ways to write a partial call's instructions are tried side by side (task 8.2):

- **Full instructions.** Every call sends the guidance of all eleven clusters. Only the answer shape and the schema are cut down, and one line after the instructions names the clusters to answer. The model reads exactly the rules it reads on a full call, so no field is read without its neighbours' rules. Every call starts with the same text, so the server can reuse it whichever clusters are asked. Structured output is on in production, so the schema stops the model answering fields it was not asked for.
- **Asked clusters only.** The call holds the shared opening and hard rules, then the guidance of the asked clusters. The prompt is shorter. When the next call asks for different clusters, the server can reuse only the shared opening.

The measurements in Context show that writing the answer takes about 20 of a call's 22 seconds, and that the server already reuses about 90% of the instructions. Most of the time a partial call saves comes from its shorter answer, so the two ways may cost about the same. The test measures it.

The way whose conflicts-only answers differ less from the full answers wins. If they are equally close, the faster one wins. Full instructions are the first choice, because with them the rules about two clusters (below) need no special place.

#### Rules about two clusters

Some rules in today's `prompt.dart` decide which of two fields a mod goes in. Today's prompt still uses the old names:

- `needs` is only for mods you get somewhere else. A mod on the same thread that this one needs goes in `requires`, and this one is an add-on. In the new names, this is the line between `requirements` and `parentMod` in the `mods` cluster.
- A mod in `needs` is not a conflict, and no mod is in `conflicts` and also in `needs` or `optionalNeeds`. In the new names, this is the line between `conflicts` and `requirements`.

Each of these rules names a field from another cluster. With full instructions, every call holds them, so nothing changes. With asked-clusters-only instructions, a conflicts-only call would not include the requirements guidance. The model would see a sentence such as "Requires LazyLib" with no `requirements` field in its answer, and LazyLib could end up in `conflicts`. So with asked-clusters-only instructions, these rules go in the shared part, and every call holds them. With either way, the read-time check in decision 7 drops any conflict whose mod is in `requirements`.

### 5. What makes a cluster out of date

A cluster's saved answer is fresh when all of these hold:

- The post's fingerprint matches. It is worked out as today: from the user message, without picture descriptions, and for Discord without attachment signatures.
- The saved shared version matches.
- The saved version for that cluster matches.
- For `description`, the summary switch (`generateSummaries`) matches. It replaces today's "field set" part of the fingerprint.

The post's fingerprint no longer includes any version number. Versions are compared on their own, so raising one cluster's version cannot touch another.

"Run LLM: All" (`llmRereadAll`) still reads every cluster of every post. It orders posts by the oldest cluster time on each.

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

A cluster with no record has not been read for this post. A cluster with a record and no value in `mods` was read and the post says nothing. This keeps "not read yet" apart from "nothing stated" for every cluster, the way `aiUse` already does.

Nothing in `clusters`, and no `stats`, is ever published.

### 7. Checks inside a cluster run before saving. Checks between clusters run on reading.

Each cluster's own checks (is the quote in the post, is the address in the post) run when the answer arrives, as today. The result is saved.

Three checks compare clusters:

- A mod in `requirements.required` is taken out of `requirements.optional`. (Same cluster, so it stays a save-time check.)
- A conflict whose mod is in `requirements` is dropped.
- A conflict whose quote is in one of the mod's own changelog entries and says the problem was fixed is dropped.

The last two move to a single function that runs whenever a saved answer is read. The saved `conflicts` therefore keep every conflict that passed its own checks. If a later re-read takes a mod out of `requirements`, its conflict shows again at once, with no call.

*Alternative considered:* keep running them at save time against the saved answer. Rejected because a dropped conflict would be lost until conflicts were next re-read.

One existing rule compares mods, not clusters, and stays as it is: `withoutFilesGuessedForAnotherMod` (added November 9, 2026). When a mod and its add-on or variant link the same GitHub releases page, it gives each its own file. It changes the saved downloads, when an answer arrives, when the store is loaded and in `useReleaseFiles` before the catalog is built. It only acts on a post with two or more entries, and those are always read in full, so it never meets a partial answer. It only touches `downloads`, which are in the `mods` cluster.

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
- A longer passage is always pointed at with `startsWith` and `endsWith`.
- An address is `url` inside an object named for the thing, and `<thing>Url` when it stands alone.
- A field that says which sort of thing something is, is `type` (or `types` for a list). Never `kind`.
- A yes/no field starts with `is` or `uses`.
- A list has a plural name.

A cluster with several fields is one object, and the whole object is `null` when the post says nothing. `nicknames`, `imageUrl`, `conflicts` and `supportLinks` are single fields and stay unwrapped.

`saveCompat.adding` and `saveCompat.removing` hold the words and the short answer together. A short answer without words can no longer be written, so the prompt rule and the code check for that go away.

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

*Alternative considered:* number from 0 and call the field `linkIndex`. Rejected because it gains only a name and adds a risk. Models tend to count from 1, so an answer in a list counted from 0 is more likely to be one off. A number that is one off points at the next link, which is also in the list. The range check cannot catch it, and the mod quietly gets the wrong download.

### 10. Converting the saved answers

Today `LlmExtractionStore.load` skips any entry whose `schemaVersion` is not the current one. That would throw away every answer. Instead:

- An entry at `schemaVersion` 6 is converted to 7 in memory as it is loaded, and saved in the new format on the next save.
- Before the first save in the new format, the old file is copied to `llm-extraction-cache.v6.json` once. It is the way back.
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

The post fingerprint is worked out differently now (no prompt version and no list of asked fields in it), so an old fingerprint cannot be compared directly. The existing `moveFingerprint` pattern handles it. The old way of building the user message and its fingerprint is kept as a small function used only for this. When a converted entry is first visited, the extractor builds the old fingerprint from the post as it is now. If it equals the saved one, the post has not changed, and the entry takes the new fingerprint with no call. If not, the post changed and is read in full, as it would have been anyway. The old function can be deleted once the log shows no entry left to move.

### 11. Old snapshots and bundles are read as the new format

Up to 500 bundle snapshots are on disk in the old format, and the published repository's history has more. They are not rewritten. The same converter from decision 10 is applied wherever old data is read:

- `bundle_views.dart` (the Facts tab of What changed, and one topic's history),
- `mod_views.dart` (a mod's history),
- `release_detector.dart` and `bin/backfill_releases.dart`,
- `bin/import_bundle_history.dart`.

A snapshot is recognised as old by the shape of its LLM mods (an `extras` object). New snapshots are saved in the new format. Comparing an old snapshot with a new one then shows only real changes.

### 12. The published files

The new format goes out under the existing names: `mod-catalog-details.json` and `mod-catalog-extras.json`. No released TriOS reads these files yet, so no install breaks. `ModRepo.json` holds no LLM fields and is not touched.

- **`forum-data-bundle.json` keeps the old format.** It is still written and published until production switches to `mod-catalog.json` and `mod-catalog-details.json`. `BundlePublisher.writeLocal` writes it on every run from the same bundle as `mod-catalog-details.json`, and the cron script publishes it (`tool/update-mod-repo.sh`). Old TriOS installs read its LLM fields, such as `saveCompatibility` and `isTool`.

  So before writing this one file, the publisher runs each LLM mod through a **reverse converter**. It is a plain function from a new mod map to an old one, following the table in decision 8 backwards. It is given the mods after the read-time checks of decision 7, so the file holds the same answers it does today. `isTool: true` is written when `types` holds `tool` and does not hold `mod`. TriOS reads `isTool` to avoid installing a program as a mod, and an entry that is both should still be installed. Fields the old file does not have today, such as `isRelease` and `saveCompat.latestUpdateNote`, are not added.

  Two tests guard it. Every saved entry of a copy of the real store, converted old to new and back, must equal the original. The old bundle built from the same data before and after this change must be the same file.

- `mod-catalog-details.json`: each `index` item's `llm.mods` and each `discordThreads[].mods` use the format of decision 8, as saved. `isRelease`, the cluster records, models, endpoints, times and download confidence for Discord are left out, as today.
- `mod-catalog-extras.json`: `schemaVersion` 2. `isTool` becomes `types`. `needs` and `optionalNeeds` become `requirements.required` and `requirements.optional`. Each conflict's `kind` becomes `type`. The save fields become `saveCompat` (below). `aiUse.uses[].isOptional`.
- **Save answers in the site's files and the extras file.** A post can hold several notes about updating, one per release. The saved answer keeps them all in `saveCompat.updateNotes`. A mod's page shows only one: the note for the version the mod is on now, which the builder already picks with `updateNoteFor`. That one note is published as `saveCompat.latestUpdateNote`, an object with `quote` and `answer`, the same shape as `adding` and `removing`. "Latest" means the note for the mod's latest version, not the newest note there is: when the latest version has no note, there is no `latestUpdateNote`, even if an older release has one. Each release in `releases` keeps its own note as today.
- **`saveCompatible` is removed.** It is not part of the model's answer. The site build works it out from the answer to "can it be added to a save" (`yes` gives true, `no` gives false, `depends` gives nothing) and writes it to `mods.json` and the extras file for the "Safe to add mid-game" badge and filter. It says nothing that `saveCompat.adding.answer` does not. Of 585 mods with words about adding, 584 have the short answer. The one without is covered by keeping today's fallback (`readSaveCompatibility`, which reads the words) inside the builder: it fills in `adding.answer` when the model gave words and no answer. The site and TriOS read `saveCompat.adding.answer`. In `mods.json`, which is near its size limit, the list record carries only `saveCompat.adding.answer`, with the words in the mod's own file.
- The site's own files (`mods.json`, `mods/<id>.json`, `conflicts.json`) take the same names, so the builder, the site and the extras file use one set. `mods.json` has a 2 MB limit and is at about 1.35 MB. The wrapper objects add an estimated 30 to 40 KB. The size test must still pass.
- The site's address keys (`needs=` in a Browse link, saved filters) do not change. They are part of shared links, not of the data.
- A reader treats a missing `types` as `["mod"]`. It is missing on a mod the LLM has not read.

### 13. Limits and reporting

- `llm_max_topics` still counts calls. Nearly every post is still one call.
- The coverage pass reads one-mod posts first and multi-entry posts after. Calls that ask for the same clusters then run back to back, and the server keeps reusing the instructions.
- The end-of-run report says, for each cluster, how many posts were read for it, beside today's totals.
- The viewer's source post page shows each cluster's version and time behind the info button beside "LLM results", and marks a cluster that is out of date. Any mark is drawn with `icon()` from `web/icons.js`, and new wording follows the viewer's rules ("Unable to", not "Could not").
- Anything the new code counts as a run error is logged with `RunReporter.error`. The run page's error list reads the log's error level, so an error logged any other way is counted and cannot be found.

## Risks / Trade-offs

- **A field may be read differently alone than with the others.** After a full re-read some answers could shift with no rule change. → Sending the full instructions on every call (decision 4) is meant to make this smaller. The live tests run each checked post twice: once with all clusters, once with only the cluster under test. A cluster is not allowed partial re-reads until both runs pass.
- **Old TriOS installs read the old bundle.** A field missed by the reverse converter would vanish from `forum-data-bundle.json` without an error. → The two tests in decision 12: the round trip over the real store, and the old bundle compared before and after.
- **A lone question invites an answer.** A call that only asks about conflicts may find one where the post says "works with X". The quote checks catch invented words, not a real quote read the wrong way. → Before partial re-reads are switched on for `conflicts`, a conflicts-only pass over the live-test posts is compared with their full answers.
- **An easy `null` for a whole object may make the model skip it.** `aiUse` already works this way, but it is one object. → The same live tests cover it. Each post that fills an object today must still fill it.
- **A wrong count of mods.** A Collection read as one mod puts every download on one mod. This already happens today and is no worse. → The Collection posts in the live tests stay.
- **The rename touches a great many files.** A missed reader would show an empty field, not an error. → The converter and the new models are added first, with tests that pin every old field to its new place. The sample-data test and the extras field-name test catch the published side.
- **The specs are behind the code.** Other open changes hold unarchived edits to the same spec. → This change's new specs state the format in full, and its edits to old requirements are complete copies, so the order of archiving does not matter.

## Migration Plan

1. If this change will be in soon, leave the version 34 re-read until then. Run now, it reads every post in full. Run after this change, it reads conflicts only.
2. Add the new models, the converter, the reverse converter and their tests. Nothing reads them yet.
3. Switch the saved store to schema 7 with conversion on load and the one-time copy of the old file.
4. Switch every reader of the saved answer to the new models, then the publishers, the site and the viewer. The old bundle is written through the reverse converter from this step on.
5. Rebuild the prompt from cluster definitions with every cluster in every call. Regenerate the golden prompt. At this point behaviour is the same as today, in the new format.
6. Add per-cluster freshness and partial calls, behind a per-cluster switch that says whether the cluster may be read alone. All start off.
7. Compare full instructions with asked-clusters-only instructions on conflicts-only calls, and keep the winner (decision 4).
8. Run the live tests both ways. Switch on partial reads cluster by cluster as each passes, `conflicts` first.
9. Release with the TriOS build that reads the new names.

Way back: restore `llm-extraction-cache.v6.json` and the previous build. The published repository keeps the old files in its history.

## Settled Questions

The first draft raised five questions. They were settled on November 9, 2026.

1. **File names.** The new format goes out under the existing names. No released TriOS reads `mod-catalog-details.json` or `mod-catalog-extras.json` yet. (Decision 12.)
2. **The update note in the site's files.** The list of every note is `saveCompat.updateNotes`. The one note for the current version is `saveCompat.latestUpdateNote`. (Decision 12.)
3. **`saveCompatible`.** Removed. Readers use `saveCompat.adding.answer`. (Decision 12.)
4. **`parentMod` on variants.** Not asked. The saved answers have 13 variants, and every one is on a post with exactly one main mod, so the parent is never in doubt. If a post with two main mods and a variant turns up, this can be added then.
5. **The copy limits.** Left as they are. They differ only because each was set when its feature was added. Nothing is wrong with them, and changing them would re-read those clusters for no gain.

## Open Questions

- Of the 90 add-ons that name a parent, 32 name one that is not spelled the same as any entry on their post. This was found while checking question 4 and has not been looked into. It may be spelling ("Nexerelin" against "Nexerelin 0.11"), or a mod from elsewhere that belongs in `requirements`. It does not block this change, but `parentMod` should be checked against the post's own entries when the nested answer is read.