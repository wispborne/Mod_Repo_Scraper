import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import '../bot/scraper/qb/llm/llm_client.dart';
import 'download_pages.dart';
import 'json_file.dart';
import 'mod_file_models.dart';

/// `download-page-picks.json`: the LLM's answers about download pages, saved
/// after every call.
class DownloadPagePickStore {
  static const String fileName = 'download-page-picks.json';

  final File file;
  final Map<String, DownloadPagePick> _pages;

  DownloadPagePickStore._(this.file, this._pages);

  /// Reads the file. Missing is empty; unreadable throws [UnreadableFile].
  factory DownloadPagePickStore.load(String dataPath) {
    final file = File(p.join(dataPath, fileName));
    final json = readJsonObject(file);
    if (json == null) return DownloadPagePickStore._(file, {});
    try {
      return DownloadPagePickStore._(file, Map.of(DownloadPagePicksFileMapper.fromMap(json).pages));
    } on Object catch (e) {
      throw UnreadableFile(file.path, e);
    }
  }

  DownloadPagePick? operator [](String page) => _pages[page];
  Map<String, DownloadPagePick> get pages => Map.unmodifiable(_pages);

  void put(String page, DownloadPagePick pick) => _pages[page] = pick;

  /// Forgets the answers for [pageAddresses], so they are asked about again.
  bool drop(Iterable<String> pageAddresses) {
    var changed = false;
    for (final page in pageAddresses) {
      changed = _pages.remove(page) != null || changed;
    }
    return changed;
  }

  Future<void> save() => writeJsonAtomically(file, DownloadPagePicksFile(pages: _pages).toMap());
}

/// One answer the picker gave, not yet proven. [settle] it once the file it
/// leads to has been read.
class PendingPick {
  final String page;
  final List<PageLink> links;
  final String fingerprint;
  final int? answer;
  final String? url;
  final String? model;
  final String? endpoint;

  /// True when the answer came from the saved file, with no call.
  final bool saved;

  const PendingPick({
    required this.page,
    required this.links,
    required this.fingerprint,
    this.answer,
    this.url,
    this.model,
    this.endpoint,
    this.saved = false,
  });
}

/// Asks the LLM which link on a download page is the mod's file.
///
/// It sees only the page's title and its numbered links, never the page's
/// text. A pick is saved as the file only once [settle] is told the file
/// held a `mod_info.json`; otherwise "none" is saved, and the page is not
/// asked about again until its links change or [promptVersion] is raised.
class DownloadPagePicker {
  /// Raise this when the prompt changes: every page is then asked again.
  static const int promptVersion = 1;

  final DownloadPagePickStore store;

  /// Null when the LLM is off: saved answers are still used, and nothing new
  /// is asked.
  final LlmClient? client;

  /// Reserves one call from the run's LLM budget. False when none remain.
  final Future<bool> Function() takeCall;
  final Logger _log;

  int calls = 0;

  DownloadPagePicker({required this.store, this.client, required this.takeCall, Logger? logger})
      : _log = logger ?? Logger('DownloadPagePicker');

  static String fingerprintOf(List<PageLink> links) {
    final text = [for (final l in links) '${l.url}\t${l.text}'].join('\n');
    return sha256.convert(utf8.encode(text)).toString().substring(0, 16);
  }

  /// The pick for [page]: from the saved file when its links are the same,
  /// else from a new call. Null when there is nothing to try (the saved
  /// answer is "none", the LLM is off, no calls are left, or the call failed).
  Future<PendingPick?> pick(String page, String html, Uri pageUrl) async {
    final links = DownloadPages.pageLinks(html, pageUrl);
    if (links.isEmpty) return null;
    final fingerprint = fingerprintOf(links);
    final saved = store[page];
    if (saved != null && saved.linksFingerprint == fingerprint && saved.promptVersion >= promptVersion) {
      if (saved.pick == null) return null;
      return PendingPick(
          page: page, links: links, fingerprint: fingerprint, answer: saved.answer, url: saved.pick, saved: true);
    }
    final llm = client;
    if (llm == null) return null;
    if (!await takeCall()) return null;
    calls++;
    final LlmResponse response;
    try {
      response = await llm.complete(LlmRequest(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt(DownloadPages.pageTitle(html), page, links),
        maxTokens: 200,
        jsonSchema: responseSchema,
        schemaName: 'download_page_pick',
      ));
    } on LlmException catch (e) {
      _log.warning('The LLM call about the download page $page failed: $e');
      return null;
    }
    final number = parseAnswer(response.content, links.length);
    final pending = PendingPick(
      page: page,
      links: links,
      fingerprint: fingerprint,
      answer: number,
      url: number == null ? null : links[number - 1].url,
      model: response.model,
      endpoint: response.endpoint,
    );
    if (pending.url == null) await settle(pending, proven: false);
    return pending.url == null ? null : pending;
  }

  /// Saves [pending]'s answer: its pick when [proven], else "none".
  Future<void> settle(PendingPick pending, {required bool proven}) async {
    if (pending.saved && proven) return;
    final old = store[pending.page];
    store.put(
      pending.page,
      DownloadPagePick(
        linksFingerprint: pending.fingerprint,
        links: [for (final l in pending.links) PickedPageLink(url: l.url, text: l.text)],
        pick: proven ? pending.url : null,
        answer: pending.answer,
        model: pending.model ?? old?.model,
        endpoint: pending.endpoint ?? old?.endpoint,
        promptVersion: promptVersion,
        at: DateTime.now().toUtc(),
      ),
    );
    await store.save();
  }

  /// The link number in the model's answer, or null for none or an answer
  /// that cannot be read or names no link.
  static int? parseAnswer(String content, int linkCount) {
    var text = content.trim();
    final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(text);
    if (fence != null) text = fence.group(1)!.trim();
    Object? value;
    try {
      final decoded = jsonDecode(text);
      value = decoded is Map ? decoded['link'] : decoded;
    } on FormatException {
      final match = RegExp(r'"link"\s*:\s*(\d+)').firstMatch(text) ?? RegExp(r'^\s*(\d+)\s*$').firstMatch(text);
      value = match == null ? null : int.parse(match.group(1)!);
    }
    final number = value is num ? value.toInt() : (value is String ? int.tryParse(value.trim()) : null);
    if (number == null || number < 1 || number > linkCount) return null;
    return number;
  }

  static const String systemPrompt =
      'You are shown a web page that a Starsector mod offers as its download. '
      'Pick the one link that downloads the mod itself: an archive file such as a .zip, .7z or .rar, '
      'or the button or link that starts that download. '
      'Do not pick links to other pages of the site, to the forum, to source code, to a mod manager, '
      'to donation or social media pages, to pictures, or to a different program. '
      'When the page offers several versions, pick the newest full download of the mod, not a patch or an older build. '
      'If no link downloads the mod, answer null. '
      'Each link is listed as "[number] address "words"". '
      'Answer in JSON only: {"link": <the number of the link, or null>}';

  static String userPrompt(String title, String page, List<PageLink> links) {
    final b = StringBuffer()
      ..writeln('=== PAGE ===')
      ..writeln('Address: $page')
      ..writeln('Title: ${title.isEmpty ? '(none)' : title}')
      ..writeln()
      ..writeln('=== LINKS ON THE PAGE ===');
    for (var i = 0; i < links.length; i++) {
      final words = links[i].text.replaceAll('"', "'");
      b.writeln('- [${i + 1}] ${links[i].url}${words.isEmpty ? '' : ' "$words"'}');
    }
    return b.toString();
  }

  static const responseSchema = <String, dynamic>{
    'type': 'object',
    'properties': {
      'link': {
        'type': ['integer', 'null'],
      },
    },
    'required': ['link'],
    'additionalProperties': false,
  };
}
