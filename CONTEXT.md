# Starsector Mod Catalog

Collects what mod authors post about their Starsector mods on the forum, Discord and Nexus, and works out the one list of real mods behind those posts.

## Language

### What was scraped

**Source post**:
One thing a source published that might describe mods: a forum topic, a Discord announcement or thread, or a Nexus page. It can describe no mods, one mod, or several.
_Avoid_: Document, thread (when the source isn't the forum), topic (when the source isn't the forum)

**Opening run**:
The part of a source post that counts as the author's own words: the first post (or, on Discord, the first message), plus each one straight after it by the same author, stopping at the first reply by anyone else.
_Avoid_: First post (when the later posts are meant too)

**Mod index**:
The forum topic where the forum staff list released mods by category, each line naming a mod and linking to its forum topic.
_Avoid_: Index (on its own, since the bundle also has an `index`)

### What was worked out

**Listing**:
One mod as one source post describes it. Found either by fixed rules or by the LLM. A source post gives zero or more listings.
_Avoid_: Candidate, entry, record, ScrapedMod

**Mod**:
One real mod, formed by merging every listing that describes it. It has a catalog id.
_Avoid_: Canonical mod, merged mod, catalog entry

**Collection**:
A source post that holds two or more mods. It is not itself a mod, but if its name already had a catalog id, it keeps that id and gets a page that lists the mods it holds.
_Avoid_: Collection mod, mod pack (a mod pack is a mod)

**Add-on**:
Something on a source post that needs another mod from the same source post to work. It is not a mod of its own. It is listed on that other mod's page.
_Avoid_: Submod, plugin

**Variant**:
Another build of a mod on the same source post, such as a lite version. It is not a mod of its own. It is listed on that mod's page.
_Avoid_: Fork (a fork is a separate mod by someone else)

**Catalog id**:
A mod's permanent id in the catalog: the name its web address is built from. Once given, it never changes. It is kept in `mod-ids.json`, whose name is older than this term.
_Avoid_: Permanent id (the old term), slug, mod id (that is the game's own id)

**Mod file**:
The archive a mod's download gives: the zip, rar or 7z file a player puts in their `mods` folder. The read job reads `mod_info.json` and the Version Checker file out of it and keeps a few KB.
_Avoid_: Download (a download is the link, which may lead to a page rather than a file), archive (on its own), package

**Mod id**:
The `id` in a mod's `mod_info.json`: the name the game and TriOS know the mod by. A mod has at most one, and it is published only once it has been checked. In code and data it is `gameModId`, a name older than this term.
_Avoid_: Game mod id (the old term), mod_info id, internal id

### What others publish

**Third-party catalog**:
A list of mods in Starmodder's catalog format, published by someone else. A reader adds it in their own browser. Only that reader sees its mods. Starmodder does not check, store or approve it.
_Avoid_: Plug-in, outside source, feed (the release feed is `updates.xml`), repo

### What players add

**Account**:
One player signed in to Starmodder. An account can have Discord, GitHub and Google sign-ins linked to it. Each sign-in belongs to only one account. The account appears under a display name the player chooses. An account is different from an author. An author is someone credited by a mod, whether or not they have an account.
_Avoid_: User (too broad), profile

**Rating**:
An account's scores for the version of a mod the player used. The five criteria are Stability, Balance, Vanilla Friendliness, Fun and Polish. Each gets a score from 1 to 5, or N/A if it does not apply. There is no overall score. Each account has one rating per mod per version.
_Avoid_: Score (for the whole rating), stars, picture rating (use card fit for how well a picture suits a card)

**Balance**:
How a mod's ships, weapons and economy compare in power with the base game's.

**Vanilla Friendliness**:
How well a mod's look, lore and tone fit the base game. Power is rated under Balance.
_Avoid_: Vanilla-compatible (means compatibility with saves and other mods)

**Review**:
Short text a player adds to their rating. It is public only after approval.
_Avoid_: Comment

**Player code**:
A short code for an account in published data. The code is the same on every mod. It does not reveal the account or its display name.
_Avoid_: Hash, user id, anonymous id
