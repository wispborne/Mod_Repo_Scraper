import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:mod_repo_scraper/catalog/discord_posts.dart';
import 'package:mod_repo_scraper/catalog/takedowns.dart';
import 'package:mod_repo_scraper/manager/cancel_token.dart';
import 'package:mod_repo_scraper/manager/job.dart';
import 'package:mod_repo_scraper/manager/merge_snapshot_store.dart';
import 'package:mod_repo_scraper/manager/modrepo_service.dart';
import 'package:mod_repo_scraper/manager/run_reporter.dart';
import 'package:mod_repo_scraper/manager/scraper_settings.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Fails the test if anything tries to reach the network.
class _NoNetworkClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    fail('This job should not have gone near the network, but it asked for '
        '${request.url}');
  }
}

void main() {
  late Directory workDir;
  late ModRepoService service;
  late RecordingRunReporter reporter;

  Map<String, dynamic> mod(String name, String author, String source,
          Map<String, String> urls) =>
      {
        'name': name,
        'authorsList': [author],
        'gameVersionReq': '0.98a',
        'sources': [source],
        'urls': urls,
      };

  /// The forum side of the catalog: the QB store, holding the same two forum
  /// mods the forum cache does, each linked from one mod index line.
  void writeQbStore(String qbDataPath) {
    Directory(qbDataPath).createSync(recursive: true);
    Map<String, dynamic> summary(int topicId, String name, String author) => {
          'topicId': topicId,
          'title': '[0.98a] $name',
          'inModIndex': true,
          'author': author,
          'topicUrl': 'https://fractalsoftworks.com/forum/index.php?topic=$topicId.0',
          'scrapedAt': '2026-01-01T00:00:00.000Z',
          'indexLines': [
            {'name': name, 'author': author, 'gameVersion': '0.98a', 'category': 'Faction Mods'},
          ],
        };
    File(p.join(qbDataPath, 'mods-index.json')).writeAsStringSync(jsonEncode([
      summary(1234, 'Test Mod', 'Author Aaa'),
      summary(5678, 'Another Mod', 'Someone Else'),
    ]));
  }

  void writeSourceCaches() {
    File(p.join(workDir.path, 'forum_cache.json')).writeAsStringSync(jsonEncode({
      'items': [
        mod('Test Mod', 'Author Aaa', 'Index', {
          'Forum': 'https://fractalsoftworks.com/forum/index.php?topic=1234.0'
        }),
        mod('Another Mod', 'Someone Else', 'Index', {
          'Forum': 'https://fractalsoftworks.com/forum/index.php?topic=5678.0'
        }),
      ],
    }));
    File(p.join(workDir.path, 'nexus_cache.json')).writeAsStringSync(jsonEncode({
      'items': [
        mod('Test Mod', 'Author Aaa', 'NexusMods',
            {'NexusMods': 'https://www.nexusmods.com/starsector/mods/1'}),
      ],
    }));
    File(p.join(workDir.path, 'discord_cache.json')).writeAsStringSync(jsonEncode({
      'items': [
        mod('Discord Only Mod', 'Discord Author', 'Discord',
            {'Discord': 'https://discord.com/channels/1/2/3'}),
      ],
    }));
    writeQbStore(p.join(workDir.path, 'qb_data'));
  }

  /// A recording of Discord's own answers, holding one mod that is nowhere in
  /// `discord_cache.json`. Standing in for the file a dev machine leaves behind
  /// when `modrepo_use_cached` was on months ago.
  void writeDiscordRecording() {
    const serverId = '1';
    const channelId = '10';
    const threadId = '1000';
    final lines = <String>[];

    void record(String url, Object body) {
      lines.add(jsonEncode({
        'method': 'GET',
        'url': url,
        'statusCode': 200,
        'headers': <String, String>{},
        'body': jsonEncode(body),
      }));
    }

    record('https://discord.com/api/channels/$channelId',
        {'id': channelId, 'name': 'mod_updates'});
    record('https://discord.com/api/guilds/$serverId/threads/active', {
      'threads': [
        {'id': threadId, 'name': 'Stale Discord Mod', 'parent_id': channelId},
      ],
    });
    record(
      'https://discord.com/api/channels/$channelId/threads/archived/public?limit=100',
      {'threads': <dynamic>[], 'has_more': false},
    );
    record('https://discord.com/api/channels/$threadId',
        {'id': threadId, 'name': 'Stale Discord Mod', 'parent_id': channelId});
    record('https://discord.com/api/channels/$threadId/messages?limit=100', [
      {
        'id': '2000',
        'content': 'Stale Discord Mod\nAn old release.',
        'timestamp': '2026-01-01T00:00:00.000Z',
        'author': {'id': '3000', 'username': 'Discord Author'},
      },
    ]);

    File(p.join(workDir.path, 'discord_raw_cache.json'))
        .writeAsStringSync('${lines.join('\n')}\n');
  }

  setUp(() async {
    workDir = await Directory.systemTemp.createTemp('modrepo_service');
    reporter = RecordingRunReporter();
    service = ModRepoService(
      environment: ModRepoEnvironment(
        workingPath: workDir.path,
        outputPath: p.join(workDir.path, 'outputs'),
        snapshotPath: p.join(workDir.path, 'qb_data'),
      ),
      createNetworkClient: _NoNetworkClient.new,
    );
  });

  tearDown(() async {
    if (await workDir.exists()) await workDir.delete(recursive: true);
  });

  File outputFile(String name) => File(p.join(workDir.path, name));

  Map<String, dynamic> readJson(File file) =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  test('merging from saved files goes nowhere near the network', () async {
    writeSourceCaches();

    final outcome = await service.runJob(
      JobRequest.mergeModRepo(),
      reporter: reporter,
      runId: '20260722T120000Z-mergeModRepo',
    );

    expect(outcome.cancelled, isFalse);
    expect(outcome.errors, 0);
    // Four went in (2 Forum, 1 Nexus, 1 Discord), three came out (the Forum
    // "Test Mod" and the Nexus "Test Mod" merge into one group).
    expect(outcome.itemsTotal, 4);
    expect(outcome.itemsDone, 3);

    final repo = readJson(outputFile(p.join('outputs', 'ModRepo.json')));
    expect(repo['totalCount'], 3);
    expect(repo['lastUpdated'], isNotNull);
  });

  test('the saved Discord file wins over an older recording of the API',
      () async {
    writeSourceCaches();
    writeDiscordRecording();

    // Same environment, plus the Discord credentials the recording needs to be
    // read back. Nothing here reaches the network: the recording answers
    // everything, and anything it does not answer throws.
    final withDiscord = ModRepoService(
      environment: ModRepoEnvironment(
        workingPath: workDir.path,
        outputPath: p.join(workDir.path, 'outputs'),
        snapshotPath: p.join(workDir.path, 'qb_data'),
        discordAuthToken: 'not-a-real-token',
        discordServerId: '1',
        discordForumChannels: const {'10': '0.98a'},
      ),
      createNetworkClient: _NoNetworkClient.new,
    );

    await withDiscord.runJob(JobRequest.mergeModRepo(), reporter: reporter);

    final names = (readJson(outputFile(p.join('outputs', 'ModRepo.json')))
            ['items'] as List)
        .map((m) => (m as Map<String, dynamic>)['name'])
        .toList();
    expect(names, contains('Discord Only Mod'),
        reason: 'discord_cache.json is written after every successful scrape, '
            'so it is the fresher of the two');
    expect(names, isNot(contains('Stale Discord Mod')),
        reason: 'the recording is only ever written on a dev machine and can '
            'be months behind');
  });

  test('a merge saves its own snapshot as well as merge-debug.json', () async {
    writeSourceCaches();

    await service.runJob(
      JobRequest.mergeModRepo(),
      reporter: reporter,
      runId: '20260722T120000Z-mergeModRepo',
    );

    expect(outputFile('merge-debug.json').existsSync(), isTrue);

    final snapshots = MergeSnapshotStore(p.join(workDir.path, 'qb_data'));
    expect(snapshots.list().map((s) => s.id),
        ['20260722T120000Z-mergeModRepo']);
    final saved = snapshots.read('20260722T120000Z-mergeModRepo');
    expect(saved!.inputCount, 4);
    expect(saved.finalCount, 3);
  });

  test('debug collection off writes neither the debug file nor a snapshot',
      () async {
    writeSourceCaches();

    await service.runJob(
      JobRequest.mergeModRepo(collectMergeDebug: false),
      reporter: reporter,
      runId: '20260722T120000Z-mergeModRepo',
    );

    expect(outputFile(p.join('outputs', 'ModRepo.json')).existsSync(), isTrue);
    expect(outputFile('merge-debug.json').existsSync(), isFalse);
    expect(MergeSnapshotStore(p.join(workDir.path, 'qb_data')).list(), isEmpty);
  });

  test('a cancelled merge leaves the old output alone', () async {
    writeSourceCaches();
    // An earlier merge's output, which must survive.
    final repoFile = outputFile(p.join('outputs', 'ModRepo.json'));
    repoFile.parent.createSync(recursive: true);
    repoFile.writeAsStringSync('{"totalCount": 99}');

    final cancel = CancelToken()..cancel();
    final outcome = await service.runJob(
      JobRequest.mergeModRepo(),
      reporter: reporter,
      cancel: cancel,
      runId: '20260722T120000Z-mergeModRepo',
    );

    expect(outcome.cancelled, isTrue);
    expect(readJson(repoFile)['totalCount'], 99);
    expect(outputFile('merge-debug.json').existsSync(), isFalse);
    expect(MergeSnapshotStore(p.join(workDir.path, 'qb_data')).list(), isEmpty);
  });

  test('a merge cancelled while merging writes neither ModRepo.json nor mod-catalog.json', () async {
    writeSourceCaches();
    final repoFile = outputFile(p.join('outputs', 'ModRepo.json'));
    final catalogFile = outputFile(p.join('outputs', 'mod-catalog.json'));
    repoFile.parent.createSync(recursive: true);
    repoFile.writeAsStringSync('{"totalCount": 99}');
    catalogFile.writeAsStringSync('{"totalCount": 98}');

    final cancel = CancelToken();
    final outcome = await service.runJob(
      JobRequest.mergeModRepo(),
      reporter: _CancelOnPhase('Merge', cancel),
      cancel: cancel,
      runId: '20260722T120000Z-mergeModRepo',
    );

    expect(outcome.cancelled, isTrue);
    expect(readJson(repoFile)['totalCount'], 99);
    expect(readJson(catalogFile)['totalCount'], 98);
    expect(MergeSnapshotStore(p.join(workDir.path, 'qb_data')).list(), isEmpty);
  });

  test('a source asked for with no token set up is skipped, not failed',
      () async {
    writeSourceCaches();

    final outcome = await service.runJob(
      // Nexus has no token in this environment, so it should be skipped and
      // its saved results used.
      JobRequest.scrapeAndMerge(sources: {ModSourceKind.nexus}),
      reporter: reporter,
      runId: '20260722T120000Z-scrapeAndMerge',
    );

    expect(outcome.errors, 0);
    expect(outcome.cancelled, isFalse);
    expect(
        reporter.logs.any((l) => l.contains('Skipping Nexus')), isTrue,
        reason: 'the log should say why Nexus was skipped');
  });

  test('a source the job did not ask to fetch is not fetched, but its saved '
      'mods are still merged', () async {
    writeSourceCaches();

    await service.runJob(
      JobRequest.scrapeAndMerge(sources: {ModSourceKind.nexus}),
      reporter: reporter,
      runId: '20260722T120000Z-scrapeAndMerge',
    );

    expect(
        reporter.logs.any(
            (l) => l.contains('Skipping Forum') && l.contains('did not ask')),
        isTrue);
    expect(
        reporter.logs.any(
            (l) => l.contains('Skipping Discord') && l.contains('did not ask')),
        isTrue);

    final names = (readJson(outputFile(p.join('outputs', 'ModRepo.json')))
            ['items'] as List)
        .map((m) => (m as Map<String, dynamic>)['name'])
        .toList();
    expect(names, containsAll(['Another Mod', 'Discord Only Mod']),
        reason: 'not fetching a source must not take its mods out of '
            'ModRepo.json');
  });

  test('a merge asked for the old repo only leaves the catalog, the website '
      'and the merge data to the step after it', () async {
    writeSourceCaches();

    await service.runJob(
      const JobRequest(
          kind: JobKind.mergeModRepo,
          collectMergeDebug: true,
          oldRepoOnly: true),
      reporter: reporter,
      runId: '20260722T120000Z-rebuildFromSaved',
    );

    expect(outputFile(p.join('outputs', 'ModRepo.json')).existsSync(), isTrue);
    expect(outputFile(p.join('outputs', 'mod-catalog.json')).existsSync(),
        isFalse);
    expect(outputFile('merge-debug.json').existsSync(), isFalse);
    expect(reporter.phases, ['Forum', 'Discord', 'Nexus', 'Merge', 'Save']);
  });

  test('the merge job reports its phases in order', () async {
    writeSourceCaches();

    await service.runJob(JobRequest.mergeModRepo(), reporter: reporter);

    expect(reporter.phases,
        ['Forum', 'Discord', 'Nexus', 'Merge', 'Save', 'Website files']);
  });

  group('discord-posts.json', () {
    const serverId = '1';
    const channelId = '10';
    const threadId = '1000';

    /// Discord as the scrape sees it: one thread, the author's announcement and
    /// one update, then a reply by somebody else. [failMessages] makes reading
    /// the messages fail, as a dropped connection would.
    http.Client discord({bool failMessages = false}) => MockClient((request) async {
          final path = request.url.path;
          Object? body;
          if (path == '/api/channels/$channelId') {
            body = {'id': channelId, 'name': 'mod_updates'};
          } else if (path == '/api/guilds/$serverId/threads/active') {
            body = {
              'threads': [
                {'id': threadId, 'name': 'Fresh Mod 1.2', 'parent_id': channelId},
              ],
            };
          } else if (path == '/api/channels/$channelId/threads/archived/public') {
            body = {'threads': <dynamic>[], 'has_more': false};
          } else if (path == '/api/channels/$threadId') {
            body = {'id': threadId, 'name': 'Fresh Mod 1.2', 'parent_id': channelId};
          } else if (path == '/api/channels/$threadId/messages') {
            if (failMessages) return http.Response('gone', 500);
            body = [
              {
                'id': '2002',
                'content': 'Nice mod!',
                'timestamp': '2026-01-03T00:00:00.000Z',
                'author': {'id': '4000', 'username': 'Fan'},
              },
              {
                'id': '2001',
                'content': 'Update 1.2: fixed a crash.',
                'timestamp': '2026-01-02T00:00:00.000Z',
                'author': {'id': '3000', 'username': 'Discord Author'},
              },
              {
                'id': '2000',
                'content': 'Fresh Mod\nDownload: https://github.com/a/b/releases/download/1.2/fresh.zip',
                'timestamp': '2026-01-01T00:00:00.000Z',
                'author': {'id': '3000', 'username': 'Discord Author'},
              },
            ];
          }
          if (body == null) return http.Response('unexpected ${request.url}', 404);
          return http.Response(jsonEncode(body), 200);
        });

    ModRepoService serviceWith(http.Client client) => ModRepoService(
          environment: ModRepoEnvironment(
            workingPath: workDir.path,
            outputPath: p.join(workDir.path, 'outputs'),
            snapshotPath: p.join(workDir.path, 'qb_data'),
            discordAuthToken: 'not-a-real-token',
            discordServerId: serverId,
            discordForumChannels: const {channelId: '0.98a'},
          ),
          createNetworkClient: () => client,
        );

    File postsFile() => File(p.join(workDir.path, 'qb_data', 'discord-posts.json'));

    test("a Discord scrape saves each thread's opening run under its thread id", () async {
      await serviceWith(discord()).runJob(
        JobRequest.scrapeAndMerge(sources: {ModSourceKind.discord}),
        reporter: reporter,
      );

      final saved = DiscordPostsFile.read(postsFile());
      final thread = saved.threads[threadId]!;
      expect(thread.name, 'Fresh Mod 1.2');
      expect(thread.author, 'Discord Author');
      expect(thread.messages.map((m) => m.id), ['2000', '2001'],
          reason: 'the reply by somebody else ends the run');
    });

    test('a failed Discord scrape leaves the saved file alone', () async {
      postsFile().parent.createSync(recursive: true);
      postsFile().writeAsStringSync('{"old": "kept as it was"}');

      final outcome = await serviceWith(discord(failMessages: true)).runJob(
        JobRequest.scrapeAndMerge(sources: {ModSourceKind.discord}),
        reporter: reporter,
      );

      expect(outcome.errors, 1);
      expect(postsFile().readAsStringSync(), '{"old": "kept as it was"}');
    });

    test('a merge from saved files reads the file and never writes it', () async {
      writeSourceCaches();
      postsFile().parent.createSync(recursive: true);
      postsFile().writeAsStringSync('{"old": "kept as it was"}');

      await service.runJob(JobRequest.mergeModRepo(), reporter: reporter);

      expect(postsFile().readAsStringSync(), '{"old": "kept as it was"}');
    });
  });

  group('Discord channels', () {
    const serverId = '1';
    const oldChannel = '10';
    const newChannel = '20';

    /// Discord with two channels: the 0.97a one holding "Old Mod" and the
    /// 0.98.5a one holding "New Mod". Every path asked for is added to
    /// [asked].
    http.Client discord(List<String> asked) => MockClient((request) async {
          final path = request.url.path;
          asked.add(path);
          Map<String, dynamic> thread(String id, String name, String parent) =>
              {'id': id, 'name': name, 'parent_id': parent};
          List<Map<String, dynamic>> messages(String id, String text) => [
                {
                  'id': id,
                  'content': text,
                  'timestamp': '2026-01-01T00:00:00.000Z',
                  'author': {'id': '3000', 'username': 'Discord Author'},
                },
              ];
          final body = switch (path) {
            '/api/channels/$oldChannel' => {'id': oldChannel, 'name': 'mod_updates_098'},
            '/api/channels/$newChannel' => {'id': newChannel, 'name': 'mod_updates_0985'},
            '/api/guilds/$serverId/threads/active' => {
                'threads': [
                  thread('1000', 'Old Mod', oldChannel),
                  thread('2000', 'New Mod', newChannel),
                ],
              },
            '/api/channels/$oldChannel/threads/archived/public' ||
            '/api/channels/$newChannel/threads/archived/public' =>
              {'threads': <dynamic>[], 'has_more': false},
            '/api/channels/1000' => thread('1000', 'Old Mod', oldChannel),
            '/api/channels/2000' => thread('2000', 'New Mod', newChannel),
            '/api/channels/1000/messages' => messages('1001', 'Old Mod\nAn older release.'),
            '/api/channels/2000/messages' => messages('2001', 'New Mod\nA new release.'),
            _ => null,
          };
          if (body == null) return http.Response('unexpected ${request.url}', 404);
          return http.Response(jsonEncode(body), 200);
        });

    ModRepoService serviceWith(http.Client client, {String channelsToScrape = 'current'}) =>
        ModRepoService(
          environment: ModRepoEnvironment(
            workingPath: workDir.path,
            outputPath: p.join(workDir.path, 'outputs'),
            snapshotPath: p.join(workDir.path, 'qb_data'),
            discordAuthToken: 'not-a-real-token',
            discordServerId: serverId,
            discordForumChannels: const {oldChannel: '0.97a', newChannel: '0.98.5a'},
            discordChannelsToScrape: channelsToScrape,
          ),
          createNetworkClient: () => client,
        );

    Future<void> scrape(ModRepoService service, {List<String>? channels}) => service.runJob(
          JobRequest(
              kind: JobKind.scrapeAndMerge,
              modSources: const {ModSourceKind.discord},
              discordChannels: channels,
              oldRepoOnly: true),
          reporter: reporter,
        );

    List<String> savedNames() =>
        (readJson(outputFile('discord_cache.json'))['items'] as List)
            .map((m) => (m as Map<String, dynamic>)['name'] as String)
            .toList();

    test('the first scrape fetches every channel, since nothing is saved', () async {
      final asked = <String>[];
      await scrape(serviceWith(discord(asked)));

      expect(asked, contains('/api/channels/$oldChannel'));
      expect(savedNames(), unorderedEquals(['Old Mod', 'New Mod']));
      expect(readJson(outputFile('discord_channels.json')), {
        oldChannel: ['1000'],
        newChannel: ['2000'],
      });
    });

    test('after that, only the newest channel is fetched and the rest are kept', () async {
      await scrape(serviceWith(discord([])));

      final asked = <String>[];
      await scrape(serviceWith(discord(asked)));

      expect(asked, contains('/api/channels/$newChannel'));
      expect(asked.where((path) => path.contains(oldChannel) || path.contains('1000')), isEmpty,
          reason: 'the 0.97a channel is not current, so it is not fetched');
      expect(savedNames(), unorderedEquals(['Old Mod', 'New Mod']));
      final threads = DiscordPostsFile.read(
              File(p.join(workDir.path, 'qb_data', 'discord-posts.json')))
          .threads;
      expect(threads.keys, unorderedEquals(['1000', '2000']));
    });

    test('all fetches every channel every time', () async {
      await scrape(serviceWith(discord([])));

      final asked = <String>[];
      await scrape(serviceWith(discord(asked), channelsToScrape: 'all'));

      expect(asked, contains('/api/channels/$oldChannel'));
      expect(asked, contains('/api/channels/$newChannel'));
    });

    test("a job's own channel list wins over the setting", () async {
      await scrape(serviceWith(discord([])));

      final asked = <String>[];
      await scrape(serviceWith(discord(asked)), channels: ['0.97a']);

      expect(asked, contains('/api/channels/$oldChannel'));
      expect(asked, isNot(contains('/api/channels/$newChannel')));
      expect(savedNames(), unorderedEquals(['Old Mod', 'New Mod']));
    });

    test('the Fetch and update menu is told each channel and what is saved from it', () async {
      final service = serviceWith(discord([]));
      expect(service.fetchChoices(), {
        'discord': {
          'available': true,
          'channels': [
            {'id': newChannel, 'gameVersion': '0.98.5a', 'picked': true, 'savedThreads': null},
            {'id': oldChannel, 'gameVersion': '0.97a', 'picked': false, 'savedThreads': null},
          ],
        },
        'nexus': {'available': false},
      });

      await scrape(service);

      final channels = (service.fetchChoices()['discord'] as Map)['channels'] as List;
      expect(channels.map((c) => (c as Map)['savedThreads']), [1, 1]);
    });
  });

  test('the QB kinds are refused', () async {
    expect(
      () => service.runJob(JobRequest.rebuildBundle(), reporter: reporter),
      throwsA(isA<ArgumentError>()),
    );
  });

  group('takedowns in ModRepo.json until the switch', () {
    ScrapedMod scraped(String name, String author, Map<ModUrlType, String> urls) =>
        ScrapedMod(name: name, authorsList: [author], urls: urls);

    final fork = scraped('Diable Avionics (TIDAL FORK)', 'tidal5590',
        {ModUrlType.Discord: 'https://discord.com/channels/1/1507163509224509510/1507163509224509510'});
    final original = scraped('Diable Avionics', 'Tartiflette',
        {ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=10.0'});
    final flavor = scraped('Diable Avionics: Original Flavor', 'After, Tartiflette, Tidal',
        {ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=14.0'});
    final hartley = scraped("Hartley's Mods", 'SirHartley',
        {ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=34161.0'});

    test('the Tidal fork leaves and the other Diable Avionics mods stay', () {
      final log = <String>[];
      final kept = ModRepoService.withoutTakedowns(
        [fork, original, flavor],
        const TakedownList(mods: [
          ModTakedown(id: 'diable-avionics-tidal-fork', posts: ['discord:1507163509224509510'], on: '2026-10-22'),
        ]),
        log.add,
      );
      expect(kept.map((m) => m.name), ['Diable Avionics', 'Diable Avionics: Original Flavor']);
    });

    test('an author entry removes their mods, made with others too', () {
      final kept = ModRepoService.withoutTakedowns(
        [fork, original, flavor],
        const TakedownList(authors: [AuthorTakedown(names: ['tidal5590'], on: '2026-10-22')]),
        (_) {},
      );
      expect(kept.map((m) => m.name), ['Diable Avionics']);
    });

    test('a named key removes nothing, and says so', () {
      final log = <String>[];
      final kept = ModRepoService.withoutTakedowns(
        [hartley, original],
        const TakedownList(mods: [
          ModTakedown(id: 'useful-tithes', posts: ['forum:34161#Useful.Tithes'], on: '2026-10-22'),
        ]),
        log.add,
      );
      expect(kept, hasLength(2));
      expect(log.where((line) => line.contains('not applied to ModRepo.json')), hasLength(1));
    });

    test("a whole Discord post never takes out a shared topic's one old mod", () {
      // The old merge joined Useful.Tithes' Discord thread to topic 34161,
      // which in ModRepo.json is one mod standing for all four.
      final joined = scraped("Hartley's Mods", 'SirHartley', {
        ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=34161.0',
        ModUrlType.Discord: 'https://discord.com/channels/1/77/77',
      });
      final kept = ModRepoService.withoutTakedowns(
        [joined],
        const TakedownList(mods: [
          ModTakedown(id: 'useful-tithes', posts: ['discord:77', 'forum:34161#Useful.Tithes'], on: '2026-10-22'),
        ]),
        (_) {},
      );
      expect(kept, [joined]);
    });

    test('a list that cannot be read stops the job before ModRepo.json is written', () async {
      writeSourceCaches();
      final repo = outputFile(p.join('outputs', 'ModRepo.json'))
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('{"old": true}');
      File(p.join(workDir.path, 'qb_data', TakedownList.fileName)).writeAsStringSync('{ broken');

      await expectLater(
        service.runJob(JobRequest.mergeModRepo(), reporter: reporter),
        throwsA(isA<StateError>()),
      );
      expect(repo.readAsStringSync(), '{"old": true}');
      expect(outputFile(p.join('outputs', 'mod-catalog.json')).existsSync(), isFalse);
    });

    test('a merge leaves a taken-down Discord thread out of both files', () async {
      writeSourceCaches();
      const TakedownList(mods: [ModTakedown(id: 'discord-only-mod', posts: ['discord:2'], on: '2026-10-22')])
          .write(p.join(workDir.path, 'qb_data'));

      await service.runJob(JobRequest.mergeModRepo(), reporter: reporter);

      final repo = readJson(outputFile(p.join('outputs', 'ModRepo.json')));
      expect([for (final m in repo['items'] as List) m['name']], isNot(contains('Discord Only Mod')));
      final catalog = readJson(outputFile(p.join('outputs', 'mod-catalog.json')));
      expect([for (final m in catalog['items'] as List) m['name']], isNot(contains('Discord Only Mod')));
    });
  });
}

/// Asks the job to stop as soon as it reaches [phaseName].
class _CancelOnPhase extends RecordingRunReporter {
  final String phaseName;
  final CancelToken cancel;

  _CancelOnPhase(this.phaseName, this.cancel);

  @override
  void phase(String name) {
    super.phase(name);
    if (name == phaseName) cancel.cancel();
  }
}
