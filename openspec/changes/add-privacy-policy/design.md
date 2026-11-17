## Context

The "How to install mods" guide already has the parts a static policy page needs: its words live once in `site/`, the script fetches them, and the builder writes a real `index.html` in its own folder so the page has an address a search engine (or a Discord reviewer) can read without running the script.

## Goals / Non-Goals

**Goals:**
- A privacy policy at a stable address, `https://starmodder.wispborne.com/privacy/`.
- Every statement in it true of the code today.

**Non-Goals:**
- Deleting saved LLM answers for threads that have gone away. The policy says they stay until someone asks.
- A cookie banner. The site sets no cookies.

## Decisions

- **One builder for both text pages.** `buildGuidePageHtml` becomes `buildTextPageHtml`, given a `TextPage` (folder, words file, title, description). The guide and the policy are two `TextPage`s, and the builder, sitemap and publish loop over `textPages`. A second copy of the guide's builder would drift.
- **No popup for the policy.** The guide opens in a box from the top bar; the policy is read rarely and only needs its page.
- **Written in the first person.** The site is one person's project and the About page already speaks as Wisp. The contacts are the ones the takedown box gives, so there is one way to reach Wisp.
- **Exact about Discord.** The policy says the app reads up to 100 messages of each thread but keeps only the author's opening run, that posts go only to a model on Wisp's own computer (the user confirmed production has no cloud fallback), what is published, and that older game versions' channels are not read on every run, so their saved copy stays until someone asks.

## Risks / Trade-offs

- [The policy goes out of date when the code changes] → The design names the facts it rests on; a change to Discord reading, the LLM endpoint or what is published must update `site/privacy.html` too. CLAUDE.md says so.
- [A cloud fallback is switched on later] → The policy would then be wrong. CLAUDE.md notes that turning on `llm_fallback_*` for Discord posts needs the policy changed first.
