// The mod page's Mod file section: how the mod's mod id was decided,
// what was read from its download, its last five reads, and the fixes.
// `ctx.answer.modFile` is the server's `modFile` part, or missing when the
// last catalog build wrote no mod id report.

import { el, shortTime, foldArrow } from './lib.js';
import { section } from './post_parts.js';
import { confirmAndStart } from './actions.js';
import { readModFilesRequest, formatBytes } from './jobs.js';
import {
  statusView, foundByText, failedAfterGood, fixButtons, handDiffers, CHECKED_BY, READ_REASONS,
} from './mod_file_parts.js';

/// The section, redrawn with the page's other correction buttons.
export function modFileSection(ctx) {
  const slot = el('div', { class: 'mf-section' });
  const editing = { mod: null };
  const draw = () => slot.replaceChildren(sectionFor(ctx, editing, draw));
  ctx.refreshers.push(draw);
  draw();
  return slot;
}

function sectionFor(ctx, editing, redraw) {
  const { answer, on } = ctx;
  const mf = answer.modFile;
  if (!mf) {
    return section('Mod file', null, [
      el('p', { class: 'empty', text: 'No report found. Run “Rebuild from saved” to create one.' }),
    ]);
  }
  const row = { ...mf, name: mf.name || answer.id };
  const fix = fixButtons(row, { on, editing, redraw });
  const jobs = on ? jobButtons(mf) : null;
  const file = mf.file;

  if (!file || (!file.lastRead && !file.lastTried)) {
    return section('Mod file', null, [
      el('p', {}, [statusView(mf.status), ' ', noFileWords(mf)]),
      mf.gameModId ? idLine(mf) : null,
      fix,
      jobs,
    ]);
  }

  const items = [
    ['Status', [statusView(mf.status), mf.reason ? el('span', { class: 'mf-reason', text: ` ${mf.reason}` }) : null]],
    ['Mod id', [idLine(mf)]],
  ];
  if (handDiffers(mf)) {
    items.push(['Your entry', [el('code', { text: mf.hand.gameModId ?? 'No id' })]]);
    items.push(['Checked id', [el('code', { text: mf.checkedId })]]);
  }
  if (mf.triosId) items.push(['TriOS link id', [el('code', { text: mf.triosId })]]);
  items.push(['File', [fileLink(file)]]);
  if (foundByText(file)) items.push(['Found', [foundByText(file)]]);
  if (file.fileName || file.size != null) {
    const bits = [file.fileName, file.size != null ? formatBytes(file.size) : null,
      file.partial === true ? `read in part (${formatBytes(file.bytesFetched || 0)} fetched)` : (file.partial === false ? 'downloaded whole' : null)];
    items.push(['Read', [bits.filter(Boolean).join(' · ')]]);
  }
  if (file.lastRead) items.push(['Last read', [timeText(file.lastRead)]]);
  if (file.lastTried) items.push(['Last tried', [timeText(file.lastTried)]]);
  if (file.readReason) items.push(['Why read', [READ_REASONS[file.readReason] || file.readReason]]);

  const parts = [dl(items)];
  if (failedAfterGood(file)) {
    parts.push(el('p', {
      class: 'warn-text',
      text: `The last attempt failed: ${file.tryReason || file.result}. Showing the id read on ${shortTime(file.lastRead)}.`,
    }));
  } else if (file.result && file.result !== 'read' && file.tryReason) {
    parts.push(el('p', { class: 'warn-text', text: `Last attempt: ${file.tryReason}` }));
  }
  parts.push(...modInfoList(mf), ...versionFileList(mf), ...skippedDownloads(file));
  const reads = readsList(mf.reads || []);
  if (reads) parts.push(reads);
  if (mf.pick) parts.push(pickFold(mf.pick));
  parts.push(fix, jobs);
  return section('Mod file', null, parts);
}

function noFileWords(mf) {
  if (mf.status === 'noDownload') return 'This mod has no download to read.';
  if (mf.status === 'notRead') return 'Its file has not been read yet.';
  return mf.reason ? `No file was read: ${mf.reason}` : 'No file was read.';
}

function idLine(mf) {
  if (!mf.gameModId) return el('span', { class: 'dim', text: 'None' });
  return el('span', {}, [
    el('code', { text: mf.gameModId }),
    mf.checkedBy ? el('span', { class: 'dim', text: ` · ${CHECKED_BY[mf.checkedBy] || mf.checkedBy}` }) : null,
  ]);
}

function fileLink(file) {
  if (!file.url) return el('span', { class: 'dim', text: '—' });
  return el('a', { href: file.url, target: '_blank', rel: 'noopener noreferrer', text: file.url });
}

function timeText(iso) {
  return el('span', { title: iso, text: shortTime(iso) });
}

function dl(items) {
  return el('dl', {}, items.flatMap(([label, children]) => [el('dt', { text: label }), el('dd', {}, children)]));
}

/// Each mod_info.json in the file, with the skipped ones greyed out.
function modInfoList(mf) {
  const details = new Map((mf.modInfoDetails || []).map((d) => [d.path, d]));
  const infos = mf.modInfos || [];
  if (!infos.length) return [];
  return [
    el('h4', { class: 'mf-subhead', text: infos.length === 1 ? 'mod_info.json' : `mod_info.json files (${infos.length})` }),
    el('ul', { class: 'mf-reads' }, infos.map((info) => {
      const d = details.get(info.path) || {};
      const facts = [
        d.version ? `version ${d.version}` : null,
        d.gameVersion ? `game ${d.gameVersion}` : null,
        (d.dependencies || []).length ? `needs ${d.dependencies.map((x) => x.id).join(', ')}` : null,
      ].filter(Boolean).join(' · ');
      return el('li', { class: info.skipped ? 'mf-skipped' : null, title: info.skipped ? `Skipped: ${info.skipped}` : null }, [
        el('code', { text: info.id || 'No id' }),
        info.name ? ` ${info.name}` : null,
        el('div', { class: 'dn-id', text: info.path }),
        facts ? el('div', { class: 'dn-id', text: facts }) : null,
        info.skipped ? el('div', { class: 'dn-id', text: `Skipped: ${info.skipped}` }) : null,
      ]);
    })),
  ];
}

function versionFileList(mf) {
  const files = mf.versionFiles || [];
  if (!files.length) return [];
  return [
    el('h4', { class: 'mf-subhead', text: 'Version Checker' }),
    el('ul', { class: 'mf-reads' }, files.map((v) => el('li', {}, [
      el('div', { class: 'dn-id', text: v.path }),
      v.masterVersionFile ? el('div', {}, [el('a', { href: v.masterVersionFile, target: '_blank', rel: 'noopener noreferrer', text: v.masterVersionFile })]) : null,
      v.modThreadId ? el('div', { class: 'dn-id', text: `Forum thread ${v.modThreadId}` }) : null,
    ]))),
  ];
}

/// The mod's other downloads, and why each was passed over.
function skippedDownloads(file) {
  const skipped = Object.entries(file.skipped || {});
  if (!skipped.length) return [];
  return [
    el('h4', { class: 'mf-subhead', text: 'Other downloads' }),
    el('ul', { class: 'mf-reads' }, skipped.map(([url, why]) => el('li', { class: 'mf-skipped' }, [
      el('a', { href: url, target: '_blank', rel: 'noopener noreferrer', text: url }),
      el('div', { class: 'dn-id', text: why }),
    ]))),
  ];
}

/// The last five good reads, newest first. A read whose ids differ from the
/// read before it is marked. Not drawn for one read or none.
function readsList(reads) {
  if (reads.length < 2) return null;
  return el('div', {}, [
    el('h4', { class: 'mf-subhead', text: 'Last reads' }),
    el('ul', { class: 'mf-reads' }, reads.map((read, i) => {
      const older = reads[i + 1];
      const changed = older && (read.ids || []).join(',') !== (older.ids || []).join(',');
      return el('li', { class: changed ? 'mf-changed' : null, title: changed ? 'The ids changed since the read before.' : null }, [
        timeText(read.at),
        ' · ',
        read.fileName || 'file',
        read.size != null ? ` · ${formatBytes(read.size)}` : null,
        ' · ',
        el('code', { text: (read.ids || []).join(', ') || 'No id' }),
      ]);
    })),
  ]);
}

/// The LLM's pick on the download page, behind a fold.
function pickFold(pick) {
  return el('details', { class: 'raw-fold' }, [
    el('summary', {}, [foldArrow(), pick.pick ? 'The LLM picked the file on the download page' : 'The LLM found no file on the download page']),
    el('p', {}, [el('a', { href: pick.page, target: '_blank', rel: 'noopener noreferrer', text: pick.page })]),
    el('ol', { class: 'mf-links' }, (pick.links || []).map((link) => el('li', {
      class: link.number === pick.answer ? 'picked' : null,
    }, [link.text ? `${link.text} ` : null, el('span', { class: 'dn-id', text: link.url })]))),
    el('p', { class: 'dim', text: [pick.model, pick.endpoint, pick.at ? shortTime(pick.at) : null].filter(Boolean).join(' · ') }),
  ]);
}

function jobButtons(mf) {
  return el('div', { class: 'dn-buttons mf-fix' }, [
    el('button', {
      type: 'button',
      class: 'button dn-small',
      icon: 'read-mod-files',
      text: 'Read mod file again',
      title: 'Read this mod\'s file again.',
      onclick: () => confirmAndStart(readModFilesRequest('chosen', [mf.id])),
    }),
    mf.pick ? el('button', {
      type: 'button',
      class: 'button quiet dn-small',
      icon: 'ask-again',
      text: 'Ask again',
      title: 'Ask the LLM again which link on the download page is the mod file.',
      onclick: () => confirmAndStart(readModFilesRequest('chosen', [mf.id], true)),
    }) : null,
  ]);
}
