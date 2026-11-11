import '../bot/scraper/qb/models/post_extraction.dart';
import '../site/version_compare.dart';
import 'source_post.dart';

/// One LLM answer about a mod, and the post it was read from.
class ExtractedInfoSource {
  final LlmMod mod;
  final SourceKind kind;

  /// When the post was last written to, so the newer of two posts of one kind
  /// is read first. Null when the source does not say.
  final DateTime? postedAt;

  /// Which post this answer was read from, and the LLM's name for the mod on
  /// it. Only used to say where each piece of chosen info came from; null gives a
  /// source with the kind and nothing else.
  final SourcePostRef? ref;

  const ExtractedInfoSource(this.mod, this.kind, {this.postedAt, this.ref});

  SourcePostRef get _ref => ref ?? SourcePostRef(kind: kind, id: '', llmModName: mod.name);
}

/// Where one published piece of extracted info came from.
///
/// - [ExtractedInfoOrigin.post]: one source post supplied it. With an LLM name, it is
///   that LLM answer; without one, the post itself (its title, its words, its
///   pictures).
/// - [ExtractedInfoOrigin.rules]: the rules worked it out (the download rules, the
///   release detector).
/// - [ExtractedInfoOrigin.merged]: the merge made it, from the merged mod record, or it
///   was put together from several answers, which are then in [from].
class ExtractedInfoOrigin {
  /// The post, for a piece one post supplied.
  final SourcePostRef? post;

  /// `rules` or `merged`, for a piece no one post supplied.
  final String? word;

  /// The posts a merged piece was put together from. Empty when the merge made
  /// it from the merged mod record.
  final List<SourcePostRef> from;

  const ExtractedInfoOrigin._({this.post, this.word, this.from = const []});

  const ExtractedInfoOrigin.post(SourcePostRef this.post)
      : word = null,
        from = const [];

  static const ExtractedInfoOrigin rules = ExtractedInfoOrigin._(word: 'rules');
  static const ExtractedInfoOrigin merged = ExtractedInfoOrigin._(word: 'merged');

  /// Combines several answers. A single answer uses its post as the source.
  factory ExtractedInfoOrigin.several(List<SourcePostRef> posts) =>
      posts.length == 1 ? ExtractedInfoOrigin.post(posts.single) : ExtractedInfoOrigin._(word: 'merged', from: List.unmodifiable(posts));

  /// `{kind, id, llmName}` for a post, otherwise the word `rules` or `merged`.
  Object toJson() => post == null ? word! : refToJson(post!);

  /// The posts behind a merged piece, or null when there are none to name.
  List<Map<String, String>>? fromJson() => from.isEmpty ? null : [for (final ref in from) refToJson(ref)];

  static Map<String, String> refToJson(SourcePostRef ref) => {
        'kind': ref.kind.name,
        'id': ref.id,
        if (ref.llmModName != null) 'llmName': ref.llmModName!,
      };

  /// Reads what [toJson] wrote, with [from] from [fromJson]. Null when the
  /// value is not one of those shapes.
  static ExtractedInfoOrigin? read(Object? value, [Object? from]) {
    SourcePostRef? refOf(Object? map) {
      if (map is! Map) return null;
      final kind = SourceKind.values.where((k) => k.name == map['kind']).firstOrNull;
      final id = map['id'];
      if (kind == null || id is! String) return null;
      final name = map['llmName'];
      return SourcePostRef(kind: kind, id: id, llmModName: name is String ? name : null);
    }

    if (value == 'rules') return rules;
    if (value == 'merged') {
      final posts = [
        for (final item in from is List ? from : const [])
          if (refOf(item) case final ref?) ref,
      ];
      return posts.isEmpty ? merged : ExtractedInfoOrigin._(word: 'merged', from: posts);
    }
    final ref = refOf(value);
    return ref == null ? null : ExtractedInfoOrigin.post(ref);
  }

  @override
  bool operator ==(Object other) =>
      other is ExtractedInfoOrigin &&
      other.word == word &&
      other.post?.key == post?.key &&
      other.from.map((r) => r.key).join('|') == from.map((r) => r.key).join('|');

  @override
  int get hashCode => Object.hash(word, post?.key, from.map((r) => r.key).join('|'));

  @override
  String toString() => post?.key ?? (from.isEmpty ? word! : '$word(${from.map((r) => r.key).join(', ')})');
}

/// The chosen extracted info and where each piece came from.
class ChosenExtractedInfo {
  final LlmMod info;

  /// By the field's name in the answer format, with a dot between an object
  /// and its field (`name`, `downloads`, `release.version`,
  /// `sourceCode.license`…). A field no answer filled has no entry.
  final Map<String, ExtractedInfoOrigin> sources;

  const ChosenExtractedInfo(this.info, this.sources);
}

/// One mod's extracted info, put together from every LLM answer about it.
///
/// A forum post is usually the author's whole write-up; a Discord announcement
/// is usually a few lines. So each field is taken from the forum answer, and a
/// Discord answer only fills a field the forum left empty. Between two posts of
/// one kind, the newer is read first.
///
/// Two exceptions. The downloads are one field, not one per link: the forum
/// answer's list if it has any, otherwise the Discord answer's. Mixing them
/// would put a Discord link beside forum links for the same file. And the mod
/// version is the higher of all of them, by TriOS's comparison, because
/// Discord often announces a release before the forum post is edited.
///
/// The description's start and end point into one post's words, so they are
/// only ever taken from the post read first — they cannot be checked against
/// another.
///
/// Null when there are no answers at all.
LlmMod? chooseExtractedInfo(List<ExtractedInfoSource> sources) => chooseExtractedInfoWithSources(sources)?.info;

/// [chooseExtractedInfo], plus the answer that supplied each field. Sources are
/// recorded as the info is chosen, so the two cannot disagree.
ChosenExtractedInfo? chooseExtractedInfoWithSources(List<ExtractedInfoSource> sources) {
  if (sources.isEmpty) return null;
  final ordered = [...sources]..sort(_preferred);
  final first = ordered.first.mod;
  final origins = <String, ExtractedInfoOrigin>{};

  ExtractedInfoOrigin originOf(ExtractedInfoSource source) => ExtractedInfoOrigin.post(source._ref);

  T? firstOf<T>(String field, T? Function(LlmMod m) read, bool Function(T value) isSet) {
    for (final s in ordered) {
      final value = read(s.mod);
      if (value != null && isSet(value)) {
        origins[field] = originOf(s);
        return value;
      }
    }
    return null;
  }

  bool text(String? v) => v != null && v.trim().isNotEmpty;
  bool listed<T>(List<T> l) => l.isNotEmpty;

  String? version;
  for (final s in ordered) {
    final v = s.mod.release?.version?.trim();
    if (v == null || v.isEmpty) continue;
    if (version == null || compareVersions(v, version) > 0) {
      version = v;
      origins['release.version'] = originOf(s);
    }
  }
  final changelog = firstOf('release.changelog', (m) => m.release?.changelog, (c) => !c.isEmpty);
  final release = LlmRelease(version: version, changelog: changelog);

  // An answer and the words behind it travel together: a "no" from Discord
  // must not sit under the forum's words.
  final adding = firstOf('saveCompat.adding', (m) => m.saveCompat?.adding, (a) => text(a.quote));
  final removing = firstOf('saveCompat.removing', (m) => m.saveCompat?.removing, (a) => text(a.quote));
  final updateNotes = firstOf('saveCompat.updateNotes', (m) => m.saveCompat?.updateNotes, listed);
  final saveCompat = LlmSaveCompat(adding: adding, removing: removing, updateNotes: updateNotes);

  final requirements = LlmRequirements(
    required: firstOf('requirements.required', (m) => m.requirements?.required, listed),
    optional: firstOf('requirements.optional', (m) => m.requirements?.optional, listed),
  );
  final sourceCode = LlmSourceCode(
    url: firstOf('sourceCode.url', (m) => m.sourceCode?.url, text),
    license: firstOf('sourceCode.license', (m) => m.sourceCode?.license, text),
  );
  final summary = firstOf('description.summary', (m) => m.description?.summary, (s) => !s.isEmpty);
  final description = LlmDescription(
    startsWith: first.description?.startsWith,
    endsWith: first.description?.endsWith,
    summary: summary,
  );

  List<LlmDownload>? downloads;
  for (final kind in [SourceKind.forum, SourceKind.discord, SourceKind.nexus]) {
    final found = ordered.where((s) => s.kind == kind && s.mod.downloads.isNotEmpty).firstOrNull;
    if (found != null) {
      downloads = found.mod.downloads;
      origins['downloads'] = originOf(found);
      break;
    }
  }

  final nicknames = <String>[];
  final nicknameSources = <SourcePostRef>[];
  for (final s in ordered) {
    var added = false;
    for (final name in s.mod.nicknames ?? const <String>[]) {
      if (!nicknames.any((n) => n.toLowerCase() == name.toLowerCase())) {
        nicknames.add(name);
        added = true;
      }
    }
    if (added) nicknameSources.add(s._ref);
  }
  if (nicknameSources.isNotEmpty) origins['nicknames'] = ExtractedInfoOrigin.several(nicknameSources);

  final firstSource = ordered.first;
  origins['name'] = originOf(firstSource);
  if (description.hasAnchors) origins['description'] = originOf(firstSource);

  // An entry is a tool when any answer says so, and a mod when any answer
  // says so or none has been read for it.
  final tool = ordered.where((s) => s.mod.isTool).firstOrNull;
  final read = ordered.where((s) => s.mod.types != null).toList();
  List<String>? types;
  if (read.isNotEmpty) {
    types = LlmModType.clean([for (final s in read) ...s.mod.types!]);
    if (tool != null && !read.any((s) => s.mod.types!.contains(LlmModType.mod))) {
      types = const [LlmModType.tool];
    }
    origins['types'] = originOf(tool ?? read.first);
  }

  final parentFrom = ordered.where((s) => text(s.mod.parentMod)).firstOrNull;
  if (parentFrom != null) {
    origins['parentMod'] = originOf(parentFrom);
  } else if (first.parentMod != null) {
    origins['parentMod'] = originOf(firstSource);
  }

  final imageFrom = ordered.where((s) => text(s.mod.imageUrl)).firstOrNull;
  if (imageFrom != null) origins['imageUrl'] = originOf(imageFrom);

  // Taken whole from one answer. A forum "no AI" and a Discord "AI
  // portraits" are two statements, and joining them would misquote both.
  // A post that says nothing leaves the field to one that does; only when
  // none says anything is the mod "not stated" rather than not read yet.
  final aiUse = firstOf('aiUse', (m) => m.aiUse, (a) => a.isStated) ?? firstOf('aiUse', (m) => m.aiUse, (_) => true);

  final info = LlmMod(
    name: first.name,
    role: first.role,
    parentMod: parentFrom?.mod.parentMod ?? first.parentMod,
    types: types,
    downloads: downloads ?? const [],
    nicknames: nicknames.isEmpty ? null : nicknames,
    imageUrl: imageFrom?.mod.imageUrl,
    release: release.isEmpty ? null : release,
    saveCompat: saveCompat.isEmpty ? null : saveCompat,
    requirements: requirements.isEmpty ? null : requirements,
    conflicts: firstOf('conflicts', (m) => m.conflicts, listed),
    aiUse: aiUse,
    sourceCode: sourceCode.isEmpty ? null : sourceCode,
    supportLinks: firstOf('supportLinks', (m) => m.supportLinks, listed),
    description: description.isEmpty ? null : description,
  );
  return ChosenExtractedInfo(info, Map.unmodifiable(origins));
}

/// Forum before Discord before Nexus; within one kind, the newer post first.
int _preferred(ExtractedInfoSource a, ExtractedInfoSource b) {
  final byKind = a.kind.index.compareTo(b.kind.index);
  if (byKind != 0) return byKind;
  final left = a.postedAt;
  final right = b.postedAt;
  if (left == null && right == null) return 0;
  if (left == null) return 1;
  if (right == null) return -1;
  return right.compareTo(left);
}
