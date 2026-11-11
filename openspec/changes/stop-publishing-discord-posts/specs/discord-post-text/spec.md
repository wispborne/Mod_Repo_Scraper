## ADDED Requirements

### Requirement: A Discord post's text is not published
No published file SHALL carry the text of a Discord post. This covers `mod-catalog.json`, `ModRepo.json`, `mod-catalog-extras.json`, `mod-catalog-details.json` and every file of the public website: each mod's `mods/<id>.json`, its `mods/<id>/index.html` and the sample data. What MAY still be published from a Discord post: the mod's summary (the first two lines, or the first usable paragraph, as `summaryOfDiscordPost` picks it), the quotes the LLM copies out of the post (changelog entries, save answers, conflicts, AI-use statements), the thread title, the author's name, picture links, download links and the link to the thread.

#### Scenario: A Discord-only mod
- **WHEN** a mod's only source is a Discord thread
- **THEN** its `description` in `mod-catalog.json` and `ModRepo.json` is left out, its page has no description of the author's own (the AI paragraph is shown, or "no description" when AI summaries are off), and its summary is still the post's opening lines

#### Scenario: A mod on the forum and on Discord
- **WHEN** a mod has a forum post and a Discord thread
- **THEN** its page shows the forum post and no "Discord post" section, and "On this page" has no "Discord post" entry

#### Scenario: A Discord cache saved before this change
- **WHEN** `discord_cache.json` still holds each mod's post text in `description`
- **THEN** a merge and a catalog build read it without that text, so nothing they write carries it

### Requirement: Only the latest copy of a Discord post is kept on disk
The system SHALL keep a Discord post's text in `discord-posts.json` only, which each successful Discord scrape replaces. The Discord reader SHALL NOT put the post's text in a mod's `description`, so `discord_cache.json`, `merge-debug.json` and merge snapshots do not hold it. A run's log SHALL name a Discord message by its id, never by its text. Only the newest merge snapshot SHALL be kept.

#### Scenario: The reader reads a thread
- **WHEN** the Discord reader turns a thread into a mod
- **THEN** the mod has the first two lines as its summary and no description, and the log line says "Parsing message <id>"

#### Scenario: A second merge
- **WHEN** a merge saves a snapshot while an older one is on disk
- **THEN** the older snapshot is deleted
