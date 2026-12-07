import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../bot/scraper/qb/archive_helpers.dart';
import 'fetcher.dart';

/// The file a TriOS link names, and the mod id it gives.
typedef TriosTarget = ({String url, String? id});

/// One link on a web page: where it goes and its words.
typedef PageLink = ({String url, String text});

/// The fixed rules that turn a download that is not a file into one: TriOS
/// links, GitHub release pages, MediaFire pages and Google Drive pages.
///
/// Every function here reads text it is given; only [GitHubReleases] fetches.
class DownloadPages {
  DownloadPages._();

  /// The file inside a TriOS link (`trilink.wispborne.com/open.html?mod=…`):
  /// the `url` and `id` in its `mod` part. Null for any other address.
  static TriosTarget? triosTarget(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.host.toLowerCase().contains('trilink')) return null;
    final mod = uri.queryParameters['mod'];
    if (mod == null) return null;
    try {
      final decoded = jsonDecode(mod);
      if (decoded is! Map) return null;
      final target = decoded['url'];
      if (target is! String || target.trim().isEmpty) return null;
      final id = decoded['id'];
      return (url: target.trim(), id: id is String && id.trim().isNotEmpty ? id.trim() : null);
    } on FormatException {
      return null;
    }
  }

  /// True for a Version Checker file's address.
  static bool isVersionFile(String url) => (Uri.tryParse(url)?.path.toLowerCase() ?? '').endsWith('.version');

  static final _githubReleasesPage =
      RegExp(r'^https?://(?:www\.)?github\.com/([^/]+)/([^/]+)/releases(?:/tag/[^/?#]+|/latest)?/?(?:[?#].*)?$',
          caseSensitive: false);

  /// The owner and repository of a GitHub release page, or null.
  static ({String owner, String repo})? githubReleasePage(String url) {
    final match = _githubReleasesPage.firstMatch(url.trim());
    if (match == null) return null;
    return (owner: match.group(1)!, repo: match.group(2)!);
  }

  static final _driveFile = RegExp(r'drive\.google\.com/file/d/([\w-]{10,})', caseSensitive: false);
  static final _driveOpen = RegExp(r'drive\.google\.com/(?:open|uc)\?(?:.*&)?id=([\w-]{10,})', caseSensitive: false);

  /// The file id in a Google Drive file address, or null (a folder has none).
  static String? driveFileId(String url) =>
      (_driveFile.firstMatch(url) ?? _driveOpen.firstMatch(url))?.group(1);

  /// Where Google Drive serves a file's bytes.
  static String driveDownloadUrl(String id) =>
      'https://drive.usercontent.google.com/download?id=$id&export=download';

  static bool isDriveHost(String host) =>
      host == 'drive.google.com' || host == 'drive.usercontent.google.com' || host == 'docs.google.com';

  /// The address Google Drive's "can't scan this file for viruses" page sends
  /// its form to, with the form's fields. Null when the page has no such form.
  static String? driveVirusScanForm(String html, Uri pageUrl) {
    final document = html_parser.parse(html);
    final form = document.querySelector('form#download-form') ??
        document.querySelectorAll('form').where((f) => (f.attributes['action'] ?? '').contains('download')).firstOrNull;
    if (form == null) return null;
    final action = form.attributes['action'];
    if (action == null || action.isEmpty) return null;
    final target = pageUrl.resolve(action);
    final fields = <String, String>{
      for (final input in form.querySelectorAll('input'))
        if ((input.attributes['name'] ?? '').isNotEmpty) input.attributes['name']!: input.attributes['value'] ?? '',
    };
    if (fields.isEmpty) return null;
    return target.replace(queryParameters: {...target.queryParameters, ...fields}).toString();
  }

  static bool isMediafireHost(String host) => host == 'mediafire.com' || host.endsWith('.mediafire.com');

  /// The file address in a MediaFire page's download button, or null.
  static String? mediafireFile(String html) {
    final document = html_parser.parse(html);
    final button = document.querySelector('a#downloadButton') ??
        document.querySelectorAll('a').where((a) => (a.attributes['aria-label'] ?? '').contains('Download')).firstOrNull;
    if (button != null) {
      final href = button.attributes['href'] ?? '';
      if (_isMediafireFileAddress(href)) return href;
      final scrambled = button.attributes['data-scrambled-url'];
      if (scrambled != null && scrambled.isNotEmpty) {
        try {
          final decoded = utf8.decode(base64.decode(scrambled));
          if (_isMediafireFileAddress(decoded)) return decoded;
        } on FormatException {
          // Fall through to searching the page.
        }
      }
    }
    final loose = RegExp(r'''https?://download\d*\.mediafire\.com/[^"'\s<>]+''').firstMatch(html);
    return loose?.group(0);
  }

  static bool _isMediafireFileAddress(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.hasScheme && uri.host.toLowerCase().startsWith('download') && uri.host.contains('mediafire');
  }

  /// The page's title, cut to 200 characters.
  static String pageTitle(String html) {
    final title = html_parser.parse(html).querySelector('title')?.text.trim() ?? '';
    final flat = title.replaceAll(RegExp(r'\s+'), ' ');
    return flat.length > 200 ? '${flat.substring(0, 200)}…' : flat;
  }

  /// The most links shown to the LLM from one page.
  static const int maxLinks = 150;

  /// Every http(s) link on the page, in page order, each address once, made
  /// whole against [pageUrl]. A link's words are its text, else its title or
  /// a picture's alt text.
  static List<PageLink> pageLinks(String html, Uri pageUrl) {
    final document = html_parser.parse(html);
    final seen = <String>{};
    final links = <PageLink>[];
    for (final a in document.querySelectorAll('a[href]')) {
      final href = a.attributes['href']!.trim();
      if (href.isEmpty || href.startsWith('#') || href.startsWith('javascript:') || href.startsWith('mailto:')) {
        continue;
      }
      final Uri resolved;
      try {
        resolved = pageUrl.resolve(href);
      } on FormatException {
        continue;
      }
      if (resolved.scheme != 'http' && resolved.scheme != 'https') continue;
      final url = resolved.removeFragment().toString();
      if (!seen.add(url)) continue;
      links.add((url: url, text: _wordsOf(a)));
      if (links.length >= maxLinks) break;
    }
    return links;
  }

  static String _wordsOf(Element a) {
    var text = a.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) text = (a.attributes['title'] ?? '').trim();
    if (text.isEmpty) text = a.querySelector('img')?.attributes['alt']?.trim() ?? '';
    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }
}

/// Finds the file behind a GitHub release page.
///
/// The download resolver's saved answer comes first. GitHub's API is asked
/// only when there is none, with `modfiles_github_token` when set. The token
/// is sent to `api.github.com` and nowhere else.
class GitHubReleases {
  final Fetcher fetcher;
  final String? token;

  /// Release page address to the file the resolver picked for it, read from
  /// `assumed-downloads-cache.json`.
  final Map<String, String> resolverAnswers;

  GitHubReleases({required this.fetcher, this.token, this.resolverAnswers = const {}});

  /// The release's file, or a [GitHubReleaseFailure].
  Future<Object> fileFor(String pageUrl) async {
    final saved = resolverAnswers[pageUrl] ?? resolverAnswers[_withoutSlash(pageUrl)];
    if (saved != null && saved != pageUrl && ArchiveHelpers.hasSupportedArchiveExtension(saved)) return saved;
    final repo = DownloadPages.githubReleasePage(pageUrl);
    if (repo == null) return const GitHubReleaseFailure('Not a GitHub release page');
    final tag = RegExp(r'/releases/tag/([^/?#]+)').firstMatch(pageUrl)?.group(1);
    final api = tag == null
        ? 'https://api.github.com/repos/${repo.owner}/${repo.repo}/releases?per_page=5'
        : 'https://api.github.com/repos/${repo.owner}/${repo.repo}/releases/tags/$tag';
    final FetchAnswer answer;
    try {
      answer = await fetcher.get(api, maxBytes: 4 << 20, headers: {
        'Accept': 'application/vnd.github+json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      });
    } on FetchFailure catch (e) {
      return GitHubReleaseFailure(e.reason, mayPass: true);
    }
    if (answer.status != 200) {
      final rateLimited =
          (answer.status == 403 || answer.status == 429) && answer.headers['x-ratelimit-remaining'] == '0';
      return GitHubReleaseFailure(
          rateLimited ? 'GitHub API limit reached' : 'GitHub API answered ${answer.status}',
          status: answer.status,
          mayPass: rateLimited || answer.status >= 500);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(answer.body, allowMalformed: true));
    } on FormatException {
      return const GitHubReleaseFailure('GitHub API answer could not be read', mayPass: true);
    }
    final releases = decoded is List ? decoded : [decoded];
    for (final release in releases) {
      if (release is! Map) continue;
      if (release['draft'] == true) continue;
      final file = archiveOf(release['assets']);
      if (file != null) return file;
      // Only the newest release with files counts, as the resolver does.
      if (tag == null) break;
    }
    return const GitHubReleaseFailure('No archive in the release');
  }

  /// The first archive among a release's assets that is not a source copy.
  static String? archiveOf(Object? assets) {
    if (assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is! String || url is! String) continue;
      final lower = name.toLowerCase();
      if (lower.contains('source') && !lower.contains('resource')) continue;
      if (ArchiveHelpers.hasSupportedArchiveExtension(name)) return url;
    }
    return null;
  }

  static String _withoutSlash(String url) => url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

/// Why a GitHub release page gave no file.
class GitHubReleaseFailure {
  final String reason;
  final int? status;
  final bool mayPass;
  const GitHubReleaseFailure(this.reason, {this.status, this.mayPass = false});
}
