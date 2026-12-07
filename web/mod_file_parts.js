// Pieces shared by the Mod files page and the mod page's Mod file section:
// the words for each status and how a file was found, and the buttons that
// fix a mod's mod id. A fix adds a pending change; nothing is saved
// until the pending changes are.

import { el } from './lib.js';
import { icon } from './icons.js';
import { statusMark } from './frame.js';
import { addPending, removePending, pendingForMod, gameModIdChange, enteredIdProblem, GAME_MOD_ID_MAX } from './pending.js';
import { idsToOffer, handDiffers } from './mod_id_choices.js';

export { idsToOffer, handDiffers };

/// The statuses, in the order the page lists them.
export const STATUSES = [
  ['review', 'Needs review'],
  ['matched', 'Matched'],
  ['handEntry', 'Entered by hand'],
  ['noModInfo', 'No mod_info.json'],
  ['cannotRead', 'Unable to read'],
  ['notRead', 'Not read yet'],
  ['noDownload', 'No download'],
];
export const STATUS_LABELS = Object.fromEntries(STATUSES);

/// The status mark beside each status.
export function statusKind(status) {
  if (status === 'review') return 'warning';
  if (status === 'matched' || status === 'handEntry') return 'done';
  if (status === 'cannotRead') return 'failed';
  return 'idle';
}

export function statusView(status) {
  return el('span', { class: 'mf-status' }, [statusMark(statusKind(status)), STATUS_LABELS[status] || status]);
}

export const FOUND_BY = {
  direct: 'Direct link',
  triosLink: 'TriOS link',
  githubRelease: 'GitHub release',
  mediafire: 'MediaFire page',
  googleDrive: 'Google Drive',
  llmPick: 'Found by LLM',
};

export const CHECKED_BY = {
  name: 'Name matches',
  forumTopic: 'Forum thread matches',
  triosLink: 'TriOS link matches',
  handEntry: 'Entered by hand',
};

export const READ_REASONS = {
  new: 'New mod',
  postChanged: 'Post changed',
  addressChanged: 'Download link changed',
  readerVersion: 'Reader updated',
  retry: 'Retried',
  chosen: 'Selected by you',
  all: 'All files',
};

/// Whether the last try failed after a good read, so the id still comes
/// from the older read.
export function failedAfterGood(file) {
  if (!file || !file.lastRead || !file.lastTried) return false;
  return file.result !== 'read' && file.lastTried > file.lastRead;
}

/// "Found by LLM on example.com", "GitHub release" and so on.
export function foundByText(file) {
  if (!file || !file.foundBy) return null;
  const how = FOUND_BY[file.foundBy] || file.foundBy;
  return file.pageHost && file.foundBy !== 'direct' && file.foundBy !== 'triosLink' ? `${how} on ${file.pageHost}` : how;
}

/// The fix buttons for one mod, or its pending change with Undo. `on` is
/// whether the manager is on. `editing` holds the mod whose "Enter id…" box
/// is open, shared by every row on a page; `redraw` draws the page again.
export function fixButtons(row, { on, editing, redraw }) {
  const pending = pendingForMod(row.id);
  if (pending.length) {
    const item = pending[pending.length - 1];
    return el('div', { class: 'mf-fix' }, [
      el('span', { class: 'mf-pending', title: `Unsaved change: ${item.label}` }, [icon('unsaved'), item.short || item.label]),
      el('button', {
        type: 'button',
        class: 'button quiet dn-small',
        icon: 'undo',
        text: 'Undo',
        title: 'Undo this change.',
        onclick: () => { for (const p of pending) removePending(p.id); },
      }),
    ]);
  }
  if (!on) return null;
  if (editing.mod === row.id) return enterIdBox(row, editing, redraw);

  const add = (action, gameModId, extra = {}) => addPending(gameModIdChange({
    action, mod: row.id, name: row.name, gameModId, checkedId: row.checkedId, ...extra,
  }));
  const button = (iconName, text, title, onclick, quiet = false) => el('button', {
    type: 'button', class: `button${quiet ? ' quiet' : ''} dn-small`, icon: iconName, text, title, onclick,
  });

  const buttons = [];
  if (handDiffers(row)) {
    buttons.push(
      button('keep-mine', 'Keep mine', `Keep ${row.hand.gameModId} and ignore the file's id, ${row.checkedId}.`,
        () => add('keepMine', row.hand.gameModId, { checkedId: row.checkedId })),
      button('use-id', `Use ${row.checkedId}`, 'Remove your id and use the id from the file.',
        () => add('useChecked', row.checkedId)),
    );
  } else {
    for (const id of idsToOffer(row)) {
      // Already published with nothing to confirm.
      if (id === row.gameModId && row.status !== 'review') continue;
      buttons.push(button('use-id', `Use ${id}`, `Use ${id} as the mod id.`, () => add('use', id)));
    }
  }
  if (!(row.hand && row.hand.gameModId == null)) {
    buttons.push(button('no-id', 'No id', 'Publish this mod without a mod id.', () => add('none', null), true));
  }
  buttons.push(button('enter-id', 'Enter id…', 'Enter a mod id.', () => {
    editing.mod = row.id;
    redraw();
  }, true));
  if (row.hand && !handDiffers(row)) {
    buttons.push(button('reset', 'Reset', 'Remove your id and use the id from the file.', () => add('reset', null), true));
  }
  return el('div', { class: 'dn-buttons mf-fix' }, buttons);
}

/// The "Enter id…" box: the typed id is checked here before it is added.
function enterIdBox(row, editing, redraw) {
  const input = el('input', {
    type: 'text',
    class: 'input mf-id-input',
    'aria-label': `Mod id for ${row.name}`,
    maxlength: String(GAME_MOD_ID_MAX + 20),
    autocomplete: 'off',
    spellcheck: 'false',
    value: (row.hand && row.hand.gameModId) || row.gameModId || '',
  });
  const problem = el('span', { class: 'mf-problem', role: 'alert' });
  const close = () => {
    editing.mod = null;
    redraw();
  };
  const save = () => {
    const why = enteredIdProblem(input.value);
    if (why) {
      problem.textContent = why;
      input.focus();
      return;
    }
    editing.mod = null;
    // Adding the change redraws the page.
    addPending(gameModIdChange({ action: 'use', mod: row.id, name: row.name, gameModId: input.value, checkedId: row.checkedId }));
  };
  input.addEventListener('keydown', (e) => {
    if (e.key === 'Enter') save();
    if (e.key === 'Escape') close();
  });
  input.addEventListener('input', () => { problem.textContent = ''; });
  queueMicrotask(() => { input.focus(); input.select(); });
  return el('div', { class: 'mf-enter' }, [
    input,
    el('div', { class: 'dn-buttons' }, [
      el('button', { type: 'button', class: 'button dn-small', text: 'OK', onclick: save }),
      el('button', { type: 'button', class: 'button quiet dn-small', text: 'Cancel', onclick: close }),
    ]),
    problem,
  ]);
}
