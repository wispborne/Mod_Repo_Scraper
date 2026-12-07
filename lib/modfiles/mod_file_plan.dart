import '../bot/scraper/qb/llm/picture_caption_store.dart';
import '../catalog/download_key.dart';
import 'download_pages.dart';
import 'mod_file_models.dart';
import 'mod_file_reader.dart';

/// One download to try for a mod: the address to read, and how it was found.
class DownloadToTry {
  /// The address read, as saved in the mod's address list. A TriOS link's own
  /// file address, and the resolver's file for a GitHub release page.
  final String address;
  final FoundBy foundBy;

  /// The TriOS link or GitHub release page the address came from.
  final String? page;

  const DownloadToTry(this.address, {this.foundBy = FoundBy.direct, this.page});

  String get key => downloadKey(address) ?? address;
}

/// What a mod's downloads give: the downloads to try, in order, and the id
/// its TriOS link names.
class ModDownloads {
  final List<DownloadToTry> toTry;
  final String? triosId;

  /// Downloads passed over before any request: Discord attachments.
  final Map<String, String> passedOver;

  const ModDownloads(this.toTry, {this.triosId, this.passedOver = const {}});

  List<String> get addresses => [for (final d in toTry) d.address];
}

/// Works out what to read for each mod, and whether it is due.
class ModFilePlan {
  ModFilePlan._();

  /// The most downloads tried for one mod in one run.
  static const int maxTries = 3;

  /// The downloads to try for a mod, from the `downloads` list in its
  /// `site/mods/<id>.json`, in the order the site gave them. [githubFiles]
  /// maps a GitHub release page to the file the download resolver found.
  static ModDownloads downloadsOf(List<Object?> downloads, {Map<String, String> githubFiles = const {}}) {
    final toTry = <DownloadToTry>[];
    final seen = <String>{};
    final passedOver = <String, String>{};
    String? triosId;
    for (final raw in downloads) {
      if (raw is! Map) continue;
      final url = (raw['url'] as String?)?.trim() ?? '';
      final direct = (raw['directUrl'] as String?)?.trim();
      if (url.isEmpty) continue;
      DownloadToTry? next;
      if (raw['type'] == 'trios') {
        final target = DownloadPages.triosTarget(url);
        if (target == null) continue;
        triosId ??= target.id;
        next = DownloadToTry(target.url, foundBy: FoundBy.triosLink, page: url);
      } else {
        final address = direct != null && direct.isNotEmpty ? direct : url;
        if (PictureCaptionStore.isDiscordAttachment(address)) {
          passedOver[address] = 'Discord attachment';
          continue;
        }
        final file = githubFiles[address];
        next = file != null && DownloadPages.githubReleasePage(address) != null
            ? DownloadToTry(file, foundBy: FoundBy.githubRelease, page: address)
            : DownloadToTry(address);
      }
      if (!seen.add(next.key)) continue;
      toTry.add(next);
      if (toTry.length >= maxTries) break;
    }
    return ModDownloads(toTry, triosId: triosId, passedOver: passedOver);
  }

  /// True when a file's last good read found a Version Checker file but was
  /// made before every field of it was kept, and the file was read in part.
  /// Reading it again costs a few KB. A file that had to be downloaded whole
  /// is left until it is read again for another reason.
  static bool versionFieldsMissing(ModFileRecord record) {
    final good = record.good;
    return good != null && good.partial && good.versionFiles.any((file) => file.fields == null);
  }

  /// Why a mod is due for a read in the `changed` scope, or null when it is
  /// not. [records] gives each file's record by key.
  static ReadReason? dueReason({
    required ModFileModEntry? entry,
    required ModDownloads downloads,
    required Map<String, String> fingerprints,
    required ModFileRecord? Function(String key) records,
  }) {
    if (entry == null) return ReadReason.newMod;
    if (!_sameList(entry.addresses, downloads.addresses)) return ReadReason.addressChanged;
    if (!_sameMap(entry.postFingerprints, fingerprints)) return ReadReason.postChanged;
    final fileKey = entry.fileKey;
    final used = fileKey == null ? null : records(fileKey);
    if (used != null && used.lastTry.readerVersion < ModFileReader.version) return ReadReason.readerVersion;
    if (used != null && versionFieldsMissing(used)) return ReadReason.readerVersion;
    if (used == null) {
      // Nothing was read: try again when one of its downloads may yet work.
      for (final download in downloads.toTry) {
        final record = records(download.key);
        if (record == null) return ReadReason.newMod;
        if (record.lastTry.readerVersion < ModFileReader.version) return ReadReason.readerVersion;
        if (record.lastTry.mayPass) return ReadReason.retry;
      }
      return null;
    }
    if (used.lastTry.mayPass && used.lastTry.result != ReadResult.read) return ReadReason.retry;
    return null;
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameMap(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  /// True when a one-byte answer says the file is the one last read: every
  /// one of the ETag, last-modified date and size the host sent matches, and
  /// it sent at least one.
  static bool sameFile(ModFileRead good, {String? etag, String? lastModified, int? size}) {
    var compared = 0;
    if (etag != null && good.etag != null) {
      if (etag != good.etag) return false;
      compared++;
    }
    if (lastModified != null && good.lastModified != null) {
      if (lastModified != good.lastModified) return false;
      compared++;
    }
    if (size != null && good.size != null) {
      if (size != good.size) return false;
      compared++;
    }
    return compared > 0;
  }
}
