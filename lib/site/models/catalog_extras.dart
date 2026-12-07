import 'package:dart_mappable/dart_mappable.dart';

import '../../bot/scraper/qb/models/post_extraction.dart';
import 'mod_release.dart';
import 'public_mod.dart';
import 'public_mod_detail.dart';

part 'catalog_extras.mapper.dart';

/// `mod-catalog-extras.json` contains mod details from the website build.
/// It is published beside `mod-catalog.json` for TriOS.
///
/// Fields are copied from the mod's [PublicMod] and [PublicModDetail],
/// with the same names and values. Increase [schemaVersion] when renaming
/// a field or changing its format. Adding a field does not require an increase.
@MappableClass(ignoreNull: true)
class CatalogExtras with CatalogExtrasMappable {
  /// Increase this when renaming a field or changing its format.
  final int schemaVersion;

  /// When the site's files were built.
  final DateTime generatedAt;

  /// Every published mod, keyed by its catalog id from `mod-catalog.json`.
  /// The site uses the same id. Collections, moved ids and taken-down mods
  /// have no entry.
  final Map<String, CatalogExtrasMod> mods;

  /// 2: `requirements`, `types`, `saveCompat`, each release's `updateNote`,
  /// a conflict's `type` and an AI use's `isOptional`.
  static const int currentSchemaVersion = 2;

  CatalogExtras({
    this.schemaVersion = currentSchemaVersion,
    required this.generatedAt,
    this.mods = const {},
  });
}

/// One mod's details from the website build. Nulls, empty lists and empty
/// maps are left out, except for [aiUse].
@MappableClass(ignoreNull: true)
class CatalogExtrasMod with CatalogExtrasModMappable {
  /// The name shown on the site, only when it differs from the catalog's name.
  final String? displayName;

  /// The one-line summary the site shows under the mod's name, in the
  /// author's own words. Left out when the site has only the AI summary.
  final String? summary;

  /// The categories used by the site.
  final List<String>? categories;

  /// The source categories after the merge combines matching names.
  final List<String>? rawCategories;

  /// Each credited author's other known names, keyed by the credited name.
  final Map<String, List<String>>? otherAuthorNames;

  /// `YYYY-MM-DD`.
  final String? addedOn;

  /// `YYYY-MM-DD`.
  final String? editedOn;

  final DateTime? lastReleaseDate;

  /// Newest first.
  final List<ModRelease>? releases;

  /// `required` and `optional`, each entry with `via` and `oneOf` when set.
  final PublicRequirements? requirements;

  /// Mods the author says conflict with this one.
  final List<PublicConflict>? conflicts;

  /// `mod`, `tool` or both. Left out when the LLM has not read the mod.
  final List<String>? types;

  /// `adding`, `removing` and `latestUpdateNote`, each `{quote, answer}`.
  final PublicSaveCompat? saveCompat;

  /// Left out when the LLM has not checked the post. Empty when it checked
  /// the post and found no statement about AI use.
  final LlmAiUse? aiUse;

  final List<PublicSameNameMod>? sameNameMods;
  final List<PublicImage>? gallery;

  /// What the mod's own `mod_info.json` says, when the mod is published with
  /// a mod id. A mod whose id comes from a hand entry, or from a TriOS
  /// link with no file read, carries only [CatalogModFile.gameModId].
  final CatalogModFile? modFile;

  CatalogExtrasMod({
    this.displayName,
    this.summary,
    this.categories,
    this.rawCategories,
    this.otherAuthorNames,
    this.addedOn,
    this.editedOn,
    this.lastReleaseDate,
    this.releases,
    this.requirements,
    this.conflicts,
    this.types,
    this.saveCompat,
    this.aiUse,
    this.sameNameMods,
    this.gallery,
    this.modFile,
  });
}

/// The `mod_info.json` a catalog mod's mod id was taken from.
@MappableClass(ignoreNull: true)
class CatalogModFile with CatalogModFileMappable {
  /// The `id` in `mod_info.json`: the id the game knows the mod by.
  final String gameModId;
  final String? version;
  final String? gameVersion;
  final List<CatalogModFileDependency>? dependencies;

  /// The Version Checker file's `masterVersionFile`: where the newest version
  /// number is kept.
  final String? versionFileUrl;

  CatalogModFile({
    required this.gameModId,
    this.version,
    this.gameVersion,
    this.dependencies,
    this.versionFileUrl,
  });
}

/// A mod named in `mod_info.json`'s `dependencies`.
@MappableClass(ignoreNull: true)
class CatalogModFileDependency with CatalogModFileDependencyMappable {
  final String id;
  final String? name;
  final String? version;

  /// The catalog id of the one catalog mod published with this mod id.
  /// Left out when no mod or several mods are.
  final String? catalogId;

  CatalogModFileDependency({required this.id, this.name, this.version, this.catalogId});
}
