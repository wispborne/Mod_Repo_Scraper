import '../download_resolver.dart';
import '../models/post_extraction.dart';

final _releasesPage = RegExp(
  r'github\.com/[^/]+/[^/]+/releases(?:/tag/[^/]+)?/?$',
  caseSensitive: false,
);
final _notLetter = RegExp(r'[^a-z]');

/// A file name must share at least this many leading letters with a mod's
/// name before the file is given to that mod.
const _fewestSharedLetters = 3;

/// Every archive of each GitHub release in [candidates] that holds more than
/// one, keyed by the releases page address as the post wrote it. This is what
/// [withoutFilesGuessedForAnotherMod] needs to give each mod its own file.
Map<String, List<String>> releaseFilesOf(Iterable<DownloadCandidate> candidates) =>
    {
      for (final c in candidates)
        if (c.otherFiles.isNotEmpty)
          c.sourceUrl.trim(): [c.resolvedUrl, ...c.otherFiles],
    };

/// Gives each mod its own file when a main mod and its add-on or variant link
/// the same GitHub releases page.
///
/// A link to a releases page names no file, so the download resolver picks the
/// release's first archive. When two mods link the same page, both get that
/// one file, and for one of them it is the wrong mod.
///
/// - Topic 36271's release holds `ReadAloud-0.1.0-alpha.zip` and
///   `ReadAloudAI-0.1.0-alpha.zip`. The "AI Voices" add-on was offered the
///   first one, which is the main mod.
/// - Topic 35199's release holds `ChattersCrew_1.0.zip` first. The main mod,
///   TwitchBridge, was offered it, and it is the add-on.
///
/// With the release's archives known ([releaseFiles], from [releaseFilesOf]),
/// each file goes to the mod whose name shares the most leading letters with
/// the file's name, best match first, one file per mod. A mod left with no
/// file keeps its link to the releases page, so its button opens the page.
///
/// Without them (an answer saved before the archives were recorded), the one
/// file stays with the one mod whose name its file name starts with, else with
/// the main mod, and the others keep the page link.
///
/// Nothing changes unless an add-on or variant shares the file with a main
/// mod. A link straight to a file is never changed: an author who gives an
/// add-on the main mod's own file means it.
List<LlmMod> withoutFilesGuessedForAnotherMod(
  List<LlmMod> mods, {
  Map<String, List<String>> releaseFiles = const {},
}) {
  if (mods.length < 2) return mods;

  // A download that links a releases page. One that lost its file to the
  // other mod, before the release's archives were known, still counts.
  bool guessed(LlmDownload d) => _releasesPage.hasMatch(d.url.trim());
  bool isExtra(LlmMod mod) =>
      mod.role == LlmModRole.addon || mod.role == LlmModRole.variant;

  // Each releases page, with the mods that link it and the file they got.
  final sharers = <String, List<LlmMod>>{};
  final givenFile = <String, String>{};
  for (final mod in mods) {
    if (mod.role != LlmModRole.main && !isExtra(mod)) continue;
    for (final d in mod.downloads) {
      if (!guessed(d)) continue;
      final page = d.url.trim();
      final list = sharers.putIfAbsent(page, () => []);
      if (!list.contains(mod)) list.add(mod);
      final file = d.resolvedDirectUrl;
      if (file != null) givenFile.putIfAbsent(page, () => file);
    }
  }

  // For each shared page, the file each mod ends up with. A mod with no entry
  // keeps only the page link.
  final filesByPage = <String, Map<LlmMod, String>>{};
  for (final entry in sharers.entries) {
    final sharing = entry.value;
    final mains = sharing.where((m) => m.role == LlmModRole.main).toList();
    if (mains.isEmpty || mains.length == sharing.length) continue;

    final known = releaseFiles[entry.key] ?? const <String>[];
    if (known.length > 1) {
      filesByPage[entry.key] = _eachModsOwnFile(sharing, known);
      continue;
    }
    final file = givenFile[entry.key];
    if (file == null) continue;
    final fileKey = _key(_fileName(file));
    final named = sharing.where((m) {
      final name = _key(m.name);
      return name.isNotEmpty && fileKey.startsWith(name);
    }).toList();
    filesByPage[entry.key] = {
      for (final mod in named.length == 1 ? named : mains) mod: file,
    };
  }
  if (filesByPage.isEmpty) return mods;

  LlmDownload changed(LlmMod mod, LlmDownload d) {
    if (!guessed(d)) return d;
    final files = filesByPage[d.url.trim()];
    if (files == null) return d;
    final file = files[mod];
    if (file == null) {
      if (d.resolvedDirectUrl == null) return d;
      return d.copyWith(
        resolvedDirectUrl: null,
        fileName: null,
        confidence: 'low',
        requiresManualStep: true,
      );
    }
    if (file == d.resolvedDirectUrl) return d;
    return d.copyWith(
      resolvedDirectUrl: file,
      fileName: _fileName(file),
      confidence: 'high',
      requiresManualStep: false,
    );
  }

  var anyChanged = false;
  final result = <LlmMod>[];
  for (final mod in mods) {
    final downloads = [for (final d in mod.downloads) changed(mod, d)];
    var moved = false;
    for (var i = 0; i < downloads.length; i++) {
      if (!identical(downloads[i], mod.downloads[i])) moved = true;
    }
    anyChanged = anyChanged || moved;
    result.add(moved ? mod.copyWith(downloads: downloads) : mod);
  }
  // The same list back when nothing moved, so a caller can tell.
  return anyChanged ? result : mods;
}

/// Pairs mods with files, the best match first. A match is how many leading
/// letters a mod's name and a file's name share: "Read Aloud: AI Voices"
/// shares eleven with `ReadAloudAI-0.1.0-alpha.zip` and ten with
/// `ReadAloud-0.1.0-alpha.zip`, so it takes the first and "Read Aloud" the
/// second.
Map<LlmMod, String> _eachModsOwnFile(List<LlmMod> mods, List<String> files) {
  final pairs = <(int shared, LlmMod mod, String file)>[
    for (final mod in mods)
      for (final file in files)
        (_sharedStart(_key(mod.name), _key(_fileName(file))), mod, file),
  ]..removeWhere((p) => p.$1 < _fewestSharedLetters);
  // Best match first. A tie keeps the post's order of mods and the release's
  // order of files, which a plain sort does not promise.
  final order = [for (var i = 0; i < pairs.length; i++) i]
    ..sort((a, b) {
      final byMatch = pairs[b].$1.compareTo(pairs[a].$1);
      return byMatch != 0 ? byMatch : a.compareTo(b);
    });

  final result = <LlmMod, String>{};
  final taken = <String>{};
  for (final (_, mod, file) in order.map((i) => pairs[i])) {
    if (result.containsKey(mod) || taken.contains(file)) continue;
    result[mod] = file;
    taken.add(file);
  }
  return result;
}

int _sharedStart(String a, String b) {
  var i = 0;
  while (i < a.length && i < b.length && a[i] == b[i]) {
    i++;
  }
  return i;
}

String _fileName(String url) {
  final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
  return segments.isEmpty ? url : Uri.decodeComponent(segments.last);
}

String _key(String text) => text.toLowerCase().replaceAll(_notLetter, '');
