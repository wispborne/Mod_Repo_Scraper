import 'package:dart_mappable/dart_mappable.dart';

part 'mod_file_models.mapper.dart';

/// How the file that was read was found from the mod's download.
@MappableEnum()
enum FoundBy {
  /// The download gave the file.
  direct,

  /// The file address inside a TriOS install link.
  triosLink,

  /// A GitHub release page, through the resolver's saved file or GitHub's API.
  githubRelease,

  /// The download button on a MediaFire page.
  mediafire,

  /// Google Drive's own download address.
  googleDrive,

  /// The link the LLM picked on a page no rule knows.
  llmPick,
}

/// What a try ended with.
@MappableEnum()
enum ReadResult {
  /// The file was read and holds at least one `mod_info.json`.
  read,

  /// The file was read and holds no `mod_info.json`.
  noModInfo,

  /// The download gave a web page, and no rule found a file on it.
  webPage,

  /// The download gave something that is not an archive.
  notArchive,

  /// The download failed: an HTTP error, a time-out, too big and so on.
  failed,
}

/// Why a mod's file was read on its last read.
@MappableEnum()
enum ReadReason {
  @MappableValue('new')
  newMod,
  postChanged,
  addressChanged,
  readerVersion,
  retry,
  chosen,
  all,
}

/// One `mod_info.json` found in a mod file.
@MappableClass(ignoreNull: true)
class ModInfoEntry with ModInfoEntryMappable {
  /// Its path inside the archive, with forward slashes.
  final String path;
  final String? id;
  final String? name;
  final String? version;
  final String? gameVersion;
  final String? author;
  final List<ModInfoDependency> dependencies;
  final bool? utility;
  final bool? totalConversion;

  /// True when the file could not be read as JSON, even leniently, and the
  /// fields were picked out by pattern.
  final bool loose;

  const ModInfoEntry({
    required this.path,
    this.id,
    this.name,
    this.version,
    this.gameVersion,
    this.author,
    this.dependencies = const [],
    this.utility,
    this.totalConversion,
    this.loose = false,
  });

  /// The folder holding this `mod_info.json`, with a trailing slash, or ''
  /// when it sits at the top of the archive.
  String get folder {
    final cut = path.lastIndexOf('/');
    return cut < 0 ? '' : path.substring(0, cut + 1);
  }
}

/// One mod a `mod_info.json` says it needs.
@MappableClass(ignoreNull: true)
class ModInfoDependency with ModInfoDependencyMappable {
  final String id;
  final String? name;
  final String? version;

  const ModInfoDependency({required this.id, this.name, this.version});
}

/// One Version Checker file (`.version`) named by a mod's
/// `data/config/version/version_files.csv`.
@MappableClass(ignoreNull: true)
class VersionFileEntry with VersionFileEntryMappable {
  final String path;
  final String? masterVersionFile;
  final String? modThreadId;
  final String? modNexusId;
  final String? directDownloadURL;
  final String? modVersion;

  /// Every field in the file, as read. The fields above are picked out of
  /// these and tidied; these are kept as the file gives them, including any
  /// a newer Version Checker adds. Empty when the file could not be read.
  /// Null on a read made before every field was kept.
  final Map<String, dynamic>? fields;

  const VersionFileEntry({
    required this.path,
    this.masterVersionFile,
    this.modThreadId,
    this.modNexusId,
    this.directDownloadURL,
    this.modVersion,
    this.fields,
  });
}

/// The last time a file was tried, whether or not it worked.
@MappableClass(ignoreNull: true)
class ModFileTry with ModFileTryMappable {
  final DateTime at;

  /// The download address tried, as the site lists it (a TriOS link's own file
  /// address, not the link).
  final String address;

  /// The address the file was read from, when one was found.
  final String? fileUrl;
  final FoundBy foundBy;

  /// The page the file was found on, for every [foundBy] but `direct` and
  /// `triosLink`.
  final String? page;
  final ReadResult result;

  /// A short reason in plain words, for every [result] but `read`.
  final String? reason;
  final int? status;

  /// True when the failure may pass on its own (a server error, a rate limit,
  /// a time-out), so the next run tries again.
  final bool mayPass;
  final int readerVersion;

  const ModFileTry({
    required this.at,
    required this.address,
    this.fileUrl,
    this.foundBy = FoundBy.direct,
    this.page,
    required this.result,
    this.reason,
    this.status,
    this.mayPass = false,
    required this.readerVersion,
  });
}

/// The last time a file was read and something was found in it.
@MappableClass(ignoreNull: true)
class ModFileRead with ModFileReadMappable {
  final DateTime at;
  final String fileUrl;
  final FoundBy foundBy;
  final String? page;

  /// `zip`, `rar`, `7z` or `other`.
  final String fileType;
  final String? fileName;
  final int? size;
  final String? etag;
  final String? lastModified;

  /// True when only parts of the file were fetched.
  final bool partial;

  /// How many bytes the read fetched.
  final int bytesFetched;
  final List<ModInfoEntry> modInfos;
  final List<VersionFileEntry> versionFiles;

  const ModFileRead({
    required this.at,
    required this.fileUrl,
    this.foundBy = FoundBy.direct,
    this.page,
    required this.fileType,
    this.fileName,
    this.size,
    this.etag,
    this.lastModified,
    required this.partial,
    required this.bytesFetched,
    this.modInfos = const [],
    this.versionFiles = const [],
  });

  /// The mod ids found, in file order, with no blanks or repeats.
  List<String> get ids => [
        ...{
          for (final info in modInfos)
            if (info.id case final id? when id.trim().isNotEmpty) id.trim(),
        }
      ];
}

/// One file, as `mod-files.json` keeps it: the last try and, apart from it,
/// the last good read. A failed try never touches [good].
@MappableClass(ignoreNull: true)
class ModFileRecord with ModFileRecordMappable {
  /// The file's `downloadKey`.
  final String key;
  final ModFileTry lastTry;
  final ModFileRead? good;

  const ModFileRecord({required this.key, required this.lastTry, this.good});

  /// True when the last try failed after a good read.
  bool get failedAfterGood => good != null && lastTry.result != ReadResult.read && lastTry.at.isAfter(good!.at);
}

/// One entry in a mod's list of past good reads.
@MappableClass(ignoreNull: true)
class ModReadHistoryItem with ModReadHistoryItemMappable {
  final DateTime at;
  final String fileKey;
  final String? fileName;
  final int? size;
  final List<String> ids;

  const ModReadHistoryItem({required this.at, required this.fileKey, this.fileName, this.size, this.ids = const []});
}

/// What was true of one mod when its file was last read, so the next run can
/// tell whether the mod changed.
@MappableClass(ignoreNull: true)
class ModFileModEntry with ModFileModEntryMappable {
  /// The key of the file the mod's id comes from, or null when none of its
  /// downloads gave a file.
  final String? fileKey;

  /// The download addresses that were tried, in order, each as the site's
  /// resolved address. A different list means the downloads changed.
  final List<String> addresses;

  /// Each source post's fingerprint (`forum:<id>` or `discord:<id>`).
  final Map<String, String> postFingerprints;
  final ReadReason reason;
  final DateTime at;

  /// The last five good reads, newest first.
  final List<ModReadHistoryItem> reads;

  /// Why each download that was not used was passed over, by address.
  final Map<String, String> skipped;

  /// The mod id the mod's TriOS link names, when it has one. Kept even
  /// when no file could be read, so the catalog build can check against it.
  final String? triosId;

  const ModFileModEntry({
    this.fileKey,
    this.addresses = const [],
    this.postFingerprints = const {},
    required this.reason,
    required this.at,
    this.reads = const [],
    this.skipped = const {},
    this.triosId,
  });

  static const int readsToKeep = 5;

  /// The read list with [read] added in front, unless it found the same file
  /// as the newest one: same file, same size and same ids.
  List<ModReadHistoryItem> withRead(ModReadHistoryItem read) {
    if (reads.isNotEmpty) {
      final newest = reads.first;
      if (newest.fileKey == read.fileKey && newest.size == read.size && _sameIds(newest.ids, read.ids)) return reads;
    }
    return [read, ...reads].take(readsToKeep).toList();
  }

  static bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// One link the LLM was shown on a download page.
@MappableClass(ignoreNull: true)
class PickedPageLink with PickedPageLinkMappable {
  final String url;
  final String text;
  const PickedPageLink({required this.url, this.text = ''});
}

/// The LLM's answer about one download page: which link is the mod's file.
@MappableClass(ignoreNull: true)
class DownloadPagePick with DownloadPagePickMappable {
  /// A short fingerprint of the page's links. The page is asked about again
  /// when it changes.
  final String linksFingerprint;

  /// The numbered links the model was shown, in order (link 1 first).
  final List<PickedPageLink> links;

  /// The picked address, or null for "none": the model found none, or its
  /// pick did not lead to an archive holding a `mod_info.json`.
  final String? pick;

  /// The link number the model gave, kept even when the pick was not proven.
  final int? answer;
  final String? model;
  final String? endpoint;
  final int promptVersion;
  final DateTime at;

  const DownloadPagePick({
    required this.linksFingerprint,
    this.links = const [],
    this.pick,
    this.answer,
    this.model,
    this.endpoint,
    required this.promptVersion,
    required this.at,
  });
}

/// `download-page-picks.json`: the LLM's answers, keyed by page address.
@MappableClass(ignoreNull: true)
class DownloadPagePicksFile with DownloadPagePicksFileMappable {
  final int schemaVersion;
  final Map<String, DownloadPagePick> pages;
  const DownloadPagePicksFile({this.schemaVersion = 1, this.pages = const {}});
}

/// `mod-files.json`: one record per file, and what was true of each mod when
/// its file was last read.
@MappableClass(ignoreNull: true)
class ModFilesFile with ModFilesFileMappable {
  final int schemaVersion;

  /// By `downloadKey` of the download address.
  final Map<String, ModFileRecord> files;

  /// By catalog id.
  final Map<String, ModFileModEntry> mods;

  const ModFilesFile({this.schemaVersion = 1, this.files = const {}, this.mods = const {}});
}
