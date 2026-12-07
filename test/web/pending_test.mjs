// Tests for the viewer's pending corrections list (web/pending.js). Run
// with `node --test test/web/pending_test.mjs`, or through `dart test`
// (web_js_test.dart).

import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';

// A stand-in for the browser's sessionStorage and events.
const stored = new Map();
globalThis.sessionStorage = {
  getItem: (k) => (stored.has(k) ? stored.get(k) : null),
  setItem: (k, v) => stored.set(k, String(v)),
  removeItem: (k) => stored.delete(k),
};
const target = new EventTarget();
globalThis.addEventListener = target.addEventListener.bind(target);
globalThis.removeEventListener = target.removeEventListener.bind(target);
globalThis.dispatchEvent = target.dispatchEvent.bind(target);

const {
  pendingItems, addPending, removePending, clearPending, isPending, onPendingChange, saveRequest,
  correctionKey, heldBackNameChanges, PENDING_KEY,
  gameModIdChange, enteredIdProblem, pendingForMod,
} = await import('../../web/pending.js');

beforeEach(() => stored.clear());

const takeDown = (modId) => ({ label: `Take down "${modId}"`, correction: { kind: 'takeDownMod', modId } });

test('items are kept in sessionStorage under the key the toolbar reads', () => {
  assert.equal(PENDING_KEY, 'viewerPendingChanges');
  addPending(takeDown('a'));
  assert.equal(JSON.parse(stored.get(PENDING_KEY)).length, 1);
  assert.equal(pendingItems()[0].label, 'Take down "a"');
});

test('the same correction is only added once', () => {
  assert.equal(addPending(takeDown('a')), true);
  assert.equal(addPending(takeDown('a')), false);
  assert.equal(pendingItems().length, 1);
});

test('a pair of names is the same pair either way round', () => {
  addPending({ label: 'x', correction: { kind: 'sameAuthor', names: ['Histidine', 'histidine_my'] } });
  assert.equal(addPending({ label: 'y', correction: { kind: 'sameAuthor', names: ['histidine_my', 'Histidine'] } }), false);
  assert.equal(
    correctionKey({ kind: 'differentAuthors', names: ['b', 'a'] }),
    correctionKey({ kind: 'differentAuthors', names: ['a', 'b'] }),
  );
});

test('restoring a takedown that is still pending cancels both', () => {
  addPending(takeDown('a'));
  addPending({ label: 'Take down "Tidal"', correction: { kind: 'takeDownAuthor', names: ['Tidal', 'tidal5590'] } });
  addPending({ label: 'Restore "a"', correction: { kind: 'restore', entry: 'a' } });
  addPending({ label: 'Restore "Tidal"', correction: { kind: 'restore', entry: 'author:Tidal' } });
  assert.deepEqual(pendingItems(), []);
});

test('a restore of a saved entry is added', () => {
  addPending({ label: 'Restore "b"', correction: { kind: 'restore', entry: 'b' } });
  assert.equal(pendingItems().length, 1);
  assert.equal(isPending({ kind: 'restore', entry: 'b' }), true);
});

test('remove, clear, and the change event', () => {
  let calls = 0;
  const stop = onPendingChange(() => { calls += 1; });
  addPending(takeDown('a'));
  addPending(takeDown('b'));
  removePending(pendingItems()[0].id);
  assert.deepEqual(pendingItems().map((i) => i.correction.modId), ['b']);
  clearPending();
  assert.deepEqual(pendingItems(), []);
  stop();
  addPending(takeDown('c'));
  assert.equal(calls, 4);
});

test('a broken stored list reads as empty', () => {
  stored.set(PENDING_KEY, '{not json');
  assert.deepEqual(pendingItems(), []);
  stored.set(PENDING_KEY, JSON.stringify([{ label: 'no correction' }]));
  assert.deepEqual(pendingItems(), []);
});

test('the save request carries every correction in order', () => {
  addPending(takeDown('a'));
  addPending({ label: 'm', correction: { kind: 'matchRequirement', written: 'Lazy Lib', modId: 'lazylib' } });
  assert.deepEqual(saveRequest(pendingItems(), true), {
    kind: 'saveCorrections',
    corrections: [
      { kind: 'takeDownMod', modId: 'a' },
      { kind: 'matchRequirement', written: 'Lazy Lib', modId: 'lazylib' },
    ],
    publishAfter: true,
  });
});

test('a person taken down twice, in another order or other capitals, is one change', () => {
  assert.equal(addPending({ label: 'x', correction: { kind: 'takeDownAuthor', names: ['Tidal', 'tidal5590'] } }), true);
  assert.equal(addPending({ label: 'y', correction: { kind: 'takeDownAuthor', names: ['TIDAL5590', ' tidal '] } }), false);
  assert.equal(pendingItems().length, 1);
  // The names are sent as they were typed.
  assert.deepEqual(pendingItems()[0].correction.names, ['Tidal', 'tidal5590']);
});

test('a dependency name change keeps its key beside the correction, not inside it', () => {
  addPending({
    label: 'm',
    key: 'lazylib',
    correction: { kind: 'matchRequirement', written: 'Lazy Lib', modId: 'lazylib' },
  });
  const [item] = pendingItems();
  assert.equal(item.key, 'lazylib');
  assert.equal('key' in item.correction, false);
  assert.deepEqual(saveRequest(pendingItems(), false).corrections, [
    { kind: 'matchRequirement', written: 'Lazy Lib', modId: 'lazylib' },
  ]);
});

test('a new dependency name change replaces a pending one for the same key', () => {
  addPending(takeDown('a'));
  addPending({ label: 'one', key: 'lazylib', correction: { kind: 'matchRequirement', written: 'Lazy Lib', modId: 'lazylib' } });
  addPending({ label: 'other', key: 'nex', correction: { kind: 'matchRequirement', written: 'Nex', modId: null } });
  assert.equal(
    addPending({ label: 'two', key: 'lazylib', correction: { kind: 'matchRequirement', written: 'LazyLib v3', modId: null } }),
    true,
  );
  assert.deepEqual(pendingItems().map((i) => i.label), ['Take down "a"', 'other', 'two']);
  // The same change again is not added twice.
  assert.equal(
    addPending({ label: 'two again', key: 'lazylib', correction: { kind: 'matchRequirement', written: 'LazyLib v3', modId: null } }),
    false,
  );
  assert.equal(pendingItems().length, 3);
});

test('a person with a name being taken off offers no choice of published name, and the other way round', () => {
  const remove = (name) => ({ label: `Remove "${name}" from the author aliases`, correction: { kind: 'removeAuthorName', names: [name] } });
  const publish = (name) => ({ label: `Show the person as "${name}"`, correction: { kind: 'publishAuthorAs', names: [name] } });
  const row = ['Alpha', 'beta_7'];

  assert.deepEqual(heldBackNameChanges(row), { publish: false, remove: false });

  addPending(remove('alpha'));
  assert.deepEqual(heldBackNameChanges(row), { publish: true, remove: false });
  // Another person is not affected.
  assert.deepEqual(heldBackNameChanges(['Gamma', 'delta']), { publish: false, remove: false });

  clearPending();
  addPending(publish('beta_7'));
  assert.deepEqual(heldBackNameChanges(row), { publish: false, remove: true });

  // Other kinds of change hold nothing back.
  clearPending();
  addPending({ label: 'same', correction: { kind: 'sameAuthor', names: ['Alpha', 'Gamma'] } });
  assert.deepEqual(heldBackNameChanges(row), { publish: false, remove: false });
});

// --- Mod ids ---

test('"Use <id>" sets the id, saved with the id the file checked', () => {
  const change = gameModIdChange({ action: 'use', mod: 'citadel-fleet', name: 'Citadel Fleet', gameModId: 'Citadel', checkedId: 'Citadel' });
  assert.equal(change.label, 'Use mod id Citadel for Citadel Fleet');
  assert.deepEqual(change.correction, { kind: 'setGameModId', modId: 'citadel-fleet', gameModId: 'Citadel', checkedId: 'Citadel' });
  addPending(change);
  assert.equal(pendingForMod('citadel-fleet').length, 1);
});

test('a mod id change keeps a short wording for the row of its own mod', () => {
  const cases = [
    [{ action: 'use', gameModId: 'x' }, 'Set to x'],
    [{ action: 'none' }, 'Set to no id'],
    [{ action: 'keepMine', gameModId: 'mine', checkedId: 'file' }, 'Keep mine'],
    [{ action: 'useChecked', gameModId: 'file' }, 'Set to file'],
    [{ action: 'reset' }, 'Reset'],
  ];
  for (const [args, short] of cases) assert.equal(gameModIdChange({ mod: 'a', name: 'A', ...args }).short, short);
  addPending(gameModIdChange({ action: 'use', mod: 'a', name: 'A', gameModId: 'x' }));
  assert.equal(pendingForMod('a')[0].short, 'Set to x');
});

test('"No id", "Reset", "Keep mine" and "Use <checked id>" each make their own change', () => {
  const none = gameModIdChange({ action: 'none', mod: 'a', name: 'A' });
  assert.equal(none.label, 'No mod id for A');
  assert.deepEqual(none.correction, { kind: 'setGameModId', modId: 'a', gameModId: null });

  const reset = gameModIdChange({ action: 'reset', mod: 'a', name: 'A' });
  assert.equal(reset.label, 'Reset mod id for A');
  assert.deepEqual(reset.correction, { kind: 'resetGameModId', modId: 'a' });

  const keep = gameModIdChange({ action: 'keepMine', mod: 'a', name: 'A', gameModId: 'old_id', checkedId: 'new_id' });
  assert.equal(keep.label, 'Keep mod id old_id for A');
  assert.deepEqual(keep.correction, { kind: 'setGameModId', modId: 'a', gameModId: 'old_id', checkedId: 'new_id' });

  const checked = gameModIdChange({ action: 'useChecked', mod: 'a', name: 'A', gameModId: 'new_id' });
  assert.equal(checked.label, 'Use mod id new_id for A');
  assert.deepEqual(checked.correction, { kind: 'resetGameModId', modId: 'a' });
});

test('a typed id is trimmed, and a newer change for the same mod replaces the older one', () => {
  addPending(gameModIdChange({ action: 'use', mod: 'a', name: 'A', gameModId: '  aegis_combat_system ' }));
  assert.equal(pendingItems()[0].correction.gameModId, 'aegis_combat_system');
  addPending(gameModIdChange({ action: 'none', mod: 'a', name: 'A' }));
  addPending(gameModIdChange({ action: 'use', mod: 'b', name: 'B', gameModId: 'b' }));
  assert.deepEqual(pendingForMod('a').map((i) => i.label), ['No mod id for A']);
  assert.equal(pendingItems().length, 2);
});

test('two different ids for one mod are different corrections', () => {
  const a = gameModIdChange({ action: 'use', mod: 'a', gameModId: 'x' }).correction;
  const b = gameModIdChange({ action: 'use', mod: 'a', gameModId: 'y' }).correction;
  assert.notEqual(correctionKey(a), correctionKey(b));
});

test('a typed id is refused when empty or longer than 100 characters', () => {
  assert.equal(enteredIdProblem('   '), 'Enter an id.');
  assert.equal(enteredIdProblem('x'.repeat(101)), 'The id is longer than 100 characters.');
  assert.equal(enteredIdProblem('x'.repeat(100)), null);
  assert.equal(enteredIdProblem(' lw_lazylib '), null);
});
