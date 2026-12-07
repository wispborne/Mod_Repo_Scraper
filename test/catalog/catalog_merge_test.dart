import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/bot/scraper/qb/json_data_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/clusters.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/extraction_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_detail.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_summary.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:mod_repo_scraper/catalog/catalog_inputs.dart';
import 'package:mod_repo_scraper/catalog/listing.dart';
import 'package:mod_repo_scraper/catalog/mod_catalog.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';
import 'package:mod_repo_scraper/site/mod_id_store.dart';
import 'package:test/test.dart';

/// Topic 34161 and three more, saved the way QB saves them, with the LLM's
/// real answer for 34161 in the store.
Future<void> _writeQbStore(String dir, {required bool llmOn}) async {
  final store = JsonDataStore(dir);
  final fixture = jsonDecode(File('test/catalog/fixtures/34161.json').readAsStringSync()) as Map<String, dynamic>;
  final hartley = QbModSummaryMapper.fromMap(fixture['summary'] as Map<String, dynamic>);
  final posts = [for (final html in fixture['posts'] as List) html as String];

  final summaries = [
    hartley,
    QbModSummary(topicId: 1, title: '[0.98a] Plain Mod 1.0', author: 'Someone', topicUrl: 'https://fractalsoftworks.com/forum/index.php?topic=1.0'),
    QbModSummary(
      topicId: 2,
      title: '[0.98a] Indexed Mod v2',
      author: 'Other',
      inModIndex: true,
      indexLines: const [QbIndexLine(name: 'Indexed Mod', author: 'Other', gameVersion: '0.98a', category: 'Faction Mods')],
    ),
    // A question thread the LLM called no mod, with no version tag: the bundle
    // drops it, so the catalog never sees it.
    QbModSummary(topicId: 3, title: 'Any mods with swappable modules?', author: 'Asker'),
  ];
  await store.saveIndex(summaries);
  await store.saveDetail(QbModDetail(topicId: 1, title: summaries[1].title, contentHtml: '<p>Plain Mod. Download below.</p>'));
  await store.saveDetail(QbModDetail(
    topicId: hartley.topicId,
    title: hartley.title,
    contentHtml: posts.first,
    extraPosts: [for (final html in posts.skip(1)) QbForumPost(contentHtml: html)],
  ));

  final llm = LlmExtractionStore(dir, flushEveryN: 1000);
  await llm.put(3, LlmStoreEntry(postFingerprint: 'x', sharedVersion: 1, savedMods: const [], isRelease: false, clusters: {for (final c in LlmCluster.values) c: LlmClusterRecord(version: c.version)}));
  if (llmOn) {
    await llm.put(
      hartley.topicId,
      LlmStoreEntry(
        postFingerprint: 'x',
        sharedVersion: 1,
        savedMods: [for (final m in fixture['llmMods'] as List) LlmModMapper.fromMap(m as Map<String, dynamic>)],
        clusters: {for (final c in LlmCluster.values) c: LlmClusterRecord(version: c.version)},
      ),
    );
  }
  await llm.flush();
}

/// Hartley's three real Discord announcements, each linking topic 34161.
List<ScrapedMod> _hartleyOnDiscord() => [
      for (final (name, thread, file) in [
        ('Big Pilum Energy 1.0.d', '1355288516208103584', 'Big.Pilum.Energy1.0.d.zip'),
        ('Disco.Balls 1.1.c - More Lamp Colour Options', '1355297749679210787', 'Disco.Balls1.0.c.zip'),
        ('Useful.Tithes 1.0.a', '1424047145354268672', 'Useful.Tithes1.0.a.zip'),
      ])
        ScrapedMod(
          name: name,
          authorsList: const ['sirhartley'],
          sources: const [ModSource.Discord],
          gameVersionReq: '0.98a',
          urls: {
            ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=34161.0',
            ModUrlType.Discord: 'https://discord.com/channels/187635036525166592/$thread/$thread',
            ModUrlType.DirectDownload: 'https://github.com/SirHartley/x/releases/download/1/$file',
          },
        ),
    ];

/// Topic 36175, oddisz's list of mods, and topic 36288, Achievements -
/// Renewed's own thread, posted later. The list links the mod to GitHub
/// ("no thread yet"), not to 36288. [backLink] is whether 36288 links back to
/// the list, as the real thread does.
Future<void> _writeOddiszStore(String dir, {required bool backLink}) async {
  final store = JsonDataStore(dir);
  String topicUrl(int id) => 'https://fractalsoftworks.com/forum/index.php?topic=$id.0';
  String github(String repo) => 'https://github.com/andrzejsokolowski/$repo/releases/latest';
  await store.saveIndex([
    QbModSummary(topicId: 36175, title: "Oddish's Mods", author: 'oddisz', topicUrl: topicUrl(36175)),
    QbModSummary(topicId: 36288, title: '[0.98] Achievements - Renewed', author: 'oddisz', topicUrl: topicUrl(36288)),
  ]);
  await store.saveDetail(QbModDetail(
    topicId: 36175,
    title: "Oddish's Mods",
    author: 'oddisz',
    contentHtml: '<p>Rule Book - Renewed (no thread yet, links to GitHub). Per-campaign rules.</p>'
        '<p>Achievements - Renewed (no thread yet, links to GitHub). Achievements with hints.</p>',
    links: [
      LinkRef(url: github('starsector-rulebook-renewed'), text: 'Rule Book - Renewed', isExternal: true),
      LinkRef(url: github('starsector-achievements-renewed'), text: 'Achievements - Renewed', isExternal: true),
    ],
  ));
  await store.saveDetail(QbModDetail(
    topicId: 36288,
    title: '[0.98] Achievements - Renewed',
    author: 'oddisz',
    contentHtml: '<p>Achievements for the campaign, kept across all your saves.</p>',
    links: [
      LinkRef(url: github('starsector-achievements-renewed'), text: 'Download', isExternal: true),
      if (backLink) LinkRef(url: topicUrl(36175), text: "Oddish's Mods"),
    ],
  ));

  LlmMod main(String name, String repo) =>
      LlmMod(name: name, downloads: [LlmDownload(url: github(repo))]);
  final llm = LlmExtractionStore(dir, flushEveryN: 1000);
  final clusters = {for (final c in LlmCluster.values) c: LlmClusterRecord(version: c.version)};
  await llm.put(
    36175,
    LlmStoreEntry(
      postFingerprint: 'x',
      sharedVersion: 1,
      savedMods: [
        main('Rule Book - Renewed', 'starsector-rulebook-renewed'),
        main('Achievements - Renewed', 'starsector-achievements-renewed'),
      ],
      clusters: clusters,
    ),
  );
  await llm.put(
    36288,
    LlmStoreEntry(
      postFingerprint: 'x',
      sharedVersion: 1,
      savedMods: [main('Achievements - Renewed', 'starsector-achievements-renewed')],
      clusters: clusters,
    ),
  );
  await llm.flush();
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('catalog_merge'));
  tearDown(() => dir.deleteSync(recursive: true));

  group("a mod's own thread posted after the list that names it (topics 36175 and 36288)", () {
    test('a link back to the list makes the list\'s mod that thread\'s mod', () async {
      await _writeOddiszStore(dir.path, backLink: true);
      final inputs = await CatalogInputs.read(qbDataPath: dir.path, discordMods: const []);

      expect(inputs.pointers, {'forum:36175#Achievements - Renewed': 'forum:36288'});
      final achievements = inputs.listings.where((l) => l.mod.name.contains('Achievements')).toList();
      expect(achievements.map((l) => l.ref.key), ['forum:36288#Achievements - Renewed']);
      expect(inputs.listings.map((l) => l.ref.key), contains('forum:36175#Rule Book - Renewed'),
          reason: 'a mod with no thread of its own stays on the list');
    });

    test('with no link either way, each topic keeps its own listing', () async {
      await _writeOddiszStore(dir.path, backLink: false);
      final inputs = await CatalogInputs.read(qbDataPath: dir.path, discordMods: const []);

      expect(inputs.pointers, isEmpty);
      expect(
        inputs.listings.where((l) => l.mod.name.contains('Achievements')).map((l) => l.ref.id).toSet(),
        {'36175', '36288'},
      );
    });
  });

  test('with the LLM off, every kept forum topic and Discord thread gives one rules listing', () async {
    await _writeQbStore(dir.path, llmOn: false);
    final inputs = await CatalogInputs.read(qbDataPath: dir.path, discordMods: _hartleyOnDiscord());

    expect(inputs.forumTopics, 3, reason: 'topic 3 is dropped the same way the bundle drops it');
    expect(inputs.discordThreads, 3);
    expect(inputs.listings, hasLength(6));
    expect(inputs.listings.every((l) => l.origin == ListingOrigin.rules), isTrue);
    expect(inputs.collections, isEmpty);

    final names = inputs.listings.map((l) => l.mod.name).toList();
    expect(names, contains('Indexed Mod'), reason: 'named from its index line');
    expect(names, contains('Plain Mod'), reason: 'named from its title, release parts taken off');
  });

  test("each of Hartley's Discord threads joins its own mod on shared topic 34161", () async {
    await _writeQbStore(dir.path, llmOn: true);
    final inputs = await CatalogInputs.read(qbDataPath: dir.path, discordMods: _hartleyOnDiscord());
    expect(inputs.collections.single.mod.name, "Hartley's Miscellaneous Mods");

    final catalog = await ModCatalog.build(inputs: inputs, ids: ModIdStore(dir.path)..load());

    CatalogMod modFrom(String llmName) =>
        catalog.mods.singleWhere((m) => m.sourcePosts.any((p) => p.kind == SourceKind.forum && p.llmModName == llmName));

    final tithes = modFrom('Useful.Tithes');
    final pilum = modFrom('Big Pilum Energy');
    final disco = modFrom('Disco.Balls');
    final lost = modFrom('Lost.Sector');

    expect(tithes.discordPost?.id, '1424047145354268672');
    expect(pilum.discordPost?.id, '1355288516208103584');
    expect(disco.discordPost?.id, '1355297749679210787');
    expect(lost.discordPost, isNull, reason: 'Lost.Sector was never announced on Discord');

    // Four mods, four ids, and no mod called the topic's name.
    expect({tithes.id, pilum.id, disco.id, lost.id}, hasLength(4));
    expect(catalog.mods.where((m) => m.mod.name == "Hartley's Miscellaneous Mods"), isEmpty);
    // A Collection that never had an id gets no page.
    expect(catalog.collections, isEmpty);
  });

  test('the catalog file reads back as it was written', () async {
    await _writeQbStore(dir.path, llmOn: true);
    final inputs = await CatalogInputs.read(qbDataPath: dir.path, discordMods: _hartleyOnDiscord());
    final catalog = await ModCatalog.build(inputs: inputs, ids: ModIdStore(dir.path)..load());
    final file = File('${dir.path}/out/${ModCatalog.fileName}');
    await catalog.write(file);

    final back = ModCatalog.read(file)!;
    expect(back.mods.map((m) => m.id), catalog.mods.map((m) => m.id));
    expect(back.mods.first.sourcePosts, catalog.mods.first.sourcePosts);
    final json = file.readAsStringSync();
    expect(json, isNot(contains('confidence')));
    expect(json, isNot(contains(dir.path.replaceAll(r'\', r'\\'))));
  });

  test("a mod's old thread and its new one stay two mods, even with a Discord post matching both", () async {
    Listing forumListing(String topicId) => Listing(
          mod: ScrapedMod(
            name: 'Scy',
            authorsList: const ['Tartiflette'],
            gameVersionReq: '0.98a',
            sources: const [ModSource.Index],
            urls: {ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=$topicId.0'},
          ),
          ref: SourcePostRef(kind: SourceKind.forum, id: topicId),
        );
    final discord = Listing(
      mod: const ScrapedMod(
        name: 'Scy',
        authorsList: ['Tartiflette'],
        sources: [ModSource.Discord],
        urls: {
          ModUrlType.Discord: 'https://discord.com/channels/1/7/7',
          ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=29535.0',
        },
      ),
      ref: const SourcePostRef(kind: SourceKind.discord, id: '7'),
    );

    final catalog = await ModCatalog.build(
      inputs: CatalogListings(listings: [forumListing('8010'), discord, forumListing('29535')]),
      ids: ModIdStore(dir.path)..load(),
    );

    expect(catalog.mods, hasLength(2));
    final newer = catalog.mods.singleWhere((m) => m.forumPost?.id == '29535');
    expect(newer.discordPost?.id, '7', reason: 'the announcement links the new thread, so it joins that one');
    final older = catalog.mods.singleWhere((m) => m.forumPost?.id == '8010');
    expect(older.discordPost, isNull);
    expect(older.id, isNot(newer.id));
  });
}
