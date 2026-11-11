import 'dart:convert';
import 'dart:io';

import '../../catalog/discord_posts.dart';
import '../../site/version_compare.dart';
import 'discord_reader.dart';
import 'scraped_mod.dart';

/// Which of the configured Discord channels a scrape fetches, from the
/// `modrepo_discord_channels_to_scrape` setting or a job's own list.
///
/// `current` (the default, and what a blank value means) is the channel for
/// the newest game version, plus the channels whose mods still run on it
/// ([currentDiscordChannels]). `all` is every channel. Anything else is a list
/// of channels separated by commas, each named by its id or by the game
/// version written beside it in `modrepo_discord_forum_channels`.
///
/// A name that matches no channel is logged and left out. When nothing is
/// left, the current channels are fetched, so a typo never stops Discord being
/// read at all.
Set<String> discordChannelsToScrape(
  String? setting,
  Map<String, String> channels,
  void Function(String) log,
) {
  if (channels.isEmpty) return const {};
  final value = setting?.trim().toLowerCase() ?? '';
  if (value == 'all') return channels.keys.toSet();
  if (value.isEmpty || value == 'current') return currentDiscordChannels(channels);

  final chosen = <String>{};
  for (final name in value.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty)) {
    final matches = [
      for (final entry in channels.entries)
        if (entry.key == name || entry.value.toLowerCase() == name) entry.key,
    ];
    if (matches.isEmpty) {
      log('No Discord channel in modrepo_discord_forum_channels has the id or '
          'game version "$name". Ignoring it.');
    }
    chosen.addAll(matches);
  }
  if (chosen.isEmpty) {
    final current = currentDiscordChannels(channels);
    log('None of the Discord channels asked for is configured, so the current '
        'ones (${current.map((id) => channels[id]).join(', ')}) are fetched.');
    return current;
  }
  return chosen;
}

/// The channel for the newest game version, plus each channel whose game
/// version's mods still run on it (`runsModsFor`): 0.98.5a and 0.98a today.
Set<String> currentDiscordChannels(Map<String, String> channels) {
  final newest = newestDiscordChannel(channels);
  if (newest == null) return const {};
  return {
    for (final entry in channels.entries)
      if (entry.key == newest || runsModsOf(channels[newest]!, entry.value)) entry.key,
  };
}

/// The channel whose game version came out last. On a tie, the one listed
/// last. Null when there are no channels.
String? newestDiscordChannel(Map<String, String> channels) {
  String? newest;
  for (final entry in channels.entries) {
    if (newest == null || compareGameVersions(entry.value, channels[newest]!) >= 0) {
      newest = entry.key;
    }
  }
  return newest;
}

/// The key a Discord mod is filed under: its thread id, read from its Discord
/// link. For a post that is not in a thread, its message id.
String? discordModKey(ScrapedMod mod) => discordThreadIdOf(mod.urls?[ModUrlType.Discord]);

/// `discord_channels.json`: which channel each saved Discord mod and thread
/// came from, as channel id to thread ids. Written beside `discord_cache.json`
/// and under the same rule: only a scrape that worked replaces it.
///
/// It is what lets a scrape fetch only some channels and keep the rest from
/// the saved files. A channel with no entry here has nothing saved that can
/// be told apart, so it is fetched whatever the setting says.
class DiscordChannelsFile {
  static const String fileName = 'discord_channels.json';

  /// Reads [file]. A missing or unreadable file is an empty one, which means
  /// every channel is fetched on the next scrape.
  static Map<String, Set<String>> read(File file) {
    if (!file.existsSync()) return const {};
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is List) '${entry.key}': {for (final id in entry.value as List) '$id'},
      };
    } catch (_) {
      return const {};
    }
  }

  static Future<void> write(File file, Map<String, Set<String>> channels) async {
    final ids = channels.keys.toList()..sort();
    final json = const JsonEncoder.withIndent('  ').convert({
      for (final id in ids) id: (channels[id]!.toList()..sort()),
    });
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(json);
    await temp.rename(file.path);
  }
}

/// What was saved from the last Discord scrape.
class SavedDiscordResults {
  final List<ScrapedMod> mods;
  final Map<String, DiscordThreadPost> threads;
  final Map<String, Set<String>> channels;

  const SavedDiscordResults({
    this.mods = const [],
    this.threads = const {},
    this.channels = const {},
  });
}

/// [fresh], the channels this scrape fetched, with the saved mods and threads
/// of every other configured channel added back.
///
/// A channel that is no longer configured is not added back, so taking a
/// channel out of `modrepo_discord_forum_channels` takes its mods out too.
/// Where a thread is in both, the fresh copy wins.
DiscordReadResult withUnfetchedChannelsKept({
  required DiscordReadResult fresh,
  required Set<String> fetched,
  required Map<String, String> configured,
  required SavedDiscordResults saved,
}) {
  final freshKeys = {for (final keys in fresh.threadsByChannel.values) ...keys};
  final keptChannels = <String, Set<String>>{
    for (final id in configured.keys)
      if (!fetched.contains(id) && saved.channels[id] != null)
        id: saved.channels[id]!.difference(freshKeys),
  };
  final keptKeys = {for (final keys in keptChannels.values) ...keys};

  return DiscordReadResult(
    mods: [
      ...fresh.mods,
      ...saved.mods.where((mod) => keptKeys.contains(discordModKey(mod))),
    ],
    threads: {
      for (final entry in saved.threads.entries)
        if (keptKeys.contains(entry.key)) entry.key: entry.value,
      ...fresh.threads,
    },
    threadsByChannel: {...keptChannels, ...fresh.threadsByChannel},
  );
}
