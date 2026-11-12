import 'package:html/parser.dart' as html_parser;
import 'package:mod_repo_scraper/bot/scraper/forum_scraper.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/mod_index_scraper.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:test/test.dart';

/// One line of the mod index as the boxed layout writes it (topic 177, Nov 11
/// 2026): the mod's name has a colour span of its own, and "[-]" has none.
String _line(String version, String name, int topicId, String author) {
  final versionHtml = version == '-'
      ? '<b>-</b>'
      : '<b><span style="color: #46689c; --ct-c: #46689c;" class="bbc_color">$version</span></b>';
  return '<li>[$versionHtml] <b><a href="https://fractalsoftworks.com/forum/index.php?topic=$topicId.0" '
      'class="bbc_link" target="_blank" rel="noopener"><span style="color: #1f3a66; --ct-c: #1f3a66;" '
      'class="bbc_color">$name</span></a></b> by <i><b>$author</b></i></li>';
}

/// One category as a boxed table: a row holding only the heading, then a row
/// holding a sentence, a line and the list.
String _category(String heading, String about, List<String> lines) =>
    '<table class="bbc_table ct_table" style="--ct-border:#d6e8d4;--ct-pad:6px 14px;--ct-round:6px;width:100%;">'
    '<tr style="--ct-tr-bg:#d6e8d4;"><td style=""><b>$heading</b></td></tr>'
    '<tr style="--ct-tr-bg:#f6f9f5;"><td style="--ct-td-border:#f6f9f5;--ct-td-pad:6px 14px 14px 14px;">'
    '$about<br><hr><ul class="bbc_list">${lines.join()}</ul></td></tr></table>';

/// Today's index post in the boxed layout, followed by an older post written
/// the old way.
final String _page = '''
<html><body><div id="forumposts">
  <div class="post"><div class="inner">
    <b>Key:</b> [<b><span class="bbc_color">SS version</span></b>] <b><a href="https://fractalsoftworks.com/forum/index.php?topic=177.0" class="bbc_link">Mod Name and Link</a></b> by <i><b>Author</b></i><br><br><hr><br>
    <table class="bbc_table"><tr><td>
      ${_category('Standalone Utilities', 'These are clients and user-made programs.', [
      _line('-', 'TriOS: Launcher/Mod Manager/Toolkit', 29674, 'Wispborne'),
    ])}
      ${_category('Megamods', 'These massive mods add many new gameplay features.', [
      _line('0.98a', 'Nexerelin', 9175, 'Histidine'),
      '${_line('0.98a', 'Second-in-Command', 30407, 'Lukas04').replaceAll('</li>', '')}<br>'
          '<ul class="bbc_list">${_line('0.98a', 'SiC Add-on', 31000, 'Someone')}</ul></li>',
    ])}
    </td></tr></table>
  </div></div>
  <div class="post"><div class="inner">
    <table class="bbc_table"><tr><td><b>Megamods:</b><br>These do things.<br>
      <ul class="bbc_list">${_line('0.97a', 'Old Utility', 1234, 'Oldtimer')}${_line('0.97a', 'Nexerelin', 9175, 'Histidine')}</ul>
    </td></tr></table>
  </div></div>
</div></body></html>
''';

void main() {
  final doc = html_parser.parse(_page);
  final posts = doc.querySelectorAll('#forumposts .post .inner');

  group('the boxed mod index layout', () {
    test('the QB parser reads each line under the heading row above its list', () {
      final lines = QbModIndexScraper.extractIndexLinesFromPost(posts.first);
      expect([for (final (id, line) in lines) '$id ${line.category} [${line.gameVersion}] ${line.name} by ${line.author}'], [
        '29674 Standalone Utilities [-] TriOS: Launcher/Mod Manager/Toolkit by Wispborne',
        '9175 Megamods [0.98a] Nexerelin by Histidine',
        '30407 Megamods [0.98a] Second-in-Command by Lukas04',
        '31000 Megamods [0.98a] SiC Add-on by Someone',
      ]);
      expect(QbModIndexScraper.extractTopicCategoriesFromPost(posts.first),
          {29674: 'Standalone Utilities', 9175: 'Megamods', 30407: 'Megamods', 31000: 'Megamods'});
    });

    test('the old parser reads the same lines, and "[-]" is the game version, not the name', () {
      final mods = ForumScraper.parseModIndex(doc);
      expect([for (final m in mods) '${m.categories?.single} [${m.gameVersionReq}] ${m.name}'], [
        'Standalone Utilities [-] TriOS: Launcher/Mod Manager/Toolkit',
        'Megamods [0.98a] Nexerelin',
        'Megamods [0.98a] Second-in-Command',
        'Megamods [0.98a] SiC Add-on',
        // The older post adds only what today's index leaves out.
        'Megamods [0.97a] Old Utility',
      ]);
      expect(mods.first.urls?[ModUrlType.Forum], contains('topic=29674'));
      expect(mods.first.authorsList, ['Wispborne']);
    });

    test('a heading row with no list below it before the next heading gives nothing', () {
      final empty = html_parser.parse(_page.replaceFirst(RegExp(r'<ul class="bbc_list">.*?</ul></td></tr></table>'),
          '</td></tr></table>'));
      final lines = QbModIndexScraper.extractIndexLinesFromPost(
          empty.querySelector('#forumposts .post .inner')!);
      expect(lines.map((l) => l.$2.category), everyElement('Megamods'));
    });
  });
}
