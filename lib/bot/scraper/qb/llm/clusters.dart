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
