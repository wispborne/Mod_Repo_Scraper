import 'package:mod_repo_scraper/bot/scraper/discord_reader.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:mod_repo_scraper/catalog/discord_posts.dart';
import 'package:test/test.dart';

void main() {
  const mod = ScrapedMod(name: 'Some Mod', sources: [ModSource.Discord]);

  DiscordReadResult withMessages(List<DiscordOpeningMessage> messages) => DiscordReadResult(
        mods: const [mod],
        threads: {'1': DiscordThreadPost(threadId: '1', messages: messages)},
      );

  test('a scrape with mods but no message text at all is caught', () {
    // What a bot without the Message Content intent gets back.
    expect(cameBackWithoutMessageText(const DiscordReadResult(mods: [mod])), isTrue);
    expect(cameBackWithoutMessageText(withMessages([const DiscordOpeningMessage(id: '2', content: '  ')])),
        isTrue);
  });

  test('one message with text is enough', () {
    expect(cameBackWithoutMessageText(withMessages([const DiscordOpeningMessage(id: '2', content: 'Hello')])),
        isFalse);
  });

  test('a scrape that found no mods is not this problem', () {
    expect(cameBackWithoutMessageText(const DiscordReadResult()), isFalse);
  });
}
