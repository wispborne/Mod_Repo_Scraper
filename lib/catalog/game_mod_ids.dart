import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../modfiles/json_file.dart';
import '../modfiles/mod_file_models.dart';
import '../site/mod_name_match.dart';
import 'download_key.dart';

/// One hand entry in `game-mod-ids.json`: the mod id a person gave a
/// catalog mod. [gameModId] null means the mod has none (its download is the
/// wrong file). [checkedId] is the id the files gave when the entry was last
/// kept, so the mod stays out of review until the files give another one.
class GameModIdHandEntry {
  final String mod;
  final String? gameModId;
  final String? checkedId;
  final String on;

  const GameModIdHandEntry({required this.mod, this.gameModId, this.checkedId, required this.on});

  Map<String, dynamic> toMap() => {
        'mod': mod,
        'gameModId': gameModId,
        if (checkedId != null) 'checkedId': checkedId,
        'on': on,
      };

  factory GameModIdHandEntry.fromMap(Map<String, dynamic> map) => GameModIdHandEntry(
        mod: map['mod'] as String,
        gameModId: map['gameModId'] as String?,
        checkedId: map['checkedId'] as String?,
        on: map['on'] as String? ?? '',
      );
}

/// `<qb_data_path>/game-mod-ids.json`: the hand entries, one per catalog mod.
///
/// A missing file has no entries. A file that is there but cannot be read
/// throws [UnreadableFile], so the job fails before anything is written: a
/// build without it would publish the ids the hand entries were made to
/// replace.
class GameModIdHandEntries {
  static const String fileName = 'game-mod-ids.json';

  final File file;
  final Map<String, GameModIdHandEntry> entries;

  GameModIdHandEntries(this.file, [Map<String, GameModIdHandEntry>? entries]) : entries = entries ?? {};

  factory GameModIdHandEntries.read(String dataPath) {
    final file = File(p.join(dataPath, fileName));
    final json = readJsonObject(file);
    if (json == null) return GameModIdHandEntries(file);
    try {
      final entries = <String, GameModIdHandEntry>{};
      for (final item in json['entries'] as List? ?? const []) {
        final entry = GameModIdHandEntry.fromMap(Map<String, dynamic>.from(item as Map));
        entries[entry.mod] = entry;
      }
      return GameModIdHandEntries(file, entries);
    } on Object catch (e) {
      throw UnreadableFile(file.path, e);
    }
  }

  GameModIdHandEntry? operator [](String mod) => entries[mod];

  Future<void> save() => writeJsonAtomically(file, {
        'entries': [
          for (final entry in entries.values.toList()..sort((a, b) => a.mod.compareTo(b.mod))) entry.toMap(),
        ],
      });
}

/// What the build knows about one catalog mod when deciding its id.
class GameModIdSubject {
  final String id;
  final String name;

  /// Every name the mod goes by: its own, the LLM's and the nicknames.
  final List<String> names;

  /// The forum topic ids of the mod's forum posts.
  final Set<String> forumTopics;

  const GameModIdSubject({required this.id, required this.name, this.names = const [], this.forumTopics = const {}});

  List<String> get allNames => [name, ...names];
}

enum GameModIdStatus { matched, handEntry, review, noModInfo, notRead, cannotRead, noDownload }

enum GameModIdCheck { name, forumTopic, triosLink, handEntry }

/// One `mod_info.json` found in a mod's file, and why it was passed over.
class FoundModInfo {
  final String path;
  final String? id;
  final String? name;

  /// Why it is not the mod's, when it was skipped before matching.
  final String? skipped;

  const FoundModInfo({required this.path, this.id, this.name, this.skipped});

  Map<String, dynamic> toMap() => {
        'path': path,
        if (id != null) 'id': id,
        if (name != null) 'name': name,
        if (skipped != null) 'skipped': skipped,
      };
}

/// The decision for one catalog mod.
class GameModIdDecision {
  final String mod;
  final String name;
  final GameModIdStatus status;

  /// The id published for the mod, if any.
  final String? gameModId;
  final GameModIdCheck? checkedBy;

  /// The id the files gave, beside a hand entry that differs from it.
  final String? checkedId;

  /// The id the file read gave, when there was one to judge, published or not.
  final String? fileId;
  final String? fileKey;
  final List<FoundModInfo> modInfos;
  final String? triosId;
  final String? reason;

  /// The last try, when it failed after a good read.
  final String? lastFailure;
  final DateTime? lastFailureAt;

  const GameModIdDecision({
    required this.mod,
    required this.name,
    required this.status,
    this.gameModId,
    this.checkedBy,
    this.checkedId,
    this.fileId,
    this.fileKey,
    this.modInfos = const [],
    this.triosId,
    this.reason,
    this.lastFailure,
    this.lastFailureAt,
  });

  Map<String, dynamic> toMap() => {
        'mod': mod,
        'name': name,
        'status': status.name,
        if (gameModId != null) 'gameModId': gameModId,
        if (checkedBy != null) 'checkedBy': checkedBy!.name,
        if (checkedId != null) 'checkedId': checkedId,
        if (fileId != null) 'fileId': fileId,
        if (fileKey != null) 'fileKey': fileKey,
        if (modInfos.isNotEmpty) 'modInfos': [for (final info in modInfos) info.toMap()],
        if (triosId != null) 'triosId': triosId,
        if (reason != null) 'reason': reason,
        if (lastFailure != null) 'lastFailure': {'reason': lastFailure, 'at': lastFailureAt?.toUtc().toIso8601String()},
      };

  GameModIdDecision _with({
    GameModIdStatus? status,
    String? gameModId,
    GameModIdCheck? checkedBy,
    String? checkedId,
    String? reason,
    bool clearReason = false,
  }) =>
      GameModIdDecision(
        mod: mod,
        name: name,
        status: status ?? this.status,
        gameModId: gameModId ?? this.gameModId,
        checkedBy: checkedBy ?? this.checkedBy,
        checkedId: checkedId ?? this.checkedId,
        fileId: fileId,
        fileKey: fileKey,
        modInfos: modInfos,
        triosId: triosId,
        reason: clearReason ? null : (reason ?? this.reason),
        lastFailure: lastFailure,
        lastFailureAt: lastFailureAt,
      );
}

/// `<qb_data_path>/game-mod-ids-report.json`: what each catalog build decided
/// about every mod's mod id, for the viewer. Never published.
class GameModIdReport {
  static const String fileName = 'game-mod-ids-report.json';

  final DateTime builtAt;
  final List<GameModIdDecision> mods;

  /// Each mod id that two or more mods are published with.
  final Map<String, List<String>> sharedIds;

  /// Hand entries whose mod is not in this build.
  final List<GameModIdHandEntry> goneEntries;

  const GameModIdReport({
    required this.builtAt,
    this.mods = const [],
    this.sharedIds = const {},
    this.goneEntries = const [],
  });

  Map<String, String> get published => {
        for (final mod in mods)
          mod.mod: ?mod.gameModId,
      };

  Map<String, dynamic> toMap() => {
        'builtAt': builtAt.toUtc().toIso8601String(),
        'mods': [for (final mod in mods) mod.toMap()],
        'sharedIds': sharedIds,
        'goneEntries': [for (final entry in goneEntries) entry.toMap()],
      };

  void write(String dataPath) {
    final file = File(p.join(dataPath, fileName));
    file.parent.createSync(recursive: true);
    final temp = File('${file.path}.tmp');
    temp.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(toMap()));
    temp.renameSync(file.path);
  }
}

/// Decides every catalog mod's mod id from the last good read of each
/// mod's file, the hand entries and the catalog itself. No network call.
class GameModIds {
  static const String severalMatch = 'More than one mod in the file matches';
  static const String noneMatch = 'No mod in the file matches';
  static const String nothingConfirms = 'Names do not match';
  static const String triosDiffers = 'TriOS link has a different id';
  static const String noId = 'mod_info.json has no id';
  static const String entryDiffers = 'Your id differs from the file\'s id';
  static const String insideAnother = 'Inside another mod';
  static const String macCopy = 'Mac copy';

  final Map<String, ModFileRecord> files;
  final Map<String, ModFileModEntry> readMods;
  final GameModIdHandEntries hand;

  const GameModIds({this.files = const {}, this.readMods = const {}, required this.hand});

  GameModIdReport decide(List<GameModIdSubject> subjects, {required DateTime builtAt}) {
    final decisions = [for (final subject in subjects) decideOne(subject)];
    final byId = <String, List<String>>{};
    for (final decision in decisions) {
      if (decision.gameModId case final id?) (byId[id] ??= []).add(decision.mod);
    }
    final known = {for (final subject in subjects) subject.id};
    return GameModIdReport(
      builtAt: builtAt,
      mods: decisions,
      sharedIds: {
        for (final MapEntry(:key, :value) in (byId.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
          if (value.length > 1) key: value,
      },
      goneEntries: [
        for (final entry in hand.entries.values)
          if (!known.contains(entry.mod)) entry,
      ],
    );
  }

  GameModIdDecision decideOne(GameModIdSubject subject) {
    final fromFiles = _fromFiles(subject);
    final entry = hand[subject.id];
    if (entry == null) return fromFiles;
    final checked = fromFiles.status == GameModIdStatus.matched ? fromFiles.gameModId : null;
    final entryId = entry.gameModId;
    if (entryId == null) {
      return GameModIdDecision(
        mod: fromFiles.mod,
        name: fromFiles.name,
        status: GameModIdStatus.handEntry,
        checkedBy: GameModIdCheck.handEntry,
        fileId: fromFiles.fileId,
        fileKey: fromFiles.fileKey,
        modInfos: fromFiles.modInfos,
        triosId: fromFiles.triosId,
        lastFailure: fromFiles.lastFailure,
        lastFailureAt: fromFiles.lastFailureAt,
      );
    }
    if (checked != null && checked != entryId && checked != entry.checkedId) {
      return fromFiles._with(
        status: GameModIdStatus.review,
        gameModId: entryId,
        checkedBy: GameModIdCheck.handEntry,
        checkedId: checked,
        reason: entryDiffers,
      );
    }
    return fromFiles._with(
      status: GameModIdStatus.handEntry,
      gameModId: entryId,
      checkedBy: GameModIdCheck.handEntry,
      clearReason: true,
    );
  }

  GameModIdDecision _fromFiles(GameModIdSubject subject) {
    GameModIdDecision plain(GameModIdStatus status, {String? reason, String? triosId, String? gameModId}) =>
        GameModIdDecision(
          mod: subject.id,
          name: subject.name,
          status: status,
          reason: reason,
          triosId: triosId,
          gameModId: gameModId,
          checkedBy: gameModId == null ? null : GameModIdCheck.triosLink,
        );

    final entry = readMods[subject.id];
    if (entry == null) return plain(GameModIdStatus.notRead);
    final triosId = _clean(entry.triosId);
    final record = entry.fileKey == null ? null : files[entry.fileKey!];
    final good = record?.good;
    if (good == null) {
      // Nothing read: a TriOS link's id is published on its own.
      if (triosId != null) return plain(GameModIdStatus.matched, triosId: triosId, gameModId: triosId);
      if (entry.addresses.isEmpty) return plain(GameModIdStatus.noDownload);
      final tries = [
        for (final address in entry.addresses)
          if (files[downloadKey(address) ?? address] case final record?) record.lastTry,
      ];
      if (tries.any((t) => t.result == ReadResult.noModInfo)) {
        return plain(GameModIdStatus.noModInfo, reason: 'No mod_info.json');
      }
      final reason = tries.map((t) => t.reason).nonNulls.firstOrNull ?? entry.skipped.values.firstOrNull;
      return plain(GameModIdStatus.cannotRead, reason: reason);
    }

    final found = foundModInfos(good.modInfos);
    final failedLater = record!.failedAfterGood;
    GameModIdDecision decision(GameModIdStatus status,
            {String? gameModId, GameModIdCheck? checkedBy, String? fileId, String? reason}) =>
        GameModIdDecision(
          mod: subject.id,
          name: subject.name,
          status: status,
          gameModId: gameModId,
          checkedBy: checkedBy,
          fileId: fileId,
          fileKey: entry.fileKey,
          modInfos: found,
          triosId: triosId,
          reason: reason,
          lastFailure: failedLater ? (record.lastTry.reason ?? 'Not read') : null,
          lastFailureAt: failedLater ? record.lastTry.at : null,
        );

    final left = [
      for (final (i, info) in good.modInfos.indexed)
        if (found[i].skipped == null) info,
    ];
    if (left.isEmpty) {
      if (triosId != null) {
        return decision(GameModIdStatus.matched, gameModId: triosId, checkedBy: GameModIdCheck.triosLink);
      }
      return decision(GameModIdStatus.noModInfo, reason: 'No mod_info.json');
    }

    bool byName(ModInfoEntry info) => [info.name, info.id]
        .nonNulls
        .any((value) => subject.allNames.any((name) => modNamesMatch(value, name)));
    bool byTopic(ModInfoEntry info) => _versionFilesOf(info, good)
        .any((file) => subject.forumTopics.contains(_topic(file.modThreadId)));

    ModInfoEntry? mine;
    if (left.length == 1) {
      mine = left.single;
    } else {
      final named = left.where(byName).toList();
      if (named.length > 1) return decision(GameModIdStatus.review, reason: severalMatch);
      if (named.length == 1) {
        mine = named.single;
      } else {
        final topical = left.where(byTopic).toList();
        if (topical.length > 1) return decision(GameModIdStatus.review, reason: severalMatch);
        if (topical.isEmpty) {
          final trios = left.where((info) => triosId != null && _clean(info.id) == triosId).toList();
          if (trios.length != 1) return decision(GameModIdStatus.review, reason: noneMatch);
          mine = trios.single;
        } else {
          mine = topical.single;
        }
      }
    }

    final fileId = _clean(mine.id);
    if (fileId == null) return decision(GameModIdStatus.review, reason: noId);
    if (triosId != null && triosId != fileId) {
      return decision(GameModIdStatus.review, fileId: fileId, reason: triosDiffers);
    }
    final check = byName(mine)
        ? GameModIdCheck.name
        : byTopic(mine)
            ? GameModIdCheck.forumTopic
            : triosId == fileId
                ? GameModIdCheck.triosLink
                : null;
    if (check == null) return decision(GameModIdStatus.review, fileId: fileId, reason: nothingConfirms);
    return decision(GameModIdStatus.matched, gameModId: fileId, checkedBy: check, fileId: fileId);
  }

  /// Every `mod_info.json` in a file, with the ones that cannot be the mod's
  /// marked: Mac copies, and any inside another's folder.
  static List<FoundModInfo> foundModInfos(List<ModInfoEntry> infos) {
    final real = [
      for (final info in infos)
        if (!_isMacCopy(info.path)) info,
    ];
    return [
      for (final info in infos)
        FoundModInfo(
          path: info.path,
          id: _clean(info.id),
          name: _clean(info.name),
          skipped: _isMacCopy(info.path)
              ? macCopy
              : real.any((other) => other.folder != info.folder && info.folder.startsWith(other.folder))
                  ? insideAnother
                  : null,
        ),
    ];
  }

  static bool _isMacCopy(String path) =>
      path.startsWith('__MACOSX/') || path.contains('/__MACOSX/') || path.split('/').last.startsWith('._');

  /// The Version Checker files that belong to [info]: those in its folder.
  static Iterable<VersionFileEntry> _versionFilesOf(ModInfoEntry info, ModFileRead read) =>
      read.versionFiles.where((file) => file.path.startsWith(info.folder));

  static String? _topic(String? threadId) {
    final digits = threadId?.trim().replaceFirst(RegExp(r'^0+'), '');
    return digits == null || digits.isEmpty ? null : digits;
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
