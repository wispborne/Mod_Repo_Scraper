## Why

Changing one rule in the LLM prompt makes every source post be read again. The saved answers cover about 1,900 posts, and one full read takes about 12 hours when calls run one at a time. The last five prompt version increases (30 to 34) all changed conflicts, a field filled for only 5.8% of mods. Each increase also caused the LLM to read every mod's name and version again. A name that changes between reads can cost a mod its permanent id (topic 12535).

The answer format has also grown one field at a time, and its names no longer agree with each other. `requires` and `needs` mean nearly the same thing. `link` is a number in one place and an address in another. `optional` is a list in one place and a yes/no in another. A TriOS release that changes the format is already planned, so the names can be fixed in the same release.

## What Changes

- The answer is divided into eleven **clusters** of fields. Each cluster has its own version number.
- A post is read again only for the clusters that are out of date. A changed conflicts rule re-reads conflicts and nothing else.
- Each post still gets **one call**. The call holds every cluster that is out of date for that post. A new or edited post gets all eleven, which is the same call as today. The one exception: when a call changes a post's number of mods, the post gets a second call with every cluster.
- A post whose saved answer has one mod can be asked about any single cluster. A post with two or more entries (a Collection, or a mod with add-ons or variants) always gets every cluster in one call, so answers never have to be matched to mods by name.
- Each prompt rule is written once. Each call's answer format and schema include only the requested clusters. A test decides whether a partial call sends all instructions or only the instructions for the requested clusters.
- **BREAKING** The answer format becomes nested objects with new names. The model's answer, the saved answers and the published files all use it.
  - `isMod` becomes `isRelease`. `isTool` becomes `types`, a list holding `mod`, `tool` or both.
  - `requires` (an add-on's parent) becomes `parentMod`.
  - `needs` and `optionalNeeds` become `requirements.required` and `requirements.optional`.
  - `saveCompatibility` and `canAdd` become `saveCompat.adding`. `removalCompatibility` and `canRemove` become `saveCompat.removing`. Each holds the author's words and the short answer together. `updateNotes` becomes `saveCompat.updateNotes`.
  - `version` and `changelog` move into `release`. `license` and `sourceCode` become `sourceCode.license` and `sourceCode.url`.
  - `descriptionAnchors` and `summary` move into `description`.
  - `image` becomes `imageUrl`. `changelog.link` becomes `changelog.url`.
  - Every `kind` becomes `type` (downloads, conflicts).
  - `aiUse.uses[].optional` becomes `isOptional`. A changelog entry's `text` becomes `quote`.
- The model names a download by `linkNumber` (was `link`). The links are still numbered from 1.
- Saved answers are converted to the new format once, when the file is loaded. No post is read again because of the renames.
- Answers saved under prompt version 33 are marked out of date for conflicts only. The pending version 34 re-read then takes about an hour and a half, not twelve.
- Checks between clusters run when the saved answer is read, rather than when it is saved. They remove a conflict that is also a requirement or that a changelog entry says was fixed. A removed conflict returns as soon as the other cluster changes.
- Saved bundle snapshots stay in the old format on disk. The comparison code converts them to the new format when reading them. This keeps the What changed page and topic histories from reporting the format change as a change to the data.
- **BREAKING** `mod-catalog-details.json` and `mod-catalog-extras.json` carry the new names, under the same file names. The extras file's `schemaVersion` goes to 2. The site's own files (`mods.json`, `mods/<id>.json`, `conflicts.json`) use the same names. No released TriOS reads these files yet, so no install breaks.
- `forum-data-bundle.json` keeps the old format. It is still written on every run and read by old TriOS installs, so it is written through a reverse converter from the new format to the old one.
- The site's yes/no field `saveCompatible` is removed. The badge and the filter read `saveCompat.adding.answer`.
- In the site's files and the extras file, the one update note for the mod's current version is `saveCompat.latestUpdateNote`.

## Capabilities

### New Capabilities

- `llm-extraction-clusters`: the clusters, their versions, which clusters a call holds, how a post with no mods, one mod or several is handled, and where checks between clusters run.
- `llm-answer-format`: the nested answer format and its names, the rules for naming fields, how old saved answers are converted, and how old snapshots are read.

### Modified Capabilities

- `qb-llm-client`: each cluster's saved answer is checked separately to see whether it is out of date. Answers in the old format are converted and kept.
- `qb-llm-post-extraction`: coverage is decided per cluster, and the requirements that name fields use the new names.
- `catalog-extras-file`: the record's fields are renamed and `schemaVersion` goes to 2.
- `ai-use-extraction`: the `optional` flag on an AI use becomes `isOptional`.

## Impact

- **LLM code** (`lib/bot/scraper/qb/llm/`): `prompt.dart` is rebuilt from cluster definitions. `post_extractor.dart` chooses the clusters for each call, reads partial answers and joins them to the saved answer. `extraction_store.dart` saves the new format with a record per cluster, and converts old entries.
- **Models** (`lib/bot/scraper/qb/models/post_extraction.dart` and its generated mapper): new nested models replace `LlmMod` and `LlmExtras`.
- **Readers of the saved answer**: `lib/catalog/` (`catalog_inputs`, `fact_choice`, `source_post_listings`, `download_key`, `id_linking`), `lib/site/` (`public_data_builder`, `release_detector`, `catalog_extras`, the public models), `post_guide_check.dart`, `guessed_release_file.dart`, `lib/viewer/` (`api`, `bundle_views`, `working_bundle`, `mod_views`, `post_views`).
- **Site** (`site/`): `filter_set.js`, `search.js`, `lib.js`, `views/browse.js`, `views/mod.js`, `views/home.js`, `views/favorites.js`, `views/reports.js`, the sample data and the search fixture.
- **Viewer** (`web/`): `post_parts.js`, `diff_parts.js`, `diff_words.js`, `mod_words.js`, `views/mod.js`, `views/changes.js`, `views/post_history.js`.
- **Tests**: the golden forum prompt, the extractor tests, the live-model tests (now run both with all clusters and with one cluster alone), the sample-data test, the extras field-name test.
- **TriOS** (another repository): it has to read the new names in the details and extras files. This change ships with that TriOS release.
- **Old TriOS installs**: not affected. They read `ModRepo.json`, which this change does not touch, and `forum-data-bundle.json`, which keeps the old format through the reverse converter.
- **Publisher** (`lib/bot/scraper/qb/bundle_publisher.dart`): `writeLocal` writes the old bundle through the reverse converter.
- **Cost**: no full re-read. The first run after the switch re-reads conflicts for the posts still on version 33.
- **Docs**: `CLAUDE.md` (the LLM sections and the field names throughout), `test/llm_live/README.md`.
