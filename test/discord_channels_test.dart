import 'package:mod_repo_scraper/bot/scraper/discord_channels.dart';
import 'package:mod_repo_scraper/bot/scraper/discord_reader.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:mod_repo_scraper/catalog/discord_posts.dart';
import 'package:test/test.dart';

void main() {
  const channels = {
    '111': '0.97a',
    '333': '0.98.5a',
    '222': '0.98a',
  };

  group('discordChannelsToScrape', () {
    final logged = <String>[];
    setUp(logged.clear);

    test('current and blank pick the newest game version and the ones whose mods run on it', () {
      expect(discordChannelsToScrape('current', channels, logged.add), {'333', '222'});
      expect(discordChannelsToScrape('', channels, logged.add), {'333', '222'});
      expect(discordChannelsToScrape(null, channels, logged.add), {'333', '222'});
    });

    test('with no newer release that runs its mods, current is the newest channel alone', () {
      expect(currentDiscordChannels({'1': '0.97a', '2': '0.98a'}), {'2'});
    });

    test('0.98.5a is newer than 0.98a, and 0.98a newer than 0.97a', () {
      expect(newestDiscordChannel({'1': '0.98a', '2': '0.98.5a'}), '2');
      expect(newestDiscordChannel({'1': '0.98.5a', '2': '0.98a'}), '1');
      expect(newestDiscordChannel({'1': '0.97a', '2': '0.98a'}), '2');
    });

    test('all picks every channel', () {
      expect(discordChannelsToScrape('ALL', channels, logged.add), {'111', '222', '333'});
    });

    test('a list names channels by id or by game version', () {
      expect(discordChannelsToScrape('111, 0.98a', channels, logged.add), {'111', '222'});
      expect(logged, isEmpty);
    });

    test('an unknown name is logged and left out', () {
      expect(discordChannelsToScrape('0.98a,0.99a', channels, logged.add), {'222'});
      expect(logged.single, contains('0.99a'));
    });

    test('a list naming nothing known falls back to the current channels', () {
      expect(discordChannelsToScrape('0.99a', channels, logged.add), {'333', '222'});
      expect(logged, hasLength(2));
    });
  });

  group('withUnfetchedChannelsKept', () {
    ScrapedMod mod(String name, String threadId) => ScrapedMod(
          name: name,
          authorsList: const ['Someone'],
          urls: {ModUrlType.Discord: 'https://discord.com/channels/1/$threadId/$threadId'},
        );
    DiscordThreadPost thread(String id, String name) => DiscordThreadPost(threadId: id, name: name);

    final saved = SavedDiscordResults(
      mods: [mod('Old Mod', '1001'), mod('Stale New Mod', '3001'), mod('Gone Channel Mod', '9001')],
      threads: {
        '1001': thread('1001', 'Old Mod'),
        '3001': thread('3001', 'Stale New Mod'),
        '9001': thread('9001', 'Gone Channel Mod'),
      },
      channels: {
        '111': {'1001'},
        '333': {'3001'},
        '999': {'9001'},
      },
    );

    final fresh = DiscordReadResult(
      mods: [mod('Fresh Mod', '3002')],
      threads: {'3002': thread('3002', 'Fresh Mod')},
      threadsByChannel: {
        '333': {'3002'},
      },
    );

    final result = withUnfetchedChannelsKept(
      fresh: fresh,
      fetched: {'333'},
      configured: const {'111': '0.97a', '333': '0.98.5a'},
      saved: saved,
    );

    test('keeps the saved mods and threads of channels not fetched', () {
      expect(result.mods.map((m) => m.name), ['Fresh Mod', 'Old Mod']);
      expect(result.threads.keys, unorderedEquals(['1001', '3002']));
      expect(result.threadsByChannel, {
        '111': {'1001'},
        '333': {'3002'},
      });
    });

    test('a fetched channel replaces what was saved from it', () {
      expect(result.mods.map((m) => m.name), isNot(contains('Stale New Mod')));
    });

    test('a channel no longer configured is dropped', () {
      expect(result.mods.map((m) => m.name), isNot(contains('Gone Channel Mod')));
      expect(result.threadsByChannel.keys, isNot(contains('999')));
    });
  });
}
