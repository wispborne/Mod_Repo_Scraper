// The list of pending corrections. Pages add to it instead of starting a job;
// one save sends everything as a single `saveCorrections` job. The list lives
// in this tab's sessionStorage: it survives a reload and is gone when the tab
// closes. It is never stored on the server. No DOM here beyond the event, so
// Node can test it (test/web/pending_test.mjs).
//
// An item is { id, kind, label, correction, key? }. `correction` is one entry
// of the job's `corrections` list; `label` is the one line the list shows.
// `key` is set on dependency name changes: the key the server saves the answer
// under (`requirementKey`), which pages use to find the row a change is for.
// Mod id changes use `mod:<catalog id>`. It is never sent to the server.

export const PENDING_KEY = 'viewerPendingChanges';
const EVENT = 'pending-changed';

function storage() {
  try { return globalThis.sessionStorage || null; } catch { return null; }
}

// Keep a copy in memory so the list still works when storage is blocked.
let fallback = [];

export function pendingItems() {
  const s = storage();
  if (!s) return [...fallback];
  try {
    const list = JSON.parse(s.getItem(PENDING_KEY) || '[]');
    return Array.isArray(list) ? list.filter((i) => i && i.correction) : [];
  } catch {
    return [];
  }
}

function write(list) {
  fallback = [...list];
  const s = storage();
  if (s) {
    try { s.setItem(PENDING_KEY, JSON.stringify(list)); } catch { /* storage full or blocked */ }
  }
  if (typeof globalThis.dispatchEvent === 'function' && typeof Event === 'function') {
    globalThis.dispatchEvent(new Event(EVENT));
  }
}

/// Identifies a correction regardless of field order.
export function correctionKey(c) {
  let names = c.names ? [...c.names] : [];
  // A pair of names is the same pair either way round.
  if (c.kind === 'sameAuthor' || c.kind === 'differentAuthors') names.sort();
  // A person's names in any order and any capitals are the same person.
  if (c.kind === 'takeDownAuthor') {
    names = names.map((n) => String(n).trim().toLowerCase()).filter(Boolean).sort();
  }
  // The mods a name is matched to, in any order, are the same match.
  const modIds = c.modIds ? [...c.modIds].sort() : [];
  return JSON.stringify([c.kind, c.modId ?? null, names, c.entry ?? null, c.written ?? null, !!c.forget,
    modIds, !!c.anyOne, c.gameModId ?? null, c.checkedId ?? null]);
}

/// Adds an item. Returns false when the same correction is already pending.
/// Restoring a pending takedown cancels both changes. A dependency name change
/// with a `key` replaces any earlier pending change for the same key, and so
/// does a mod id change.
export function addPending({ kind, label, short, correction, key }) {
  let list = pendingItems();
  const wanted = correctionKey(correction);
  if (list.some((i) => correctionKey(i.correction) === wanted)) return false;

  if (correction.kind === 'matchRequirement' && key) {
    list = list.filter((i) => !(i.correction.kind === 'matchRequirement' && i.key === key));
  }
  if (GAME_MOD_ID_KINDS.has(correction.kind) && key) {
    list = list.filter((i) => !(GAME_MOD_ID_KINDS.has(i.correction.kind) && i.key === key));
  }

  if (correction.kind === 'restore') {
    const entry = correction.entry || '';
    const undone = list.findIndex((i) => (
      (i.correction.kind === 'takeDownMod' && i.correction.modId === entry)
      || (i.correction.kind === 'takeDownAuthor' && `author:${(i.correction.names || [])[0]}` === entry)
    ));
    if (undone >= 0) {
      list.splice(undone, 1);
      write(list);
      return true;
    }
  }

  const id = `p${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
  const item = { id, kind: kind || correction.kind, label, correction };
  if (short) item.short = short;
  if (key) item.key = key;
  list.push(item);
  write(list);
  return true;
}

export function removePending(id) {
  write(pendingItems().filter((i) => i.id !== id));
}

export function clearPending() {
  write([]);
}

/// Whether a correction like this one is pending.
export function isPending(correction) {
  const key = correctionKey(correction);
  return pendingItems().some((i) => correctionKey(i.correction) === key);
}

/// Calls `fn` whenever the list changes, in this tab or another. Returns a
/// function that stops the calls.
export function onPendingChange(fn) {
  const onStorage = (e) => { if (!e || e.key === PENDING_KEY || e.key === null) fn(); };
  globalThis.addEventListener(EVENT, fn);
  globalThis.addEventListener('storage', onStorage);
  return () => {
    globalThis.removeEventListener(EVENT, fn);
    globalThis.removeEventListener('storage', onStorage);
  };
}

/// The request one save sends.
export function saveRequest(items, publishAfter) {
  return {
    kind: 'saveCorrections',
    corrections: items.map((i) => i.correction),
    publishAfter: !!publishAfter,
  };
}

/// Blocks conflicting name changes for one person on the Author aliases page.
/// Removing A from a row with names A and B drops the row. A later choice to
/// publish that person as B would fail. Pending removals therefore block
/// choosing a published name, and pending name choices block removals.
/// Returns `{ publish, remove }`, each true when that action is blocked.
export function heldBackNameChanges(row, items = pendingItems()) {
  const names = new Set((row || []).map((n) => String(n).toLowerCase()));
  const has = (kind) => items.some((i) => i.correction && i.correction.kind === kind
    && (i.correction.names || []).some((n) => names.has(String(n).toLowerCase())));
  return { publish: has('removeAuthorName'), remove: has('publishAuthorAs') };
}

// --- Mod ids ---

const GAME_MOD_ID_KINDS = new Set(['setGameModId', 'resetGameModId']);

/// The longest mod id the server accepts.
export const GAME_MOD_ID_MAX = 100;

/// Why a typed mod id cannot be used, or null when it can.
export function enteredIdProblem(text) {
  const id = String(text ?? '').trim();
  if (!id) return 'Enter an id.';
  if (id.length > GAME_MOD_ID_MAX) return `The id is longer than ${GAME_MOD_ID_MAX} characters.`;
  return null;
}

/// The pending change for one fix of a mod's mod id. `action` is
///
/// - `use`: publish `gameModId` (an id found in the file, or a typed one);
/// - `none`: publish no id;
/// - `reset`: remove the hand entry, so the file decides again;
/// - `keepMine`: save the hand entry `gameModId` again, confirmed against
///   `checkedId`, the id a newer read checked;
/// - `useChecked`: remove the hand entry, so `gameModId` (the checked id) is used.
///
/// `mod` is the catalog id and `name` the mod's name. `checkedId` is saved
/// with a new hand entry, so a later read that checks another id is noticed.
export function gameModIdChange({ action, mod, name, gameModId, checkedId }) {
  const shown = name || mod;
  const key = `mod:${mod}`;
  const id = gameModId == null ? null : String(gameModId).trim();
  // `short` is what the mod's own row shows; `label` names the mod too, for
  // the Pending changes list.
  const set = (label, short, extra) => ({
    kind: 'setGameModId',
    label,
    short,
    key,
    correction: { kind: 'setGameModId', modId: mod, gameModId: id, ...extra },
  });
  const reset = (label, short) => ({ kind: 'resetGameModId', label, short, key, correction: { kind: 'resetGameModId', modId: mod } });
  switch (action) {
    case 'use':
      return set(`Use mod id ${id} for ${shown}`, `Set to ${id}`, checkedId ? { checkedId } : {});
    case 'none':
      return { ...set(`No mod id for ${shown}`, 'Set to no id', {}), correction: { kind: 'setGameModId', modId: mod, gameModId: null } };
    case 'keepMine':
      return set(`Keep mod id ${id} for ${shown}`, `Keep ${id}`, { checkedId });
    case 'useChecked':
      return reset(`Use mod id ${id} for ${shown}`, `Set to ${id}`);
    case 'reset':
      return reset(`Reset mod id for ${shown}`, 'Reset');
    default:
      throw new Error(`Unknown mod id action: ${action}`);
  }
}

/// The pending mod id changes for one mod, oldest first.
export function pendingForMod(mod, items = pendingItems()) {
  return items.filter((i) => GAME_MOD_ID_KINDS.has(i.correction.kind) && i.correction.modId === mod);
}
