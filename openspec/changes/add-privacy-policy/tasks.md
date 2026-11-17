## 1. Text pages

- [x] 1.1 Turn the guide's page builder into `buildTextPageHtml` over a `TextPage`, with the guide and the policy as two of them
- [x] 1.2 Write both pages in `PublicDataBuilder`, list both in the sitemap and in `PublishService.websiteFiles`

## 2. The policy on the site

- [x] 2.1 Write `site/privacy.html`
- [x] 2.2 Add `views/privacy.js`, the `privacy` route and folder, and links from the footer and the About page
- [x] 2.3 Open the policy with the changelog's warning that AI wrote it

## 3. Logs

- [x] 3.1 Log message ids and a reaction count at the 🕸️ check, not post text or usernames

## 4. Checks

- [x] 4.1 Tests for the builder, sitemap, publish list and address; run `dart test` and `dart analyze`
- [x] 4.2 Check the page in the browser
- [x] 4.3 Note in CLAUDE.md that the policy must change with Discord reading, the LLM endpoint or what is published
- [ ] 4.4 By hand: rename the Discord app to "Starmodder Catalog" and set its privacy policy address
