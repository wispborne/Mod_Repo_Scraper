import 'mod_page_html.dart';

/// A page of plain words with an address of its own, such as the install
/// guide or the privacy policy. Its words are written once, as an HTML
/// fragment in `site/`. The site's script fetches that file, and the builder
/// copies it into the page's own `index.html` for search engines.
class TextPage {
  /// The folder the page sits in, below the site's root. It is also the
  /// page's address and the router's name for it.
  final String folder;

  /// The file in `site/` holding the page's words.
  final String wordsFile;

  final String title;

  /// The one line a search engine shows, and Discord shows under a pasted
  /// link.
  final String description;

  const TextPage({
    required this.folder,
    required this.wordsFile,
    required this.title,
    required this.description,
  });
}

const TextPage guidePage = TextPage(
  folder: 'how-to-install-mods',
  wordsFile: 'how-to-install-mods.html',
  title: 'How to install mods',
  description: 'Learn how to install Starsector mods with TriOS or manually, '
      'check required mods, and turn them on in the launcher.',
);

/// Linked from the Discord Developer Portal, so its address must not change.
const TextPage privacyPage = TextPage(
  folder: 'privacy',
  wordsFile: 'privacy.html',
  title: 'Privacy policy',
  description: 'What Starmodder and its Discord app collect, what is '
      'published, and how to opt out or have your data deleted.',
);

/// Every text page the builder writes, the sitemap lists and a publish copies.
const List<TextPage> textPages = [guidePage, privacyPage];

const String guideFolder = 'how-to-install-mods';
const String guideWordsFile = 'how-to-install-mods.html';
const String guideTitle = 'How to install mods';

/// [page]'s own `index.html`, built out of [shell] (the text of
/// `site/index.html`) the same way a mod's page is: the head swapped for the
/// page's base, title and preview tags, and [words] written into the body so
/// a search engine reads them without running the script.
///
/// Null when [shell] has lost its head marks. A text page has no hash address
/// worth redirecting to, so there is no fallback page.
String? buildTextPageHtml(TextPage page, {required String shell, String? words}) {
  final start = shell.indexOf(modPageHeadStart);
  final end = shell.indexOf(modPageHeadEnd);
  if (start < 0 || end < start) return null;

  final head = <String>[
    // One folder up is the site itself.
    '<base href="../">',
    '<title>${page.title} | Starmodder</title>',
    '<meta name="description" content="${page.description}">',
    '<meta property="og:type" content="article">',
    '<meta property="og:site_name" content="Starmodder">',
    '<meta property="og:title" content="${page.title}">',
    '<meta property="og:description" content="${page.description}">',
    '<meta name="twitter:card" content="summary">',
  ].join('\n  ');

  final html = shell.replaceRange(start, end + modPageHeadEnd.length, head);
  if (words == null) return html;

  final bodyStart = html.indexOf(modPageBodyStart);
  final bodyEnd = html.indexOf(modPageBodyEnd);
  if (bodyStart < 0 || bodyEnd < bodyStart) return html;
  return html.replaceRange(
    bodyStart + modPageBodyStart.length,
    bodyEnd,
    '<article class="stack page-text"><h1>${page.title}</h1>$words</article>'
        '<div class="loading">Loading…</div>',
  );
}

/// The install guide's page. See [buildTextPageHtml].
String? buildGuidePageHtml({required String shell, String? words}) =>
    buildTextPageHtml(guidePage, shell: shell, words: words);
