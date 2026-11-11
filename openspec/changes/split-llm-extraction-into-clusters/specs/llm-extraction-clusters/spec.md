## ADDED Requirements

### Requirement: The answer is divided into clusters
The system SHALL divide the extracted info it asks the LLM for into these clusters: `mods` (`isRelease`, and each mod's `name`, `role`, `parentMod`, `types` and `downloads`), `nicknames`, `image`, `release`, `saveCompat`, `requirements`, `conflicts`, `aiUse`, `sourceCode`, `supportLinks` and `description`. Every field of the answer SHALL belong to exactly one cluster.

#### Scenario: Every field has a cluster
- **WHEN** the list of answer fields is compared with the cluster definitions
- **THEN** each field is in one cluster and no field is in two

### Requirement: Each cluster has its own version
Each cluster SHALL have its own version number. The parts of the prompt that every call shares (the opening, the hard rules and the format of the user message) SHALL have a shared version. Discord threads SHALL have a separate shared version. Raising one cluster's version SHALL make only that cluster out of date. Raising a shared version SHALL make every cluster out of date for the posts it covers.

#### Scenario: A conflicts rule changes
- **WHEN** the `conflicts` cluster's version is raised and nothing else changes
- **THEN** every saved post's `conflicts` is out of date and every other cluster's saved answer is still fresh

#### Scenario: A shared rule changes
- **WHEN** the forum shared version is raised
- **THEN** every cluster of every forum topic is out of date, and Discord threads are not affected

### Requirement: A cluster is fresh or out of date on its own
A cluster's saved answer for a post SHALL be fresh only when the post's fingerprint matches, the saved shared version matches, and the saved version for that cluster matches. The post's fingerprint SHALL be worked out from the user message alone, with no version number or field list in it. The `description` cluster SHALL also be out of date when the summaries switch differs from the one it was read with. A cluster that has never been read for a post SHALL be out of date. On a post whose saved answer has no mods, every cluster other than `mods` SHALL NOT apply: it SHALL NOT be out of date and SHALL NOT be counted as still to read.

#### Scenario: The post was edited
- **WHEN** a post's fingerprint differs from the saved one
- **THEN** every cluster is out of date for that post

#### Scenario: Summaries are switched on
- **WHEN** summaries were off when a post was read and are on now
- **THEN** only `description` is out of date for that post

#### Scenario: A post with no mods
- **WHEN** a post's saved answer has no mods and the `conflicts` version is raised
- **THEN** the post's `conflicts` does not apply, and the post is not counted as still to read

### Requirement: One call per post holds every out-of-date cluster
For each post with at least one out-of-date cluster, the system SHALL make one call requesting only those clusters, subject to the exceptions below. The system SHALL make no call for a post whose clusters are all fresh or do not apply.

#### Scenario: A new post
- **WHEN** a post has no saved answer
- **THEN** one call asks for all eleven clusters

#### Scenario: One cluster is out of date on a one-mod post
- **WHEN** a post's saved answer has one mod and only `conflicts` is out of date
- **THEN** one call asks for `conflicts` only, and the saved answers of the other clusters are kept as they are

#### Scenario: Nothing is out of date
- **WHEN** every cluster of a post is fresh
- **THEN** no call is made for that post

### Requirement: A post with no mods is only asked about its mods
When a post's saved answer has no mods, the system SHALL NOT call the LLM for any cluster other than `mods`.

#### Scenario: A question thread
- **WHEN** a post's saved answer has no mods and the `conflicts` version is raised
- **THEN** no call is made for that post

#### Scenario: The mods cluster changes
- **WHEN** a post's saved answer has no mods and the `mods` version is raised
- **THEN** one call asks for `mods` only

### Requirement: A post with two or more entries is always read in full
When a post's saved answer has two or more entries (a Collection, or a mod with add-ons or variants) and any cluster is out of date, the system SHALL make one call that asks for all eleven clusters. The system SHALL NOT attach a partial answer to a post with more than one entry.

#### Scenario: A Collection and a conflicts change
- **WHEN** a post's saved answer has four main mods and the `conflicts` version is raised
- **THEN** one call asks for all eleven clusters and the whole saved answer is replaced

### Requirement: A changed number of mods leads to a full read
After a call that asked for `mods` but not for every cluster, the system SHALL count the mods the model named, before any mod is dropped for having nothing in it, and compare that count with the number of entries in the saved answer. When the numbers differ, the system SHALL make a second call for that post that asks for all eleven clusters. When the post still has exactly one mod, the system SHALL keep the other clusters' saved answers, even if the mod's name changed. When the second call cannot be made or fails, the system SHALL save nothing from the first call, and `mods` SHALL stay out of date.

#### Scenario: One mod becomes two
- **WHEN** a `mods`-only call on a one-mod post returns two entries
- **THEN** a second call asks for all eleven clusters, and no saved answer from before is attached to either entry

#### Scenario: The name changes and the count does not
- **WHEN** a `mods`-only call on a one-mod post returns one mod under a different name
- **THEN** no second call is made, and the saved answers of the other clusters stay with that mod

#### Scenario: A mod with no download on a post with no mods
- **WHEN** a `mods`-only call on a post with no saved mods names one mod with no download
- **THEN** a second call asks for all eleven clusters

#### Scenario: The second call cannot run
- **WHEN** a `mods`-only call returns two entries on a one-mod post and the run has no calls left
- **THEN** the saved answer stays as it was, and the next run reads the post in full

### Requirement: Which mods are kept is decided once every cluster is in
The system SHALL drop a mod that has no download and no other extracted info only after every cluster of the call is in: on the new answer merged with the saved answers of the other clusters, or on the answer of a call that asked for every cluster. A `mods`-only answer SHALL NOT be checked on its own.

#### Scenario: A one-mod post whose mod has no downloads
- **WHEN** a post's saved mod has no downloads but has a version, and a `mods`-only call returns that mod with no downloads
- **THEN** the mod is kept, because the merged answer has its saved version, and no second call is made

### Requirement: Each rule is written once
The prompt for a call SHALL be put together from the cluster definitions. Its answer template and answer schema SHALL hold only the clusters the call asks for. A call that asks for every cluster SHALL produce the full prompt. No rule's wording SHALL exist in two places in the code. The reader SHALL keep only the fields of the clusters it asked for, and SHALL ignore any other field in the answer.

A partial call SHALL send guidance for every cluster by default. In that format, the answer template SHALL come after all the guidance, so every call starts with the same text whatever clusters it asks for. A partial call SHALL instead send guidance only for the requested clusters if a comparison on the live-test posts shows that conflicts-only answers using that guidance are closer to the full answers, or equally close and faster. When only the requested clusters' guidance is sent, any rule that refers to a field in another cluster SHALL be in the shared part of the prompt, and every call SHALL include it.

#### Scenario: A partial answer template
- **WHEN** a call asks for `conflicts` only
- **THEN** the answer template and the schema hold `conflicts` and no other cluster's fields

#### Scenario: Two calls with full guidance
- **WHEN** guidance for every cluster is sent, and one call asks for `conflicts` while another asks for `release`
- **THEN** both prompts are the same up to the answer template

#### Scenario: A rule about two clusters
- **WHEN** only the asked clusters' guidance is sent and a call asks for `conflicts` only
- **THEN** the call still holds the rule that a mod in `requirements` is not a conflict

#### Scenario: The answer template of a partial call
- **WHEN** a call does not ask for `mods`
- **THEN** the answer is one object holding only the asked clusters' fields, with no `mods` list

#### Scenario: An answer with fields nobody asked for
- **WHEN** a call asks for `conflicts` only and the answer also holds `requirements`
- **THEN** the `requirements` in the answer are ignored, and the saved `requirements` stay as they were

### Requirement: Checks between clusters run when the answer is read
A check that uses only one cluster SHALL run when the answer arrives, before it is saved. A check that compares two clusters SHALL run when the saved answer is read. It SHALL NOT change the saved answer. The checks that compare clusters drop a conflict whose mod is in `requirements`, a conflict that the mod's own changelog entries say was fixed, and a nickname, requirement or conflict that is the mod's own `name`.

#### Scenario: A conflict that is also a requirement
- **WHEN** a mod's saved `conflicts` names MagicLib and its saved `requirements.required` names MagicLib
- **THEN** readers of the answer see no conflict with MagicLib, and the saved `conflicts` still holds it

#### Scenario: The requirement goes away
- **WHEN** a later read of `requirements` no longer names MagicLib
- **THEN** readers see the conflict with MagicLib again, with no call for `conflicts`

#### Scenario: The mod is renamed
- **WHEN** a mod's saved `nicknames` holds "IndEvo" and a later read of `mods` renames the mod "IndEvo"
- **THEN** readers no longer see "IndEvo" as a nickname, and the saved `nicknames` still holds it

### Requirement: A cluster may be read alone only once it is allowed to
Each cluster SHALL carry a switch saying whether it may be asked for without the others. While the switch is off, a post with that cluster out of date SHALL be read in full.

#### Scenario: A cluster not yet allowed
- **WHEN** `release` is out of date on a one-mod post and `release` is not allowed to be read alone
- **THEN** one call asks for all eleven clusters

### Requirement: Calls asking for the same clusters run together
The coverage pass SHALL group posts by the set of clusters each call will ask for, and SHALL start every call of one group before starting a call of the next. Inside a group, "Run LLM: Only changed" SHALL read forum topics before Discord threads, and "Run LLM: All" SHALL read the post with the oldest saved answer first. Reads started during a scrape SHALL NOT be reordered.

#### Scenario: A conflicts change
- **WHEN** a run re-reads `conflicts` on one-mod posts and all clusters on multi-entry posts
- **THEN** all the `conflicts`-only calls run as one group, and all the full calls as another

#### Scenario: Run LLM: All
- **WHEN** "Run LLM: All" runs with `llm_max_topics` below the number of one-mod posts
- **THEN** every call asks for all eleven clusters, posts are read oldest first, and the next run continues with the next oldest, whether they have one mod or several

### Requirement: The call limit and the report
`llm_max_topics` SHALL keep counting calls. At the end of an LLM run the report SHALL say, for each cluster, how many posts were read for it.

#### Scenario: A conflicts-only pass
- **WHEN** a run re-reads `conflicts` on 1,500 one-mod posts and all clusters on 98 multi-entry posts
- **THEN** the report shows 1,598 posts read for `conflicts` and 98 for each other cluster
