import 'dart:convert';

import '../manager/cancel_token.dart';
import 'download_page_picker.dart';
import 'download_pages.dart';
import 'fetcher.dart';
import 'mod_file_models.dart';
import 'mod_file_reader.dart';
import 'mod_info_reader.dart';

/// What trying one download gave: the try to record, and the good read when
/// the file was read.
class FindOutcome {
  final ModFileTry attempt;
  final ModFileRead? read;
  const FindOutcome(this.attempt, this.read);
}

/// Turns one download address into a read file, going through the fixed
/// second-step rules and, for a page no rule knows, the LLM's pick.
class ModFileFinder {
  final ModFileReader reader;
  final Fetcher fetcher;
  final GitHubReleases github;
  final DownloadPagePicker picker;

  ModFileFinder({required this.reader, required this.fetcher, required this.github, required this.picker});

  /// Reads [address]. [foundBy] and [page] say how the address itself was
  /// found: `triosLink` and the link, for a TriOS link's file.
  Future<FindOutcome> find(String address,
      {FoundBy foundBy = FoundBy.direct, String? page, CancelToken? cancel}) async {
    var url = address;
    var how = foundBy;
    var where = page;
    FindOutcome failed(ReadResult result, String reason, {int? status, bool mayPass = false, String? fileUrl}) =>
        FindOutcome(
            ModFileTry(
              at: DateTime.now().toUtc(),
              address: address,
              fileUrl: fileUrl,
              foundBy: how,
              page: where,
              result: result,
              reason: reason,
              status: status,
              mayPass: mayPass,
              readerVersion: ModFileReader.version,
            ),
            null);

    if (DownloadPages.isVersionFile(url)) {
      final direct = await _versionFileDownload(url);
      if (direct is FindFailure) return failed(direct.result, direct.reason, status: direct.status, mayPass: direct.mayPass);
      where ??= url;
      url = direct as String;
    }

    if (DownloadPages.githubReleasePage(url) != null) {
      final file = await github.fileFor(url);
      if (file is GitHubReleaseFailure) {
        return failed(ReadResult.failed, file.reason, status: file.status, mayPass: file.mayPass);
      }
      if (how == FoundBy.direct) {
        how = FoundBy.githubRelease;
        where = url;
      }
      url = file as String;
    }

    final driveId = DownloadPages.driveFileId(url);
    if (driveId != null) {
      if (how == FoundBy.direct) {
        how = FoundBy.googleDrive;
        where = url;
      }
      url = DownloadPages.driveDownloadUrl(driveId);
    }

    var outcome = await reader.read(url, foundBy: how, page: where, cancel: cancel);
    if (outcome is FilePage) {
      final pageAddress = url;
      final host = outcome.url.host.toLowerCase();
      if (DownloadPages.isDriveHost(host)) {
        final form = DownloadPages.driveVirusScanForm(outcome.html, outcome.url);
        if (form != null) {
          if (how == FoundBy.direct) how = FoundBy.googleDrive;
          where ??= pageAddress;
          url = form;
          outcome = await reader.read(url, foundBy: how, page: where, cancel: cancel);
        }
      } else if (DownloadPages.isMediafireHost(host)) {
        final file = DownloadPages.mediafireFile(outcome.html);
        if (file != null) {
          how = FoundBy.mediafire;
          where = pageAddress;
          url = file;
          outcome = await reader.read(url, foundBy: how, page: where, cancel: cancel);
        }
      }
    }

    if (outcome is FilePage) {
      final picked = await _pickOnPages(url, outcome, cancel);
      if (picked != null) return picked(address);
      return failed(ReadResult.webPage, 'Web page, not a file', fileUrl: url);
    }
    return _finish(address, outcome, url, how, where);
  }

  FindOutcome _finish(String address, FileOutcome outcome, String url, FoundBy how, String? where) {
    switch (outcome) {
      case FileGood(:final read):
        return FindOutcome(
            ModFileTry(
              at: read.at,
              address: address,
              fileUrl: read.fileUrl,
              foundBy: read.foundBy,
              page: read.page,
              result: ReadResult.read,
              readerVersion: ModFileReader.version,
            ),
            read);
      case FileBad():
        return FindOutcome(
            ModFileTry(
              at: DateTime.now().toUtc(),
              address: address,
              fileUrl: url,
              foundBy: how,
              page: where,
              result: outcome.result,
              reason: outcome.reason,
              status: outcome.status,
              mayPass: outcome.mayPass,
              readerVersion: ModFileReader.version,
            ),
            null);
      case FilePage():
        return FindOutcome(
            ModFileTry(
              at: DateTime.now().toUtc(),
              address: address,
              fileUrl: url,
              foundBy: how,
              page: where,
              result: ReadResult.webPage,
              reason: 'Web page, not a file',
              readerVersion: ModFileReader.version,
            ),
            null);
    }
  }

  /// Asks the LLM about the page, and once more when its pick is another
  /// page. Returns null when there is nothing to try.
  Future<FindOutcome Function(String address)?> _pickOnPages(
      String pageAddress, FilePage first, CancelToken? cancel) async {
    final pick1 = await picker.pick(pageAddress, first.html, first.url);
    if (pick1 == null) return null;
    var outcome = await reader.read(pick1.url!, foundBy: FoundBy.llmPick, page: pageAddress, cancel: cancel);
    var fileUrl = pick1.url!;
    var page = pageAddress;
    PendingPick? pick2;
    if (outcome is FilePage) {
      pick2 = await picker.pick(pick1.url!, outcome.html, outcome.url);
      if (pick2 == null) {
        await picker.settle(pick1, proven: false);
        return null;
      }
      page = pick1.url!;
      fileUrl = pick2.url!;
      outcome = await reader.read(fileUrl, foundBy: FoundBy.llmPick, page: page, cancel: cancel);
      if (outcome is FilePage) {
        outcome = const FileBad(ReadResult.webPage, 'A third web page');
      }
    }
    // A failure that may pass says nothing about the pick: keep it unsettled.
    if (outcome is FileBad && outcome.mayPass) {
      final bad = outcome;
      return (address) => _finish(address, bad, fileUrl, FoundBy.llmPick, page);
    }
    final proven = outcome is FileGood && outcome.read.ids.isNotEmpty;
    await picker.settle(pick1, proven: proven);
    if (pick2 != null) await picker.settle(pick2, proven: proven);
    final last = outcome;
    return (address) => _finish(address, last, fileUrl, FoundBy.llmPick, page);
  }

  /// The `directDownloadURL` in a Version Checker file, or a [FindFailure].
  Future<Object> _versionFileDownload(String url) async {
    final FetchAnswer answer;
    try {
      answer = await fetcher.get(url, maxBytes: 1 << 20);
    } on FetchFailure catch (e) {
      return FindFailure(ReadResult.failed, e.reason, mayPass: true);
    }
    if (answer.status != 200) {
      return FindFailure(ReadResult.failed, ModFileReader.statusReason(answer.status),
          status: answer.status, mayPass: ModFileReader.statusMayPass(answer.status, answer.headers));
    }
    final entry = ModInfoReader.versionFile(Uri.parse(url).path, answer.body);
    final direct = entry.directDownloadURL?.trim();
    if (direct == null || direct.isEmpty) {
      final text = utf8.decode(answer.body, allowMalformed: true).trimLeft();
      return FindFailure(text.startsWith('<') ? ReadResult.webPage : ReadResult.notArchive,
          'The Version Checker file names no download');
    }
    return direct;
  }
}

/// Why a step before reading the file failed.
class FindFailure {
  final ReadResult result;
  final String reason;
  final int? status;
  final bool mayPass;
  const FindFailure(this.result, this.reason, {this.status, this.mayPass = false});
}
