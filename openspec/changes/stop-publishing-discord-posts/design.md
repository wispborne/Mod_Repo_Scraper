## Context

The Discord reader stored each thread's opening message in `ScrapedMod.description`. That field went into the merge, so it reached `ModRepo.json`, `mod-catalog.json`, `merge-debug.json` and every merge snapshot. The site also read `discord-posts.json` itself and published the post as `discordPostHtml`, which `mod-catalog-extras.json` copied for TriOS. Discord's Developer Terms 5(b) forbid this kind of sharing, and Discord refused the bot's Message Content request.

## Goals / Non-Goals

**Goals:**
- No published file carries a Discord post's text.
- The only copy on disk is the latest one, in `discord-posts.json`.

**Non-Goals:**
- Not publishing the summary or the LLM's quotes. These stay for now; the user chose to drop only the post.
- Rewriting the published repository's git history.
- Changing how the LLM reads Discord threads. It still reads `discord-posts.json`.

## Decisions

- **Drop the text where it enters, not where it leaves.** The reader sets `description` to null, and `withoutDiscordPost` cleans mods read from an older `discord_cache.json`. It runs in two places: `ModRepoService._merge` (for `ModRepo.json`) and `CatalogInputs.read` (for every catalog build, including QB jobs that read the cache without the merge). Filtering at each output instead would need a check in four writers and in the snapshot store, and missing one would leak.
  - Because the merge's description can no longer be Discord's, the site builder publishes it as before: when a mod is also on Nexus, that page's description still shows.
- **Keep the summary.** The site's summary fallback and TriOS both use the first two lines. They are a short excerpt, and the user asked to drop only the post.
- **One merge snapshot, no setting.** The user chose this over cleaning Discord text out of each snapshot. A setting would let the history come back, so the key is removed. A config file that still sets it gets the usual "unrecognized key" warning. The store's `mergesToKeep` parameter stays, defaulting to 1, so tests can still save several.
- **Log by message id.** The reader logged each post's first line, and run logs are kept (100 runs).

## Risks / Trade-offs

- [TriOS shows no description for Discord-only mods] → TriOS still has the summary and the AI paragraph from the catalog extras. This can be revisited if authors opt in.
- [What changed (Mods) and Catalog explorer lose their history] → Accepted by the user. Bundle snapshots, which hold no post text, still give the Facts tab its history.
- [Old copies stay in git history on GitHub] → Out of scope; rewriting a public repository's history needs its own decision.
- [This may not be enough for Discord's review] → The proposal says so. Opt-in through @mentions is the next step if it is not.

## Migration Plan

1. Deploy. The first Discord scrape writes `discord_cache.json` without descriptions; until then the cache is cleaned as it is read.
2. Remove `modrepo_merges_to_keep` from the server's `config.properties`.
3. The first merge with debug data deletes the older merge snapshots.
4. The next publish sends `mod-catalog.json`, `ModRepo.json`, `mod-catalog-extras.json` and the site without the post's text.
