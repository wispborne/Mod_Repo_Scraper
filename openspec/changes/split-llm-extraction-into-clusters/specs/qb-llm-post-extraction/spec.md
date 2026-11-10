## MODIFIED Requirements

### Requirement: Every stored post is covered by the LLM

When the feature is enabled, the system SHALL ensure that every topic held in the mods index either already has fresh LLM output for every cluster that applies to it or is sent to the LLM during the run — regardless of whether that topic was scraped in this run. Coverage SHALL be decided by the extraction store's freshness check for each cluster (the post content, the shared prompt version and that cluster's version), not by whether the scraper happened to fetch the topic. A topic whose stored output is fresh for every cluster SHALL be served from the store without a live call. A topic with some clusters out of date SHALL get one call, as `llm-extraction-clusters` describes. The post content sent SHALL include spoiler-box contents (which the regex link extractor drops).

The system SHALL supply each topic's rule-based download candidates alongside the post, taking them from the resolver's cache for topics that were not scraped this run.

#### Scenario: A topic scraped in an earlier run is picked up

- **WHEN** the feature is enabled and the store holds a topic that has never been sent to the LLM, and that topic is not scraped this run (for example because the incremental scope found it unchanged)
- **THEN** that topic's stored post is sent to the LLM during this run and its output is written to the store and the bundle

#### Scenario: A topic scraped this run is not paid for twice

- **WHEN** a topic is scraped this run and its post is sent to the LLM as part of the run's coverage
- **THEN** the topic SHALL result in exactly one live LLM call, not one per visit

#### Scenario: An unchanged, already-extracted topic costs nothing

- **WHEN** a topic's stored LLM output is fresh for the current post content and every prompt version
- **THEN** the topic SHALL be served from the store with no live LLM call

#### Scenario: A changed post is re-extracted

- **WHEN** a topic's post content changed since its LLM output was stored, or the shared prompt version changed
- **THEN** the topic SHALL be sent to the LLM again for every cluster and its stored output replaced

#### Scenario: One cluster's rules changed

- **WHEN** one cluster's version changed and a topic's post content did not
- **THEN** the topic SHALL be sent to the LLM for that cluster, and its stored output for the other clusters SHALL be kept, unless the topic has two or more entries

### Requirement: Downloads are a list, combined with the rules in one call
The system SHALL, in the call that asks for the `mods` cluster, ask the LLM to produce the thread's downloads grouped under the mod each belongs to. It SHALL give the links found by the rule-based resolver (as their original post URLs) to the LLM inside that call, so the LLM can confirm them, add ones the rules missed (including links inside spoiler boxes or on unknown hosts), and drop any that are not the mod's download — in one pass, with no separate follow-up call. Each post link in the prompt's list SHALL carry a number, counted from 1, and the LLM SHALL name a download by that number as `linkNumber` rather than copying its URL and link text. Only a download whose URL is not in that list (such as an address written out in the post text) SHALL be given as a copied `url`. Each download the system keeps SHALL carry the raw post URL, the link's text as the post wrote it (taken from the list, or empty when the link had none), and a `type` of `direct`, `mirror`, or `trios`. The system SHALL then run each kept link through the existing download resolver, so every stored download also carries the resolved direct URL, filename, and requires-manual-step flag. The LLM SHALL NOT make up or resolve a URL. This grouped result SHALL be written into the thread's `llm` output and SHALL NOT overwrite the rule-based `assumedDownloads` list.

#### Scenario: Link the rules missed
- **WHEN** the rules find no download but the LLM finds a grounded one (e.g. inside a spoiler or on an unknown host)
- **THEN** the LLM's download is added under its mod in the `llm` output, and is run through the resolver for its resolved URL and filename

#### Scenario: A mod offers a mirror
- **WHEN** a post offers the same file on two hosts
- **THEN** both links appear under that mod, one with `type` `direct` and the mirror with `type` `mirror`

#### Scenario: Install-with-TriOS link
- **WHEN** a post offers an "Install with TriOS" link alongside a plain download for the same mod
- **THEN** both appear under that mod, the TriOS link with `type` `trios` and the plain download with `type` `direct`

#### Scenario: A link that is not a download is dropped
- **WHEN** the rules flagged a link as a download but the LLM, seeing the whole post, judges it is not the mod's download
- **THEN** that link SHALL NOT appear in the `llm` output — decided in the single call, with no extra request

#### Scenario: Rule-based list stays unchanged
- **WHEN** the LLM produces its grouped download result for a thread
- **THEN** the thread's `assumedDownloads` entry SHALL still contain the rule-based candidates, unchanged

#### Scenario: A download named by its number
- **WHEN** the LLM names a download by the `linkNumber` of a link in the prompt's list
- **THEN** the stored download carries that link's URL and that link's text from the post

#### Scenario: A number that is not in the list
- **WHEN** the LLM names a download by a `linkNumber` the list does not have
- **THEN** that download is dropped and the drop is logged with the topic id and the number

#### Scenario: An address written out in the post
- **WHEN** a download's address appears in the post text but not in the list of links, and the LLM copies the address
- **THEN** the download is kept with that address and an empty link text, after the usual check that the address is in the post

### Requirement: The LLM output is a list of mods for the thread
When the feature is enabled, the system SHALL shape a thread's LLM output as a `mods` list, always — one entry for a single-mod thread, and one entry per mod when a thread carries several mods or a main mod with add-ons. Each mod SHALL carry: a `name`; a `role` of `main`, `addon`, `separate`, or `variant`; a `parentMod` naming the mod an add-on needs (else null); a `types` list; its grouped `downloads`; and the mod's other facts in the objects that `llm-answer-format` names (`release`, `saveCompat`, `requirements`, `conflicts`, `aiUse`, `sourceCode`, `supportLinks`, `description`, and `nicknames` and `imageUrl`). A thread that produced no LLM output SHALL have no `llm` field.

#### Scenario: Single-mod thread
- **WHEN** a thread describes exactly one mod
- **THEN** the `mods` list SHALL contain exactly one entry, with `role` `main`, holding that mod's downloads and facts

#### Scenario: Thread with a main mod and an add-on
- **WHEN** a thread offers a main mod and a separate optional add-on that needs it
- **THEN** the `mods` list SHALL contain two entries: the main mod (`role` `main`) and the add-on (`role` `addon`, `parentMod` set to the main mod's name), each with its own downloads

#### Scenario: Only mods downloadable from this thread are included
- **WHEN** a post mentions another mod that is only recommended, linked as a successor, or required but hosted elsewhere (for example a post that links to a successor mod and recommends a separate tool)
- **THEN** that other mod SHALL NOT be a `mods` entry; only mods actually downloadable from this thread SHALL be listed

#### Scenario: Each mod owns its own facts
- **WHEN** a thread carries two mods with different versions
- **THEN** each `mods` entry SHALL carry its own `release.version` and other facts, not a single set shared across the thread

### Requirement: Each mod may carry its own post image
The system SHALL let each mod in the `mods` list carry an optional `imageUrl`: a picture from the post that clearly belongs to that mod, stored in the same `ext:<url>` form as the thread's `thumbnailPath`. The system SHALL offer the post's images (URL and alt text) to the LLM, excluding badges and spinners, and SHALL ask it to pick an image only when one clearly belongs to a specific mod — most useful when a thread carries several mods or a main mod plus add-ons. The system SHALL ground the chosen image against the post's real images: an `imageUrl` that is not one of the post's images SHALL be dropped, and the stored value SHALL be the exact scraped URL, not the model's copy. A mod with no tied image SHALL have no `imageUrl` field. An image alone SHALL NOT keep an otherwise-empty mod.

#### Scenario: A per-mod image the post shows is kept
- **WHEN** a thread with more than one mod shows a picture next to one mod, and the model picks that image
- **THEN** that mod's `imageUrl` SHALL hold the post's image URL in `ext:<url>` form, and the other mods SHALL be unaffected

#### Scenario: An invented image is dropped
- **WHEN** the model returns an `imageUrl` that is not among the post's images
- **THEN** that mod SHALL have no `imageUrl`

#### Scenario: A badge is not a mod image
- **WHEN** the post's only images are badges or spinners (for example a shields.io license badge)
- **THEN** no mod SHALL be given an `imageUrl`, because badges are not offered to the model or grounded as mod pictures

### Requirement: Each mod copies the post's save-compatibility text
The system SHALL, for each mod, copy word-for-word the post's own statements about saves into `saveCompat`, keeping three questions apart: whether the mod can be added to a game in progress (`adding`), whether it can be removed from one (`removing`), and whether a save made with an older version survives updating (`updateNotes`, one note per statement, each with the release it was written for when the post ties it to one). `adding` and `removing` SHALL each hold the copied words as `quote` with a short `answer` of `yes`, `no` or `depends`. The system SHALL NOT summarize, paraphrase, or decide save compatibility itself. It SHALL ground the copied text against the post: text that cannot be found in the post SHALL be dropped, and its short answer with it. The same words SHALL NOT be stored under two of the three questions. A mod SHALL have no `saveCompat` when the post answers none of them.

#### Scenario: The post states save compatibility
- **WHEN** a post says the mod is save compatible (or that it needs a new game)
- **THEN** that mod's `saveCompat.adding.quote` SHALL hold the post's wording copied word-for-word

#### Scenario: The post says nothing about saves
- **WHEN** a post does not state whether the mod can be added to, removed from or updated in an existing save
- **THEN** that mod SHALL have no `saveCompat`

#### Scenario: Save-compatibility text not in the post is dropped
- **WHEN** the model returns save-compatibility text that is not found in the post
- **THEN** that mod SHALL have no entry for that question

#### Scenario: A note about one release
- **WHEN** a post says "Minor patch v1.0.1 is out. It is save-compatible."
- **THEN** `saveCompat.updateNotes` SHALL hold a note with `version` `1.0.1`, the quoted words and `answer` `yes`, and `saveCompat.adding` SHALL NOT hold those words

### Requirement: Each mod carries a link to where its code is kept
The system SHALL, for each mod, capture the link the post gives to where the mod's code is kept — a GitHub, GitLab, Bitbucket or similar repository page — as `sourceCode.url`, beside the license the post states as `sourceCode.license`. It SHALL ground the link against the post, counting it as stated when either the post spells the link out or the post links something inside that repository on a known code-hosting site (a raw file, a release, a page of the code); in the second case the repository SHALL be taken from the post's own link, keeping the post's spelling, and the returned link SHALL be used only to decide which repository is meant. A link naming a different owner or repository than the post shows, a link to an owner's page rather than a repository, and a link to a file to download (a release asset, a source archive, or any zip/7z/rar/jar/tgz/gz) SHALL all be dropped. A mod SHALL have no `sourceCode.url` when the post links no repository, and no `sourceCode` at all when the post also states no license.

#### Scenario: The post links a repository
- **WHEN** a post links the mod's GitHub repository
- **THEN** that mod's `sourceCode.url` SHALL hold that link

#### Scenario: The post only links a file inside the repository
- **WHEN** a post links a zip held in the mod's repository but never the repository's own page
- **THEN** that mod's `sourceCode.url` SHALL hold that repository, spelled as the post's link spells it

#### Scenario: A different repository is dropped
- **WHEN** the model returns a repository that neither appears in the post nor matches one the post links inside
- **THEN** that mod SHALL have no `sourceCode.url`

#### Scenario: An owner's page is not a repository
- **WHEN** the model returns a link naming only an owner, with no repository
- **THEN** that mod SHALL have no `sourceCode.url`

#### Scenario: A release file is not the source code
- **WHEN** the model returns a release file or archive as the source code
- **THEN** that mod SHALL have no `sourceCode.url`, and the link SHALL still be usable as a download

#### Scenario: A license with no repository
- **WHEN** a post states a license and links no repository
- **THEN** that mod's `sourceCode` SHALL hold `license` and no `url`
