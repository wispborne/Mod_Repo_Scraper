// Tests for which mod ids a row of the Mod ids page offers
// (web/mod_id_choices.js). Run with
// `node --test test/web/mod_id_choices_test.mjs`, or through `dart test`
// (web_js_test.dart).

import { test } from 'node:test';
import assert from 'node:assert/strict';

const { idsToOffer, handDiffers, oneIdToUse } = await import('../../web/mod_id_choices.js');

test('the ids offered are the file\'s ids, then the TriOS link\'s, each once', () => {
  assert.deepEqual(idsToOffer({ idsFound: ['a', 'b', 'a'], triosId: 'c' }), ['a', 'b', 'c']);
  assert.deepEqual(idsToOffer({ idsFound: ['a'], triosId: 'a' }), ['a']);
  assert.deepEqual(idsToOffer({}), []);
});

test('a hand entry differs only when a newer read checked another id', () => {
  assert.equal(handDiffers({ status: 'review', hand: { gameModId: 'mine' }, checkedId: 'file' }), true);
  assert.equal(handDiffers({ status: 'review', hand: { gameModId: 'same' }, checkedId: 'same' }), false);
  assert.equal(handDiffers({ status: 'handEntry', hand: { gameModId: 'mine' }, checkedId: 'file' }), false);
});

test('a mod to review gets one id to use only when its file holds exactly one', () => {
  assert.equal(oneIdToUse({ status: 'review', idsFound: ['only'] }), 'only');
  assert.equal(oneIdToUse({ status: 'review', idsFound: ['one', 'two'] }), null);
  assert.equal(oneIdToUse({ status: 'review', idsFound: [] }), null);
  assert.equal(oneIdToUse({ status: 'review', idsFound: [], triosId: 'from_trios' }), 'from_trios');
  // The file and the TriOS link disagree: that is a choice.
  assert.equal(oneIdToUse({ status: 'review', idsFound: ['file'], triosId: 'trios' }), null);
  // Not to review, or a hand entry in the way.
  assert.equal(oneIdToUse({ status: 'matched', idsFound: ['only'] }), null);
  assert.equal(oneIdToUse({ status: 'review', idsFound: ['only'], hand: { gameModId: 'mine' } }), null);
});
