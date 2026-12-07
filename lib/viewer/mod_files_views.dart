import '../bot/scraper/mod_repo_utils.dart';
import '../modfiles/mod_file_models.dart';
import '../site/mod_name_match.dart';
import 'data_access.dart';
import 'search_match.dart';

/// `GET /api/mod-files` and the `modFile` part of `GET /api/mods/<id>`: how
/// each catalog mod's mod id was decided, from `game-mod-ids-report.json`,
/// with what was read from its file (`mod-files.json`), its hand entry
/// (`game-mod-ids.json`) and the LLM's pick on its download page
/// (`download-page-picks.json`). Only reads.
class ModFilesViews {
  final DataAccess data;

  ModFilesViews(this.data);

  /// The statuses in the order the page lists them.
  static const List<String> statuses = [
    'review',
    'matched',
    'handEntry',
    'noModInfo',
    'cannotRead',
    'notRead',
    'noDownload',
  ];

  /// The list, filtered by [status], [reason], [host] and [q]. Null when no
  /// catalog build has written the report yet.
  ({List<Map<String, dynamic>> rows, Map<String, dynamic> meta})? list({
    String? status,
    String? reason,
    String? host,
    String q = '',
  }) {
    final report = data.gameModIdReport;
    if (report == null) return null;
    final all = [for (final row in (report['mods'] as List? ?? const [])) if (row is Map) _row(Map<String, dynamic>.from(row))];

    final counts = <String, int>{for (final s in statuses) s: 0, 'total': all.length};
    final byReason = <String, int>{};
    final byHost = <String, int>{};
    for (final row in all) {
      final s = row['status'] as String;
      counts[s] = (counts[s] ?? 0) + 1;
      if (s == 'cannotRead') {
        final why = row['reason'] as String? ?? 'Unknown';
        byReason[why] = (byReason[why] ?? 0) + 1;
        final where = (row['file'] as Map?)?['host'] as String? ?? '';
        byHost[where] = (byHost[where] ?? 0) + 1;
      }
    }
    final rowsById = {for (final row in all) row['id'] as String: row};
    final sharedIds = [
      for (final MapEntry(:key, :value) in ((report['sharedIds'] as Map?) ?? const {}).entries)
        _sharedGroup('$key', [for (final id in (value as List? ?? const [])) '$id'], rowsById),
    ]..sort((a, b) {
        // Groups whose mods go by different names come first: those are the
        // ones where one id is likely wrong. Same-name groups are usually a
        // mod's old and new thread, or a fork that kept the name.
        final bySame = (a['sameName'] == true ? 1 : 0) - (b['sameName'] == true ? 1 : 0);
        return bySame != 0 ? bySame : (a['gameModId'] as String).toLowerCase().compareTo((b['gameModId'] as String).toLowerCase());
      });

    final query = searchQuery(q);
    final rows = [
      for (final row in all)
        if ((status == null || status.isEmpty || row['status'] == status) &&
            (reason == null || reason.isEmpty || row['reason'] == reason) &&
            (host == null || host.isEmpty || (row['file'] as Map?)?['host'] == host) &&
            matchesSearch(query, _fieldsOf(row)))
          row,
    ]..sort((a, b) {
        // In the review queue, the mods whose file names the same author come
        // first: those are the likely ones, to be checked and confirmed together.
        if (status == 'review') {
          final bySame = (a['sameAuthor'] == true ? 0 : 1) - (b['sameAuthor'] == true ? 0 : 1);
          if (bySame != 0) return bySame;
        }
        final byName = _sortKey(a['name'] as String).compareTo(_sortKey(b['name'] as String));
        return byName != 0 ? byName : (a['id'] as String).compareTo(b['id'] as String);
      });

    final builtAt = report['builtAt'] as String?;
    final catalogBuiltAt = data.modRepo?['lastUpdated'] as String?;
    return (
      rows: rows,
      meta: {
        'builtAt': builtAt,
        'outOfDate': builtAt != null &&
            catalogBuiltAt != null &&
            !(DateTime.tryParse(builtAt)?.isAtSameMomentAs(DateTime.tryParse(catalogBuiltAt) ?? DateTime(0)) ?? false),
        'counts': counts,
        // Every mod to review, whatever the filter, so the page can say how
        // many already have an unsaved change.
        'review': {
          'ids': [for (final row in all) if (row['status'] == 'review') row['id']],
          'sameAuthor': all.where((row) => row['status'] == 'review' && row['sameAuthor'] == true).length,
        },
        'sharedIds': sharedIds,
        'failures': {'byReason': _sorted(byReason), 'byHost': _sorted(byHost)},
        'goneEntries': report['goneEntries'] ?? const [],
      },
    );
  }

  /// The `modFile` part of one mod's answer: its row, the last five good
  /// reads and the LLM's pick on its download page. Null when the report
  /// does not name the mod.
  Map<String, dynamic>? forMod(String id) {
    final report = data.gameModIdReport;
    if (report == null) return null;
    Map<String, dynamic>? found;
    for (final row in (report['mods'] as List? ?? const [])) {
      if (row is Map && row['mod'] == id) found = Map<String, dynamic>.from(row);
    }
    if (found == null) return null;
    final row = _row(found);
    final entry = data.modFiles?.mods[id];
    final pick = _pickFor(entry, row);
    final fileKey = found['fileKey'] as String?;
    final good = fileKey == null ? null : data.modFiles?.files[fileKey]?.good;
    return {
      ...row,
      'builtAt': report['builtAt'],
      // Everything read from each mod_info.json and Version Checker file.
      if (good != null) 'modInfoDetails': [for (final info in good.modInfos) info.toMap()],
      if (good != null && good.versionFiles.isNotEmpty)
        'versionFiles': [for (final file in good.versionFiles) file.toMap()],
      'reads': [
        for (final read in entry?.reads ?? const <ModReadHistoryItem>[]) read.toMap(),
      ],
      'pick': ?pick,
    };
  }

  /// The mod id and status of each mod, for the Mods list.
  Map<String, ({String status, String? gameModId})> statusById() {
    final report = data.gameModIdReport;
    if (report == null) return const {};
    return {
      for (final row in (report['mods'] as List? ?? const []))
        if (row is Map && row['mod'] is String)
          row['mod'] as String: (status: '${row['status']}', gameModId: row['gameModId'] as String?),
    };
  }

  Map<String, dynamic> _row(Map<String, dynamic> decided) {
    final id = decided['mod'] as String;
    final store = data.modFiles;
    final entry = store?.mods[id];
    final fileKey = decided['fileKey'] as String?;
    ModFileRecord? record = fileKey == null ? null : store?.files[fileKey];
    if (record == null && entry != null && store != null) {
      // Nothing read: the first address tried says why.
      for (final record0 in store.files.values) {
        if (entry.addresses.contains(record0.lastTry.address)) {
          record = record0;
          break;
        }
      }
    }
    final good = record?.good;
    final lastTry = record?.lastTry;
    final url = good?.fileUrl ?? lastTry?.fileUrl ?? lastTry?.address ?? entry?.addresses.firstOrNull;
    final page = good?.page ?? lastTry?.page;
    final foundBy = good?.foundBy ?? lastTry?.foundBy;
    final shown = data.siteMods?[id]?['displayName'] as String?;
    final hand = data.gameModIdHands?[id];
    final authors = [
      for (final author in (data.siteMods?[id]?['authors'] as List? ?? const [])) '$author',
    ];
    final names = <String>{
      ?shown,
      if (decided['name'] case final String name) name,
      if (data.siteMods?[id]?['name'] case final String name) name,
    };
    // The report lists each mod_info.json's path, id and name; the author and
    // version come from the read itself.
    final readInfos = {for (final info in good?.modInfos ?? const <ModInfoEntry>[]) info.path: info};
    final modInfos = [
      for (final info in (decided['modInfos'] as List? ?? const []))
        if (info is Map) _withReadDetails(Map<String, dynamic>.from(info), readInfos[info['path']], names, authors),
    ];
    final ids = <String>{
      for (final info in modInfos)
        if (info['skipped'] == null && info['id'] is String) info['id'] as String,
      if (decided['triosId'] case final String trios) trios,
    };

    return {
      'id': id,
      'name': shown ?? decided['name'] ?? id,
      'status': decided['status'],
      'gameModId': ?decided['gameModId'],
      'checkedBy': ?decided['checkedBy'],
      'checkedId': ?decided['checkedId'],
      'fileId': ?decided['fileId'],
      'triosId': ?decided['triosId'],
      'reason': ?decided['reason'],
      'lastFailure': ?decided['lastFailure'],
      if (hand != null)
        'hand': {
          'gameModId': hand.gameModId,
          'checkedId': ?hand.checkedId,
          'on': hand.on,
        },
      'idsFound': ids.toList(),
      'authors': authors,
      if (modInfos.any((info) => info['skipped'] == null && info['sameAuthor'] == true)) 'sameAuthor': true,
      'modInfos': modInfos,
      if (url != null || entry != null)
        'file': {
          'url': ?url,
          'host': ?_host(url),
          'foundBy': ?foundBy?.name,
          'page': ?page,
          'pageHost': ?_host(page),
          'result': ?lastTry?.result.name,
          'tryReason': ?lastTry?.reason,
          'status': ?lastTry?.status,
          'fileName': ?good?.fileName,
          'fileType': ?good?.fileType,
          'size': ?good?.size,
          'partial': ?good?.partial,
          'bytesFetched': ?good?.bytesFetched,
          'lastRead': ?good?.at.toUtc().toIso8601String(),
          'lastTried': ?lastTry?.at.toUtc().toIso8601String(),
          'readReason': ?entry?.reason.toValue(),
          'addresses': entry?.addresses ?? const [],
          if (entry != null && entry.skipped.isNotEmpty) 'skipped': entry.skipped,
        },
    };
  }

  /// One mod_info.json from the report, with its author and version from the
  /// read, whether its name matches one of the catalog mod's names (the rule
  /// the id check uses), and whether its author is one of the catalog mod's
  /// authors (the rules author aliases use).
  static Map<String, dynamic> _withReadDetails(
      Map<String, dynamic> info, ModInfoEntry? read, Set<String> names, List<String> authors) {
    final author = read?.author?.trim();
    final infoName = info['name'] as String?;
    return {
      ...info,
      if (infoName != null && names.any((name) => modNamesMatch(infoName, name))) 'sameName': true,
      if (author != null && author.isNotEmpty) 'author': author,
      if (read?.version case final String version) 'version': version,
      if (author != null && author.isNotEmpty && authors.any((a) => ModRepoUtils.samePerson(a, author)))
        'sameAuthor': true,
    };
  }

  /// One shared id: its mods with what checked each, and whether they all go
  /// by the same name.
  static Map<String, dynamic> _sharedGroup(String gameModId, List<String> ids, Map<String, Map<String, dynamic>> rows) {
    final mods = [
      for (final id in ids)
        {
          'id': id,
          'name': rows[id]?['name'] ?? id,
          'status': ?rows[id]?['status'],
          'checkedBy': ?rows[id]?['checkedBy'],
          if ((rows[id]?['authors'] as List?) case final List authors when authors.isNotEmpty) 'authors': authors,
          if ((rows[id]?['file'] as Map?)?['fileName'] case final String fileName) 'fileName': fileName,
        },
    ];
    final keys = {for (final mod in mods) sameNameKey(mod['name'] as String)};
    return {'gameModId': gameModId, 'sameName': keys.length == 1, 'mods': mods};
  }

  /// The saved LLM pick for one of the mod's download pages, if any.
  Map<String, dynamic>? _pickFor(ModFileModEntry? entry, Map<String, dynamic> row) {
    final picks = data.downloadPagePicks?.pages;
    if (picks == null || picks.isEmpty) return null;
    final file = row['file'] as Map?;
    final pages = <String>[
      if (file?['page'] case final String page) page,
      if (file?['url'] case final String url) url,
      ...?entry?.addresses,
    ];
    for (final page in pages) {
      final pick = picks[page];
      if (pick == null) continue;
      return {
        'page': page,
        'links': [
          for (final (i, link) in pick.links.indexed) {'number': i + 1, 'url': link.url, 'text': link.text},
        ],
        'pick': ?pick.pick,
        'answer': ?pick.answer,
        'model': ?pick.model,
        'endpoint': ?pick.endpoint,
        'promptVersion': pick.promptVersion,
        'at': pick.at.toUtc().toIso8601String(),
      };
    }
    return null;
  }

  static List<SearchField> _fieldsOf(Map<String, dynamic> row) => [
        SearchField(SearchFieldKind.name, row['name'] as String),
        SearchField.id(row['id'] as String),
        if (row['gameModId'] case final String id) SearchField(SearchFieldKind.id, id),
        for (final id in row['idsFound'] as List) SearchField(SearchFieldKind.id, '$id'),
        for (final info in row['modInfos'] as List)
          if ((info as Map)['name'] case final String name) SearchField(SearchFieldKind.other, name),
        if ((row['file'] as Map?)?['host'] case final String host) SearchField(SearchFieldKind.other, host),
        if (row['reason'] case final String reason) SearchField(SearchFieldKind.other, reason),
      ];

  static String? _host(String? url) {
    if (url == null) return null;
    final host = Uri.tryParse(url)?.host;
    if (host == null || host.isEmpty) return null;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  /// A name for sorting: letters and digits only, so "!! OUTDATED !! The
  /// Thule Legacy" sorts under O, not before A.
  static String _sortKey(String name) {
    final key = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return key.isEmpty ? name.toLowerCase() : key;
  }

  static List<Map<String, dynamic>> _sorted(Map<String, int> counts) => [
        for (final MapEntry(:key, :value) in (counts.entries.toList()
          ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key))))
          {'value': key, 'count': value},
      ];
}
