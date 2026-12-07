import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../catalog/game_mod_ids.dart';
import '../modfiles/json_file.dart';
import '../modfiles/mod_file_store.dart';
import 'models/catalog_extras.dart';
import 'public_data_builder.dart';

/// The file name used in the outputs folder beside `mod-catalog.json`.
const catalogExtrasFileName = 'mod-catalog-extras.json';

/// Copies mod details for TriOS from [PublicSiteData.details].
/// Creates one record per mod, using the values from the website build.
///
/// [modFiles] are what each mod's `mod_info.json` says, by catalog id (see
/// [readModFilesForExtras]). A mod published with a mod id that has no
/// entry there, or whose entry names another id, carries only the id.
CatalogExtras buildCatalogExtras(PublicSiteData data, {Map<String, CatalogModFile> modFiles = const {}}) {
  List<T>? orNull<T>(List<T>? list) => list == null || list.isEmpty ? null : list;

  final modsWithId = <String, List<String>>{};
  for (final mod in data.list.mods) {
    if (mod.gameModId case final gameModId?) (modsWithId[gameModId] ??= []).add(mod.id);
  }

  CatalogModFile? modFileOf(String id, String? gameModId) {
    if (gameModId == null) return null;
    final file = modFiles[id];
    if (file == null || file.gameModId != gameModId) return CatalogModFile(gameModId: gameModId);
    return CatalogModFile(
      gameModId: gameModId,
      version: file.version,
      gameVersion: file.gameVersion,
      versionFileUrl: file.versionFileUrl,
      dependencies: orNull([
        for (final dependency in file.dependencies ?? const <CatalogModFileDependency>[])
          CatalogModFileDependency(
            id: dependency.id,
            name: dependency.name,
            version: dependency.version,
            catalogId: switch (modsWithId[dependency.id]) {
              [final only] => only,
              _ => null,
            },
          ),
      ]),
    );
  }

  return CatalogExtras(
    generatedAt: data.list.generatedAt,
    mods: {
      for (final MapEntry(key: id, value: detail) in data.details.entries)
        id: CatalogExtrasMod(
          displayName: detail.listing.displayName,
          summary: detail.listing.summaryIsGenerated ? null : detail.listing.summary,
          categories: orNull(detail.listing.categories),
          rawCategories: orNull(detail.rawCategories),
          otherAuthorNames: detail.listing.otherAuthorNames.isEmpty ? null : detail.listing.otherAuthorNames,
          addedOn: detail.listing.addedOn,
          editedOn: detail.listing.editedOn,
          lastReleaseDate: detail.listing.lastReleaseDate,
          releases: orNull(detail.releases),
          requirements: detail.requirements,
          conflicts: orNull(detail.conflicts),
          types: data.types[id],
          saveCompat: detail.saveCompat,
          aiUse: detail.aiUse,
          sameNameMods: orNull(detail.sameNameMods),
          gallery: orNull(detail.gallery),
          modFile: modFileOf(id, detail.listing.gameModId),
        ),
    },
  );
}

/// What each mod's `mod_info.json` says, by catalog id, read from the last
/// catalog build's `game-mod-ids-report.json` and `mod-files.json`. Only a
/// mod whose id was taken from its file is here: one whose id came from a
/// hand entry, or from a TriOS link with nothing read, is not. Either file
/// missing or unreadable gives nothing, and the extras carry the ids alone.
Map<String, CatalogModFile> readModFilesForExtras(String dataPath) {
  final Map<String, dynamic>? report;
  final ModFileStore store;
  try {
    final reportFile = File(p.join(dataPath, GameModIdReport.fileName));
    report = reportFile.existsSync() ? jsonDecode(reportFile.readAsStringSync()) as Map<String, dynamic> : null;
    store = ModFileStore.load(dataPath);
  } on FormatException {
    return const {};
  } on UnreadableFile {
    return const {};
  } on TypeError {
    return const {};
  }
  if (report == null) return const {};

  final fromFile = {GameModIdCheck.name.name, GameModIdCheck.forumTopic.name, GameModIdCheck.triosLink.name};
  final modFiles = <String, CatalogModFile>{};
  for (final row in report['mods'] as List? ?? const []) {
    if (row is! Map) continue;
    final mod = row['mod'];
    final gameModId = row['gameModId'];
    final fileKey = row['fileKey'];
    if (mod is! String || gameModId is! String || fileKey is! String) continue;
    if (!fromFile.contains(row['checkedBy'])) continue;
    final good = store.files[fileKey]?.good;
    if (good == null) continue;
    final found = GameModIds.foundModInfos(good.modInfos);
    final index = found.indexWhere((info) => info.skipped == null && info.id == gameModId);
    if (index < 0) continue;
    final info = good.modInfos[index];
    final versionFile = good.versionFiles
        .where((file) => file.path.startsWith(info.folder) && (file.masterVersionFile?.trim().isNotEmpty ?? false))
        .firstOrNull;
    modFiles[mod] = CatalogModFile(
      gameModId: gameModId,
      version: _text(info.version),
      gameVersion: _text(info.gameVersion),
      versionFileUrl: _text(versionFile?.masterVersionFile),
      dependencies: [
        for (final dependency in info.dependencies)
          if (_text(dependency.id) case final id?)
            CatalogModFileDependency(id: id, name: _text(dependency.name), version: _text(dependency.version)),
      ],
    );
  }
  return modFiles;
}

String? _text(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
