// The jobs the Control page can start: the request each one sends and the
// sentence its confirm dialog shows. No DOM here, so Node can test it
// (test/web/jobs_test.mjs).

import { kindLabel } from './routes.js';

export const SCOPES = [
  ['newData', 'New or changed topics'],
  ['all', 'All topics'],
];

export const BOARDS = [
  ['main', 'Main mods board'],
  ['lesser', 'Lesser mods board'],
  ['libraries', 'Libraries board'],
];

/// Default "Fetch and update" options for each visit. `discordChannels` is
/// null until the server says which channels there are; the server's own
/// setting then decides.
export function defaultFetchOptions() {
  return {
    scope: 'newData',
    boards: ['main', 'lesser', 'libraries'],
    sources: ['discord'],
    discordChannels: null,
    runLlm: true,
    readModFiles: false,
    publishAfter: false,
  };
}

/// Sets [options] from `GET /api/manager/sources`: the Discord channels the
/// server's setting picks, plus any with nothing saved (those are fetched
/// anyway), and a source with no token taken off.
export function applyFetchChoices(options, choices) {
  const discord = choices && choices.discord;
  if (discord && discord.available && (discord.channels || []).length) {
    options.discordChannels = discord.channels
      .filter((c) => c.picked || c.savedThreads == null)
      .map((c) => c.gameVersion);
    setSource(options, 'discord', options.discordChannels.length > 0);
  } else if (discord && !discord.available) {
    setSource(options, 'discord', false);
  }
  if (choices && choices.nexus && !choices.nexus.available) setSource(options, 'nexus', false);
  // Ticked when the server reads mod files on its scheduled runs too.
  if (choices && 'modFiles' in choices) options.readModFiles = !!(choices.modFiles && choices.modFilesEnabled);
}

/// Ticks or unticks one Discord channel, by game version. Discord is fetched
/// while any channel is ticked.
export function setDiscordChannel(options, gameVersion, on) {
  const list = (options.discordChannels || []).filter((v) => v !== gameVersion);
  if (on) list.push(gameVersion);
  options.discordChannels = list;
  setSource(options, 'discord', list.length > 0);
}

export function setSource(options, source, on) {
  const others = options.sources.filter((s) => s !== source);
  options.sources = on ? [...others, source] : others;
}

/// Whether "Fetch and update" has anything to fetch.
export function fetchHasWork(options) {
  return options.boards.length > 0 || options.sources.length > 0;
}

export function fetchRequest(options) {
  const request = {
    kind: 'fetchAndUpdate',
    scope: options.scope,
    boards: [...options.boards],
    modSources: [...options.sources],
    runLlm: options.runLlm,
    collectMergeDebug: true,
    replayAllowed: false,
  };
  if (options.discordChannels && options.sources.includes('discord')) {
    request.discordChannels = [...options.discordChannels];
  }
  if (options.readModFiles) request.readModFiles = true;
  if (options.publishAfter) request.publishAfter = true;
  return request;
}

/// "Run LLM": `all` reads every post again, oldest answer first.
export function llmRequest(all) {
  return { kind: 'llmCoveragePass', runLlm: true, llmRereadAll: !!all };
}

export function rebuildRequest() {
  return { kind: 'rebuildFromSaved', collectMergeDebug: true };
}

export function publishRequest() {
  return { kind: 'publishOutputs' };
}

export function scanImagesRequest() {
  return { kind: 'describePictures', runLlm: true };
}

export function matchNamesRequest() {
  return { kind: 'matchRequirements', runLlm: true };
}

/// "Read mod files": `scope` is `changed`, `all` or `chosen`. A chosen read
/// names its mods by catalog id; `askAgain` also forgets the LLM's saved
/// picks on their download pages.
export function readModFilesRequest(scope = 'changed', modIds = [], askAgain = false, publishAfter = false) {
  const request = { kind: 'readModFiles', modFileScope: scope };
  if (scope === 'chosen') request.modIds = [...modIds];
  if (askAgain) request.askAgain = true;
  if (publishAfter) request.publishAfter = true;
  return request;
}

// --- Jobs on ticked source posts ---

/// The jobs the Source posts list can run on its ticked posts. A job with
/// `topicsOnly` acts on the ticked forum topics and leaves Discord threads out.
export const POST_JOBS = [
  { kind: 'rescrapeTopics', label: 'Re-scrape', icon: 'fetch', topicsOnly: true },
  { kind: 'extractLlm', label: 'Re-run LLM', icon: 'llm', topicsOnly: false },
  { kind: 'resolveDownloads', label: 'Recheck downloads', icon: 'recheck-downloads', topicsOnly: true },
  { kind: 'describePictures', label: 'Scan images', icon: 'scan-images', topicsOnly: true },
];

/// Splits ticked post keys (`topic:<id>`, `discord:<id>`) into topic ids
/// (numbers) and Discord thread ids (text: too large for an exact JavaScript number).
export function tickedIds(keys) {
  const topicIds = [];
  const discordThreadIds = [];
  for (const key of keys || []) {
    const at = String(key).indexOf(':');
    const kind = String(key).slice(0, at);
    const id = String(key).slice(at + 1);
    if (kind === 'topic' && /^\d+$/.test(id)) topicIds.push(Number(id));
    else if (kind === 'discord' && /^\d+$/.test(id)) discordThreadIds.push(id);
  }
  return { topicIds, discordThreadIds };
}

/// How many of the ticked posts `kind` acts on.
export function postJobCount(kind, keys) {
  const { topicIds, discordThreadIds } = tickedIds(keys);
  const job = POST_JOBS.find((j) => j.kind === kind);
  return topicIds.length + (job && !job.topicsOnly ? discordThreadIds.length : 0);
}

/// The request for a job on the ticked posts.
export function postJobRequest(kind, keys) {
  const { topicIds, discordThreadIds } = tickedIds(keys);
  const request = { kind, topicIds, runLlm: true };
  if (kind === 'extractLlm' && discordThreadIds.length) request.discordThreadIds = discordThreadIds;
  return request;
}

function countWords(n, one, many) {
  return n === 1 ? `1 ${one}` : `${n} ${many}`;
}

const BOARD_NAMES = { main: 'main', lesser: 'lesser mods', libraries: 'libraries' };
const SOURCE_NAMES = { forum: 'the forum', discord: 'Discord', nexus: 'Nexus' };
const SCOPE_WORDS = {
  newData: 'new or changed topics',
  all: 'every topic',
  librariesOnly: 'the libraries board',
  pages: 'the first few pages',
  topics: 'the named topics',
};

/// "a", "a and b", "a, b and c".
export function listWords(words) {
  if (words.length <= 1) return words.join('');
  return `${words.slice(0, -1).join(', ')} and ${words[words.length - 1]}`;
}

/// "Discord", or "the 0.98.5a and 0.98a Discord channels" when the request
/// names its channels.
function discordWords(channels) {
  if (!channels || !channels.length) return 'Discord';
  return `the ${listWords(channels)} Discord ${channels.length === 1 ? 'channel' : 'channels'}`;
}

function boardWords(boards) {
  const names = (boards || []).map((b) => BOARD_NAMES[b] || b);
  if (!names.length) return 'no boards';
  return `the ${listWords(names)} ${names.length === 1 ? 'board' : 'boards'}`;
}

/// The one sentence a confirm dialog shows for a request.
export function describeJob(request) {
  switch (request.kind) {
    case 'fetchAndUpdate': {
      const boards = request.boards || [];
      const others = (request.modSources || []).filter((s) => s !== 'forum')
        .map((s) => (s === 'discord' ? discordWords(request.discordChannels) : SOURCE_NAMES[s] || s));
      const fetched = [];
      if (boards.length) {
        const scope = request.scope === 'librariesOnly'
          ? 'the libraries board'
          : `${SCOPE_WORDS[request.scope] || SCOPE_WORDS.newData} on ${boardWords(boards)}`;
        fetched.push(scope);
      }
      fetched.push(...others);
      const read = request.readModFiles ? ', read new and changed mod files' : '';
      let rebuild = `then rebuild every output${read}`;
      if (request.publishAfter) rebuild += read ? ', and publish it' : ' and publish it';
      if (!fetched.length) {
        return request.runLlm
          ? `Fetch nothing, update missing or outdated LLM results (LLM calls may cost money), ${rebuild}.`
          : `Fetch nothing, with no LLM calls, ${rebuild}.`;
      }
      const llm = request.runLlm
        ? ', update missing or outdated LLM results (LLM calls may cost money)'
        : ', with no LLM calls';
      return `Fetch ${listWords(fetched)}${llm}, ${rebuild}.`;
    }
    case 'llmCoveragePass':
      return request.llmRereadAll
        ? 'Read every saved forum topic and Discord thread again with the LLM, oldest answer first, up to the per-run call limit (LLM calls may cost money), then rebuild every output.'
        : 'Read saved posts that have no LLM answer or whose post or prompt changed, up to the per-run call limit (LLM calls may cost money), then rebuild every output.';
    case 'rebuildFromSaved':
      return 'Rebuild every output from saved files, with no network or LLM calls.';
    case 'publishOutputs':
      return 'Publish the current outputs and website to the GitHub repo TriOS reads (nothing is pushed if nothing changed).';
    case 'rescrapeTopics':
      return `Fetch ${countWords((request.topicIds || []).length, 'topic', 'topics')} from the forum again, resolve downloads and re-run LLM extraction, which makes network requests (LLM calls may cost money).`;
    case 'resolveDownloads':
      return `Recheck downloads for ${countWords((request.topicIds || []).length, 'topic', 'topics')} using saved posts, which makes network requests to check the links.`;
    case 'extractLlm': {
      const topics = (request.topicIds || []).length;
      const threads = (request.discordThreadIds || []).length;
      const threadWords = countWords(threads, 'Discord thread', 'Discord threads');
      if (!topics) {
        return `Re-run LLM extraction for ${threadWords} from the saved messages, then rebuild the catalog, mod details and website (LLM calls may cost money).`;
      }
      const what = threads
        ? `${countWords(topics, 'topic', 'topics')} and ${threadWords} from saved posts`
        : `${countWords(topics, 'topic', 'topics')} from saved posts`;
      return `Re-run LLM extraction for ${what}, reading other Discord threads joined to the same mods again only if their saved answers are out of date (LLM calls may cost money).`;
    }
    case 'describePictures':
      if ((request.topicIds || []).length) {
        return `Rescan all images in ${countWords(request.topicIds.length, 'topic', 'topics')} and in the Discord threads joined to the same mods without reading any post again, then rebuild the catalog, mod details and website (LLM calls may cost money).`;
      }
      return 'Describe saved pictures that have no description yet, up to the per-run call limit (LLM calls may cost money), then rebuild every output without reading any post again.';
    case 'matchRequirements':
      return 'Ask the LLM to match unmatched dependencies (LLM calls may cost money), then rebuild every output without reading any post again.';
    case 'readModFiles': {
      const after = request.publishAfter
        ? 'then rebuild the catalog and website, and publish them'
        : 'then rebuild the catalog and website';
      if (request.modFileScope === 'all') {
        return `Read every mod's file again, about 1.5 GB of downloads, ${after}. Unknown download pages may be sent to the LLM (LLM calls may cost money).`;
      }
      if (request.modFileScope === 'chosen') {
        const mods = countWords((request.modIds || []).length, 'mod', 'mods');
        return request.askAgain
          ? `Ask the LLM again which link on the download page is the file, for ${mods}, read the files, ${after} (LLM calls may cost money).`
          : `Read the files of ${mods} again, even if nothing changed, ${after}.`;
      }
      return `Read the files of new and changed mods, retry reads that failed for a temporary reason, ${after}. Unknown download pages may be sent to the LLM (LLM calls may cost money).`;
    }
    case 'llmTest':
      return 'Test the LLM prompt on a few topics and save a report, leaving other data unchanged (LLM calls may cost money).';
    case 'saveCorrections': {
      const n = (request.corrections || []).length;
      const what = n === 1 ? '1 correction' : `${n} corrections`;
      return request.publishAfter
        ? `Save ${what}, rebuild every output from saved files, then publish, with no LLM calls.`
        : `Save ${what}, then rebuild every output from saved files, with no network or LLM calls.`;
    }
    default:
      return `Run "${kindLabel(request.kind)}" again with the same settings.`;
  }
}

/// The confirm dialog's button for a request.
export function confirmLabel(request) {
  switch (request.kind) {
    case 'publishOutputs': return 'Publish';
    case 'llmCoveragePass': return request.llmRereadAll ? 'Read every post' : 'Run LLM';
    case 'rebuildFromSaved': return 'Rebuild';
    case 'extractLlm': return 'Re-run LLM';
    case 'llmTest': return 'Run LLM test';
    case 'readModFiles': return request.askAgain ? 'Ask again' : 'Read mod files';
    default: return `Start ${kindLabel(request.kind).toLowerCase()}`;
  }
}

/// How long a run took or has taken, as "4m 05s".
export function duration(startedAt, finishedAt, now = Date.now()) {
  if (!startedAt) return '';
  const start = new Date(startedAt).getTime();
  const end = finishedAt ? new Date(finishedAt).getTime() : now;
  if (Number.isNaN(start) || Number.isNaN(end)) return '';
  const s = Math.max(0, Math.round((end - start) / 1000));
  if (s < 60) return `${s}s`;
  const m = Math.floor(s / 60);
  if (m < 60) return `${m}m ${String(s % 60).padStart(2, '0')}s`;
  return `${Math.floor(m / 60)}h ${String(m % 60).padStart(2, '0')}m`;
}

/// A size in bytes as "312 KB" or "1.4 GB".
export function formatBytes(bytes) {
  const n = Number(bytes) || 0;
  if (n < 1024) return `${n} B`;
  const units = ['KB', 'MB', 'GB', 'TB'];
  let value = n;
  let unit = -1;
  do {
    value /= 1024;
    unit++;
  } while (value >= 1024 && unit < units.length - 1);
  return `${value < 10 ? value.toFixed(1) : Math.round(value)} ${units[unit]}`;
}
