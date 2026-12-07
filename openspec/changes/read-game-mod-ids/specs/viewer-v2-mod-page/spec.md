## ADDED Requirements

### Requirement: Mod file section
The mod page SHALL show a Mod file section after "What Starmodder shows". It SHALL show the mod's status, its published mod id and what checked it, the file read (address, host, size, read in part or whole, when read and when last tried), how the file was found (directly, through a TriOS link, by a fixed rule, or by the LLM's pick), why it was last read (never read, post changed, download address changed, reader updated, tried again, or picked by you), each `mod_info.json` found (path, id, name, version, game version, dependencies), with skipped ones greyed out and their reason, the Version Checker file's master address and forum topic, the TriOS link's id when there is one, and the reason when the file went to review or could not be read. When the last try failed after a good read, it SHALL show the failure and say the id still comes from the read on its date. When the file was found by the LLM's pick, it SHALL show the page, the links the model was offered, its pick and which model answered, behind a fold. When a hand entry differs from the checked id, it SHALL show both. It SHALL list the mod's last five good reads (when, the file's name and size, the mod ids found), newest first, with a read whose ids differ from the one after it marked; with one read or none, the list SHALL NOT be drawn. While the manager is on it SHALL offer the fixes from the Mod files page, "Read mod file again", and "Ask again" where the LLM was asked. A mod with no file read SHALL say so in one line and still offer "Enter id…".

#### Scenario: A matched mod
- **WHEN** the user opens Adversary's mod page
- **THEN** the Mod file section shows `adversary`, "Checked by name", the GitHub zip it came from, and when it was read

#### Scenario: Nothing read
- **WHEN** the user opens the page of a mod whose only download is on Patreon
- **THEN** the section says the file could not be read and why, and offers "Enter id…"

#### Scenario: A failed read after a good one
- **WHEN** a mod's last try got status 503 after a good read on 1 December
- **THEN** the section shows the 503 and says the id still comes from the 1 December read

#### Scenario: A file found by the LLM
- **WHEN** a mod's file was found by the LLM's pick
- **THEN** the section says so, and the fold shows the page, the numbered links, the pick and the model

#### Scenario: A mod whose id changed
- **WHEN** a mod's reads list `foo_core` on 6 December and `foo` on 1 December
- **THEN** the section lists both reads, newest first, with the 6 December read marked as a changed id
