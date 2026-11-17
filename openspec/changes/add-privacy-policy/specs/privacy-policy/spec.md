## ADDED Requirements

### Requirement: The site has a privacy policy page
Starmodder SHALL have a privacy policy at `privacy/`. Its words SHALL be written once, in `site/privacy.html`. The site's script SHALL show them at `privacy/` and at `#/privacy`. Every site build SHALL write `privacy/index.html` from the site's own `index.html`, with the policy's title and description in the head and its words in the body, so the page can be read without running the script. The page SHALL be in `sitemap.xml`, and a publish SHALL copy it.

#### Scenario: Opened from its address
- **WHEN** a reader opens `https://starmodder.wispborne.com/privacy/`
- **THEN** the page shows the policy under the heading "Privacy policy"

#### Scenario: Read without the script
- **WHEN** a program fetches `privacy/index.html` and runs no script
- **THEN** the policy's words are in the page's body

#### Scenario: Built and published
- **WHEN** the site is built and published
- **THEN** `privacy/index.html` is in the outputs, in the sitemap and in the published repository

### Requirement: The policy is linked from the site
The footer on every page and the About page SHALL link to the privacy policy.

#### Scenario: Footer
- **WHEN** any page is shown
- **THEN** the footer has a "Privacy" link to `privacy/`

### Requirement: The policy says what the code does
The policy SHALL name the Discord app "Starmodder Catalog" and SHALL say, in plain words: what is collected from the forum, Discord and Nexus Mods; that Discord posts are read only by a model on Wisp's own computer and never used to train AI; what is published and where (the site and the public GitHub repository, whose history keeps old versions); how long the saved copies are kept; that the site sets no cookies and runs no analytics or ads, and that settings and favorites stay in the reader's browser; how to opt out with the 🕸️ reaction or by asking Wisp; how to ask for deletion; and the date it was last changed.

#### Scenario: Asking for deletion
- **WHEN** an author reads the policy to find out how to have their data removed
- **THEN** it gives the 🕸️ reaction and Wisp's forum and Discord contacts

### Requirement: The policy says AI wrote it
The policy SHALL open with the same warning as the changelog page, saying that AI wrote it. The warning SHALL be part of the policy's words, so it is on the page with and without the script.

#### Scenario: Opening the policy
- **WHEN** a reader opens the privacy policy
- **THEN** the first thing under the heading is the warning that AI wrote it
