// The Control page: job buttons in the toolbar, the running (or last) run in
// the centre, and Needs attention, Queue and Recent runs at the side.

import { el, clear, api, showDialog } from '../lib.js';
import { icon } from '../icons.js';
import { subscribe } from '../status.js';
import { pageLayout, sidePanel } from '../frame.js';
import {
  SCOPES, BOARDS, defaultFetchOptions, fetchHasWork, fetchRequest, llmRequest,
  rebuildRequest, publishRequest, scanImagesRequest, matchNamesRequest, readModFilesRequest, describeJob,
  applyFetchChoices, setDiscordChannel, setSource,
} from '../jobs.js';
import { kindLabel } from '../routes.js';
import { confirmAndStart, confirmAndRemove } from '../actions.js';
import { runPanel, runRow } from '../run_panel.js';
import { pendingPanel } from '../pending_view.js';

// Job options last for the current visit.
const fetchOptions = defaultFetchOptions();
let llmAll = false;

// What the server can fetch (GET /api/manager/sources), asked once per visit.
// Null until it answers, or when it cannot say; the menu then offers one
// Discord box and the server's own setting picks the channels.
let fetchChoices = null;
let fetchChoicesAsked = null;

function loadFetchChoices() {
  fetchChoicesAsked ??= api('manager/sources').then((choices) => {
    fetchChoices = choices;
    applyFetchChoices(fetchOptions, choices);
  }).catch(() => {});
  return fetchChoicesAsked;
}

export function render({ content, toolbar, onLeave }) {
  const main = el('div', { class: 'run-panel' });
  const attention = el('div');
  const queuePanel = el('div');
  const runsBody = el('div', { class: 'rows' }, [el('p', { class: 'empty', text: 'Loading…' })]);
  const runsPanel = sidePanel({
    name: 'Recent runs',
    body: el('div', {}, [
      runsBody,
      el('p', { class: 'side-more' }, [el('a', { href: '#/runs', text: 'View all runs' })]),
    ]),
  });
  content.append(pageLayout(main, [pendingPanel(), attention, queuePanel, runsPanel]));

  const run = runPanel(main);
  let lastOn = null;
  let lastQueueKey = null;
  let lastCurrent;
  let finishedRuns = [];
  let closeMenus = () => {};
  // The latest load of the runs list, and whether the last one failed.
  let runsLoading = Promise.resolve();
  let runsFailed = false;
  let loadTicket = 0;
  // Counts status callbacks, so an older one that finishes late is ignored.
  let statusTicket = 0;

  // Reads the runs list, then Needs attention. Only the latest load's answer
  // is drawn.
  const loadRuns = async () => {
    const mine = ++loadTicket;
    let runs;
    try {
      const page = await api('manager/runs', { pageSize: 12 });
      runs = (page && page.items) || [];
    } catch (err) {
      if (mine !== loadTicket) return;
      runsFailed = true;
      finishedRuns = [];
      clear(runsBody).append(el('p', { class: 'empty', text: err.message }));
      loadAttention(attention, null, () => mine === loadTicket);
      return;
    }
    if (mine !== loadTicket) return;
    runsFailed = false;
    finishedRuns = runs.filter((r) => r.state !== 'running' && r.state !== 'queued');
    clear(runsBody).append(...(runs.length
      ? runs.map(runRow)
      : [el('p', { class: 'empty', text: 'No runs yet.' })]));
    loadAttention(attention, finishedRuns[0] || null, () => mine === loadTicket);
  };

  onLeave(() => closeMenus());
  onLeave(subscribe(async (s) => {
    const mine = ++statusTicket;
    const cameBack = s.on && lastOn !== true;
    if (s.on !== lastOn) {
      lastOn = s.on;
      toolbar.actions.replaceChildren();
      closeMenus();
      closeMenus = s.on ? drawJobButtons(toolbar.actions) : () => {};
    }
    if (!s.on) run.off(s);

    const current = s.on && s.current ? s.current : null;
    const currentId = current ? current.record.id : null;
    // Read the runs again when the current run changes, when jobs come back
    // on (the server was down or restarted), and after a failed read.
    if (currentId !== lastCurrent || cameBack || (s.on && runsFailed)) {
      lastCurrent = currentId;
      runsLoading = loadRuns();
    }
    // Wait for any load still going, even one an earlier callback started.
    await runsLoading;
    if (mine !== statusTicket || !main.isConnected) return;
    if (s.on) {
      if (current) run.show(current.record, current);
      else run.show(finishedRuns[0] || null, null);
    }

    const queued = s.on ? s.queued || [] : [];
    const key = queued.map((r) => r.id).join(',') + (s.on ? '' : ':off');
    if (key === lastQueueKey) return;
    lastQueueKey = key;
    const queueBody = el('div', { class: 'rows' }, queued.length
      ? queued.map(queueRow)
      : [el('p', { class: 'empty', text: s.on ? 'Queue is empty.' : 'Jobs are off.' })]);
    queuePanel.replaceChildren(sidePanel({ name: 'Queue', count: queued.length, body: queueBody }));
  }));
}

/// A waiting job: its row, then a button that takes it off the queue. The row
/// is a link, so the button sits beside it rather than inside it.
function queueRow(record) {
  return el('div', { class: 'queue-row' }, [
    runRow(record),
    el('button', {
      type: 'button',
      class: 'icon-button',
      title: 'Remove',
      'aria-label': `Remove ${kindLabel(record.request && record.request.kind)} from the queue`,
      onclick: () => confirmAndRemove(record),
    }, [icon('remove', 16)]),
  ]);
}

// --- Toolbar job buttons ---

/// Draws the job buttons. Returns a function that closes any open menu and
/// stops listening.
function drawJobButtons(node) {
  const menus = [];
  const closeAll = (except) => {
    for (const m of menus) if (m !== except) m.close();
  };
  const onOutside = (e) => {
    if (!menus.some((m) => m.root.contains(e.target))) closeAll();
  };
  const onKey = (e) => {
    if (e.key === 'Escape') closeAll();
  };
  document.addEventListener('mousedown', onOutside);
  document.addEventListener('keydown', onKey);

  const fetchMain = el('button', {
    type: 'button',
    class: 'button primary split-main',
    onclick: () => confirmAndStart(fetchRequest(fetchOptions)),
  }, [icon('fetch'), 'Fetch and update']);
  const updateFetch = () => {
    const ok = fetchHasWork(fetchOptions);
    // Publishing reaches TriOS and Starmodder, so the button says so while it is on.
    fetchMain.replaceChildren(icon('fetch'), 'Fetch and update',
      ...(fetchOptions.publishAfter ? [el('span', { class: 'choice', text: '· Publish' })] : []));
    fetchMain.disabled = !ok;
    fetchMain.title = ok ? describeJob(fetchRequest(fetchOptions))
      : 'Select at least one board or source. To use saved data, choose Rebuild from saved.';
  };
  const fetchMenu = menuButton({
    label: 'Fetch and update options',
    main: fetchMain,
    primary: true,
    body: () => fetchOptionsPanel(updateFetch),
    onOpen: (m) => closeAll(m),
  });
  updateFetch();
  loadFetchChoices().then(updateFetch);

  const llmMain = el('button', {
    type: 'button',
    class: 'button split-main',
    onclick: () => confirmAndStart(llmRequest(llmAll)),
  });
  const updateLlm = () => {
    llmMain.replaceChildren(icon('llm'), 'Run LLM', el('span', {
      class: llmAll ? 'choice warn-text' : 'choice',
      text: llmAll ? '· All' : '· Only changed',
    }));
    llmMain.title = describeJob(llmRequest(llmAll));
  };
  updateLlm();
  const llmMenu = menuButton({
    label: 'Run LLM options',
    main: llmMain,
    body: () => llmOptionsPanel(updateLlm),
    onOpen: (m) => closeAll(m),
  });

  const rebuild = el('button', {
    type: 'button',
    class: 'button',
    title: describeJob(rebuildRequest()),
    onclick: () => confirmAndStart(rebuildRequest()),
  }, [icon('rebuild'), 'Rebuild from saved']);
  const publish = el('button', {
    type: 'button',
    class: 'button',
    title: describeJob(publishRequest()),
    onclick: () => confirmAndStart(publishRequest()),
  }, [icon('publish'), 'Publish']);

  const more = menuButton({
    label: 'More jobs',
    text: 'More',
    quiet: true,
    body: (close) => el('div', { class: 'menu-list', role: 'menu' }, [
      menuItem('scan-images', 'Scan images', describeJob(scanImagesRequest()), () => { close(); confirmAndStart(scanImagesRequest()); }),
      menuItem('match', 'Match dependencies', describeJob(matchNamesRequest()), () => { close(); confirmAndStart(matchNamesRequest()); }),
      menuItem('read-mod-files', 'Read mod files', describeJob(readModFilesRequest()), () => { close(); readModFilesDialog(); }),
    ]),
    onOpen: (m) => closeAll(m),
  });

  menus.push(fetchMenu, llmMenu, more);
  node.append(fetchMenu.root, llmMenu.root, rebuild, publish, more.root);

  return () => {
    closeAll();
    document.removeEventListener('mousedown', onOutside);
    document.removeEventListener('keydown', onKey);
  };
}

/// A button with a drop-down. With `main`, it is a split button: `main` does
/// the job and the arrow opens the menu. Without it, the whole button opens
/// the menu.
function menuButton({ label, main = null, text = null, primary = false, quiet = false, body, onOpen }) {
  const root = el('div', { class: 'menu-host' });
  const classes = ['button', main ? 'split-arrow' : '', primary ? 'primary' : '', quiet ? 'quiet' : '']
    .filter(Boolean).join(' ');
  const toggle = el('button', {
    type: 'button',
    class: classes,
    'aria-haspopup': 'true',
    'aria-expanded': 'false',
    'aria-label': label,
    title: label,
  }, [text ? el('span', { text }) : null, icon('chevron-down')]);
  const panel = el('div', { class: 'menu', hidden: true });

  const menu = {
    root,
    close() {
      panel.hidden = true;
      toggle.setAttribute('aria-expanded', 'false');
    },
    open() {
      onOpen(menu);
      panel.replaceChildren(body(() => menu.close()));
      panel.hidden = false;
      toggle.setAttribute('aria-expanded', 'true');
      const first = panel.querySelector('input, select, button');
      if (first) first.focus();
    },
  };
  toggle.addEventListener('click', () => (panel.hidden ? menu.open() : menu.close()));
  if (main) root.append(el('div', { class: 'split' }, [main, toggle]));
  else root.append(toggle);
  root.append(panel);
  return menu;
}

/// "Read mod files" from More: new and changed mods, or every mod's file.
/// The choice goes to the usual confirm dialog, which says what it costs.
function readModFilesDialog() {
  const choice = (value, label, hint, checked) => {
    const radio = el('input', { type: 'radio', name: 'mod-file-scope', value });
    radio.checked = checked;
    return el('label', { class: 'radio' }, [radio, el('span', { class: 'radio-text' }, [
      el('span', { text: label }),
      el('span', { class: 'menu-hint', text: hint }),
    ])]);
  };
  const changed = choice('changed', 'New and changed', 'Mods whose post or download changed. Also retries reads that failed for a temporary reason.', true);
  const all = choice('all', 'Every mod', 'About 1.5 GB of downloads.', false);
  let publishAfter = false;
  const publish = check('Publish when done', false, (on) => { publishAfter = on; });
  const next = el('button', { type: 'button', class: 'button primary', text: 'Next' });
  const cancel = el('button', { type: 'button', class: 'button', text: 'Cancel' });
  const box = el('dialog', { class: 'dialog' }, [
    el('h2', { text: 'Read mod files' }),
    el('div', { class: 'menu-form' }, [changed, all, publish]),
    el('div', { class: 'dialog-buttons' }, [cancel, next]),
  ]);
  const shut = showDialog(box, (scope) => {
    if (scope) confirmAndStart(readModFilesRequest(scope, [], false, publishAfter));
  });
  next.addEventListener('click', () => shut(box.querySelector('input[name="mod-file-scope"]:checked').value));
  cancel.addEventListener('click', () => shut(null));
  next.focus();
}

function menuItem(iconName, text, hint, onclick) {
  return el('button', { type: 'button', class: 'menu-item', role: 'menuitem', onclick }, [
    el('span', { class: 'menu-item-name', icon: iconName, text }),
    el('span', { class: 'menu-hint', text: hint }),
  ]);
}

/// A tick box. With `hint`, a dim note follows the label; `disabled` greys
/// the box out.
function check(label, checked, onchange, { hint = null, disabled = false } = {}) {
  const box = el('input', { type: 'checkbox' });
  box.checked = checked;
  box.disabled = disabled;
  box.addEventListener('change', () => onchange(box.checked));
  return el('label', { class: disabled ? 'check disabled' : 'check' }, [
    box,
    hint ? el('span', {}, [label, ' ', el('span', { class: 'menu-hint', text: hint })]) : label,
  ]);
}

function toggleIn(list, value, on) {
  const i = list.indexOf(value);
  if (on && i < 0) list.push(value);
  if (!on && i >= 0) list.splice(i, 1);
}

function fetchOptionsPanel(changed) {
  const scope = el('select', { class: 'select', 'aria-label': 'Forum topics' });
  for (const [value, label] of SCOPES) {
    const option = el('option', { value, text: label });
    if (value === fetchOptions.scope) option.selected = true;
    scope.append(option);
  }
  const note = el('p', {
    class: 'menu-note warn-text',
    text: 'Select at least one board or source. To use saved data, choose Rebuild from saved.',
  });
  const update = () => {
    scope.disabled = fetchOptions.boards.length === 0;
    note.hidden = fetchHasWork(fetchOptions);
    changed();
  };
  scope.addEventListener('change', () => { fetchOptions.scope = scope.value; update(); });

  const section = (name, children) =>
    el('div', { class: 'field' }, [el('span', { class: 'field-label', text: name }), ...children]);
  const noToken = 'No token set up';

  const discord = fetchChoices && fetchChoices.discord;
  let discordRows;
  if (discord && !discord.available) {
    discordRows = [el('p', { class: 'menu-hint', text: noToken })];
  } else if (discord && (discord.channels || []).length) {
    discordRows = discord.channels.map((c) => {
      // Nothing saved from it yet, so any Discord fetch reads it.
      const firstTime = c.savedThreads == null;
      return check(`${c.gameVersion} channel`,
        firstTime || (fetchOptions.discordChannels || []).includes(c.gameVersion),
        (on) => { setDiscordChannel(fetchOptions, c.gameVersion, on); update(); },
        { disabled: firstTime, hint: firstTime ? 'Not fetched yet' : null });
    });
  } else {
    discordRows = [check('Discord', fetchOptions.sources.includes('discord'), (on) => {
      setSource(fetchOptions, 'discord', on);
      update();
    })];
  }

  const nexus = fetchChoices && fetchChoices.nexus;
  const nexusOff = nexus && !nexus.available;
  const nexusRow = check('All mods', !nexusOff && fetchOptions.sources.includes('nexus'), (on) => {
    setSource(fetchOptions, 'nexus', on);
    update();
  }, { disabled: nexusOff, hint: nexusOff ? noToken : null });

  const panel = el('div', { class: 'menu-form' }, [
    section('Forum', [
      ...BOARDS.map(([value, label]) => check(label, fetchOptions.boards.includes(value), (on) => {
        toggleIn(fetchOptions.boards, value, on);
        update();
      })),
      scope,
    ]),
    section('Discord', discordRows),
    section('Nexus Mods', [nexusRow]),
    section('LLM', [
      check('Read new and changed posts', fetchOptions.runLlm, (on) => {
        fetchOptions.runLlm = on;
        update();
      }),
    ]),
    ...(fetchChoices && fetchChoices.modFiles ? [section('Mod files', [
      check('Read new and changed mod files', fetchOptions.readModFiles, (on) => {
        fetchOptions.readModFiles = on;
        update();
      }),
    ])] : []),
    section('When done', [
      check('Publish', fetchOptions.publishAfter, (on) => {
        fetchOptions.publishAfter = on;
        update();
      }),
    ]),
    note,
  ]);
  update();
  return panel;
}

function llmOptionsPanel(changed) {
  const choice = (value, label, hint) => {
    const radio = el('input', { type: 'radio', name: 'llm-scope' });
    radio.checked = llmAll === value;
    radio.addEventListener('change', () => {
      if (radio.checked) llmAll = value;
      changed();
    });
    return el('label', { class: 'radio' }, [radio, el('span', { class: 'radio-text' }, [
      el('span', { text: label }),
      el('span', { class: 'menu-hint', text: hint }),
    ])]);
  };
  return el('div', { class: 'menu-form' }, [
    choice(false, 'Only changed', 'Posts with no answer, or whose post or prompt changed.'),
    choice(true, 'All', 'Every post again, oldest answer first. The per-run call limit still applies.'),
  ]);
}

// --- Side panels ---


/// The Needs attention items, in display order. `where` links to the page
/// where the user can address each item.
const ATTENTION = [
  { key: 'unmatchedDependencyNames', label: 'Dependencies not matched', where: '#/dependency-matching?match=unmatched' },
  { key: 'authorPairsToDecide', label: 'Author pairs to decide', where: '#/author-aliases' },
  { key: 'takedownsExcludedNothing', label: 'Takedowns that excluded nothing', where: '#/takedowns', warn: true },
  { key: 'takedownsReturned', label: 'Taken-down mods back under a new id', where: '#/takedowns', warn: true },
  { key: 'postsWithoutLlmAnswer', label: 'Posts with no LLM answer', where: '#/posts?filters=noLlmAnswer' },
  { key: 'modsWithoutDownload', label: 'Mods with no download', where: '#/mods?filters=noDownload' },
  { key: 'modFilesToReview', label: 'Mod ids to check', where: '#/mod-ids?status=review' },
];

/// Draws Needs attention. `stillWanted()` is false once a newer load started.
async function loadAttention(node, lastRun, stillWanted) {
  let counts = {};
  try {
    counts = (await api('attention')) || {};
  } catch {
    counts = {};
  }
  // A newer load has started; let it draw the panel.
  if (!stillWanted()) return;
  const items = [];
  const errors = lastRun && lastRun.counters && lastRun.counters.errors;
  if (errors) {
    items.push({
      label: 'Errors in the last run',
      count: errors,
      bad: true,
      href: `#/runs/${encodeURIComponent(lastRun.id)}`,
    });
  }
  for (const a of ATTENTION) {
    const n = counts[a.key];
    if (typeof n === 'number' && n > 0) {
      items.push({ label: a.label, count: n, warn: a.warn, href: a.where });
    }
  }
  if (!items.length) {
    node.replaceChildren();
    return;
  }
  node.replaceChildren(sidePanel({
    name: 'Needs attention',
    count: items.length,
    body: el('div', { class: 'rows' }, items.map((item) => el('a', {
      class: ['row', 'attention', item.bad ? 'bad' : '', item.warn ? 'warn' : ''].filter(Boolean).join(' '),
      href: item.href,
    }, [
      el('span', { class: 'attention-count', text: String(item.count) }),
      el('span', { class: 'row-main', text: item.label }),
      icon('chevron-right'),
    ]))),
  }));
}
