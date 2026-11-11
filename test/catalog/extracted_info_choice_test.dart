import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/catalog/extracted_info_choice.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';
import 'package:test/test.dart';

LlmMod _mod({
  List<String> downloads = const [],
  List<String>? needs,
  String? license,
  String? version,
  String? saveCompatibility,
  SaveAnswer? canAdd,
  LlmAiUse? aiUse,
}) =>
    LlmMod(
      name: 'Mod',
      downloads: [for (final url in downloads) LlmDownload(url: url)],
      release: version == null ? null : LlmRelease(version: version),
      saveCompat: saveCompatibility == null
          ? null
          : LlmSaveCompat(adding: LlmSaveAnswer(quote: saveCompatibility, answer: canAdd)),
      requirements: needs == null ? null : LlmRequirements(required: needs),
      aiUse: aiUse,
      sourceCode: license == null ? null : LlmSourceCode(license: license),
    );

void main() {
  test("a Discord-only mod takes all its extracted info from that thread's answer", () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(
        _mod(
          downloads: ['https://e/d.zip'],
          needs: ['LazyLib'], license: 'MIT', canAdd: SaveAnswer.yes, saveCompatibility: 'Safe to add.',
        ),
        SourceKind.discord,
      ),
    ])!;
    expect(info.downloads.single.url, 'https://e/d.zip');
    expect(info.requirements!.required, ['LazyLib']);
    expect(info.sourceCode!.license, 'MIT');
    expect(info.saveCompat!.adding!.answer, SaveAnswer.yes);
  });

  test('a field the forum answer leaves empty is filled from Discord', () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(license: 'MIT'), SourceKind.discord),
      ExtractedInfoSource(_mod(needs: ['MagicLib']), SourceKind.forum),
    ])!;
    expect(info.sourceCode!.license, 'MIT');
    expect(info.requirements!.required, ['MagicLib']);
  });

  test("the forum's downloads win as a whole over Discord's", () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(downloads: ['https://e/discord.zip']), SourceKind.discord),
      ExtractedInfoSource(_mod(downloads: ['https://e/a.zip', 'https://e/b.zip']), SourceKind.forum),
    ])!;
    expect(info.downloads.map((d) => d.url), ['https://e/a.zip', 'https://e/b.zip']);
  });

  test('Discord announcing a newer version wins the version', () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(version: '1.2'), SourceKind.forum),
      ExtractedInfoSource(_mod(version: '1.3'), SourceKind.discord),
    ])!;
    expect(info.release!.version, '1.3');
  });

  test('between two forum posts the newer is read first', () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(license: 'Old'), SourceKind.forum, postedAt: DateTime(2020)),
      ExtractedInfoSource(_mod(license: 'New'), SourceKind.forum, postedAt: DateTime(2026)),
    ])!;
    expect(info.sourceCode!.license, 'New');
  });

  test("an answer and its words travel together", () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(saveCompatibility: 'Safe to add.', canAdd: SaveAnswer.yes), SourceKind.forum),
      ExtractedInfoSource(_mod(saveCompatibility: 'Needs a new game.', canAdd: SaveAnswer.no), SourceKind.discord),
    ])!;
    expect(info.saveCompat!.adding!.quote, 'Safe to add.');
    expect(info.saveCompat!.adding!.answer, SaveAnswer.yes);
  });

  test("the forum's AI-use answer wins whole over Discord's", () {
    final forum = LlmAiUse(quote: 'No AI Generation.', usesAi: false);
    final discord = LlmAiUse(
      quote: 'Portraits made with Midjourney.',
      usesAi: true,
      uses: [LlmAiUseEntry(area: AiUseArea.portraits)],
      tools: ['Midjourney'],
    );
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(aiUse: discord), SourceKind.discord),
      ExtractedInfoSource(_mod(aiUse: forum), SourceKind.forum),
    ])!;
    expect(info.aiUse, forum);
  });

  test("Discord's AI-use answer is used when the forum has none", () {
    final discord = LlmAiUse(
      quote: 'Music made with Suno.',
      usesAi: true,
      uses: [LlmAiUseEntry(area: AiUseArea.music)],
    );
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(aiUse: discord), SourceKind.discord),
      ExtractedInfoSource(_mod(license: 'MIT'), SourceKind.forum),
    ])!;
    expect(info.aiUse, discord);
  });

  test("a forum post that says nothing about AI leaves it to Discord's", () {
    final discord = LlmAiUse(
      quote: 'Portraits made with Midjourney.',
      usesAi: true,
      uses: [LlmAiUseEntry(area: AiUseArea.portraits)],
    );
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(aiUse: discord), SourceKind.discord),
      ExtractedInfoSource(_mod(aiUse: LlmAiUse.notStated()), SourceKind.forum),
    ])!;
    expect(info.aiUse, discord);
  });

  test('a mod whose every post says nothing about AI is not stated, not unread', () {
    final info = chooseExtractedInfo([
      ExtractedInfoSource(_mod(license: 'MIT'), SourceKind.discord),
      ExtractedInfoSource(_mod(aiUse: LlmAiUse.notStated()), SourceKind.forum),
    ])!;
    expect(info.aiUse, LlmAiUse.notStated());
  });

  test('no answers, no info', () {
    expect(chooseExtractedInfo(const []), isNull);
  });
}
