// Tests for the Mods list and mod page helpers (web/mod_words.js) and the
// shared mod picker's search (web/mod_picker.js). Run with
// `node --test test/web/mod_helpers_test.mjs`, or through `dart test`
// (web_js_test.dart).

import { test } from 'node:test';
import assert from 'node:assert/strict';

const words = await import('../../web/mod_words.js');
const { looseKey, findMods, nameWords, suggestMods } = await import('../../web/mod_picker.js');

test('a catalog forum post opens its topic page; a Nexus page has none', () => {
  assert.equal(words.postHref({ kind: 'forum', id: '9175' }), '#/posts/topic/9175');
  assert.equal(words.postHref({ kind: 'discord', id: '1355540819095978154' }), '#/posts/discord/1355540819095978154');
  assert.equal(words.postHref({ kind: 'nexus', id: '28' }), null);
  assert.equal(words.postHref({ kind: 'forum', id: '' }), null);
});

test('job keys cover forum topics and Discord threads once each, and leave Nexus out', () => {
  const keys = words.postJobKeys([
    { kind: 'forum', id: '9175' },
    { kind: 'discord', id: '1355540819095978154' },
    { kind: 'nexus', id: '28' },
    { kind: 'forum', id: '9175' },
  ]);
  assert.deepEqual(keys, ['topic:9175', 'discord:1355540819095978154']);
});

test('found-by words', () => {
  assert.equal(words.foundByWords('rules'), 'Found by the rules');
  assert.equal(words.foundByWords('llm'), 'Found by the LLM');
  assert.equal(words.foundByWords('rulesAndLlm'), 'Found by the rules, joined by the LLM');
  assert.equal(words.foundByWords(undefined), '');
});

test('a fact\'s source names the post and the LLM answer, the rules, or several posts', () => {
  assert.deepEqual(words.factSource({ kind: 'discord', id: '1', llmName: 'Nexerelin' }), {
    text: 'Discord thread 1', href: '#/posts/discord/1', llmName: 'Nexerelin',
  });
  assert.equal(words.factSource({ kind: 'forum', id: '9175', title: 'Nexerelin v0.12' }).text, 'Nexerelin v0.12');
  assert.equal(words.factSource('rules').text, 'The rules');
  assert.equal(words.factSource({ kind: 'merged' }).text, 'Several posts, combined');
  assert.equal(words.factSource(null), null);
});

test('field names read as words, known ones as the site says them', () => {
  assert.equal(words.fieldName('requirements.required'), 'Requires');
  assert.equal(words.fieldName('saveCompat.adding'), 'Adding to a save');
  assert.equal(words.fieldName('modVersion'), 'Mod version');
  assert.equal(words.fieldName('someNewField'), 'Some new field');
});

test('a short value joins lists, names objects and cuts long text', () => {
  assert.equal(words.shortValue(['a', 'b']), 'a, b');
  assert.equal(words.shortValue([{ name: 'LazyLib', id: 'lazylib' }]), 'LazyLib');
  assert.equal(words.shortValue(true), 'yes');
  assert.equal(words.shortValue(null), '—');
  assert.equal(words.shortValue('x'.repeat(200), 10), `${'x'.repeat(9)}…`);
});

test('credited names are listed once, ignoring capitals', () => {
  assert.deepEqual(words.distinctNames(['Histidine', 'histidine', ' Zaphide ', '']), ['Histidine', 'Zaphide']);
});

test('pending labels use the correction pages\' words', () => {
  assert.equal(words.sameAuthorLabel('A', 'B'), '"A" and "B" are the same person');
  assert.equal(words.matchLabel('Lazy Lib', 'LazyLib'), 'Match "Lazy Lib" to "LazyLib"');
  assert.equal(words.matchLabel('Magiclib/lazylib', ['MagicLib', 'LazyLib']), 'Match "Magiclib/lazylib" to "MagicLib" and "LazyLib"');
  assert.equal(words.matchLabel('A or B', ['A', 'B'], true), 'Match "A or B" to "A" or "B"');
  assert.deepEqual(words.matchCorrection('Lazy Lib', ['lazylib']), { kind: 'matchRequirement', written: 'Lazy Lib', modId: 'lazylib' });
  assert.deepEqual(words.matchCorrection('A or B', ['a', 'b'], true),
    { kind: 'matchRequirement', written: 'A or B', modIds: ['a', 'b'], anyOne: true });
});

test('Starmodder addresses', () => {
  assert.equal(words.starmodderPage('nexerelin'), 'https://starmodder.wispborne.com/mods/nexerelin/');
  assert.equal(words.starmodderFile('nexerelin'), 'https://starmodder.wispborne.com/mods/nexerelin.json');
});

test('the picker finds the same name first, then names starting with it', () => {
  const mods = [
    { id: 'lazylib-extras', name: 'LazyLib Extras' },
    { id: 'lazylib', name: 'LazyLib' },
    { id: 'graphicslib', name: 'GraphicsLib' },
  ];
  assert.equal(looseKey('Lazy-Lib!'), 'lazylib');
  assert.deepEqual(findMods(mods, 'Lazy Lib').map((m) => m.id), ['lazylib', 'lazylib-extras']);
  // A spelling with a version on the end still finds the mod.
  assert.deepEqual(findMods(mods, 'GraphicsLib 1.9').map((m) => m.id), ['graphicslib']);
  assert.deepEqual(findMods(mods, ''), []);
});

test('name words drop filler words, versions, apostrophes and a plural "s"', () => {
  assert.deepEqual(nameWords("Scy Nation's"), ['scy', 'nation']);
  assert.deepEqual(nameWords('Halo Dynamics 1.8.0'), ['halo', 'dynamic']);
  assert.deepEqual(nameWords('Terraforming & Station Construction'), ['terraforming', 'station', 'construction']);
  assert.deepEqual(nameWords('other mods'), []);
});

// Real spellings from posts and real mod names from the catalog.
const catalog = [
  { id: 'terraforming-and-station-construction', name: 'Terraforming and Station Construction' },
  { id: 'terraforming-made-easy', name: 'Terraforming Made Easy' },
  { id: 'dassault-mikoyan-engineering', name: 'Dassault-Mikoyan Engineering' },
  { id: 'halo-dynamics-ship-industry', name: 'Halo Dynamics Ship Industry' },
  { id: 'scy-nation', name: 'SCY Nation' },
  { id: 'furry-sector', name: 'Furry Sector - A complete portrait replacement pack w/ mod support' },
  { id: 'background-mod-uomoz-s-corvus', name: "Background Mod - Uomoz's Corvus" },
];

test('the picker finds a mod when the post writes "&" for "and", or the words in another order', () => {
  assert.equal(findMods(catalog, 'Terraforming & Station Construction')[0].id, 'terraforming-and-station-construction');
  assert.equal(findMods(catalog, 'station terraforming')[0].id, 'terraforming-and-station-construction');
  // The start of each word is enough while typing.
  assert.equal(findMods(catalog, 'terra stat')[0].id, 'terraforming-and-station-construction');
});

test("a suggestion is the same name, a name starting with it, or most of a name's words", () => {
  const first = (written) => suggestMods(catalog, written).map((m) => m.id)[0];
  assert.equal(first('Dassault-Mikoyan'), 'dassault-mikoyan-engineering');
  assert.equal(first('Halo Dynamics 1.8.0'), 'halo-dynamics-ship-industry');
  assert.equal(first("Scy Nation's"), 'scy-nation');
  assert.equal(first('Terraforming & Station Construction'), 'terraforming-and-station-construction');
  assert.equal(first("Uomoz's Corvus!"), 'background-mod-uomoz-s-corvus');
  // Two words out of a long name are not enough, and filler words never are.
  assert.deepEqual(suggestMods(catalog, 'other portrait replacements'), []);
  assert.deepEqual(suggestMods(catalog, 'Corvus'), []);
  assert.deepEqual(suggestMods(catalog, 'other mods'), []);
});

test('only http(s) addresses with a host count as web addresses', () => {
  for (const url of [
    'https://fractalsoftworks.com/forum/index.php?topic=1',
    'http://example.com/a.zip',
    'HTTPS://EXAMPLE.COM/',
  ]) assert.equal(words.isWebAddress(url), true, url);
  for (const url of [
    'javascript:alert(1)',
    ' JavaScript:alert(1)',
    'java\tscript:alert(1)',
    '\u0001javascript:alert(1)',
    'data:text/html,<script>alert(1)</script>',
    'vbscript:msgbox(1)',
    'file:///C:/Windows',
    'mailto:someone@example.com',
    '/relative/path',
    '#/mods/alpha',
    'http://',
    '',
    '   ',
    null,
    undefined,
    42,
  ]) assert.equal(words.isWebAddress(url), false, String(url));
});

test('an address starting with // is linked as https', () => {
  assert.equal(words.webAddress('//starsector.wiki.gg/wiki/Mods'), 'https://starsector.wiki.gg/wiki/Mods');
  assert.equal(words.webAddress('//github.com/a/b'), 'https://github.com/a/b');
  assert.equal(words.webAddress(' \t//github.com/a/b'), 'https://github.com/a/b');
  assert.equal(words.isWebAddress('//github.com/a/b'), true);
  assert.equal(words.webAddress('http://example.com/a.zip'), 'http://example.com/a.zip');
  // Still refused, also with spaces or control characters in front.
  for (const url of [
    '//',
    '\u0001//',
    ' javascript:alert(1)',
    '\t\u0002javascript://example.com/%0aalert(1)',
    ' data:text/html,<script>alert(1)</script>',
    '/relative/path',
  ]) assert.equal(words.webAddress(url), null, JSON.stringify(url));
});

test('a short address names the site and what on it the address points at', () => {
  assert.equal(words.shortAddress('https://fractalsoftworks.com/forum/index.php?topic=36154.0'), 'fractalsoftworks.com · topic 36154');
  assert.equal(words.shortAddress('https://github.com/winters791/starsector-3d'), 'github.com · winters791/starsector-3d');
  assert.equal(
    words.shortAddress('https://github.com/winters791/starsector-3d/releases/latest'),
    'github.com · winters791/starsector-3d · latest',
  );
  assert.equal(
    words.shortAddress('https://raw.githubusercontent.com/winters791/starsector-3d/refs/heads/main/screenshots/aurora_doom.png'),
    'raw.githubusercontent.com · winters791/starsector-3d · aurora_doom.png',
  );
  assert.equal(
    words.shortAddress('https://cdn.discordapp.com/attachments/1/2/screenshot010.png?ex=6aed7e41&is=6aec2cc1&hm=d4c5'),
    'cdn.discordapp.com · screenshot010.png',
  );
  assert.equal(words.shortAddress('https://www.patreon.com/'), 'patreon.com');
  assert.equal(words.shortAddress('https://example.com/My%20Mod.zip'), 'example.com · My Mod.zip');
  assert.equal(
    words.shortAddress('https://example.com/a-very-long-file-name-that-keeps-going-and-going-v1.2.3.zip'),
    'example.com · a-very-long-file-nam…nd-going-v1.2.3.zip',
  );
  assert.equal(words.shortAddress('javascript:alert(1)'), null);
  assert.equal(words.shortAddress(''), null);
});
