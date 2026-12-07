// Mod ids: how each mod's mod id (the id in its mod_info.json) was decided
// in the last catalog build, read from the file in its download. The page
// opens on the mods to review. It only reads: fixing an id adds a pending
// change, and "Read again" starts a read of the ticked mods' files after the
// usual confirm dialog.

import { el, clear, api, shortTime, pager, pageSizePreference, infoButton } from '../lib.js';
import { pageLayout, sidePanel, progressBar } from '../frame.js';
import { icon } from '../icons.js';
import { subscribe, status } from '../status.js';
import { hashQuery, buildHash } from '../routes.js';
import { onPendingChange, pendingForMod, pendingItems, addPending, gameModIdChange } from '../pending.js';
import { pendingPanel } from '../pending_view.js';
import { confirmAndStart } from '../actions.js';
import { readModFilesRequest } from '../jobs.js';
import { STATUSES, statusView, foundByText, failedAfterGood, fixButtons, CHECKED_BY } from '../mod_file_parts.js';
import { oneIdToUse } from '../mod_id_choices.js';

const PAGE_ID = 'mod-ids';
const STATUS_KEYS = new Set(STATUSES.map(([key]) => key));

/// The sentence the other pages use when jobs are off.
function managerOffText(s) {
  if (s && s.offline) return 'Unable to reach the server. Editing is disabled.';
  return `${(s && s.reason) || 'Job management is disabled on this server.'} Start the viewer with a readable `
    + 'config.properties file (or specify it with --config) and omit --no-manager to enable jobs.';
}

// The ticked mods last for the visit, across pages and filters: catalog id
// to the row as it was when ticked.
const ticked = new Map();

export function render({ content, onLeave, gone }) {
  const query = hashQuery(location.hash);
  // With no status in the address the page opens on Needs review, unless
  // there is nothing to review. "All" is written as status=all.
  const asked = query.get('status');
  const view = {
    status: STATUS_KEYS.has(asked) ? asked : asked === 'all' ? '' : 'review',
    statusByDefault: !STATUS_KEYS.has(asked) && asked !== 'all',
    shared: query.get('view') === 'shared',
    reason: query.get('reason') || '',
    host: query.get('host') || '',
    q: query.get('q') || '',
    page: Math.max(0, (parseInt(query.get('page'), 10) || 1) - 1),
    pageSize: pageSizePreference(),
  };
  const state = { body: null, error: null, on: null, editing: { mod: null } };

  const main = el('div', { class: 'dn-page mf-page' }, [el('p', { class: 'empty', text: 'Loading…' })]);
  const sideSlot = el('div');
  content.append(pageLayout(main, [pendingPanel(), sideSlot]));

  const search = el('input', {
    type: 'search',
    class: 'input dn-search',
    placeholder: 'Search',
    'aria-label': 'Search mod ids',
    autocomplete: 'off',
    spellcheck: 'false',
    value: view.q,
  });
  let typing;
  search.addEventListener('input', () => {
    clearTimeout(typing);
    typing = setTimeout(() => {
      view.q = search.value.trim();
      view.page = 0;
      load();
    }, 200);
  });

  const saveAddress = () => {
    if (!location.hash.startsWith(`#/${PAGE_ID}`)) return;
    history.replaceState(null, '', buildHash([PAGE_ID], {
      status: view.shared || (view.status === 'review' && view.statusByDefault) ? null : view.status || 'all',
      view: view.shared ? 'shared' : null,
      reason: view.reason || null,
      host: view.host || null,
      q: view.q || null,
      page: view.page > 0 ? view.page + 1 : null,
    }));
  };

  let ticket = 0;
  const load = async () => {
    const mine = ++ticket;
    saveAddress();
    let body;
    try {
      body = await api('mod-files', {
        status: view.shared ? '' : view.status,
        reason: view.reason,
        host: view.host,
        q: view.q,
        page: view.page,
        pageSize: view.pageSize,
      });
    } catch (err) {
      if (mine !== ticket || gone()) return;
      state.error = err.message;
      draw();
      return;
    }
    if (mine !== ticket || gone()) return;
    if (view.statusByDefault && view.status === 'review' && !body.missing && !((body.counts || {}).review)) {
      view.status = '';
      load();
      return;
    }
    state.error = null;
    state.body = body;
    view.page = body.page || 0;
    draw();
  };

  const pick = (changes) => {
    Object.assign(view, { page: 0, statusByDefault: false }, changes);
    load();
  };

  const draw = () => {
    clear(main);
    const body = state.body;
    main.append(headParts(body, state.error));
    if (state.error || !body) return;
    if (body.missing) {
      main.append(el('div', { class: 'dn-banner' }, [
        el('strong', { text: 'No report found.' }),
        el('p', { text: 'Run “Rebuild from saved” on the Control page to create one.' }),
      ]));
      return;
    }
    main.append(
      el('div', { class: 'dn-toolbar mf-toolbar' }, [
        search,
        useIdsButton(state),
        readAgainButton(state, load),
        !view.shared && view.status === 'review' ? reviewProgress(body) : null,
      ]),
      statusTabs(body, view, pick),
    );
    if (view.shared) {
      main.append(sharedIdsView(body.sharedIds || []));
      return;
    }
    if (view.status === 'cannotRead' || view.reason || view.host) main.append(failuresView(body, view, pick));
    if (!(body.items || []).length) {
      main.append(el('p', { class: 'empty dn-empty', text: 'No mods match these filters.' }));
      return;
    }
    main.append(
      rowTable(body.items, state, view, draw),
      pager(view.page, view.pageSize, body.total, (p) => {
        view.page = p;
        load();
      }, (size) => {
        view.pageSize = size;
        view.page = 0;
        load();
      }),
    );
  };

  const drawSide = () => {
    sideSlot.replaceChildren(...(state.on === false ? [sidePanel({
      name: 'Viewing only',
      body: el('p', { class: 'dn-side-note', text: managerOffText(status()) }),
    })] : []));
  };

  onLeave(onPendingChange(draw));
  let lastRunId;
  onLeave(subscribe((s) => {
    if (s.on !== state.on) {
      state.on = s.on;
      drawSide();
      draw();
    }
    // A job that just ended may have rebuilt the report.
    const runId = s.current ? s.current.record.id : null;
    if (lastRunId !== undefined && runId !== lastRunId && lastRunId !== null) load();
    lastRunId = runId;
  }));

  state.on = status() ? status().on : null;
  drawSide();
  load();
}

// --- Parts of the page ---

function headParts(body, error) {
  const parts = [
    el('div', { class: 'dn-head' }, [
      el('h2', { class: 'panel-heading', text: 'Mod ids' }),
      infoButton('About mod ids', 'Mod ids', aboutModFiles),
      body && body.builtAt
        ? el('span', { class: 'dn-built', title: body.builtAt, text: `Last updated ${shortTime(body.builtAt)}` })
        : null,
    ]),
  ];
  if (error) parts.push(el('p', { class: 'dn-banner bad', text: error }));
  if (body && body.outOfDate) {
    parts.push(el('p', {
      class: 'dn-banner',
      text: 'This report is out of date. Run “Rebuild from saved” to update it.',
    }));
  }
  return el('div', {}, parts);
}

function aboutModFiles() {
  const item = (label, text) => el('div', {}, [el('dt', { text: label }), el('dd', { text })]);
  return [
    el('p', { text: 'A mod\'s mod id is the id in the mod_info.json file inside its download. Only the few KB needed are downloaded from each file.' }),
    el('p', { text: 'An id is published only if one of these matches the mod: the name in the file, the forum thread in its Version Checker file, its TriOS link, or an id you entered.' }),
    el('dl', {}, [
      item('Needs review', 'The file has an id, but nothing matches it to the mod. Usually the name in the file differs too much from the mod\'s name.'),
      item('Entered by hand', 'The id you entered is used, whatever the file says.'),
      item('Unable to read', 'The download failed, or the link opens a web page instead of a file.'),
      item('Shared ids', 'More than one mod has the same mod id.'),
    ]),
    el('p', { text: 'On Needs review, mods whose file names the same author are listed first.' }),
    el('p', { text: 'Changes are not saved until you click “Save all” under Pending changes.' }),
  ];
}

function statusTabs(body, view, pick) {
  const counts = body.counts || {};
  const tab = (label, count, on, onclick, title = null) => el('button', {
    type: 'button',
    class: `tab${on ? ' on' : ''}`,
    'aria-pressed': String(on),
    title,
    onclick,
  }, [label, el('span', { class: 'dn-filter-count', text: String(count ?? 0) })]);
  return el('div', { class: 'tabs dn-filters', role: 'group', 'aria-label': 'Status' }, [
    tab('All', counts.total, !view.status && !view.shared, () => pick({ status: '', shared: false, reason: '', host: '' })),
    ...STATUSES.map(([key, label]) => tab(label, counts[key], !view.shared && view.status === key,
      () => pick({ status: key, shared: false, reason: '', host: '' }))),
    tab('Shared ids', (body.sharedIds || []).length, view.shared, () => pick({ shared: true, status: '', reason: '', host: '' }),
      'Mod ids used by more than one mod.'),
  ]);
}

/// Unable to read, split by reason and by host. A press filters the list.
function failuresView(body, view, pick) {
  const failures = body.failures || { byReason: [], byHost: [] };
  const list = (label, items, key) => el('div', { class: 'mf-split' }, [
    el('span', { class: 'field-label', text: label }),
    el('div', { class: 'mf-chips' }, items.map((item) => {
      const on = view[key] === item.value;
      return el('button', {
        type: 'button',
        class: `chip${on ? ' on' : ''}`,
        'aria-pressed': String(on),
        onclick: () => pick({ status: 'cannotRead', [key]: on ? '' : item.value }),
      }, [el('b', { text: String(item.count) }), ` ${item.value || 'No host'}`]);
    })),
  ]);
  return el('div', { class: 'mf-failures' }, [
    list('By reason', failures.byReason || [], 'reason'),
    list('By host', failures.byHost || [], 'host'),
  ]);
}

/// Shared ids, in two lists: mods with different names first, since one of
/// their ids is likely wrong, then mods with the same name, which are usually
/// a mod's old and new thread or a fork that kept the name.
function sharedIdsView(groups) {
  if (!groups.length) return el('p', { class: 'empty dn-empty', text: 'No shared ids.' });
  const different = groups.filter((g) => !g.sameName);
  const same = groups.filter((g) => g.sameName);
  const section = (title, note, list) => (list.length ? el('section', { class: 'mf-shared' }, [
    el('h3', { class: 'mf-subhead', text: `${title} (${list.length})` }),
    el('p', { class: 'mf-reason', text: note }),
    el('div', { class: 'table-wrap' }, [
      el('table', { class: 'table dn-table mf-table' }, [
        el('thead', {}, [el('tr', {}, [el('th', { text: 'Mod id' }), el('th', { text: 'Mods' })])]),
        el('tbody', {}, list.map((g) => el('tr', {}, [
          el('td', { class: 'mono' }, [el('code', { text: g.gameModId })]),
          el('td', {}, [el('div', { class: 'mf-shared-mods' }, g.mods.map(sharedMod))]),
        ]))),
      ]),
    ]),
  ]) : null);
  return el('div', { class: 'mf-shared-list' }, [
    section('Different names', 'One of these ids is likely wrong.', different),
    section('Same name', 'Usually an old and a new thread for the same mod, or a fork.', same),
  ]);
}

function sharedMod(m) {
  const how = m.status === 'handEntry' ? 'Entered by hand' : CHECKED_BY[m.checkedBy] || m.checkedBy;
  return el('div', { class: 'mf-shared-mod' }, [
    el('a', { class: 'mf-name', href: `#/mods/${encodeURIComponent(m.id)}`, text: m.name }),
    el('span', { class: 'mf-detail' }, [
      [m.authors && m.authors.length ? `by ${m.authors.join(', ')}` : null, how, m.fileName].filter(Boolean).join(' · '),
    ]),
  ]);
}

/// How far the review has got: how many mods to review already have an
/// unsaved change, as a bar and "4 of 93 reviewed".
function reviewProgress(body) {
  const ids = new Set((body.review || {}).ids || []);
  if (!ids.size) return null;
  const done = new Set(pendingItems().map((i) => i.correction.modId).filter((id) => ids.has(id))).size;
  return el('div', { class: 'mf-progress' }, [
    progressBar(Math.round((done / ids.size) * 100)),
    el('span', { text: `${done} of ${ids.size} reviewed` }),
  ]);
}

/// "Use the id in the file" for the ticked mods to review whose file holds
/// one id. Each adds a pending change, as the row's own button does.
function useIdsButton(state) {
  const ready = [...ticked.values()].filter((row) => oneIdToUse(row) && !pendingForMod(row.id).length);
  if (!state.on) return null;
  return el('button', {
    type: 'button',
    class: 'button',
    icon: 'use-id',
    text: ready.length ? `Use id from file (${ready.length})` : 'Use id from file',
    disabled: !ready.length,
    title: 'Use the id from the file for each selected mod that has only one id.',
    onclick: () => {
      // Untick first: each added change draws the page again.
      for (const row of ready) ticked.delete(row.id);
      for (const row of ready) {
        addPending(gameModIdChange({ action: 'use', mod: row.id, name: row.name, gameModId: oneIdToUse(row), checkedId: row.checkedId }));
      }
    },
  });
}

/// "Read again" for the ticked mods.
function readAgainButton(state, redraw) {
  const count = ticked.size;
  return el('button', {
    type: 'button',
    class: 'button',
    icon: 'read-mod-files',
    text: count ? `Read again (${count})` : 'Read again',
    disabled: !state.on || !count,
    title: state.on ? 'Read the selected mods\' files again.' : 'Jobs are turned off on this server.',
    onclick: async () => {
      const record = await confirmAndStart(readModFilesRequest('chosen', [...ticked.keys()]));
      if (record) {
        ticked.clear();
        redraw();
      }
    },
  });
}

function rowTable(rows, state, view, redraw) {
  const actions = state.on || rows.some((r) => pendingForMod(r.id).length);
  // The Status column only helps when the list mixes statuses.
  const showStatus = !view.status;
  const all = el('input', { type: 'checkbox', 'aria-label': 'Select all on this page' });
  all.checked = rows.every((r) => ticked.has(r.id));
  all.addEventListener('change', () => {
    for (const r of rows) {
      if (all.checked) ticked.set(r.id, r);
      else ticked.delete(r.id);
    }
    redraw();
  });
  return el('div', { class: 'table-wrap' }, [
    el('table', { class: 'table dn-table mf-table' }, [
      el('thead', {}, [el('tr', {}, [
        state.on ? el('th', { class: 'mf-tick' }, [all]) : null,
        el('th', { class: 'mf-col-mod', text: 'Mod' }),
        showStatus ? el('th', { class: 'mf-col-status', text: 'Status' }) : null,
        el('th', { class: 'mf-col-ids', text: 'mod_info.json' }),
        actions ? el('th', { class: 'mf-col-actions', text: 'Actions' }) : null,
        el('th', { class: 'mf-col-file', text: 'Mod download file' }),
      ])]),
      el('tbody', {}, rows.map((row) => rowView(row, state, showStatus, actions, redraw))),
    ]),
  ]);
}

function rowView(row, state, showStatus, actions, redraw) {
  const box = el('input', { type: 'checkbox', 'aria-label': `Select ${row.name}` });
  box.checked = ticked.has(row.id);
  box.addEventListener('change', () => {
    if (box.checked) ticked.set(row.id, row);
    else ticked.delete(row.id);
    redraw();
  });
  const pending = pendingForMod(row.id).length > 0;
  // Only rows waiting on a decision show their fixes all the time; the rest
  // show them while the pointer or the keyboard is on the row.
  const always = pending || row.status === 'review' || state.editing.mod === row.id;
  return el('tr', { class: pending ? 'is-pending' : null }, [
    state.on ? el('td', { class: 'mf-tick' }, [box]) : null,
    el('td', { class: 'mf-col-mod', 'data-label': 'Mod' }, [
      el('a', { class: 'mf-name', href: `#/mods/${encodeURIComponent(row.id)}`, text: row.name }),
      el('code', { class: 'mf-the-id mf-catalog-id', title: 'Catalog id', text: row.id }),
      row.authors && row.authors.length ? el('span', { class: 'mf-detail', text: `by ${row.authors.join(', ')}` }) : null,
    ]),
    showStatus ? el('td', { class: 'mf-col-status', 'data-label': 'Status' }, [
      statusView(row.status),
      row.reason ? el('div', { class: 'mf-reason', text: row.reason }) : null,
    ]) : null,
    el('td', { class: 'mf-col-ids', 'data-label': 'mod_info.json' }, [
      idCell(row),
      !showStatus && row.reason ? el('div', { class: 'mf-reason', text: row.reason }) : null,
    ]),
    actions ? el('td', { class: `dn-actions${always ? '' : ' mf-on-hover'}` }, [
      fixButtons(row, { on: state.on, editing: state.editing, redraw }),
    ]) : null,
    el('td', { class: 'mf-col-file', 'data-label': 'Mod download file' }, [fileCell(row.file)]),
  ]);
}

/// The published mod id and what checked it, then the other ids the file
/// holds, each with the name, author and version its mod_info.json gives,
/// so they can be set beside the mod. Skipped mod_info.json files are left
/// out here; the mod page lists them.
function idCell(row) {
  const infos = (row.modInfos || []).filter((m) => !m.skipped);
  const published = row.gameModId;
  const others = infos.filter((m) => m.id !== published);
  const fromTrios = !infos.length && row.triosId && row.triosId !== published;
  const found = [
    ...others.map((m) => idLine(m.id, m)),
    fromTrios ? idLine(row.triosId, null, 'TriOS link') : null,
  ].filter(Boolean);
  return el('div', { class: 'mf-ids' }, [
    published ? idLine(published, infos.find((m) => m.id === published), CHECKED_BY[row.checkedBy] || row.checkedBy) : null,
    found.length
      ? el('div', { class: 'mf-found-list' }, [
        published ? el('span', { class: 'mf-found-label', text: 'Other ids in the file' }) : null,
        ...found,
      ])
      : null,
    !published && !found.length ? el('span', { class: 'dim', text: '—' }) : null,
  ]);
}

/// One id as its mod_info.json gives it: the id, then the name and author
/// the file gives, with a mark where they match the mod's.
function idLine(id, info, note = null) {
  const idPart = el('span', { class: 'mf-found-id' }, [
    el('code', { class: 'mf-the-id', text: id || 'No id' }),
    info && info.version ? el('span', { class: 'dn-id', text: info.version }) : null,
    note ? el('span', { class: 'dn-id', text: note }) : null,
  ]);
  if (!info) return el('div', { class: 'mf-found' }, [idPart]);
  return el('div', { class: 'mf-found' }, [
    idPart,
    info.name
      ? el('span', { class: 'mf-file-name' }, [info.name, info.sameName ? matchMark('Same name', 'Same name as the mod') : null])
      : el('span', { class: 'mf-file-name dim', text: 'No name' }),
    el('span', { class: 'mf-detail' }, [
      info.author ? `by ${info.author}` : el('span', { class: 'mf-faint', text: 'No author' }),
      info.sameAuthor ? matchMark('Same author', 'Same author as the mod') : null,
    ]),
  ]);
}

/// A small dim "Same name" or "Same author" after a name or an author that matches the mod's.
function matchMark(word, title) {
  return el('span', { class: 'tag mf-match', title, text: word });
}

function fileCell(file) {
  if (!file) return el('span', { class: 'dim', text: '—' });
  const failed = failedAfterGood(file);
  return el('div', { class: 'mf-file' }, [
    el('span', {}, [
      file.url ? el('a', {
        href: file.url,
        target: '_blank',
        rel: 'noopener noreferrer',
        title: file.url,
        text: file.fileName || file.host || file.url,
      }) : null,
      failed ? el('span', {
        class: 'mf-failed-mark',
        title: `The last attempt on ${shortTime(file.lastTried)} failed: ${file.tryReason || file.result}. Showing the id read on ${shortTime(file.lastRead)}.`,
      }, [icon('alert-triangle')]) : null,
    ]),
    foundByText(file) ? el('span', { class: 'dn-id', text: foundByText(file) }) : null,
  ]);
}
