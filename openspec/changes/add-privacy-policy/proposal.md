## Why

Section 5(a) of Discord's Developer Terms requires an app to publish a privacy policy that says what it collects, how it uses and shares it, and how people can ask for it to be deleted, and to link it from the Developer Portal. The Discord app has none, which is the clearest gap left after Discord refused its Message Content request. The app is also named "Starsector-Mod-Scraper", and the policy forbids scraping, so the name works against the review.

## What Changes

- Starmodder gets a privacy policy page at `privacy/`, built the same way as the "How to install mods" page: the words are written once in `site/privacy.html`, the site's script shows them at `#/privacy` and `privacy/`, and the builder writes `privacy/index.html` with the words in its body for search engines and for Discord's reviewers. It is in the sitemap and the publish copies it.
- The footer and the About page link to it.
- The policy names the Discord app **Starmodder Catalog**. Renaming the app and adding the policy's address are done by hand in the Discord Developer Portal; no code uses the app's name.
- The Discord reader stops writing post text and other people's usernames into run logs at the 🕸️ opt-out check. It now logs message ids and a count, as `stop-publishing-discord-posts` already requires.

## Capabilities

### New Capabilities
- `privacy-policy`: the policy page, what it must say, and where it is linked from.

### Modified Capabilities
None. The log fix makes the code meet the existing `discord-post-text` requirement in `stop-publishing-discord-posts`.

## Impact

- New: `site/privacy.html`, `site/views/privacy.js`.
- Changed: `lib/site/guide_page_html.dart` (one builder for both text pages), `lib/site/public_data_builder.dart`, `lib/site/sitemap.dart`, `lib/manager/publish_service.dart`, `site/address.js`, `site/app.js`, `site/index.html`, `site/views/about.js`, `lib/bot/scraper/discord_reader.dart`, their tests.
- Outside the code: rename the app to "Starmodder Catalog" and set its privacy policy address to `https://starmodder.wispborne.com/privacy/` in the Developer Portal.
