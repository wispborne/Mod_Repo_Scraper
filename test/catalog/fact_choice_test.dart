import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/catalog/fact_choice.dart';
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
  test("a Discord-only mod takes every fact from that thread's answer", () {
    final facts = chooseFacts([
      FactSource(
        _mod(
          downloads: ['https://e/d.zip'],
          needs: ['LazyLib'], license: 'MIT', canAdd: SaveAnswer.yes, saveCompatibility: 'Safe to add.',
        ),
        SourceKind.discord,
      ),
    ])!;
    expect(facts.downloads.single.url, 'https://e/d.zip');
    expect(facts.requirements!.required, ['LazyLib']);
    expect(facts.sourceCode!.license, 'MIT');
    expect(facts.saveCompat!.adding!.answer, SaveAnswer.yes);
  });

  test('a field the forum answer leaves empty is filled from Discord', () {
    final facts = chooseFacts([
      FactSource(_mod(license: 'MIT'), SourceKind.discord),
      FactSource(_mod(needs: ['MagicLib']), SourceKind.forum),
    ])!;
    expect(facts.sourceCode!.license, 'MIT');
    expect(facts.requirements!.required, ['MagicLib']);
  });

  test("the forum's downloads win as a whole over Discord's", () {
    final facts = chooseFacts([
      FactSource(_mod(downloads: ['https://e/discord.zip']), SourceKind.discord),
      FactSource(_mod(downloads: ['https://e/a.zip', 'https://e/b.zip']), SourceKind.forum),
    ])!;
    expect(facts.downloads.map((d) => d.url), ['https://e/a.zip', 'https://e/b.zip']);
  });

  test('Discord announcing a newer version wins the version', () {
    final facts = chooseFacts([
      FactSource(_mod(version: '1.2'), SourceKind.forum),
      FactSource(_mod(version: '1.3'), SourceKind.discord),
    ])!;
    expect(facts.release!.version, '1.3');
  });

  test('between two forum posts the newer is read first', () {
    final facts = chooseFacts([
      FactSource(_mod(license: 'Old'), SourceKind.forum, postedAt: DateTime(2020)),
      FactSource(_mod(license: 'New'), SourceKind.forum, postedAt: DateTime(2026)),
    ])!;
    expect(facts.sourceCode!.license, 'New');
  });

  test("an answer and its words travel together", () {
    final facts = chooseFacts([
      FactSource(_mod(saveCompatibility: 'Safe to add.', canAdd: SaveAnswer.yes), SourceKind.forum),
      FactSource(_mod(saveCompatibility: 'Needs a new game.', canAdd: SaveAnswer.no), SourceKind.discord),
    ])!;
    expect(facts.saveCompat!.adding!.quote, 'Safe to add.');
    expect(facts.saveCompat!.adding!.answer, SaveAnswer.yes);
  });

  test("the forum's AI-use answer wins whole over Discord's", () {
    final forum = LlmAiUse(quote: 'No AI Generation.', usesAi: false);
    final discord = LlmAiUse(
      quote: 'Portraits made with Midjourney.',
      usesAi: true,
      uses: [LlmAiUseEntry(area: AiUseArea.portraits)],
      tools: ['Midjourney'],
    );
    final facts = chooseFacts([
      FactSource(_mod(aiUse: discord), SourceKind.discord),
      FactSource(_mod(aiUse: forum), SourceKind.forum),
    ])!;
    expect(facts.aiUse, forum);
  });

  test("Discord's AI-use answer is used when the forum has none", () {
    final discord = LlmAiUse(
      quote: 'Music made with Suno.',
      usesAi: true,
      uses: [LlmAiUseEntry(area: AiUseArea.music)],
    );
    final facts = chooseFacts([
      FactSource(_mod(aiUse: discord), SourceKind.discord),
      FactSource(_mod(license: 'MIT'), SourceKind.forum),
    ])!;
    expect(facts.aiUse, discord);
  });

  test("a forum post that says nothing about AI leaves it to Discord's", () {
    final discord = LlmAiUse(
      quote: 'Portraits made with Midjourney.',
      usesAi: true,
      uses: [LlmAiUseEntry(area: AiUseArea.portraits)],
    );
    final facts = chooseFacts([
      FactSource(_mod(aiUse: discord), SourceKind.discord),
      FactSource(_mod(aiUse: LlmAiUse.notStated()), SourceKind.forum),
    ])!;
    expect(facts.aiUse, discord);
  });

  test('a mod whose every post says nothing about AI is not stated, not unread', () {
    final facts = chooseFacts([
      FactSource(_mod(license: 'MIT'), SourceKind.discord),
      FactSource(_mod(aiUse: LlmAiUse.notStated()), SourceKind.forum),
    ])!;
    expect(facts.aiUse, LlmAiUse.notStated());
  });

  test('no answers, no facts', () {
    expect(chooseFacts(const []), isNull);
  });
}
