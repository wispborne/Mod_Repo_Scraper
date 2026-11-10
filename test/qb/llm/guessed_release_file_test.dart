import 'package:mod_repo_scraper/bot/scraper/qb/llm/guessed_release_file.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:test/test.dart';

const _page =
    'https://github.com/LastAi/Starsector-ReadAloud/releases/tag/v0.1.0-alpha';
const _file =
    'https://github.com/LastAi/Starsector-ReadAloud/releases/download/v0.1.0-alpha/ReadAloud-0.1.0-alpha.zip';

LlmDownload _download({String url = _page, String? file = _file}) =>
    LlmDownload(
      url: url,
      label: 'Read Aloud 0.1.0 Alpha',
      resolvedDirectUrl: file,
      sourceHost: 'GitHub',
      fileName: file == null ? null : 'ReadAloud-0.1.0-alpha.zip',
      confidence: 'high',
    );

LlmMod _mod(String name, String role, List<LlmDownload> downloads) =>
    LlmMod(name: name, role: role, downloads: downloads);

void main() {
  // Topic 36271: one release page, two zips, and the resolver picks the first.
  test('an add-on linking the main mod\'s release page loses the guessed file',
      () {
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('Read Aloud', LlmModRole.main, [_download()]),
      _mod('Read Aloud: AI Voices', LlmModRole.addon, [_download()]),
    ]);

    final main = mods[0].downloads.single;
    expect(main.resolvedDirectUrl, _file);
    expect(main.requiresManualStep, isFalse);

    final addon = mods[1].downloads.single;
    expect(addon.url, _page);
    expect(addon.resolvedDirectUrl, isNull);
    expect(addon.fileName, isNull);
    expect(addon.requiresManualStep, isTrue);
  });

  // Topic 35199: the release's first zip is the add-on's.
  test('a file named after the add-on stays with the add-on', () {
    const page = 'https://github.com/eniteris/TwitchBridge/releases';
    const file =
        'https://github.com/eniteris/TwitchBridge/releases/download/v1/ChattersCrew_1.0.zip';
    LlmDownload download() => LlmDownload(
          url: page,
          resolvedDirectUrl: file,
          fileName: 'ChattersCrew_1.0.zip',
          confidence: 'high',
        );
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('TwitchBridge', LlmModRole.main, [download()]),
      _mod('ChattersCrew', LlmModRole.addon, [download()]),
    ]);

    expect(mods[0].downloads.single.url, page);
    expect(mods[0].downloads.single.resolvedDirectUrl, isNull);
    expect(mods[0].downloads.single.requiresManualStep, isTrue);
    expect(mods[1].downloads.single.resolvedDirectUrl, file);
  });

  test('a file no mod is named after stays with the main mod', () {
    LlmDownload download() => LlmDownload(
          url: _page,
          resolvedDirectUrl: _file,
          fileName: 'release.zip',
          confidence: 'high',
        );
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('Alpha', LlmModRole.main, [download()]),
      _mod('Beta', LlmModRole.addon, [download()]),
    ]);
    expect(mods[0].downloads.single.resolvedDirectUrl, _file);
    expect(mods[1].downloads.single.resolvedDirectUrl, isNull);
  });

  group('with the release\'s archives known', () {
    const aiFile =
        'https://github.com/LastAi/Starsector-ReadAloud/releases/download/v0.1.0-alpha/ReadAloudAI-0.1.0-alpha.zip';

    test('topic 36271: the add-on gets its own zip', () {
      final mods = withoutFilesGuessedForAnotherMod([
        _mod('Read Aloud', LlmModRole.main, [_download()]),
        _mod('Read Aloud: AI Voices', LlmModRole.addon, [_download()]),
      ], releaseFiles: {
        _page: [_file, aiFile],
      });

      expect(mods[0].downloads.single.resolvedDirectUrl, _file);
      final addon = mods[1].downloads.single;
      expect(addon.resolvedDirectUrl, aiFile);
      expect(addon.fileName, 'ReadAloudAI-0.1.0-alpha.zip');
      expect(addon.requiresManualStep, isFalse);
    });

    test('an add-on that had lost its file gets its own zip back', () {
      final stripped = withoutFilesGuessedForAnotherMod([
        _mod('Read Aloud', LlmModRole.main, [_download()]),
        _mod('Read Aloud: AI Voices', LlmModRole.addon, [_download()]),
      ]);
      final mods = withoutFilesGuessedForAnotherMod(stripped, releaseFiles: {
        _page: [_file, aiFile],
      });
      expect(mods[1].downloads.single.resolvedDirectUrl, aiFile);
      expect(mods[1].downloads.single.requiresManualStep, isFalse);
    });

    test('topic 35199: the main mod gets its own zip, not the first one', () {
      const page = 'https://github.com/eniteris/TwitchBridge/releases';
      const crew =
          'https://github.com/eniteris/TwitchBridge/releases/download/release/ChattersCrew_1.0.zip';
      const bridge =
          'https://github.com/eniteris/TwitchBridge/releases/download/release/TwitchBridge_1.0.zip';
      LlmDownload download() => LlmDownload(
          url: page, resolvedDirectUrl: crew, fileName: 'ChattersCrew_1.0.zip');
      final mods = withoutFilesGuessedForAnotherMod([
        _mod('TwitchBridge', LlmModRole.main, [download()]),
        _mod('ChattersCrew', LlmModRole.addon, [download()]),
      ], releaseFiles: {
        page: [crew, bridge],
      });
      expect(mods[0].downloads.single.resolvedDirectUrl, bridge);
      expect(mods[0].downloads.single.fileName, 'TwitchBridge_1.0.zip');
      expect(mods[1].downloads.single.resolvedDirectUrl, crew);
    });

    test('a mod no file is named after keeps only the page link', () {
      final mods = withoutFilesGuessedForAnotherMod([
        _mod('Read Aloud', LlmModRole.main, [_download()]),
        _mod('Voice Pack', LlmModRole.addon, [_download()]),
      ], releaseFiles: {
        _page: [_file, aiFile],
      });
      expect(mods[0].downloads.single.resolvedDirectUrl, _file);
      expect(mods[1].downloads.single.resolvedDirectUrl, isNull);
      expect(mods[1].downloads.single.requiresManualStep, isTrue);
    });

    test('nothing to change gives the same list back', () {
      final before = [
        _mod('Read Aloud', LlmModRole.main, [_download()]),
        _mod('Read Aloud: AI Voices', LlmModRole.addon,
            [_download(file: aiFile)]),
      ];
      final after = withoutFilesGuessedForAnotherMod(before, releaseFiles: {
        _page: [_file, aiFile],
      });
      expect(identical(after, before), isTrue);
    });
  });

  test('a variant is treated like an add-on', () {
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('Read Aloud', LlmModRole.main, [_download()]),
      _mod('Read Aloud Lite', LlmModRole.variant, [_download()]),
    ]);
    expect(mods[1].downloads.single.resolvedDirectUrl, isNull);
  });

  test('a link straight to the same file is kept', () {
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('Read Aloud', LlmModRole.main, [_download(url: _file)]),
      _mod('Read Aloud: AI Voices', LlmModRole.addon, [_download(url: _file)]),
    ]);
    expect(mods[1].downloads.single.resolvedDirectUrl, _file);
  });

  test('an add-on with its own release page keeps its file', () {
    const otherPage = 'https://github.com/LastAi/Other/releases';
    const otherFile =
        'https://github.com/LastAi/Other/releases/download/v1/Other.zip';
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('Read Aloud', LlmModRole.main, [_download()]),
      _mod('Other', LlmModRole.addon,
          [_download(url: otherPage, file: otherFile)]),
    ]);
    expect(mods[1].downloads.single.resolvedDirectUrl, otherFile);
  });

  test('two main mods are left alone', () {
    final mods = withoutFilesGuessedForAnotherMod([
      _mod('One', LlmModRole.main, [_download()]),
      _mod('Two', LlmModRole.main, [_download()]),
    ]);
    expect(mods[1].downloads.single.resolvedDirectUrl, _file);
  });
}
