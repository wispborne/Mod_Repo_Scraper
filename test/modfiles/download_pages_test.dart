import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mod_repo_scraper/bot/scraper/qb/llm/llm_client.dart';
import 'package:mod_repo_scraper/modfiles/download_page_picker.dart';
import 'package:mod_repo_scraper/modfiles/download_pages.dart';
import 'package:mod_repo_scraper/modfiles/fetcher.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_finder.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_models.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_reader.dart';
import 'package:mod_repo_scraper/modfiles/seven_zip.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'fake_host.dart';
import 'zip_builder.dart';

/// An LLM that gives fixed answers and counts its calls.
class FakeLlm implements LlmClient {
  final List<String> answers;
  final List<LlmRequest> requests = [];
  FakeLlm(this.answers);

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    requests.add(request);
    return LlmResponse(
        content: answers[requests.length - 1], model: 'test-model', endpoint: 'http://127.0.0.1:1234/v1');
  }
}

const modInfo = '{"id": "test_mod", "name": "Test Mod", "version": "1.0.0", "gameVersion": "0.98a"}';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('modfiles_pages'));
  tearDown(() => temp.deleteSync(recursive: true));

  ModFileFinder finderFor(FakeWeb web,
      {LlmClient? llm, Map<String, String> resolverAnswers = const {}, String? token}) {
    final fetcher = Fetcher(client: web, queue: HostQueue(delay: Duration.zero));
    return ModFileFinder(
      reader: ModFileReader(
        fetcher: fetcher,
        sevenZip: const SevenZip('no-such-7z-program'),
        downloadDir: Directory(p.join(temp.path, 'downloads')),
        maxFileBytes: 100 << 20,
        totals: ReadTotals(maxDownloadBytes: 1000 << 20),
      ),
      fetcher: fetcher,
      github: GitHubReleases(fetcher: fetcher, token: token, resolverAnswers: resolverAnswers),
      picker: DownloadPagePicker(
          store: DownloadPagePickStore.load(temp.path), client: llm, takeCall: () async => true),
    );
  }

  final zip = buildZip({'Test Mod/mod_info.json': modInfo});

  group('TriOS links', () {
    test('give the file and id in the mod part', () {
      const link = 'https://trilink.wispborne.com/open.html?mod=%7B%22url%22%3A%22https%3A%2F%2Fgithub.com'
          '%2Fedeback%2FSiC-Administration%2Freleases%2Flatest%2Fdownload%2FSiCAdminXO.zip%22%2C%22id%22%3A'
          '%22sic_admin_xo%22%7D&dep=%7B%7D';
      final target = DownloadPages.triosTarget(link)!;
      expect(target.url, 'https://github.com/edeback/SiC-Administration/releases/latest/download/SiCAdminXO.zip');
      expect(target.id, 'sic_admin_xo');
      expect(DownloadPages.triosTarget('https://example.com/a.zip'), isNull);
    });
  });

  group('GitHub release pages', () {
    test('use the resolver\'s saved file without asking the API', () async {
      const page = 'https://github.com/a/mod/releases';
      final web = FakeWeb({'https://github.com/a/mod/releases/download/1.2/Mod-1.2.zip': FakeFile.bytes(zip)});
      final outcome = await finderFor(web,
          resolverAnswers: {page: 'https://github.com/a/mod/releases/download/1.2/Mod-1.2.zip'}).find(page);
      expect(outcome.read?.ids, ['test_mod']);
      expect(outcome.attempt.foundBy, FoundBy.githubRelease);
      expect(outcome.attempt.page, page);
      expect(web.requests.where((r) => r.url.host == 'api.github.com'), isEmpty);
    });

    test('ask the API with the token, and send the token nowhere else', () async {
      const page = 'https://github.com/a/mod/releases';
      const file = 'https://github.com/a/mod/releases/download/1.2/Mod-1.2.zip';
      final web = FakeWeb({
        'https://api.github.com/repos/a/mod/releases?per_page=5': FakeFile.json([
          {
            'assets': [
              {'name': 'Mod-source.zip', 'browser_download_url': 'https://x/source.zip'},
              {'name': 'Mod-1.2.zip', 'browser_download_url': file},
            ],
          },
        ]),
        file: FakeFile.bytes(zip),
      });
      final outcome = await finderFor(web, token: 'secret').find(page);
      expect(outcome.read?.fileUrl, file);
      for (final request in web.requests) {
        expect(request.headers.containsKey('Authorization'), request.url.host == 'api.github.com');
      }
    });

    test('a 403 with no requests left may pass', () async {
      final web = FakeWeb({
        'https://api.github.com/repos/a/mod/releases?per_page=5':
            FakeFile.status(403, headers: {'x-ratelimit-remaining': '0'}),
      });
      final outcome = await finderFor(web).find('https://github.com/a/mod/releases');
      expect(outcome.read, isNull);
      expect(outcome.attempt.mayPass, isTrue);
      expect(outcome.attempt.reason, 'GitHub API limit reached');
    });
  });

  group('MediaFire', () {
    const page = 'http://www.mediafire.com/?vek64rkvrujrxw2';
    const file = 'https://download1234.mediafire.com/abc/vek64rkvrujrxw2/TestMod.zip';

    test('reads the download button\'s address', () {
      expect(DownloadPages.mediafireFile(_mediafirePage(href: file)), file);
      final scrambled = base64.encode(utf8.encode(file));
      expect(
          DownloadPages.mediafireFile('<a id="downloadButton" href="javascript:void(0)" '
              'data-scrambled-url="$scrambled">Download</a>'),
          file);
    });

    test('reads the zip behind the page', () async {
      final web = FakeWeb({page: FakeFile.html(_mediafirePage(href: file)), file: FakeFile.bytes(zip)});
      final outcome = await finderFor(web).find(page);
      expect(outcome.read?.ids, ['test_mod']);
      expect(outcome.attempt.foundBy, FoundBy.mediafire);
      expect(outcome.attempt.page, page);
    });
  });

  group('Google Drive', () {
    test('a file address becomes the download address', () {
      expect(DownloadPages.driveFileId('https://drive.google.com/file/d/1AbCdEfGhIjKlMnOp/view?usp=sharing'),
          '1AbCdEfGhIjKlMnOp');
      expect(DownloadPages.driveFileId('https://drive.google.com/open?id=1AbCdEfGhIjKlMnOp'), '1AbCdEfGhIjKlMnOp');
      expect(DownloadPages.driveFileId('https://drive.google.com/drive/folders/1AbCdEfGhIjKlMnOp'), isNull);
    });

    test('sends the virus-scan form once and reads the file', () async {
      const id = '1AbCdEfGhIjKlMnOp';
      final download = DownloadPages.driveDownloadUrl(id);
      const confirmed =
          'https://drive.usercontent.google.com/download?id=1AbCdEfGhIjKlMnOp&export=download&confirm=t&uuid=u1';
      final web = FakeWeb({
        download: FakeFile.html('''<html><head><title>Google Drive - Virus scan warning</title></head><body>
<form id="download-form" action="https://drive.usercontent.google.com/download" method="get">
<input type="submit" value="Download anyway"/>
<input type="hidden" name="id" value="$id"><input type="hidden" name="export" value="download">
<input type="hidden" name="confirm" value="t"><input type="hidden" name="uuid" value="u1"></form></body></html>'''),
        confirmed: FakeFile.bytes(zip),
      });
      final outcome = await finderFor(web).find('https://drive.google.com/file/d/$id/view');
      expect(outcome.read?.ids, ['test_mod']);
      expect(outcome.attempt.foundBy, FoundBy.googleDrive);
      expect(web.to(confirmed), isNotEmpty);
    });
  });

  group('The LLM\'s pick', () {
    const page = 'https://ashesofthedomain.info/download';
    const zipUrl = 'https://ashesofthedomain.info/files/AoTD.zip';
    const imageUrl = 'https://ashesofthedomain.info/banner.png';
    final pageHtml = '<html><head><title>Ashes of the Domain</title></head><body>'
        '<a href="/">Home</a><a href="/about">About</a><a href="https://discord.gg/x">Discord</a>'
        '<a href="/files/AoTD.zip">Download AoTD</a><a href="/banner.png">Banner</a></body></html>';

    test('a right pick is read and saved', () async {
      final llm = FakeLlm(['{"link": 4}']);
      final web = FakeWeb({page: FakeFile.html(pageHtml), zipUrl: FakeFile.bytes(zip)});
      final outcome = await finderFor(web, llm: llm).find(page);
      expect(outcome.read?.ids, ['test_mod']);
      expect(outcome.attempt.foundBy, FoundBy.llmPick);
      expect(outcome.attempt.page, page);
      final saved = DownloadPagePickStore.load(temp.path)[page]!;
      expect(saved.pick, zipUrl);
      expect(saved.model, 'test-model');
      expect(saved.links, hasLength(5));
      // The instructions come first and the page last.
      expect(llm.requests.single.systemPrompt, DownloadPagePicker.systemPrompt);
      expect(llm.requests.single.userPrompt, contains('- [4] $zipUrl "Download AoTD"'));
    });

    test('a wrong pick is saved as none and not asked about again', () async {
      final llm = FakeLlm(['{"link": 5}']);
      final web = FakeWeb({
        page: FakeFile.html(pageHtml),
        imageUrl: FakeFile.bytes(Uint8List8.png, contentType: 'image/png'),
      });
      final first = await finderFor(web, llm: llm).find(page);
      expect(first.read, isNull);
      expect(first.attempt.foundBy, FoundBy.llmPick);
      expect(first.attempt.result, ReadResult.notArchive);
      expect(DownloadPagePickStore.load(temp.path)[page]!.pick, isNull);

      final again = await finderFor(web, llm: llm).find(page);
      expect(again.read, isNull);
      expect(again.attempt.result, ReadResult.webPage);
      expect(llm.requests, hasLength(1));
    });

    test('an unchanged page uses the saved pick with no call', () async {
      final web = FakeWeb({page: FakeFile.html(pageHtml), zipUrl: FakeFile.bytes(zip)});
      await finderFor(web, llm: FakeLlm(['{"link": 4}'])).find(page);
      final llm = FakeLlm([]);
      final outcome = await finderFor(web, llm: llm).find(page);
      expect(outcome.read?.ids, ['test_mod']);
      expect(llm.requests, isEmpty);
    });

    test('with the LLM off a page no rule knows is recorded as a web page', () async {
      final web = FakeWeb({page: FakeFile.html(pageHtml)});
      final outcome = await finderFor(web).find(page);
      expect(outcome.attempt.result, ReadResult.webPage);
      expect(outcome.attempt.reason, 'Web page, not a file');
    });

    test('reads the answer in the forms models give it', () {
      expect(DownloadPagePicker.parseAnswer('{"link": 3}', 5), 3);
      expect(DownloadPagePicker.parseAnswer('```json\n{"link": 2}\n```', 5), 2);
      expect(DownloadPagePicker.parseAnswer('{"link": null}', 5), isNull);
      expect(DownloadPagePicker.parseAnswer('{"link": 9}', 5), isNull);
      expect(DownloadPagePicker.parseAnswer('nonsense', 5), isNull);
    });
  });
}

String _mediafirePage({required String href}) => '<html><head><title>TestMod.zip - MediaFire</title></head><body>'
    '<a class="input popsok" aria-label="Download file" href="$href" id="downloadButton">Download (2.1MB)</a>'
    '</body></html>';

/// A few bytes that start like a PNG.
class Uint8List8 {
  static final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);
}
