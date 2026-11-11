import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/download_resolver.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/extraction_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/llm_client.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/post_extractor.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/post_reducer.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/prompt.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_detail.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:test/test.dart';

/// A scripted [LlmClient]: each call returns (or throws) the next behavior.
class _FakeLlmClient implements LlmClient {
  final List<Object> behaviors; // LlmResponse to return, or Object to throw
  int callCount = 0;

  /// The temperature each call was made with, in order — lets a test check that
  /// a retry bumped it.
  final List<double> temperatures = [];

  /// The schema each call carried (or null), in order.
  final List<Map<String, dynamic>?> schemas = [];

  _FakeLlmClient(this.behaviors);

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    temperatures.add(request.temperature);
    schemas.add(request.jsonSchema);
    final i = callCount < behaviors.length ? callCount : behaviors.length - 1;
    callCount++;
    final behavior = behaviors[i];
    if (behavior is LlmResponse) return behavior;
    throw behavior;
  }
}

LlmResponse _json(String content, {String? finishReason}) =>
    LlmResponse(content: content, totalTokens: 42, finishReason: finishReason);

QbModDetail _detail(int topicId, String html,
        {List<LinkRef> links = const [],
        List<ImageRef> images = const [],
        String title = ''}) =>
    QbModDetail(
        topicId: topicId,
        contentHtml: html,
        links: links,
        images: images,
        title: title);

DownloadCandidate _rule(String sourceUrl, String resolvedUrl,
        {DownloadConfidence confidence = DownloadConfidence.high,
        String? archiveFilename}) =>
    DownloadCandidate(
      sourceUrl: sourceUrl,
      resolvedUrl: resolvedUrl,
      confidence: confidence,
      archiveFilename: archiveFilename,
    );

void main() {
  late Directory tempDir;
  late LlmExtractionStore store;
  late QbDownloadResolver resolver;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('llm_test');
    // Large flush threshold so we read the in-memory map, not disk cadence.
    store = LlmExtractionStore(tempDir.path, flushEveryN: 1000);
    // A resolver over a stub HTTP client, so resolving an LLM-only link never
    // touches the network. Empty 200s make host probes (Drive, GitHub) fall
    // back to a plain candidate instead of hanging.
    resolver = QbDownloadResolver(
      client: MockClient((req) async => http.Response('', 200)),
      dataPath: tempDir.path,
    );
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  PostExtractor makeExtractor(
    _FakeLlmClient client, {
    int maxConsecutiveFailures = 10,
    int? maxTopics,
    bool generateSummaries = false,
  }) =>
      PostExtractor(
        client: client,
        store: store,
        resolver: resolver,
        dataPath: tempDir.path,
        maxConsecutiveFailures: maxConsecutiveFailures,
        maxTopics: maxTopics,
        generateSummaries: generateSummaries,
      );

  // --- Small readers over the new per-thread mods shape ---

  List<LlmMod> modsOf(int id) => store.get(id)?.mods ?? const [];

  List<LlmDownload> downloadsOf(int id) =>
      modsOf(id).expand((m) => m.downloads).toList();

  /// The first mod, or null when the thread has no (kept) mod.
  LlmMod? extrasOf(int id) {
    final ms = modsOf(id);
    return ms.isEmpty ? null : ms.first;
  }

  group('PostReducer', () {
    test('keeps links inside spoiler boxes', () {
      final html = 'Intro text '
          '<div class="sp-wrap"><div class="sp-body">'
          '<a href="https://example.com/mod.zip">Download</a>'
          '</div></div>';
      final reduced = PostReducer.reduce(html);
      expect(reduced.links.map((l) => l.url), contains('https://example.com/mod.zip'));
      expect(reduced.urlSet, contains('https://example.com/mod.zip'));
    });

    test('a code block ends its line', () {
      // A Discord post's last list item sat in a code block, and ran into the
      // download line after it.
      final reduced = PostReducer.reduce(
          '<pre><code>* Some code refactors</code></pre><p>Download here</p>');
      expect(reduced.text, contains('* Some code refactors\n'));
    });

    test('a link is left where it sat, beside its own words', () {
      final reduced = PostReducer.reduce(
          'Get it here: <a href="https://example.com/mod.zip">Download</a>');
      expect(reduced.text,
          'Get it here: Download [link: https://example.com/mod.zip]');
    });

    test('a badge-image link still lands next to the mod it belongs to', () {
      // Topic 35651's shape: every download is a shields.io badge inside a link
      // with no words of its own, and the mod's name is the line after it. The
      // URL has to stay by that name or nothing says which mod it downloads.
      final reduced = PostReducer.reduce(
          '<a href="https://github.com/x/Starsector-CFF-Kwin/archive/main.zip">'
          '<img src="https://img.shields.io/badge/KWIN-v1.0.5" alt=""></a><br>'
          "<strong>Kwin's Sector Industry Compilation</strong><br>"
          'Adds four lore-rich corporations.<br><br>'
          '<a href="https://github.com/x/Starsector-CFF-FarsightDrive/archive/main.zip">'
          '<img src="https://img.shields.io/badge/FARSIGHT-v4.3.4" alt=""></a><br>'
          '<strong>Farsight Drive</strong><br>'
          'Adds a secretive Eridani biotech faction.');

      final lines = reduced.text.split('\n');
      final kwin = lines.indexWhere((l) => l.contains('Sector Industry'));
      final farsight = lines.indexWhere((l) => l.contains('Farsight Drive'));
      expect(kwin, greaterThan(0));
      expect(farsight, greaterThan(kwin));
      expect(lines[kwin - 1], contains('Starsector-CFF-Kwin'));
      expect(lines[farsight - 1], contains('Starsector-CFF-FarsightDrive'));
    });

    test('an anchor that is not a link is left as its words alone', () {
      final reduced = PostReducer.reduce('see <a href="#top">the top</a>');
      expect(reduced.text, 'see the top');
    });
  });

  group('checking answers against the post', () {
    test('invented URL is dropped, real one kept', () async {
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Mod",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/mod.zip",
          "label": "Download",
          "type": "direct"
        },
        {
          "url": "https://invented.example/fake.zip",
          "label": "x",
          "type": "direct"
        }
      ]
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);

      await extractor.extractForTopic(
        _detail(1, '<a href="https://example.com/mod.zip">Download</a>'),
        [],
      );

      expect(downloadsOf(1).map((d) => d.url), ['https://example.com/mod.zip']);
    });

    test('pulls the JSON out of a chatty reply with prose around it', () async {
      // Some local GGUFs ignore "JSON only" and wrap the object in prose. The
      // download URL "https://x.com/a{b}.zip" also proves brace-in-string is
      // handled: the "}" inside the URL must not end the object early.
      final client = _FakeLlmClient([
        _json('Here\'s a thinking process:\n'
            '{"mods":[{"name":"a","role":"main","downloads":[{"url":"https://x.com/a{b}.zip","label":"a","type":"direct"}]}]}\n'
            'Hope that helps!'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(85, '<a href="https://x.com/a{b}.zip">a</a>',
            links: [
              LinkRef(url: 'https://x.com/a{b}.zip', text: 'a', isExternal: true)
            ]),
        [],
      );
      expect(downloadsOf(85).single.url, 'https://x.com/a{b}.zip');
    });

    test('keeps a URL the parser found but the reducer regex missed', () async {
      // The download link is written without quotes and has round brackets in
      // its path, so the reducer garbles it — but the page reader read it
      // cleanly, so it sits in detail.links. The check must fall back to that
      // fuller list.
      const url = 'https://example.com/hidden_(v2).zip';
      final html = '<a href=$url>Get it</a>';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$url","label":"Get it","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);

      // Confirm the reducer alone does NOT see this URL.
      final reduced = PostReducer.reduce(html);
      expect(reduced.urlSet, isNot(contains(url)));

      await extractor.extractForTopic(
        _detail(70, html,
            links: [LinkRef(url: url, text: 'Get it', isExternal: true)]),
        [],
      );

      expect(downloadsOf(70).map((d) => d.url), contains(url));
    });

    test('keeps a clean Drive link when the post link has junk on the end',
        () async {
      // Real case: the post's href has a stray "//link" glued on, and the
      // model returned the clean share URL. Both point at the same file, so the
      // check must accept it via the direct-download form.
      const clean =
          'https://drive.google.com/file/d/1ruyXhd3QekMrnkW-QF021TTSrdH3DAj6/view?usp=sharing';
      const inPost = '$clean//link';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Alice Blue","role":"main","downloads":[{"url":"$clean","label":"Alice Blue","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);

      await extractor.extractForTopic(
        _detail(71, '<a href="$inPost">Alice Blue</a>',
            links: [LinkRef(url: inPost, text: 'Alice Blue', isExternal: true)]),
        [],
      );

      expect(downloadsOf(71).map((d) => d.url), contains(clean));
    });

    test('grounds text separated by &nbsp; in the post', () async {
      // Post keeps the literal entity; the model reads it back as a space.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"license":"CC BY-NC"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(60, 'License: CC&nbsp;BY-NC'),
        [],
      );
      expect(extrasOf(60)!.sourceCode!.license, 'CC BY-NC');
    });

    test('keeps an AI-use statement with &nbsp; in the post', () async {
      // Topic 33697: the post's "except&nbsp; the" is "except the" to the
      // model, and the whole answer used to be dropped for it.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","aiUse":{"startsWith":"Some or all assets and code in this","endsWith":"except the code and ship stats are ai","usesAi":true,"uses":[{"area":"sprites","how":"edited"}]},"sourceCode":{"license":"MIT"}}]}'),
      ]);
      await makeExtractor(client).extractForTopic(
        _detail(
            62,
            'Some or all assets and code in this mod were created using AI '
            'tools:<br>everything except&nbsp; the code and ship stats are ai'
            '<br>License: MIT'),
        [],
      );
      final aiUse = extrasOf(62)!.aiUse!;
      expect(aiUse.usesAi, isTrue);
      expect(aiUse.quote, contains('everything except the code'));
      expect(aiUse.quote, isNot(contains('nbsp')));
    });

    test('keeps description anchors with &nbsp; in the post', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"license":"MIT"},"description":{"startsWith":"A faction for those who","endsWith":"with a love of freedom"}}]}'),
      ]);
      await makeExtractor(client).extractForTopic(
        _detail(63, 'A faction&nbsp;for those who like it, with a love&nbsp;of '
            'freedom. License: MIT'),
        [],
      );
      expect(modsOf(63).single.description, isNotNull);
    });

    test('stores no &nbsp; the model copied from the post', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","aiUse":{"quote":"Art made with&nbsp;AI tools&nbsp;","usesAi":true},"sourceCode":{"license":"MIT"}}]}'),
      ]);
      await makeExtractor(client).extractForTopic(
        _detail(64, 'Art made with&nbsp;AI tools&nbsp;<br>License: MIT'),
        [],
      );
      expect(extrasOf(64)!.aiUse!.quote, 'Art made with AI tools');
    });

    test('stores no &nbsp; in a label taken from the list of links', () async {
      const url = 'https://x.example/mod.zip';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"linkNumber":1}]}]}'),
      ]);
      await makeExtractor(client).extractForTopic(
        _detail(65, '<a href="$url">==&nbsp; DOWNLOAD&nbsp; ==</a>',
            links: [
              LinkRef(
                  url: url,
                  text: '==&nbsp; DOWNLOAD&nbsp; ==',
                  isExternal: true),
            ]),
        [],
      );
      expect(downloadsOf(65).single.label, '== DOWNLOAD ==');
    });

    test('license from an alt-text badge grounds', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"license":"MIT"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(61,
            '<img alt="License: MIT" src="https://img.shields.io/badge/x">'),
        [],
      );
      expect(extrasOf(61)!.sourceCode!.license, 'MIT');
    });

    test('license grounds via a license link even if the name is not in text',
        () async {
      // A Creative Commons badge: the canonical name is not spelled out, only
      // linked. The model naming it is still grounded.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"license":"CC BY-NC 4.0"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(62,
            'Released under this license: <a href="https://creativecommons.org/licenses/by-nc/4.0/">badge</a>'),
        [],
      );
      expect(extrasOf(62)!.sourceCode!.license, 'CC BY-NC 4.0');
    });

    test('invented license with no supporting link or text is dropped',
        () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"","role":"main","sourceCode":{"license":"WTFPL"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(63, 'A cool mod with some ships. No license mentioned.'),
        [],
      );
      expect(extrasOf(63)?.sourceCode?.license, isNull);
    });

    test('version not present in post is left blank', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"","role":"main","release":{"version":"9.9.9-invented"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(2, 'A mod, version 1.0.'), []);
      expect(extrasOf(2)?.release?.version, isNull);
    });

    test('the mods a post says are needed are kept', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","requirements":{"required":["LazyLib","MagicLib"]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(70, 'My cool mod. Requires LazyLib and MagicLib to run.'),
        [],
      );
      expect(extrasOf(70)?.requirements?.required, ['LazyLib', 'MagicLib']);
    });

    test('a needed mod the post never names is dropped', () async {
      // Asked what a mod needs, a model will offer LazyLib whether the post
      // said so or not — so the post has to say so.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","requirements":{"required":["LazyLib"]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(71, 'My cool mod. It stands on its own.'),
        [],
      );
      expect(extrasOf(71)?.requirements?.required, isNull);
    });

    test('a mod does not need itself', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","requirements":{"required":["My Mod","LazyLib"]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(72, 'My Mod is here. Requires LazyLib.'),
        [],
      );
      expect(extrasOf(72)?.requirements?.required, ['LazyLib']);
    });

    test('a mod named twice is only needed once', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","requirements":{"required":["LazyLib","lazylib"]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(73, 'My cool mod. Requires LazyLib.'),
        [],
      );
      expect(extrasOf(73)?.requirements?.required, hasLength(1));
    });

    test('the mods a post says are optional are kept apart from the needed ones',
        () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","requirements":{"required":["LazyLib"],"optional":["Nexerelin","LazyLib","GraphicsLib"]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(74, 'My cool mod. Requires LazyLib. Optional: Nexerelin.'),
        [],
      );
      expect(extrasOf(74)?.requirements?.required, ['LazyLib']);
      expect(extrasOf(74)?.requirements?.optional, ['Nexerelin'],
          reason: 'LazyLib is required, and the post never names GraphicsLib');
    });

    test('a conflict needs a quote from the post that names the mod',
        () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","requirements":{"required":["LazyLib"]},"conflicts":[{"name":"Particle Engine","quote":"Particle Engine may rarely crash."},{"name":"LazyLib","quote":"Requires LazyLib."},{"name":"Nexerelin","quote":"Particle Engine may rarely crash."},{"name":"GraphicsLib","quote":"Breaks GraphicsLib."}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(75,
            'My cool mod. Requires LazyLib. Particle Engine may rarely crash.'),
        [],
      );
      expect(extrasOf(75)?.conflicts?.map((c) => (c.name, c.quote)),
          [('Particle Engine', 'Particle Engine may rarely crash.')],
          reason: 'LazyLib is required. The Nexerelin quote does not name it. '
              'The post never says GraphicsLib breaks.');
    });

    test('a conflict quote may run past a linked mod name', () async {
      // PatchLib (topic 36191) links "Mikohime 28" in the middle of its
      // warning. Our [link: …] note after the name must not stop the quote
      // from matching.
      const url = 'https://fractalsoftworks.com/forum/index.php?topic=35977.0';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","conflicts":[{"name":"Mikohime 28","quote":"Not compatible with Java 25 mods (like Mikohime 28). However, Fast Rendering fixes the issue.","type":"withNotes"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(155,
            'My cool mod. Not compatible with Java 25 mods (like '
            '<a href="$url">Mikohime 28</a>). <br>However, Fast Rendering '
            'fixes the issue.',
            links: [LinkRef(url: url, text: 'Mikohime 28', isExternal: true)]),
        [],
      );
      expect(extrasOf(155)?.conflicts?.map((c) => (c.name, c.type)),
          [('Mikohime 28', ConflictType.withNotes)]);
    });

    test('a conflict keeps a known kind and drops an unknown one',
        () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","conflicts":[{"name":"Particle Engine","quote":"Particle Engine may rarely crash.","type":"WithNotes"},{"name":"BoxUtil","quote":"Not compatible with BoxUtil.","type":"fatal"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(76, 'My cool mod. Particle Engine may rarely crash. '
            'Not compatible with BoxUtil.'),
        [],
      );
      expect(extrasOf(76)?.conflicts?.map((c) => (c.name, c.type)), [
        ('Particle Engine', ConflictType.withNotes),
        ('BoxUtil', null),
      ], reason: 'the conflict stays when its kind is unknown');
    });

    test('a conflict quoted from the changelog was fixed, so it is dropped',
        () async {
      // Industrial Evolution's Discord thread has notes for 3.3.e. They say
      // "Made it stop crashing with Arthrs mod". The model listed a conflict.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"3.3.e","quote":null,"startsWith":"Version update Fixed pets","endsWith":"crashing with Arthrs mod"}]}},"conflicts":[{"name":"Arthrs mod","quote":"Fixed pets and added two new ones Made it stop crashing with Arthrs mod","type":"technical"},{"name":"BoxUtil","quote":"Not compatible with BoxUtil.","type":"technical"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(77, '<p>My cool mod. Not compatible with BoxUtil.</p>'
            '<p>Changelog:</p>'
            '<p>3.3.e<br>Version update<br>Fixed pets and added two new ones'
            '<br>Made it stop crashing with Arthrs mod</p>'),
        [],
      );
      expect(extrasOf(77)?.release?.changelog?.entries?.keys, ['3.3.e']);
      expect(extrasOf(77)?.conflicts?.map((c) => c.name), ['BoxUtil']);
    });

    test('a changelog warning about a problem still there is kept, and "(Fixed)" is dropped',
        () async {
      // CJY's Toybox's 0.5.7b notes say a new Halo Dynamics update conflicts with it.
      // Bushi's list marks a past conflict "(Fixed)".
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"0.5.7b","quote":"The new Halo Dynamics 1.8.0 update conflicts with CJY.","startsWith":null,"endsWith":null}]}},"conflicts":[{"name":"Halo Dynamics","quote":"The new Halo Dynamics 1.8.0 update conflicts with CJY.","type":"technical"},{"name":"Fleaden mod","quote":"Won\'t play nice with Fleaden mod (Fixed)","type":"technical"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(78, '<p>My cool mod. Won\'t play nice with Fleaden mod (Fixed)</p>'
            '<p>0.5.7b<br>The new Halo Dynamics 1.8.0 update conflicts with CJY.</p>'),
        [],
      );
      expect(extrasOf(78)?.release?.changelog?.entries?.keys, ['0.5.7b']);
      expect(extrasOf(78)?.conflicts?.map((c) => c.name), ['Halo Dynamics'],
          reason: 'the Halo Dynamics note says the problem still exists');
    });

    test('a conflict with only an older version of the other mod is dropped',
        () async {
      // From the Discord threads for Additional Console Commands and PAGSM.
      const post = '<p>This is strictly incompatible with LazyWizard\'s older '
          'version of console commands.</p>'
          '<p>Incompatible with 0.97a and v1.14.1 and below versions of PAGSM.</p>'
          '<p>Does not work with AOTD Cryosleep Module (pre 2.0).</p>'
          '<p>Incompatible with 0.96a and v1.13+ versions of Nexerelin.</p>';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","conflicts":[{"name":"Console Commands","quote":"This is strictly incompatible with LazyWizard\'s older version of console commands.","type":"technical"},{"name":"PAGSM","quote":"Incompatible with 0.97a and v1.14.1 and below versions of PAGSM","type":"technical"},{"name":"AOTD Cryosleep Module","quote":"Does not work with AOTD Cryosleep Module (pre 2.0).","type":"technical"},{"name":"v1.13+","quote":"Incompatible with 0.96a and v1.13+ versions of Nexerelin.","type":"technical"},{"name":"Nexerelin","quote":"Incompatible with 0.96a and v1.13+ versions of Nexerelin.","type":"technical"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(79, post), []);
      expect(extrasOf(79)?.conflicts?.map((c) => c.name), ['Nexerelin'],
          reason: 'v1.13+ is a newer version. A version number is not a mod');
    });

    test('version found only in the thread title still grounds', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"My Mod","role":"main","release":{"version":"1.2.3"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      // Version is in the title, not the post body.
      await extractor.extractForTopic(
        _detail(3, 'Here is my cool mod. Enjoy!', title: '[0.98a] My Mod v1.2.3'),
        [],
      );
      expect(extrasOf(3)?.release?.version, '1.2.3');
    });
  });

  group('mods list', () {
    test('a single-mod thread is a one-item list with role main', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Solo","role":"main","downloads":[{"url":"https://example.com/solo.zip","label":"dl","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(100, '<a href="https://example.com/solo.zip">dl</a>'),
        [],
      );
      final mods = modsOf(100);
      expect(mods, hasLength(1));
      expect(mods.single.name, 'Solo');
      expect(mods.single.role, LlmModRole.main);
      expect(mods.single.downloads.single.url, 'https://example.com/solo.zip');
    });

    test('a nickname is kept only when the author writes it', () async {
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Industrial Evolution",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/IndEvo-4.1.zip",
          "label": "Download",
          "type": "direct"
        }
      ],
      "nicknames": [
        "IndEvo",
        "indevo",
        "Industrial.Evolution",
        "IE",
        "4.1",
        "ED",
        "IndEvo-4",
        "Hartley's Colonies"
      ]
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            103,
            '<p>Industrial Evolution (IndEvo) added a lot of buildings. '
            'Version 4.1.</p>'
            '<a href="https://example.com/IndEvo-4.1.zip">Download</a>',
            title: '[0.98a] Industrial Evolution 4.1'),
        [],
      );
      final mod = modsOf(103).single;
      expect(mod.nicknames, ['IndEvo'],
          reason: 'IndEvo is in the post. A repeat in other capitals, the '
              'mod\'s own name, initials the post never writes (IE), a version '
              '(4.1), letters found only inside another word ("ED" in '
              '"added"), a name found only in a file name (IndEvo-4) and a '
              'name the post never uses are all left out');
    });

    test('a mod the post gives no other name carries no field at all',
        () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Solo","role":"main","downloads":[{"url":"https://example.com/solo.zip","label":"Solo","type":"direct"}],"nicknames":[]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(104, '<a href="https://example.com/solo.zip">Solo</a>'),
        [],
      );
      final mod = modsOf(104).single;
      expect(mod.nicknames, isNull);
      expect(mod.toMap().containsKey('nicknames'), isFalse,
          reason: 'most posts use no other name, so the bundle entry reads as '
              'it always did');
    });

    test('a nickname in a link\'s own words counts', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Ship/Weapon Pack","role":"main","downloads":[{"url":"https://example.com/swp.zip","label":"Download SWP","type":"direct"}],"nicknames":["SWP"]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(105, '<a href="https://example.com/swp.zip">Download SWP</a>'),
        [],
      );
      expect(modsOf(105).single.nicknames, ['SWP']);
    });

    test('a program run beside the game is kept as a tool, and nothing else is',
        () async {
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Manager",
      "role": "main",
      "types": [
        "tool"
      ],
      "downloads": [
        {
          "url": "https://example.com/manager.zip",
          "label": "Manager",
          "type": "direct"
        }
      ]
    },
    {
      "name": "Ships",
      "role": "main",
      "types": [
        "mod"
      ],
      "downloads": [
        {
          "url": "https://example.com/ships.zip",
          "label": "Ships",
          "type": "direct"
        }
      ]
    },
    {
      "name": "Older",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/older.zip",
          "label": "Older",
          "type": "direct"
        }
      ]
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            102,
            '<a href="https://example.com/manager.zip">Manager</a> '
            '<a href="https://example.com/ships.zip">Ships</a> '
            '<a href="https://example.com/older.zip">Older</a>'),
        [],
      );
      final mods = modsOf(102);
      expect(mods[0].types, [LlmModType.tool]);
      expect(mods[0].isTool, isTrue);
      expect(mods[1].types, [LlmModType.mod]);
      expect(mods[2].types, [LlmModType.mod],
          reason: 'an answer without the field is a mod, not a tool');
      expect(mods[1].toMap().containsKey('isTool'), isFalse);
    });

    test('a main mod plus an add-on keeps both, add-on requires the main mod',
        () async {
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Base",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/base.zip",
          "label": "Base",
          "type": "direct"
        }
      ]
    },
    {
      "name": "Extra",
      "role": "addon",
      "parentMod": "Base",
      "downloads": [
        {
          "url": "https://example.com/extra.zip",
          "label": "Extra",
          "type": "direct"
        }
      ]
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            101,
            '<a href="https://example.com/base.zip">Base</a> '
            '<a href="https://example.com/extra.zip">Extra</a>'),
        [],
      );
      final mods = modsOf(101);
      expect(mods.map((m) => m.name), ['Base', 'Extra']);
      expect(mods[0].role, LlmModRole.main);
      expect(mods[1].role, LlmModRole.addon);
      expect(mods[1].parentMod, 'Base');
    });

    test('a mirror is a second download under the same mod with kind mirror',
        () async {
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Mirrored",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/main.zip",
          "label": "Download",
          "type": "direct"
        },
        {
          "url": "https://mirror.example/main.zip",
          "label": "Mirror",
          "type": "mirror"
        }
      ]
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            102,
            '<a href="https://example.com/main.zip">Download</a> '
            '<a href="https://mirror.example/main.zip">Mirror</a>'),
        [],
      );
      final dls = modsOf(102).single.downloads;
      expect(dls, hasLength(2));
      expect(dls.map((d) => d.type), [LlmDownloadType.direct, LlmDownloadType.mirror]);
    });

    test('a mod whose only download is not in the post is dropped', () async {
      // The second "mod" is only mentioned (its download URL is not in the
      // post), so grounding removes its download and the empty mod is dropped —
      // only mods actually downloadable from this thread survive.
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Real",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/real.zip",
          "label": "Real",
          "type": "direct"
        }
      ]
    },
    {
      "name": "Mentioned",
      "role": "separate",
      "downloads": [
        {
          "url": "https://elsewhere.example/other.zip",
          "label": "Other",
          "type": "direct"
        }
      ]
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(103, '<a href="https://example.com/real.zip">Real</a>'),
        [],
      );
      expect(modsOf(103).map((m) => m.name), ['Real']);
    });
  });

  group('per-mod image', () {
    test('an image in the post is kept, stored as ext:<url>', () async {
      const img = 'https://example.com/banner.png';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Solo","role":"main","downloads":[{"url":"https://example.com/solo.zip","label":"dl","type":"direct"}],"imageUrl":"$img"}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(110, '<a href="https://example.com/solo.zip">dl</a>',
            images: [ImageRef(originalUrl: img, alt: 'Banner')]),
        [],
      );
      expect(modsOf(110).single.imageUrl, 'ext:$img');
    });

    test('an image not among the post images is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Solo","role":"main","downloads":[{"url":"https://example.com/solo.zip","label":"dl","type":"direct"}],"imageUrl":"https://invented.example/made-up.png"}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(111, '<a href="https://example.com/solo.zip">dl</a>',
            images: [
              ImageRef(originalUrl: 'https://example.com/real.png')
            ]),
        [],
      );
      expect(modsOf(111).single.imageUrl, isNull);
    });

    test('a badge image is never used even if the model returns it', () async {
      const badge = 'https://img.shields.io/badge/license-MIT-blue';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"Solo","role":"main","downloads":[{"url":"https://example.com/solo.zip","label":"dl","type":"direct"}],"imageUrl":"$badge"}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(112, '<a href="https://example.com/solo.zip">dl</a>',
            images: [ImageRef(originalUrl: badge, alt: 'License: MIT')]),
        [],
      );
      // The badge is filtered out of the post images, so it cannot be grounded.
      expect(modsOf(112).single.imageUrl, isNull);
    });

    test('each mod in a multi-mod thread keeps its own image', () async {
      const baseImg = 'https://example.com/base.png';
      const extraImg = 'https://example.com/extra.png';
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "Base",
      "role": "main",
      "downloads": [
        {
          "url": "https://example.com/base.zip",
          "label": "Base",
          "type": "direct"
        }
      ],
      "imageUrl": "$baseImg"
    },
    {
      "name": "Extra",
      "role": "addon",
      "parentMod": "Base",
      "downloads": [
        {
          "url": "https://example.com/extra.zip",
          "label": "Extra",
          "type": "direct"
        }
      ],
      "imageUrl": "$extraImg"
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            113,
            '<a href="https://example.com/base.zip">Base</a> '
            '<a href="https://example.com/extra.zip">Extra</a>',
            images: [
              ImageRef(originalUrl: baseImg),
              ImageRef(originalUrl: extraImg),
            ]),
        [],
      );
      final mods = modsOf(113);
      expect(mods.map((m) => m.imageUrl), ['ext:$baseImg', 'ext:$extraImg']);
    });
  });

  group('support links', () {
    test('each verified link gets a type worked out from its host', () async {
      final client = _FakeLlmClient([
        _json('''
{"mods":[{"name":"m","role":"main","supportLinks":[
  "https://www.patreon.com/someone",
  "https://ko-fi.com/someone",
  "https://example.com/donate.html"
]}]}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            80,
            'Support me: '
            '<a href="https://www.patreon.com/someone">Patreon</a> '
            '<a href="https://ko-fi.com/someone">Ko-fi</a> '
            '<a href="https://example.com/donate.html">Donate</a>'),
        [],
      );

      final links = extrasOf(80)!.supportLinks!;
      expect(
        links.map((s) => (s.url, s.type)),
        [
          ('https://www.patreon.com/someone', 'patreon'),
          ('https://ko-fi.com/someone', 'kofi'),
          ('https://example.com/donate.html', 'other'),
        ],
      );
    });

    test('a link with a label keeps it, and an older plain address still reads',
        () async {
      final client = _FakeLlmClient([
        _json('''
{"mods":[{"name":"m","role":"main","supportLinks":[
  {"url":"https://example.com/donate.html","label":"Donate"},
  "https://ko-fi.com/someone"
]}]}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            81,
            '<a href="https://example.com/donate.html"><img src="x.png"></a> '
            '<a href="https://ko-fi.com/someone">Ko-fi</a>'),
        [],
      );

      final links = extrasOf(81)!.supportLinks!;
      expect(links.map((s) => (s.url, s.type, s.label)), [
        ('https://example.com/donate.html', 'other', 'Donate'),
        ('https://ko-fi.com/someone', 'kofi', null),
      ]);
    });

    test('a forum thread or a form is never kept as a support link', () async {
      final client = _FakeLlmClient([
        _json('''
{"mods":[{"name":"m","role":"main","supportLinks":[
  {"url":"https://fractalsoftworks.com/forum/index.php?topic=19739.0","label":"Charity drive"},
  {"url":"https://forms.gle/abc","label":"Feedback"},
  {"url":"https://www.patreon.com/someone","label":"Patreon"}
]}]}'''),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(
            82,
            '<a href="https://fractalsoftworks.com/forum/index.php?topic=19739.0">Drive</a> '
            '<a href="https://forms.gle/abc">Form</a> '
            '<a href="https://www.patreon.com/someone">Patreon</a>'),
        [],
      );

      expect(extrasOf(82)!.supportLinks!.map((s) => s.url),
          ['https://www.patreon.com/someone']);
    });

    test('a label is tidied, and one that is not a short name is dropped', () {
      expect(SupportLinkType.cleanLabel('  "Donate!"  '), 'Donate');
      expect(SupportLinkType.cleanLabel('Buy me a coffee'), 'Buy me a coffee');
      expect(SupportLinkType.cleanLabel(''), isNull);
      expect(SupportLinkType.cleanLabel(null), isNull);
      expect(SupportLinkType.cleanLabel('Support the author of this mod here'),
          isNull);
      expect(SupportLinkType.cleanLabel('https://ko-fi.com/x'), isNull);
      expect(SupportLinkType.cleanLabel('www.example.com'), isNull);
    });

    test('unknown URL falls back to "other"', () {
      expect(SupportLinkType.fromUrl('not a url'), 'other');
      expect(SupportLinkType.fromUrl('https://github.com/user/repo'), 'other');
      expect(SupportLinkType.fromUrl('https://github.com/sponsors/user'),
          'githubsponsors');
    });

    test('an entry saved under an older schema version is converted on load, '
        'and read again', () async {
      // Nothing is dropped for its schema version: the old answer is kept
      // until the post is read again, and every cluster is out of date.
      final file = File('${tempDir.path}/llm-extraction-cache.json');
      file.writeAsStringSync('''
{
  "90": {
    "fingerprint": "abc",
    "schemaVersion": 2,
    "promptVersion": 4,
    "downloads": []
  }
}''');

      final fresh = LlmExtractionStore(tempDir.path);
      await fresh.load();

      final entry = fresh.get(90)!;
      expect(entry.savedMods, isEmpty);
      expect(entry.clusters.values.every((r) => r.version == 0), isTrue);
    });
  });

  group('downloads by link number', () {
    const readme = 'https://example.com/readme';
    const zip = 'https://example.com/mod-1.0.zip';
    const html = '<a href="$readme">Read me first</a> '
        '<a href="$zip">Download v1.0</a> '
        'Mirror: https://mirror.test/mod-1.0.zip';

    test('a number gets its address and label from the list', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"linkNumber":2,"url":null,"type":"direct"}]}]}'),
      ]);
      await makeExtractor(client).extractForTopic(_detail(60, html), []);

      final d = downloadsOf(60).single;
      expect(d.url, zip);
      expect(d.label, 'Download v1.0');
    });

    test('the list is numbered in the prompt', () async {
      final prompt = ExtractionPrompt.buildUserPrompt(
        reducedText: 'text',
        links: [
          (url: readme, text: 'Read me first', isDownloadable: false),
          (url: zip, text: 'Download v1.0', isDownloadable: true),
        ],
        ruleLinks: [zip],
      );
      expect(prompt, contains('- [1] $readme  "Read me first"'));
      expect(prompt, contains('- [2] $zip  "Download v1.0" [flagged downloadable]'));
      expect(prompt, contains('AS DOWNLOADS ===\n- [2] $zip'));
    });

    test('a number the list does not have is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"linkNumber":7,"url":null,"type":"direct"},{"linkNumber":2,"url":null,"type":"direct"}]}]}'),
      ]);
      await makeExtractor(client).extractForTopic(_detail(61, html), []);

      expect(downloadsOf(61).map((d) => d.url), [zip]);
    });

    test('an address written out in the post is kept with no label', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"linkNumber":null,"url":"https://mirror.test/mod-1.0.zip","type":"mirror"}]}]}'),
      ]);
      await makeExtractor(client).extractForTopic(_detail(62, html), []);

      final d = downloadsOf(62).single;
      expect(d.url, 'https://mirror.test/mod-1.0.zip');
      expect(d.label, '');
      expect(d.type, 'mirror');
    });

    test('a copied address that is in the list takes its label', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"linkNumber":null,"url":"$zip","type":"direct"}]}]}'),
      ]);
      await makeExtractor(client).extractForTopic(_detail(63, html), []);

      expect(downloadsOf(63).single.label, 'Download v1.0');
    });

    test('the old address-and-label shape still parses', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$zip","label":"Get it","type":"direct"}]}]}'),
      ]);
      await makeExtractor(client).extractForTopic(_detail(64, html), []);

      final d = downloadsOf(64).single;
      expect(d.url, zip);
      expect(d.label, 'Get it');
    });
  });

  group('changelog', () {
    const post = '<p>Changelog</p>'
        '<p>1.2.0<br>- Added the Hammerhead variant<br>- Fixed a crash on load</p>'
        '<p>1.1.0<br>- Rebalanced the missiles<br>- Fixed typos everywhere</p>';

    test('a pointed-at entry is cut out of the post', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"1.2.0","quote":null,"startsWith":"Added the Hammerhead","endsWith":"a crash on load"}]}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(52, post), []);

      final notes = extrasOf(52)!.release!.changelog!.entries!['1.2.0']!;
      expect(notes, contains('- Added the Hammerhead variant'));
      expect(notes, contains('- Fixed a crash on load'));
      expect(notes, isNot(contains('1.1.0')));
      expect(notes, isNot(contains('1.2.0')));
      expect(extractor.changelogCounts, (cut: 1, copied: 0, dropped: 0));
    });

    test('a short copied entry is kept, a reworded one is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"1.2.0","quote":"Fixed a crash on load","startsWith":null,"endsWith":null},{"version":"1.1.0","quote":"Fixed some typos","startsWith":null,"endsWith":null}]}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(53, post), []);

      expect(extrasOf(53)!.release!.changelog!.entries,
          {'1.2.0': 'Fixed a crash on load'});
      expect(extractor.changelogCounts, (cut: 0, copied: 1, dropped: 1));
    });

    test('pointers that cannot be found drop only their own entry', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"1.2.0","quote":null,"startsWith":"Not in this post at all","endsWith":"a crash on load"},{"version":"v1.1.0","quote":null,"startsWith":"Rebalanced the missiles","endsWith":"typos everywhere"}]}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(54, post), []);

      final entries = extrasOf(54)!.release!.changelog!.entries!;
      expect(entries.keys, ['1.1.0']);
      expect(entries['1.1.0'], contains('Fixed typos everywhere'));
      expect(extractor.changelogCounts, (cut: 1, copied: 0, dropped: 1));
    });

    test('a long lone first end is read as notes copied whole', () async {
      // Show Encounter Stats: the model put each entry's whole notes in
      // startsWith and left endsWith empty.
      const html = '<p>1.1.2<br>BUGFIX: Officer count is now fully functional and '
          'no longer counts AI cores twice when it adds up the fleet.</p>';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"1.1.2","quote":null,"startsWith":"BUGFIX: Officer count is now fully functional and no longer counts AI cores twice when it adds up the fleet.","endsWith":null}]}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(55, html), []);

      expect(extrasOf(55)!.release!.changelog!.entries!['1.1.2'],
          startsWith('BUGFIX: Officer count'));
      expect(extractor.changelogCounts, (cut: 0, copied: 1, dropped: 0));
    });

    test('a short lone end is not taken for the whole notes', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"changelog":{"url":null,"entries":[{"version":"1.2.0","quote":null,"startsWith":"Added the Hammerhead variant","endsWith":null}]}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(56, post), []);

      expect(extrasOf(56)?.release?.changelog?.entries, isNull);
      expect(extractor.changelogCounts, (cut: 0, copied: 0, dropped: 1));
    });

    test('the old map of copied notes still parses', () async {
      final client = _FakeLlmClient([
        _json('''
{
  "mods": [
    {
      "name": "m",
      "role": "main",
      "release": {
        "changelog": {
          "entries": {
            "1.2.0": "added ships",
            "1.1.0": "fixed bugs"
          }
        }
      }
    }
  ]
}'''),
      ]);
      final extractor = makeExtractor(client);

      await extractor.extractForTopic(
        _detail(50, '<div>Changelog: 1.2.0 added ships. 1.1.0 fixed bugs.</div>'),
        [],
      );

      final entries = extrasOf(50)!.release!.changelog!.entries!;
      expect(entries.keys, containsAll(['1.2.0', '1.1.0']));
      expect(entries['1.2.0'], 'added ships');
    });

    test('a link and copied entries are both kept', () async {
      const url = 'https://example.com/changelog.txt';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"changelog":{"url":"$url","entries":{"1.0":"notes"}}}}]}'),
      ]);
      final extractor = makeExtractor(client);

      await extractor.extractForTopic(
        _detail(51, '<a href="$url">changelog</a> 1.0 notes'),
        [],
      );

      final changelog = extrasOf(51)!.release!.changelog!;
      expect(changelog.url, url);
      expect(changelog.entries, {'1.0': 'notes'});
    });
  });

  test('a leading v is taken off a version and nothing else is', () {
    expect(PostExtractor.plainVersion('v3.0.2'), '3.0.2');
    expect(PostExtractor.plainVersion('V3.0.2'), '3.0.2');
    expect(PostExtractor.plainVersion('v.0.95'), '0.95');
    expect(PostExtractor.plainVersion('v 1.2'), '1.2');
    expect(PostExtractor.plainVersion('0.12.2c'), '0.12.2c');
    expect(PostExtractor.plainVersion('1.0-rc1'), '1.0-rc1');
    // Not a "v" in front of a number: left alone.
    expect(PostExtractor.plainVersion('vanilla'), 'vanilla');
  });

  group('save compatibility', () {
    test('text found in the post is kept word-for-word', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","saveCompat":{"adding":{"quote":"Save compatible"}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(120, 'A cool mod. Save compatible, add it any time.'),
        [],
      );
      expect(extrasOf(120)!.saveCompat!.adding!.quote, 'Save compatible');
    });

    test('a needs-new-game note found in the post is kept', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","saveCompat":{"adding":{"quote":"Requires a new game"}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(121, 'Heads up: Requires a new game to work properly.'),
        [],
      );
      expect(extrasOf(121)!.saveCompat!.adding!.quote, 'Requires a new game');
    });

    test('save-compatibility text not in the post is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"","role":"main","saveCompat":{"adding":{"quote":"Save compatible"}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(122, 'A mod with some ships. Nothing about saves here.'),
        [],
      );
      expect(extrasOf(122)?.saveCompat?.adding?.quote, isNull);
    });

    test('adding, updating and removing are kept apart', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","saveCompat":{"adding":{"quote":"Safe to add to ongoing saves"},"removing":{"quote":"cannot be removed"},"updateNotes":[{"version":"0.8.0","quote":"version 0.8.0 will break existing saves","answer":"no"}]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(123, 'Safe to add to ongoing saves, but version 0.8.0 will '
            'break existing saves. Once added it cannot be removed.'),
        [],
      );
      final extras = extrasOf(123)!;
      expect(extras.saveCompat!.adding!.quote, 'Safe to add to ongoing saves');
      final note = extras.saveCompat!.updateNotes!.single;
      expect(note.version, '0.8.0');
      expect(note.quote, 'version 0.8.0 will break existing saves');
      expect(note.answer, SaveAnswer.no);
      expect(extras.saveCompat!.removing!.quote, 'cannot be removed');
    });

    test('each save question keeps its yes, no or depends', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","saveCompat":{"adding":{"quote":"Save compatible","answer":"yes"},"removing":{"quote":"cannot be removed","answer":"No"},"updateNotes":[{"version":null,"quote":"Save compatible with versions 1.6.0 and higher","answer":"depends"}]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(125, 'Save compatible. Save compatible with versions 1.6.0 '
            'and higher. Once added it cannot be removed.'),
        [],
      );
      final extras = extrasOf(125)!;
      expect(extras.saveCompat!.adding!.answer, SaveAnswer.yes);
      expect(extras.saveCompat!.updateNotes!.single.version, isNull);
      expect(extras.saveCompat!.updateNotes!.single.answer, SaveAnswer.depends);
      expect(extras.saveCompat!.removing!.answer, SaveAnswer.no);
    });

    test('a short answer with no words behind it is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","saveCompat":{"adding":{"quote":"Save compatible","answer":"maybe"},"removing":{"quote":null,"answer":"no"}}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(126, 'A cool mod. Save compatible.'),
        [],
      );
      final extras = extrasOf(126)!;
      // Not one of the three words.
      expect(extras.saveCompat!.adding!.answer, isNull);
      // No words at all, so no answer either.
      expect(extras.saveCompat!.removing, isNull);
    });

    test('update and removal text not in the post is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","saveCompat":{"adding":{"quote":"Save compatible"},"removing":{"quote":"Safe to remove"},"updateNotes":[{"version":null,"quote":"Updates are save compatible","answer":"yes"}]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(124, 'A cool mod. Save compatible.'),
        [],
      );
      final extras = extrasOf(124)!;
      expect(extras.saveCompat!.adding!.quote, 'Save compatible');
      expect(extras.saveCompat!.updateNotes, isNull);
      expect(extras.saveCompat!.removing, isNull);
    });

    test('an update note naming a version the post never writes is dropped',
        () async {
      // Keeping the words without the version would turn a note about one
      // release into a note about the mod as it is now.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"version":"2.0"},"saveCompat":{"updateNotes":[{"version":"1.9","quote":"It is save-compatible","answer":"yes"},{"version":"v1.0.1","quote":"It is save-compatible","answer":"yes"}]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(127, 'Version 2.0. Minor patch v1.0.1 is out. '
            'It is save-compatible.'),
        [],
      );
      final notes = extrasOf(127)!.saveCompat!.updateNotes!;
      expect(notes.map((n) => n.version), ['1.0.1']);
    });

    test('every stored version is written without a leading v', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"version":"v3.0.2","changelog":{"url":null,"entries":{"V3.0.2":"Fixed a crash."}}},"saveCompat":{"updateNotes":[{"version":"v.1.0.1","quote":"It is save-compatible","answer":"yes"}]}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(128, 'Version v3.0.2. V3.0.2: Fixed a crash. '
            'Minor patch v.1.0.1 is out. It is save-compatible.'),
        [],
      );
      final extras = extrasOf(128)!;
      expect(extras.release!.version, '3.0.2');
      expect(extras.release!.changelog!.entries!.keys, ['3.0.2']);
      expect(extras.saveCompat!.updateNotes!.single.version, '1.0.1');
    });
  });

  group('AI use', () {
    // Each answer carries a download, so the mod is kept for what it offers
    // and the AI-use answer is all that is being tested.
    const download = '"downloads":[{"url":"https://example.com/m.zip",'
        '"label":"Download","type":"direct"}]';
    const linked = '<a href="https://example.com/m.zip">Download</a>';

    Future<LlmAiUse?> aiUseFor(int id, String aiUse, String html) async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main",$download,'
            '"aiUse":$aiUse}]}'),
      ]);
      await makeExtractor(client).extractForTopic(_detail(id, '$html$linked'), []);
      return extrasOf(id)?.aiUse;
    }

    test('a statement in the post is kept with its sorted uses', () async {
      final aiUse = await aiUseFor(
          140,
          '{"quote":"The optional portraits were generated with DALL·E 3 and '
              'edited by hand. LLMs were used for code assistance.",'
              '"usesAi":true,"uses":['
              '{"area":"portraits","how":"edited","extent":null,"isOptional":true},'
              '{"area":"code","how":"assisted","extent":null,"isOptional":false}],'
              '"tools":["DALL·E 3"]}',
          '<p>Credits. The optional portraits were generated with DALL·E 3 and '
              'edited by hand. LLMs were used for code assistance.</p>');
      expect(aiUse!.usesAi, isTrue);
      expect(aiUse.uses, [
        LlmAiUseEntry(
            area: AiUseArea.portraits, how: AiUseHow.edited, isOptional: true),
        LlmAiUseEntry(area: AiUseArea.code, how: AiUseHow.assisted),
      ]);
      expect(aiUse.tools, ['DALL·E 3']);
      expect(aiUse.uses!.last.toMap().containsKey('optional'), isFalse,
          reason: 'optional is written only when true');
    });

    test('a quote running across a link is found without our link note',
        () async {
      final aiUse = await aiUseFor(
          151,
          '{"quote":"All the portraits were generated using Severian Void\'s '
              'Stable Diffusion model","usesAi":true,"uses":[{"area":"portraits",'
              '"how":"generated","extent":"all","isOptional":false}],'
              '"tools":["Stable Diffusion"]}',
          '<p>All the portraits were generated using '
              '<a href="https://example.com/topic=25550">Severian Void\'s</a> '
              'Stable Diffusion model for Starsector.</p>');
      expect(aiUse?.uses, [
        LlmAiUseEntry(
            area: AiUseArea.portraits,
            how: AiUseHow.generated,
            extent: AiUseExtent.all),
      ]);
    });

    test('a quote joining list items without their marks is still found',
        () async {
      // Topic 19830 lists each use on its own line starting with "- ", and
      // the model copied the two lines as one quote without the marks.
      final aiUse = await aiUseFor(
          152,
          '{"quote":"The NPC portraits were created using a LoRa (and then '
              'hand-edited by me, poorly).\\nIllustrations were created using '
              'MidJourney.","usesAi":true,"uses":[{"area":"portraits",'
              '"how":"edited","extent":null,"isOptional":false}],"tools":[]}',
          '<p>"AI" Generated Content<br>- The NPC portraits were created '
              'using a LoRa (and then hand-edited by me, poorly).<br>- '
              'Illustrations were created using MidJourney.</p>');
      expect(aiUse, isNotNull);
    });

    test('a long statement is cut out of the post from its two ends',
        () async {
      final aiUse = await aiUseFor(
          155,
          '{"quote":null,"startsWith":"AI Generated Content The NPC",'
              '"endsWith":"were created using MidJourney","usesAi":true,'
              '"uses":[{"area":"portraits","how":"edited","extent":null,'
              '"isOptional":false}],"tools":["MidJourney"]}',
          '<p>Credits go here.</p><p>"AI" Generated Content<br>- The NPC '
              'portraits were created using a LoRa (and then hand-edited by '
              'me, poorly).<br>- Illustrations were created using '
              'MidJourney.</p><p>Enjoy!</p>');
      expect(
          aiUse!.quote,
          '"AI" Generated Content\n'
          '- The NPC portraits were created using a LoRa (and then '
          'hand-edited by me, poorly).\n'
          '- Illustrations were created using MidJourney.',
          reason: 'the stored quote is the post\'s own text, line breaks '
              'and list marks included');
      expect(aiUse.tools, ['MidJourney']);
    });

    test('a statement whose ends are not in the post is not stated',
        () async {
      final aiUse = await aiUseFor(
          156,
          '{"quote":null,"startsWith":"All the portraits were made",'
              '"endsWith":"with Stable Diffusion today","usesAi":true,'
              '"uses":[],"tools":[]}',
          '<p>All the portraits were made by hand.</p>');
      expect(aiUse, LlmAiUse.notStated());
    });

    test('a quote must still hold every word, in order', () async {
      final aiUse = await aiUseFor(
          153,
          '{"quote":"Illustrations and portraits were created using '
              'MidJourney.","usesAi":true,"uses":[],"tools":[]}',
          '<p>- Portraits were created by hand.<br>- Illustrations were '
              'created using MidJourney.</p>');
      expect(aiUse, LlmAiUse.notStated());
    });

    test('a quote the post does not hold leaves the answer not stated',
        () async {
      final aiUse = await aiUseFor(
          141,
          '{"quote":"All portraits are AI-generated.","usesAi":true,'
              '"uses":[{"area":"portraits","how":"generated","extent":"all",'
              '"isOptional":false}],"tools":[]}',
          '<p>A ship pack with some portraits.</p>');
      expect(aiUse, LlmAiUse.notStated());
    });

    test('no statement is stored as read and not stated', () async {
      // Stored, not left out: a missing aiUse means the post has not been
      // read with a prompt that asks about AI use yet.
      final aiUse = await aiUseFor(
          142,
          '{"quote":"AI Tweaks improves ship AI","usesAi":null,"uses":[],'
              '"tools":[]}',
          '<p>AI Tweaks improves ship AI.</p>');
      expect(aiUse, LlmAiUse.notStated());
      expect(aiUse!.isStated, isFalse);
      expect(extrasOf(142)!.toMap()['aiUse'], <String, dynamic>{});
    });

    test('an answer of null is stored as not stated', () async {
      expect(await aiUseFor(143, 'null', '<p>A mod.</p>'), LlmAiUse.notStated());
    });

    test('an answer with no aiUse field is stored as not stated', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main",$download}]}'),
      ]);
      await makeExtractor(client)
          .extractForTopic(_detail(154, '<p>A mod.</p>$linked'), []);
      expect(extrasOf(154)?.aiUse, LlmAiUse.notStated());
    });

    test('a no-AI statement is kept with no uses', () async {
      final aiUse = await aiUseFor(
          144,
          '{"quote":"This mod contains zero AI generated content.",'
              '"usesAi":false,"uses":[],"tools":[]}',
          '<p>This mod contains zero AI generated content.</p>');
      expect(aiUse!.usesAi, isFalse);
      expect(aiUse.uses, isNull);
      expect(aiUse.tools, isNull);
    });

    test('a no-AI answer that still lists uses is not stated', () async {
      final aiUse = await aiUseFor(
          145,
          '{"quote":"No AI Generation.","usesAi":false,"uses":['
              '{"area":"music","how":null,"extent":null,"isOptional":false}],'
              '"tools":[]}',
          '<p>No AI Generation.</p>');
      expect(aiUse, LlmAiUse.notStated());
    });

    test('AI use that names no part of the mod is one use under other',
        () async {
      final aiUse = await aiUseFor(
          146,
          '{"quote":"AI was used in making this mod.","usesAi":true,'
              '"uses":[],"tools":[]}',
          '<p>AI was used in making this mod.</p>');
      expect(aiUse!.uses, [LlmAiUseEntry(area: AiUseArea.other)]);
    });

    test('unknown values are dropped, and an unknown area takes its use with it',
        () async {
      final aiUse = await aiUseFor(
          147,
          '{"quote":"Most of the art is AI made.","usesAi":true,"uses":['
              '{"area":"Sprites","how":"upscaled","extent":"MOST","isOptional":false},'
              '{"area":"banners","how":"generated","extent":null,"isOptional":false}],'
              '"tools":[]}',
          '<p>Most of the art is AI made.</p>');
      expect(aiUse!.uses, [
        LlmAiUseEntry(area: AiUseArea.sprites, extent: AiUseExtent.most),
      ]);
    });

    test('only uses with an unknown area left still counts as other',
        () async {
      final aiUse = await aiUseFor(
          148,
          '{"quote":"Banners were made with AI.","usesAi":true,"uses":['
              '{"area":"banners","how":"generated","extent":null,"isOptional":false}],'
              '"tools":[]}',
          '<p>Banners were made with AI.</p>');
      expect(aiUse!.uses, [LlmAiUseEntry(area: AiUseArea.other)]);
    });

    test('a tool is kept only when the author names it as a whole word',
        () async {
      final aiUse = await aiUseFor(
          149,
          '{"quote":"Illustrations were created using MidJourney.",'
              '"usesAi":true,"uses":[{"area":"illustrations","how":"generated",'
              '"extent":null,"isOptional":false}],'
              '"tools":["MidJourney","midjourney","Stable Diffusion","Journey",'
              '"Suno"]}',
          '<p>Illustrations were created using MidJourney. Thanks to '
              '<a href="https://suno.example.com/x">my friend</a>.</p>');
      expect(aiUse!.tools, ['MidJourney'],
          reason: 'a repeat in other capitals, a tool the post never names, a '
              'piece of a longer word and a name found only in a link address '
              'are all left out');
    });

    test('at most five tools are kept', () async {
      final aiUse = await aiUseFor(
          150,
          '{"quote":"Made with AI tools","usesAi":true,"uses":[],'
              '"tools":["A1","B2","C3","D4","E5","F6"]}',
          '<p>Made with AI tools: A1, B2, C3, D4, E5, F6.</p>');
      expect(aiUse!.tools, ['A1', 'B2', 'C3', 'D4', 'E5']);
    });
  });

  group('source code', () {
    test('a repository link in the post is kept', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"url":"https://github.com/someone/theirmod"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(130,
            'Code is here: <a href="https://github.com/someone/theirmod">GitHub</a>'),
        [],
      );
      expect(extrasOf(130)!.sourceCode!.url, 'https://github.com/someone/theirmod');
    });

    test('a link that is not in the post is dropped', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"","role":"main","sourceCode":{"url":"https://github.com/someone/guessed"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(131, 'A mod with some ships. No repository linked.'),
        [],
      );
      expect(extrasOf(131)?.sourceCode?.url, isNull);
    });

    test('a file inside the repository proves the repository', () async {
      // The post links a zip held in the repo, never the repo's own page. The
      // link still says which repo it is, so the repo counts as stated — and
      // the post's spelling of it is what gets kept, not the model's.
      const zip = 'https://github.com/connortron7/keruvim-shipyards/raw/'
          'master/keruvim%20shipyards%200.6.1.zip';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$zip","label":"Download","type":"direct"}],"sourceCode":{"url":"https://github.com/connortron7/Keruvim-Shipyards"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(133, '<a href="$zip">Download</a>'),
        [],
      );
      expect(extrasOf(133)!.sourceCode!.url,
          'https://github.com/connortron7/keruvim-shipyards');
    });

    test('a clone link names the same repository', () async {
      // The post gives the link you would hand to git, ending in ".git". That
      // is the same repository, and what is stored is the page, not the clone
      // link.
      const clone = 'https://github.com/Dhunt05/Guardian-Prototype.git';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"url":"https://github.com/Dhunt05/Guardian-Prototype"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(136, 'Clone it: <a href="$clone">$clone</a>'),
        [],
      );
      expect(extrasOf(136)!.sourceCode!.url,
          'https://github.com/Dhunt05/Guardian-Prototype');
    });

    test('the clone link itself is stored as the repository page', () async {
      const clone = 'https://github.com/Dhunt05/Guardian-Prototype.git';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","sourceCode":{"url":"$clone"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(137, 'Clone it: <a href="$clone">$clone</a>'),
        [],
      );
      expect(extrasOf(137)!.sourceCode!.url,
          'https://github.com/Dhunt05/Guardian-Prototype');
    });

    test('a link to someone else\'s repository is still dropped', () async {
      const zip = 'https://github.com/connortron7/keruvim-shipyards/raw/'
          'master/mod.zip';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$zip","label":"Download","type":"direct"}],"sourceCode":{"url":"https://github.com/someoneelse/otherthing"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(134, '<a href="$zip">Download</a>'),
        [],
      );
      expect(extrasOf(134)?.sourceCode?.url, isNull);
    });

    test('an author page is not a repository', () async {
      const zip = 'https://github.com/connortron7/keruvim-shipyards/raw/'
          'master/mod.zip';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$zip","label":"Download","type":"direct"}],"sourceCode":{"url":"https://github.com/connortron7"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(135, '<a href="$zip">Download</a>'),
        [],
      );
      expect(extrasOf(135)?.sourceCode?.url, isNull);
    });

    test('a release file is not treated as the source code', () async {
      const asset =
          'https://github.com/someone/theirmod/releases/download/v1.0/mod.zip';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$asset","label":"Download","type":"direct"}],"sourceCode":{"url":"$asset"}}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        _detail(132, '<a href="$asset">Download</a>'),
        [],
      );
      expect(extrasOf(132)?.sourceCode?.url, isNull);
      // The same link is still a perfectly good download.
      expect(downloadsOf(132).map((d) => d.url), [asset]);
    });
  });

  group('resolving downloads', () {
    test('a download the rules already resolved reuses the resolved fields',
        () async {
      const original = 'https://drive.google.com/file/d/ABC123/view';
      const resolved =
          'https://drive.google.com/uc?export=download&id=ABC123';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$original","label":"Get it","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);

      await extractor.extractForTopic(
        _detail(3, '<a href="$original">Get it</a>'),
        [_rule(original, resolved, archiveFilename: 'mod.zip')],
      );

      final dl = downloadsOf(3).single;
      expect(dl.url, original);
      expect(dl.resolvedDirectUrl, resolved);
      expect(dl.fileName, 'mod.zip');
      expect(dl.sourceHost, 'Google Drive');
    });

    test('a rule link the LLM does not list is not in the mod downloads',
        () async {
      // The rules flag a dependency as a download, but the LLM, seeing the whole
      // post, groups only the real download under the mod. The dependency does
      // not appear in the mod's downloads.
      const dep = 'https://example.com/dependency.zip';
      const real = 'https://example.com/mod.zip';
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","downloads":[{"url":"$real","label":"Download","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);

      await extractor.extractForTopic(
        _detail(
            4,
            '<a href="$dep">Dependency</a> <a href="$real">Download</a>'),
        [_rule(dep, dep), _rule(real, real)],
      );

      final urls = downloadsOf(4).map((d) => d.url).toList();
      expect(urls, [real]);
      expect(urls, isNot(contains(dep)));
    });
  });

  group('failure handling', () {
    test('both attempts fail → fallback, no store entry', () async {
      final client = _FakeLlmClient([
        LlmException('boom-1'),
        LlmException('boom-2'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(5, '<a href="https://x.com/a.zip">a</a>'), []);
      expect(store.get(5), isNull);
      expect(client.callCount, 3); // two retries
    });

    test('first attempt fails, retry succeeds → retry answer used', () async {
      final client = _FakeLlmClient([
        LlmException('transient'),
        _json('{"mods":[{"name":"a","role":"main","downloads":[{"url":"https://x.com/a.zip","label":"a","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(_detail(6, '<a href="https://x.com/a.zip">a</a>'), []);
      expect(client.callCount, 2);
      expect(downloadsOf(6).single.url, 'https://x.com/a.zip');
      // A network retry keeps the original (deterministic) temperature.
      expect(client.temperatures, [0, 0]);
    });

    test('unparseable JSON is retried at a higher temperature, then recovers',
        () async {
      final client = _FakeLlmClient([
        // Returns (no exception) but the body is not valid JSON.
        _json('this is not json at all'),
        _json('{"mods":[{"name":"a","role":"main","downloads":[{"url":"https://x.com/a.zip","label":"a","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
          _detail(8, '<a href="https://x.com/a.zip">a</a>'), []);
      expect(client.callCount, 2);
      expect(downloadsOf(8).single.url, 'https://x.com/a.zip');
      // First try at 0; the parse failure bumps the retry above 0.
      expect(client.temperatures.first, 0);
      expect(client.temperatures[1], greaterThan(0));
    });

    test('an answer that did not fit in max_tokens is not retried', () async {
      final client = _FakeLlmClient([
        LlmException.tokenLimit('structured output was incomplete'),
        _json('{"mods":[{"name":"a","role":"main","downloads":[{"url":"https://x.com/a.zip","label":"a","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
          _detail(13, '<a href="https://x.com/a.zip">a</a>'), []);
      expect(client.callCount, 1);
      expect(store.get(13), isNull);
    });

    test('an answer cut off at the token limit is not retried, though its JSON '
        'is broken', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"a","role":"ma', finishReason: 'length'),
        _json('{"mods":[{"name":"a","role":"main","downloads":[{"url":"https://x.com/a.zip","label":"a","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
          _detail(14, '<a href="https://x.com/a.zip">a</a>'), []);
      expect(client.callCount, 1);
      expect(store.get(14), isNull);
    });

    test('unparseable JSON on every attempt → no store entry, one slot spent',
        () async {
      final client = _FakeLlmClient([_json('not json')]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
          _detail(9, '<a href="https://x.com/a.zip">a</a>'), []);
      expect(store.get(9), isNull);
      expect(client.callCount, 3); // all attempts used
      expect(extractor.liveCallCount, 1); // but only one slot was reserved
    });

    test('consecutive failures bail; a success resets the count', () async {
      // Always throws.
      final client = _FakeLlmClient([LlmException('down')]);
      final extractor = makeExtractor(client, maxConsecutiveFailures: 2);

      await extractor.extractForTopic(_detail(10, '<a href="https://x/a.zip">a</a>'), []);
      expect(extractor.hasBailed, isFalse);
      await extractor.extractForTopic(_detail(11, '<a href="https://x/b.zip">b</a>'), []);
      expect(extractor.hasBailed, isTrue);

      final before = client.callCount;
      // Once bailed, no further calls are made.
      await extractor.extractForTopic(_detail(12, '<a href="https://x/c.zip">c</a>'), []);
      expect(client.callCount, before);
    });

    test('scattered failures do not bail (success resets)', () async {
      final client = _FakeLlmClient([
        LlmException('f1'),
        LlmException('f1-retry'),
        _json('{"mods":[]}'), // topic 21 succeeds
        _json('{"mods":[]}'),
        LlmException('f2'),
        LlmException('f2-retry'),
      ]);
      final extractor = makeExtractor(client, maxConsecutiveFailures: 2);
      await extractor.extractForTopic(_detail(20, 'x'), []); // fail (2 attempts)
      await extractor.extractForTopic(_detail(21, 'x'), []); // success → reset
      await extractor.extractForTopic(_detail(22, 'x'), []); // fail (2 attempts)
      expect(extractor.hasBailed, isFalse);
    });
  });

  group('cache / resume', () {
    test('second run on unchanged post makes no new call', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"a","role":"main","downloads":[{"url":"https://x.com/a.zip","label":"a","type":"direct"}]}]}'),
      ]);
      final extractor = makeExtractor(client);
      final detail = _detail(7, '<a href="https://x.com/a.zip">a</a>');

      await extractor.extractForTopic(detail, []);
      expect(client.callCount, 1);

      // Same post again → served from the store, no network call.
      await extractor.extractForTopic(detail, []);
      expect(client.callCount, 1);
    });
  });

  group('volume cap', () {
    test('cap stops new calls once reached', () async {
      final client = _FakeLlmClient([_json('{"mods":[]}')]);
      final extractor = makeExtractor(client, maxTopics: 1);
      await extractor.extractForTopic(_detail(30, 'x'), []);
      await extractor.extractForTopic(_detail(31, 'x'), []);
      expect(client.callCount, 1); // second topic skipped by the cap
    });
  });

  group('placeholder', () {
    test('placeholder posts are skipped without a call', () async {
      final client = _FakeLlmClient([_json('{"mods":[]}')]);
      final extractor = makeExtractor(client);
      await extractor.extractForTopic(
        QbModDetail(topicId: 40, contentHtml: 'x', isPlaceholderDetail: true),
        [],
      );
      expect(client.callCount, 0);
    });
  });

  group('summaries', () {
    test('summary is stored as-is (not checked against the post)', () async {
      // The paragraph says things the post never states — summaries are the
      // model's own words, so nothing is dropped for being absent from the post.
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","description":{"summary":{"sentence":"A ship pack that adds a new faction.","paragraph":"This mod adds several new ships and a small faction."}}}]}'),
      ]);
      final extractor = makeExtractor(client, generateSummaries: true);
      await extractor.extractForTopic(_detail(80, 'Some post text'), []);

      final summary = extrasOf(80)!.description!.summary!;
      expect(summary.sentence, 'A ship pack that adds a new faction.');
      expect(summary.paragraph,
          'This mod adds several new ships and a small faction.');
    });

    test('summaries off: a summary in the answer is ignored', () async {
      final client = _FakeLlmClient([
        _json('{"mods":[{"name":"","role":"main","description":{"summary":{"sentence":"x","paragraph":"y"}}}]}'),
      ]);
      final extractor = makeExtractor(client); // generateSummaries defaults off
      await extractor.extractForTopic(_detail(81, 'text'), []);
      expect(extrasOf(81), isNull);
    });

    test('turning summaries on re-runs a post cached without them', () async {
      final withoutClient = _FakeLlmClient([
        _json('{"mods":[{"name":"m","role":"main","release":{"version":"1.0"}}]}'),
      ]);
      final detail = _detail(82, 'text 1.0');

      // First pass, summaries off: cached with one mod and no summary.
      await makeExtractor(withoutClient).extractForTopic(detail, []);
      expect(extrasOf(82)!.summary, isNull);

      // Second pass, summaries on: `description` is out of date, so it calls
      // again. The post has one mod and `description` may be read alone, so
      // the call asks for it alone and the answer is that mod's fields.
      final withClient = _FakeLlmClient([
        _json('{"description":{"summary":{"sentence":"s","paragraph":"p"}}}'),
      ]);
      await makeExtractor(withClient, generateSummaries: true)
          .extractForTopic(detail, []);
      expect(withClient.callCount, 1);
      expect((withClient.schemas.single!['properties'] as Map).keys,
          ['description']);
      expect(extrasOf(82)!.description!.summary!.sentence, 's');
      expect(extrasOf(82)!.release!.version, '1.0',
          reason: 'the first read is kept for what was not asked');
    });

    test('turning summaries on does not re-read a post with no mods', () async {
      final withoutClient = _FakeLlmClient([_json('{"mods":[]}')]);
      final detail = _detail(83, 'text');
      await makeExtractor(withoutClient).extractForTopic(detail, []);
      expect(extrasOf(83), isNull);

      // `description` does not apply to a post with no mods.
      final withClient = _FakeLlmClient([_json('{"mods":[]}')]);
      await makeExtractor(withClient, generateSummaries: true)
          .extractForTopic(detail, []);
      expect(withClient.callCount, 0);
    });
  });
}
