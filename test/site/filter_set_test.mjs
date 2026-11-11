import assert from 'node:assert/strict';
import { test } from 'node:test';

import {
  ANY_GAME, defaultGame, describeFilters, filterQuery, filtersAreOff, inDates, inGame,
  keepFilters, matchingSaved,
  noFilters, postedOn, readFilters, readSavedFilters, restoreSaved, sameFilters, savedFiltersJson,
  withSaved, withoutSaved,
} from '../../site/filter_set.js';

const CURRENT = '0.98';

test('key order makes no difference', () => {
  assert.ok(sameFilters('only=download&category=Ship%20Packs',
    'category=Ship%20Packs&only=download', CURRENT));
  assert.equal(keepFilters('only=download&category=Ship%20Packs', CURRENT),
    'category=Ship+Packs&only=download');
});

test('the current release matches a set with no game', () => {
  assert.ok(sameFilters('game=0.98', '', CURRENT));
  // A full spelling is read as its release.
  assert.ok(sameFilters('game=0.98a', '', CURRENT));
  assert.ok(!sameFilters('game=0.97', '', CURRENT));
  assert.ok(!sameFilters('game=any', '', CURRENT));
});

test('a set saved on the current release follows the next release', () => {
  const saved = filterQuery(readFilters('game=0.98a&only=download', CURRENT), CURRENT);
  assert.equal(saved, 'only=download');
  assert.equal(readFilters(saved, '0.99').game, '0.99');
});

test('a set saved on an older release keeps it', () => {
  const saved = keepFilters('game=0.97a', CURRENT);
  assert.equal(readFilters(saved, '0.99').game, '0.97');
});

test('nothing remembered means the current release and nothing else', () => {
  assert.equal(keepFilters('', CURRENT), '');
  const filters = readFilters('', CURRENT);
  assert.equal(filters.game, CURRENT);
  assert.ok(!filtersAreOff(filters));
});

test('the search, sort, shuffle and page are dropped', () => {
  assert.equal(
    keepFilters('q=nex&sort=random&seed=12&page=3&author=Histidine&not=nowip', CURRENT),
    'not=nowip');
});

test('old links are read in today\'s form', () => {
  assert.equal(keepFilters('older=1', CURRENT), 'game=any');
  assert.equal(keepFilters('category=Everything%20else', CURRENT),
    'category=Miscellaneous');
  assert.equal(keepFilters('hideai=portraits', CURRENT), 'ai=custom&aiparts=portraits');
});

test('an AI filter that hides nothing matches none', () => {
  assert.ok(sameFilters('ai=custom', '', CURRENT));
  assert.ok(!sameFilters('ai=noai', '', CURRENT));
});

test('every filter off', () => {
  assert.ok(filtersAreOff(noFilters()));
  assert.equal(filterQuery(noFilters(), CURRENT), `game=${ANY_GAME}`);
  assert.ok(filtersAreOff(readFilters('game=any', CURRENT)));
  assert.ok(!filtersAreOff(readFilters('game=any&ai=noai', CURRENT)));
});

test('a set in a few words', () => {
  const label = (family) => (family === '0.98' ? '0.98a' : family);
  assert.equal(describeFilters(readFilters('only=download', CURRENT), label),
    '0.98a · Has a download');
  assert.equal(describeFilters(readFilters('game=any&not=addable&ai=noai', CURRENT), label),
    'Not safe to add mid-game · AI use: No AI');
  assert.equal(describeFilters(noFilters(), label), '');
});

test('where a mod was posted', () => {
  const indexed = { sources: ['forum'], onModIndex: true };
  const forumOnly = { sources: ['forum'] };
  const discordOnly = { sources: ['discord'] };
  const both = { sources: ['forum', 'discord'] };
  const kept = (from) => [indexed, forumOnly, discordOnly, both]
    .filter((mod) => postedOn(mod, from));
  assert.deepEqual(kept('index'), [indexed]);
  assert.deepEqual(kept('forum'), [indexed, forumOnly, both]);
  assert.deepEqual(kept('discord'), [discordOnly, both]);
  assert.equal(kept('').length, 4);
});

test('the from choice is kept in the address', () => {
  assert.equal(keepFilters('from=index&only=download', CURRENT), 'from=index&only=download');
  assert.equal(readFilters('from=discord', CURRENT).from, 'discord');
  // An unknown choice is dropped rather than hiding every mod.
  assert.equal(keepFilters('from=reddit', CURRENT), '');
  assert.ok(!filtersAreOff(readFilters('game=any&from=forum', CURRENT)));
  assert.equal(describeFilters(readFilters('game=any&from=index', CURRENT)),
    'Forum: mod index');
  assert.equal(describeFilters(readFilters('game=any&from=discord', CURRENT)),
    'Posted on Discord');
});

test('an unreadable saved list is empty', () => {
  assert.deepEqual(readSavedFilters('{not json'), []);
  assert.deepEqual(readSavedFilters('{"name":"x"}'), []);
  assert.deepEqual(readSavedFilters(null), []);
  assert.deepEqual(
    readSavedFilters('[{"name":"  A  ","filters":"only=download"},{"name":""},7]'),
    [{ name: 'A', filters: 'only=download' }]);
});

test('saving under a name already taken replaces that entry where it stands', () => {
  let list = withSaved([], 'One', 'only=download');
  list = withSaved(list, 'Two', 'not=nowip');
  list = withSaved(list, 'one ', 'game=any');
  assert.deepEqual(list, [
    { name: 'one', filters: 'game=any' },
    { name: 'Two', filters: 'not=nowip' },
  ]);
  assert.deepEqual(readSavedFilters(savedFiltersJson(list)), list);
});

test('a deleted entry is restored to where it was', () => {
  const list = [
    { name: 'A', filters: '' }, { name: 'B', filters: 'game=any' },
    { name: 'C', filters: 'only=source' },
  ];
  const { list: left, removed } = withoutSaved(list, 'B');
  assert.deepEqual(left.map((e) => e.name), ['A', 'C']);
  assert.deepEqual(restoreSaved(left, removed), list);
  // One saved under the same name since is kept.
  const again = withSaved(left, 'B', 'only=download');
  assert.deepEqual(restoreSaved(again, removed), again);
});

test('the matching saved filter is found by comparing filters', () => {
  const list = [{ name: 'Mine', filters: 'only=download' }];
  assert.equal(matchingSaved(list, 'game=0.98&only=download', CURRENT)?.name, 'Mine');
  assert.equal(matchingSaved(list, 'game=any&only=download', CURRENT), null);
});

test('the date filters ride in the address and back', () => {
  const filters = readFilters('postedfrom=2024-01-01&editedto=2026-06-30', CURRENT);
  assert.deepEqual(filters.dates, {
    posted: { from: '2024-01-01', to: '' },
    edited: { from: '', to: '2026-06-30' },
  });
  assert.equal(filterQuery(filters, CURRENT), 'postedfrom=2024-01-01&editedto=2026-06-30');
  assert.ok(!filtersAreOff(readFilters('game=any&postedto=2020-01-01', CURRENT)));
  // Anything that is not a day is dropped.
  assert.equal(keepFilters('postedfrom=yesterday&editedfrom=2024-1-1', CURRENT), '');
});

test('the date filters include both ends', () => {
  const mod = { addedOn: '2024-03-10', editedOn: '2026-05-01' };
  const dates = (posted, edited = { from: '', to: '' }) => ({ posted, edited });
  assert.ok(inDates(mod, dates({ from: '2024-03-10', to: '2024-03-10' })));
  assert.ok(!inDates(mod, dates({ from: '2024-03-11', to: '' })));
  assert.ok(!inDates(mod, dates({ from: '', to: '2024-03-09' })));
  assert.ok(inDates(mod, dates({ from: '', to: '' }, { from: '2026-01-01', to: '' })));
  assert.ok(!inDates(mod, dates({ from: '', to: '' }, { from: '', to: '2026-04-30' })));
});

test('a post never edited counts as last edited the day it was posted', () => {
  const edited = (from) => ({ posted: { from: '', to: '' }, edited: { from, to: '' } });
  assert.ok(inDates({ addedOn: '2026-02-01' }, edited('2026-01-01')));
  assert.ok(!inDates({ addedOn: '2025-02-01' }, edited('2026-01-01')));
});

test('a mod with no day is hidden only while a date filter is on', () => {
  const off = { posted: { from: '', to: '' }, edited: { from: '', to: '' } };
  assert.ok(inDates({}, off));
  assert.ok(!inDates({}, { ...off, posted: { from: '', to: '2030-01-01' } }));
});

test('the date filters are described in words', () => {
  assert.equal(describeFilters(readFilters(
    'game=any&postedfrom=2024-01-01&postedto=2025-06-30&editedfrom=2026-01-01', CURRENT)),
  'Posted 2024-01-01 to 2025-06-30 · Last edited since 2026-01-01');
  assert.equal(describeFilters(readFilters('game=any&editedto=2020-01-01', CURRENT)),
    'Last edited up to 2020-01-01');
});

test('on 0.98.5a, Browse opens on 0.98.5a and 0.98a mods, and each can still be picked alone', () => {
  const current = '0.98.5';
  assert.equal(defaultGame(current), '0.98.5,0.98');
  assert.equal(defaultGame('0.98'), '0.98');
  assert.equal(readFilters('', current).game, '0.98.5,0.98');
  // The default is left out of the address, as the current release always was.
  assert.equal(keepFilters('game=0.98.5,0.98', current), '');
  assert.ok(sameFilters('game=0.98.5a,0.98a', '', current));
  // One release on its own is a different filter.
  assert.equal(readFilters('game=0.98.5a', current).game, '0.98.5');
  assert.ok(!sameFilters('game=0.98.5a', '', current));
  assert.ok(!sameFilters('game=0.98a', '', current));

  const both = readFilters('', current).game;
  assert.ok(inGame({ gameVersion: '0.98.5a' }, both));
  assert.ok(inGame({ gameVersion: '0.98a-RC8' }, both));
  assert.ok(!inGame({ gameVersion: '0.97a' }, both));
  assert.ok(!inGame({ gameVersion: '0.98a' }, '0.98.5'));

  const label = (family) => ({ '0.98.5': '0.98.5a', '0.98': '0.98a' })[family] || family;
  assert.equal(describeFilters(readFilters('', current), label), '0.98.5a and 0.98a');
});
