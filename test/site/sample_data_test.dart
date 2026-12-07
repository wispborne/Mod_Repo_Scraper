import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/site/models/mod_conflict.dart';
import 'package:mod_repo_scraper/site/models/mod_release.dart';
import 'package:mod_repo_scraper/site/models/public_mod.dart';
import 'package:mod_repo_scraper/site/models/public_mod_detail.dart';
import 'package:test/test.dart';

/// The hand-written example files under `site/sample-data/` are what the
/// website is built against before the real files exist. If one of them drifts
/// from the models, the site is being built against a shape the scraper will
/// never produce — so every sample has to survive a round trip through its own
/// model with nothing added, dropped or changed.
void main() {
  Map<String, dynamic> readJson(String path) {
    final file = File(path);
    expect(file.existsSync(), isTrue, reason: '$path is missing');
    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }

  test('mods.json parses back into PublicModList without loss', () {
    final raw = readJson('site/sample-data/mods.json');
    final parsed = PublicModListMapper.fromMap(raw);

    expect(parsed.mods, hasLength(5));
    expect(parsed.toMap(), equals(raw));
    expect(parsed.mods.where((mod) => mod.gameModId != null), isNotEmpty,
        reason: 'the Mod id row needs a sample to be drawn against');
  });

  test('updates.json parses back into ModReleaseFeed without loss', () {
    final raw = readJson('site/sample-data/updates.json');
    final parsed = ModReleaseFeedMapper.fromMap(raw);

    expect(parsed.releases, hasLength(2));
    expect(parsed.toMap(), equals(raw));
  });

  test('conflicts.json parses without loss and matches the per-mod files', () {
    final raw = readJson('site/sample-data/conflicts.json');
    final parsed = ModConflictListMapper.fromMap(raw);

    expect(parsed.toMap(), equals(raw));
    expect(parsed.mods, isNotEmpty);
    for (final mod in parsed.mods) {
      final detail = PublicModDetailMapper.fromMap(
          readJson('site/sample-data/mods/${mod.modId}.json'));
      expect(mod.conflicts.map((c) => c.toMap()),
          [
            for (final c in detail.conflicts!)
              if (c.fromOtherMod != true) c.toMap(),
          ],
          reason: '${mod.modId} lists the same conflicts in both files, '
              "leaving out the ones copied from another mod's post");
    }
  });

  test('every per-mod file parses back into PublicModDetail without loss', () {
    final files = Directory('site/sample-data/mods')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        // A Collection's page file is not a mod's; it has its own test below.
        .where((f) => !(jsonDecode(f.readAsStringSync()) as Map).containsKey('collection'))
        .toList();
    expect(files, hasLength(5));

    for (final file in files) {
      final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final parsed = PublicModDetailMapper.fromMap(raw);
      expect(parsed.toMap(), equals(raw), reason: '${file.path} lost data');
    }
  });

  test('the samples cover a mod published from somebody else\'s thread', () {
    final threadOnly = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/lost-sector.json'));

    // The site has to be seen with one of these while it is being worked on,
    // or the "part of <thread>" line is written blind.
    expect(threadOnly.partOfThreadTitle, "Hartley's Miscellaneous Mods");
    expect(threadOnly.listing.partOfThreadTitle, threadOnly.partOfThreadTitle);
    expect(threadOnly.listing.sources, ['forum']);
    expect(threadOnly.downloads, isNotEmpty);
    // Its thread is about four mods, so the post is nobody's description.
    expect(threadOnly.descriptionIsGenerated, isTrue);
    expect(threadOnly.descriptionHtml, isNull);

    // Every other sample is a merged mod, and a merged mod never carries it.
    for (final id in const [
      'nexerelin',
      'quality-captains',
      'industrial-evolution',
      'lost-sector-2',
    ]) {
      final merged =
          PublicModDetailMapper.fromMap(readJson('site/sample-data/mods/$id.json'));
      expect(merged.partOfThreadTitle, isNull, reason: '$id is a merged mod');
      expect(merged.listing.partOfThreadTitle, isNull, reason: '$id is a merged mod');
    }
  });

  test('the samples cover a full mod, a Discord-only mod and one with add-ons',
      () {
    final full =
        PublicModDetailMapper.fromMap(readJson('site/sample-data/mods/nexerelin.json'));
    expect(full.forumUrl, isNotNull);
    expect(full.changelog, isNotEmpty);
    expect(full.downloads, isNotEmpty);

    // A Discord-only mod, read by the LLM like a forum mod: its facts come
    // from its Discord thread's answer.
    final discordOnly = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/quality-captains.json'));
    expect(discordOnly.forumUrl, isNull);
    expect(discordOnly.discordUrl, isNotNull);
    expect(discordOnly.changelog, isNotEmpty);
    expect(discordOnly.listing.requirements?.required, isNotEmpty);
    expect(discordOnly.listing.saveCompat?.adding?.answer, SaveAnswer.yes);
    expect(discordOnly.saveCompat?.adding?.quote, isNotNull);
    expect(discordOnly.license, isNotNull);

    final withAddons = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/industrial-evolution.json'));
    expect(withAddons.addons, hasLength(1));
    expect(withAddons.addons.single.role, PublicAddonRole.addon);
    expect(withAddons.addons.single.parentMod, 'Industrial.Evolution');

    // The mod page draws add-ons and other builds in two boxes, so one sample
    // has to carry both or that split is written blind.
    expect(discordOnly.addons.map((a) => a.role),
        [PublicAddonRole.addon, PublicAddonRole.variant]);
  });

  test('the samples cover a tidied name and a formatted description', () {
    final full = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/nexerelin.json'));
    expect(full.listing.name, contains('['),
        reason: 'one sample has to carry a raw thread title, or the site is '
            'never seen with one');
    expect(full.listing.displayName, 'Nexerelin');
    expect(full.descriptionHtml, contains('<p>'));
  });

  test('the samples cover two mods that share a name', () {
    // Dozens of names on the real site belong to more than one mod — a mod's
    // own older thread, a fork that kept the name, or two people who picked the
    // same one. Each page names the others, so one of these has to be here or
    // that panel is written blind.
    final hartleys = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/lost-sector.json'));
    final kissas = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/lost-sector-2.json'));

    expect(hartleys.sameNameMods.single.id, 'lost-sector-2');
    expect(kissas.sameNameMods.single.id, 'lost-sector');

    // The one fact that tells them apart, and the one the panel leads with.
    expect(hartleys.sameNameMods.single.threadLastPostOn, isNotNull);
    expect(kissas.sameNameMods.single.threadLastPostOn, isNotNull);
    expect(hartleys.sameNameMods.single.authors, isNotEmpty);

    // Every other sample's name is its own.
    for (final id in const ['nexerelin', 'quality-captains',
        'industrial-evolution']) {
      final only =
          PublicModDetailMapper.fromMap(readJson('site/sample-data/mods/$id.json'));
      expect(only.sameNameMods, isEmpty, reason: '$id shares its name with '
          'nothing');
    }
  });

  test('the samples cover a mod with a thread date and one without', () {
    final withThread = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/nexerelin.json'));
    expect(withThread.threadLastPostOn, isNotNull);
    expect(withThread.listing.threadLastPostOn, withThread.threadLastPostOn);

    // A Discord-only mod has no thread to have been posted on.
    final noThread = PublicModDetailMapper.fromMap(
        readJson('site/sample-data/mods/quality-captains.json'));
    expect(noThread.threadLastPostOn, isNull);
    expect(noThread.listing.threadLastPostOn, isNull);
  });

  test('every mod in the list has a per-mod file, and the two agree', () {
    final list = PublicModListMapper.fromMap(readJson('site/sample-data/mods.json'));

    for (final mod in list.mods) {
      final detail = PublicModDetailMapper.fromMap(
          readJson('site/sample-data/mods/${mod.id}.json'));
      expect(detail.listing.toMap(), equals(mod.toMap()),
          reason: '${mod.id} is written two different ways');
    }
  });

  test("the samples cover a Collection's page, listing mods the list has", () {
    // A post that turned out to hold several mods keeps the address it had,
    // as a page of its mods. The sample assumes this one had a page before.
    final raw = readJson('site/sample-data/mods/hartleys-miscellaneous-mods.json');
    final collection = raw['collection'] as Map<String, dynamic>;
    expect(collection['name'], "Hartley's Miscellaneous Mods");
    expect(collection['forumUrl'], contains('topic=34161'));

    final list = PublicModListMapper.fromMap(readJson('site/sample-data/mods.json'));
    final listed = {for (final mod in list.mods) mod.id: mod.toMap()};
    for (final mod in collection['mods'] as List) {
      final record = PublicModMapper.fromMap(mod as Map<String, dynamic>);
      expect(listed[record.id], equals(record.toMap()),
          reason: '${record.id} is written differently on the Collection page');
    }
  });
}
