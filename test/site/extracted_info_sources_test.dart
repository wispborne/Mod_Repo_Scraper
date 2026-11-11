import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/bot/scraper/qb/models/assumed_download.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/forum_data_bundle.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_summary.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:mod_repo_scraper/catalog/extracted_info_choice.dart';
import 'package:mod_repo_scraper/catalog/listing.dart';
import 'package:mod_repo_scraper/catalog/mod_catalog.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';
import 'package:mod_repo_scraper/site/extracted_info_sources_file.dart';
import 'package:mod_repo_scraper/site/public_data_builder.dart';
import 'package:mod_repo_scraper/site/public_site_step.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Where each published piece of extracted info came from: [chooseExtractedInfoWithSources], the
/// builder's own choices, and `extracted-info-sources.json`.
void main() {
  const forumRef = SourcePostRef(kind: SourceKind.forum, id: '9175', llmModName: 'Nexerelin');
  const discordRef = SourcePostRef(kind: SourceKind.discord, id: '555', llmModName: 'Nex');

  LlmMod llmMod({
    String name = 'Nexerelin',
    List<String> downloads = const [],
    List<String>? nicknames,
    String? version,
    String? license,
    List<String>? needs,
  }) =>
      LlmMod(
        name: name,
        nicknames: nicknames,
        downloads: [for (final url in downloads) LlmDownload(url: url)],
        release: version == null ? null : LlmRelease(version: version),
        sourceCode: license == null ? null : LlmSourceCode(license: license),
        requirements: needs == null ? null : LlmRequirements(required: needs),
      );

  group('chooseExtractedInfoWithSources', () {
    test('names the answer each field was taken from', () {
      final chosen = chooseExtractedInfoWithSources([
        ExtractedInfoSource(llmMod(name: 'Nex', downloads: ['https://e/d.zip'], version: '1.3', license: 'GPL'),
            SourceKind.discord, ref: discordRef),
        ExtractedInfoSource(llmMod(downloads: ['https://e/f.zip'], version: '1.2', needs: ['LazyLib']),
            SourceKind.forum, ref: forumRef),
      ])!;

      expect(chosen.info.release!.version, '1.3');
      expect(chosen.sources['release.version'], const ExtractedInfoOrigin.post(discordRef));
      expect(chosen.sources['sourceCode.license'], const ExtractedInfoOrigin.post(discordRef));
      expect(chosen.sources['requirements.required'], const ExtractedInfoOrigin.post(forumRef));
      expect(chosen.sources['downloads'], const ExtractedInfoOrigin.post(forumRef));
      expect(chosen.sources['name'], const ExtractedInfoOrigin.post(forumRef));
      expect(chosen.sources.containsKey('changelog'), isFalse);
    });

    test('nicknames from two answers are merged, and say which', () {
      final chosen = chooseExtractedInfoWithSources([
        ExtractedInfoSource(llmMod(nicknames: ['Nex']), SourceKind.forum, ref: forumRef),
        ExtractedInfoSource(llmMod(name: 'Nex', nicknames: ['Nexerelin X']), SourceKind.discord, ref: discordRef),
      ])!;

      final origin = chosen.sources['nicknames']!;
      expect(origin.toJson(), 'merged');
      expect(origin.fromJson(), [
        {'kind': 'forum', 'id': '9175', 'llmName': 'Nexerelin'},
        {'kind': 'discord', 'id': '555', 'llmName': 'Nex'},
      ]);
    });

    test('chooseExtractedInfo still gives the same extracted info', () {
      final sources = [
        ExtractedInfoSource(llmMod(license: 'MIT'), SourceKind.discord),
        ExtractedInfoSource(llmMod(needs: ['MagicLib']), SourceKind.forum),
      ];
      expect(chooseExtractedInfo(sources)!.toMap(), chooseExtractedInfoWithSources(sources)!.info.toMap());
    });

    test('a source written out reads back the same', () {
      for (final origin in [
        const ExtractedInfoOrigin.post(forumRef),
        ExtractedInfoOrigin.rules,
        ExtractedInfoOrigin.merged,
        ExtractedInfoOrigin.several([forumRef, discordRef]),
      ]) {
        expect(ExtractedInfoOrigin.read(origin.toJson(), origin.fromJson()), origin);
      }
    });
  });

  group('the website build', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('extracted_info_sources'));
    tearDown(() => dir.deleteSync(recursive: true));

    final mod = ScrapedMod(
      name: 'Nexerelin',
      gameVersionReq: '0.98a',
      authorsList: const ['Histidine'],
      sources: const [ModSource.Index, ModSource.Discord],
      urls: {
        ModUrlType.Forum: 'https://fractalsoftworks.com/forum/index.php?topic=9175.0',
        ModUrlType.Discord: 'https://discord.com/channels/1/555',
      },
    );
    final catalog = ModCatalog(
      generatedAt: DateTime.utc(2026, 11, 5, 12),
      mods: [
        CatalogMod(id: 'nexerelin', mod: mod, sourcePosts: const [
          CatalogSourcePost(kind: SourceKind.forum, id: '9175', llmModName: 'Nexerelin'),
          CatalogSourcePost(kind: SourceKind.discord, id: '555', llmModName: 'Nex', foundBy: ListingOrigin.llm),
        ]),
      ],
    );
    final bundle = ForumDataBundle(
      updatedAt: DateTime.utc(2026, 11, 5),
      index: [
        QbModSummary(
          topicId: 9175,
          title: '[0.98a] Nexerelin',
          llm: LlmThreadData(mods: [
            llmMod(downloads: ['https://e/nex.zip'], version: '0.12.1', license: 'MIT'),
          ]),
        ),
      ],
      discordThreads: [
        DiscordThreadAnswer(threadId: '555', name: 'Nex', mods: [
          llmMod(name: 'Nex', version: '0.12.2', needs: ['LazyLib']),
        ]),
      ],
    );

    test('records each published field by its published name', () {
      final data = PublicDataBuilder(outputPath: p.join(dir.path, 'outputs'))
          .build(mods: catalog.mods, bundle: bundle);
      final sources = data.extractedInfoSources['nexerelin']!;

      expect(sources['modVersion'], const ExtractedInfoOrigin.post(discordRef));
      expect(sources['license'], const ExtractedInfoOrigin.post(forumRef));
      expect(sources['requirements.required'], const ExtractedInfoOrigin.post(discordRef));
      expect(sources['downloads'], const ExtractedInfoOrigin.post(forumRef));
      expect(sources['gameVersion'], ExtractedInfoOrigin.merged);
      expect(sources['authors'], ExtractedInfoOrigin.merged);
      // Nothing published, nothing recorded.
      expect(sources.containsKey('changelog'), isFalse);
    });

    test('downloads the rules found say so', () {
      final noLlm = ForumDataBundle(
        updatedAt: DateTime.utc(2026, 11, 5),
        index: [QbModSummary(topicId: 9175, title: '[0.98a] Nexerelin')],
        assumedDownloads: {
          '9175': [AssumedDownloadCandidate(originalUrl: 'https://e/rules.zip', resolvedDirectUrl: 'https://e/rules.zip', fileName: 'rules.zip')],
        },
      );
      final data = PublicDataBuilder(outputPath: p.join(dir.path, 'outputs'))
          .build(mods: [
        CatalogMod(id: 'nexerelin', mod: mod, sourcePosts: const [CatalogSourcePost(kind: SourceKind.forum, id: '9175')]),
      ], bundle: noLlm);
      expect(data.extractedInfoSources['nexerelin']!['downloads'], ExtractedInfoOrigin.rules);
    });

    test('is saved for the viewer under the catalog build time, and not published', () async {
      final outputs = p.join(dir.path, 'outputs');
      final dataPath = p.join(dir.path, 'qb_data');
      Directory(outputs).createSync(recursive: true);
      File(p.join(outputs, 'mod-catalog-details.json')).writeAsStringSync(bundle.toJson());
      File(p.join(dataPath, ExtractedInfoSourcesFile.oldFileName))
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');

      await PublicSiteStep(dataPath: dataPath, outputPath: outputs).afterMerge(catalog: catalog);

      final file = ExtractedInfoSourcesFile.fileIn(dataPath);
      expect(file.existsSync(), isTrue);
      expect(File(p.join(dataPath, ExtractedInfoSourcesFile.oldFileName)).existsSync(), isFalse,
          reason: 'the file under its old name is deleted');
      final saved = ExtractedInfoSourcesFile.fromMap(jsonDecode(file.readAsStringSync()) as Map<String, dynamic>);
      expect(saved.builtAt, catalog.generatedAt);
      expect(saved.mods.keys, ['nexerelin']);
      expect(saved.mods['nexerelin']!['modVersion'], const ExtractedInfoOrigin.post(discordRef));
      expect(
        Directory(outputs).listSync(recursive: true).where((f) => p.basename(f.path) == ExtractedInfoSourcesFile.fileName),
        isEmpty,
      );
    });
  });
}
