import '../../../../catalog/source_post.dart';

/// The groups of fields the LLM's answer is divided into. Each has its own
/// version, so a change to one group's rules reads that group again and
/// leaves the others' saved answers alone.
///
/// Fields share a cluster when a rule checks them together: the three save
/// questions must not reuse the same words, and a mod is never both required
/// and optional. Every field of a mod belongs to exactly one cluster.
///
/// A new field goes in a cluster, and follows the naming rules at the top of
/// `post_extraction.dart`.
enum LlmCluster {
  /// `isRelease`, and each mod's `name`, `role`, `parentMod`, `types` and
  /// `downloads`.
  mods('mods', 1, ['name', 'role', 'parentMod', 'types', 'downloads']),
  nicknames('nicknames', 1, ['nicknames']),
  image('image', 1, ['imageUrl']),
  release('release', 1, ['release']),
  saveCompat('saveCompat', 1, ['saveCompat']),
  requirements('requirements', 1, ['requirements']),
  conflicts('conflicts', 1, ['conflicts']),
  aiUse('aiUse', 1, ['aiUse']),
  sourceCode('sourceCode', 1, ['sourceCode']),
  supportLinks('supportLinks', 1, ['supportLinks']),
  description('description', 1, ['description']);

  const LlmCluster(this.id, this.version, this.modFields);

  /// The cluster's name in the saved answers and the viewer.
  final String id;

  /// Raise this when the cluster's rules, answer template or schema change.
  /// Only this cluster is read again.
  final int version;

  /// The keys this cluster fills on each mod in the new format.
  final List<String> modFields;

  /// Whether this cluster may be asked for without the others. A cluster is
  /// switched on only once the live-model tests show it reads the same alone
  /// as with every other cluster (see `test/llm_live/`). While it is off, a
  /// post with this cluster out of date is read in full.
  bool get canReadAlone => readAlone.contains(this);

  /// The clusters allowed to be read alone, checked with
  /// `tool/compare_partial_reads.dart` on the production model (Qwen 3.8
  /// Flash Next): three reads alone against two full reads of 27 one-mod
  /// posts, compared on what the site and TriOS use.
  /// - `nicknames`: lost "THI" and "TriOS", which search finds anyway from the
  ///   initials and the name, and gained "QB Mod Browser and Mod Manager" and
  ///   "JYD".
  /// - `conflicts`: differed on 2 posts, both better than the full read
  ///   (topic 19830's real Nexerelin conflict, which the full read missed, and
  ///   topic 33745 naming the mod rather than its option).
  /// - `aiUse`: the uses matched, apart from one post the two full reads also
  ///   disagree on and one extra use on topic 36165 that its words support.
  ///   Two quotes came out shorter and one longer.
  /// - `sourceCode`: differed on 1 post, a license the two full reads also
  ///   disagree on.
  /// - `supportLinks`: differed on 1 or 2 posts, only in a button's label.
  /// - `description`: every read writes a different summary, and every read
  ///   alone wrote one. A post with one mod never uses the start and end
  ///   words. Its two live tests (topic 36143) check those words and fail with
  ///   full reads too, in the same way.
  /// Apart from those two, their live tests pass both ways. Four came out
  /// clearly worse alone: `image` left out a good picture on 9 or 10 posts,
  /// `requirements` dropped real requirements (Eridani Combine's BoxUtil every
  /// time), `release` lost MagicLib's version, and `saveCompat` changed
  /// answers the two full reads always agree on. `mods` has not been tested
  /// alone.
  static const Set<LlmCluster> readAlone = {
    LlmCluster.nicknames,
    LlmCluster.conflicts,
    LlmCluster.aiUse,
    LlmCluster.sourceCode,
    LlmCluster.supportLinks,
    LlmCluster.description,
  };

  /// The cluster named [id], or null.
  static LlmCluster? byId(String id) {
    for (final c in values) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Every cluster, in the fixed order the prompt and answer use.
  static Set<LlmCluster> get all => values.toSet();
}

/// The versions of the parts of the prompt every call shares: the opening,
/// the hard rules, the request settings and the format of the user message.
/// Raising one makes every cluster out of date for the posts it covers.
class LlmSharedVersion {
  LlmSharedVersion._();

  /// Forum topics.
  static const int forum = 1;

  /// Discord threads, whose user message has a line of its own.
  static const int discord = 1;

  static int forKind(SourceKind kind) =>
      kind == SourceKind.discord ? discord : forum;
}

/// [items] with the ones whose calls ask for the same clusters next to each
/// other, so the model's server can reuse the start of the prompt from one
/// call to the next. [planOf] gives the clusters an item's call asks for, or
/// null when it needs no call. Items that need no call come first, since
/// they cost nothing. Then each group comes in the order its first item
/// does, and inside a group items keep the order they came in.
List<T> groupedByClusters<T>(
    List<T> items, Set<LlmCluster>? Function(T item) planOf) {
  final groups = <String, List<T>>{'': []};
  for (final item in items) {
    final plan = planOf(item);
    final key = plan == null
        ? ''
        : [for (final c in LlmCluster.values) if (plan.contains(c)) c.id]
            .join(',');
    groups.putIfAbsent(key, () => []).add(item);
  }
  return [for (final group in groups.values) ...group];
}
