import 'dart:io';

import 'package:path/path.dart' as p;

import '../bot/scraper/debug/merge_debug_collector.dart';
import '../bot/scraper/scraped_mod.dart';
import '../modfiles/json_file.dart';
import '../modfiles/mod_file_store.dart';
import '../site/mod_id_store.dart';
import 'catalog_inputs.dart';
import 'game_mod_ids.dart';
import 'left_out_posts.dart';
import 'mod_catalog.dart';
import 'takedowns.dart';

/// Builds `mod-catalog.json` from saved files: the QB store, the Discord and
/// Nexus results, `discord-posts.json` and the LLM's answers.
///
/// Every job that can change the listings ends here — the ModRepo merge jobs
/// and the QB jobs that scrape, read with the LLM or rebuild the bundle — so a
/// topic the LLM has just found four mods on is four mods in the catalog by
/// the time the job finishes. It makes no network call and never calls the
/// LLM.
class CatalogStep {
  /// Holds the QB store, the LLM's answers, `discord-posts.json` and
  /// `mod-ids.json`.
  final String qbDataPath;

  /// Holds `discord_cache.json` and `nexus_cache.json`.
  final String sourceCachePath;

  /// Where `mod-catalog.json` is written.
  final String outputPath;

  const CatalogStep({
    required this.qbDataPath,
    this.sourceCachePath = '.',
    this.outputPath = 'outputs',
  });

  File get outputFile => File(p.join(outputPath, ModCatalog.fileName));

  /// Merges and writes the catalog, and returns it. Returns null, having
  /// written nothing, when [isCancelled] says stop before the file is written:
  /// half a catalog is worse than yesterday's whole one.
  ///
  /// [discordMods] and [nexusMods] are the readers' results when the caller
  /// has them fresh; left out, they are read from the cache files.
  ///
  /// A `mod-ids.json` that is there but cannot be read throws before anything
  /// is written, because fresh ids would move every mod's page.
  ///
  /// [onListings] is handed the listings the catalog was built from, for the
  /// comparison with the published site.
  ///
  /// [takedowns] is the list the job read when it started. Left out, it is
  /// read here, and a list that cannot be read throws before anything is
  /// written. What the list left out is saved to `takedown-matches.json` for
  /// the viewer.
  ///
  /// [gameModIdHands] are the hand-entered mod ids the job read when it
  /// started. Left out, they are read here, and a file that cannot be read
  /// throws before anything is written. `mod-files.json` is read here; one
  /// that cannot be read is logged and the build goes on with no file read.
  Future<ModCatalog?> run({
    List<ScrapedMod>? discordMods,
    List<ScrapedMod>? nexusMods,
    MergeDebugCollector? debugCollector,
    bool keepAllGameVersionsFromSameSource = false,
    TakedownList? takedowns,
    GameModIdHandEntries? gameModIdHands,
    bool Function()? isCancelled,
    void Function(String message)? log,
    void Function(CatalogListings listings)? onListings,
  }) async {
    final started = DateTime.now();
    final list = takedowns ?? TakedownList.read(qbDataPath);
    final hands = gameModIdHands ?? GameModIdHandEntries.read(qbDataPath);
    ModFileStore? readFiles;
    try {
      readFiles = ModFileStore.load(qbDataPath);
    } on UnreadableFile catch (e) {
      log?.call('Unable to read ${e.path}, so no mod has a mod id from its file this build: ${e.cause}');
      readFiles = null;
    }
    final inputs = await CatalogInputs.read(
      qbDataPath: qbDataPath,
      discordMods: discordMods ?? _readCache('discord', log),
      nexusMods: nexusMods ?? _readCache('nexus', log),
    );
    log?.call('Catalog listings: ${inputs.listings.length} from '
        '${inputs.forumTopics} forum topics, ${inputs.discordThreads} Discord '
        'threads and ${inputs.nexusPages} Nexus pages; '
        '${inputs.collections.length} Collections; ${inputs.notMods.length} '
        'forum topics left out as not a mod with nothing to download.');
    onListings?.call(inputs);

    final ids = ModIdStore(qbDataPath)..load();
    final catalog = await ModCatalog.build(
      inputs: inputs,
      ids: ids,
      debugCollector: debugCollector,
      keepAllGameVersionsFromSameSource: keepAllGameVersionsFromSameSource,
      takedowns: list,
      log: log,
      gameModIds: GameModIds(
        files: readFiles?.files ?? const {},
        readMods: readFiles?.mods ?? const {},
        hand: hands,
      ),
    );

    if (isCancelled?.call() ?? false) {
      log?.call('Cancelled before saving. ${ModCatalog.fileName} was left as '
          'it was.');
      return null;
    }

    await catalog.write(outputFile);
    ids.save();
    try {
      catalog.takedownReport.write(qbDataPath, catalog.generatedAt);
    } catch (e) {
      log?.call('Could not save what the takedowns left out, so the viewer shows the last build\'s: $e');
    }
    try {
      catalog.gameModIdReport?.write(qbDataPath);
    } catch (e) {
      log?.call('Unable to save how mod ids were decided, so the viewer shows the last build\'s: $e');
    }
    try {
      LeftOutPosts(builtAt: catalog.generatedAt, topics: inputs.leftOut, pointers: inputs.pointers)
          .write(qbDataPath);
    } catch (e) {
      log?.call('Could not save which posts the catalog left out, so the viewer cannot say why: $e');
    }
    log?.call('Catalog: ${catalog.mods.length} mods and '
        '${catalog.collections.length} Collection pages, saved to '
        '${outputFile.path} in '
        '${DateTime.now().difference(started).inMilliseconds}ms.');
    if (catalog.movedIds.isNotEmpty) {
      log?.call('${catalog.movedIds.length} old addresses lead to the mod they '
          'were joined into.');
    }
    return catalog;
  }

  List<ScrapedMod> _readCache(String source, void Function(String message)? log) {
    final file = File(p.join(sourceCachePath, '${source}_cache.json'));
    if (!file.existsSync()) return const [];
    try {
      return ScrapedModsMapper.fromJson(file.readAsStringSync()).items;
    } catch (e) {
      log?.call('Could not read ${file.path}, so its mods are not in the '
          'catalog this time: $e');
      return const [];
    }
  }
}
