// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'public_mod.dart';

class PublicModListMapper extends ClassMapperBase<PublicModList> {
  PublicModListMapper._();

  static PublicModListMapper? _instance;
  static PublicModListMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicModListMapper._());
      PublicModMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PublicModList';

  static DateTime _$generatedAt(PublicModList v) => v.generatedAt;
  static const Field<PublicModList, DateTime> _f$generatedAt = Field(
    'generatedAt',
    _$generatedAt,
  );
  static List<PublicMod> _$mods(PublicModList v) => v.mods;
  static const Field<PublicModList, List<PublicMod>> _f$mods = Field(
    'mods',
    _$mods,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<PublicModList> fields = const {
    #generatedAt: _f$generatedAt,
    #mods: _f$mods,
  };
  @override
  final bool ignoreNull = true;

  static PublicModList _instantiate(DecodingData data) {
    return PublicModList(
      generatedAt: data.dec(_f$generatedAt),
      mods: data.dec(_f$mods),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicModList fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicModList>(map);
  }

  static PublicModList fromJson(String json) {
    return ensureInitialized().decodeJson<PublicModList>(json);
  }
}

mixin PublicModListMappable {
  String toJson() {
    return PublicModListMapper.ensureInitialized().encodeJson<PublicModList>(
      this as PublicModList,
    );
  }

  Map<String, dynamic> toMap() {
    return PublicModListMapper.ensureInitialized().encodeMap<PublicModList>(
      this as PublicModList,
    );
  }

  PublicModListCopyWith<PublicModList, PublicModList, PublicModList>
  get copyWith => _PublicModListCopyWithImpl<PublicModList, PublicModList>(
    this as PublicModList,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return PublicModListMapper.ensureInitialized().stringifyValue(
      this as PublicModList,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicModListMapper.ensureInitialized().equalsValue(
      this as PublicModList,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicModListMapper.ensureInitialized().hashValue(
      this as PublicModList,
    );
  }
}

extension PublicModListValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PublicModList, $Out> {
  PublicModListCopyWith<$R, PublicModList, $Out> get $asPublicModList =>
      $base.as((v, t, t2) => _PublicModListCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PublicModListCopyWith<$R, $In extends PublicModList, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, PublicMod, PublicModCopyWith<$R, PublicMod, PublicMod>>
  get mods;
  $R call({DateTime? generatedAt, List<PublicMod>? mods});
  PublicModListCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _PublicModListCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicModList, $Out>
    implements PublicModListCopyWith<$R, PublicModList, $Out> {
  _PublicModListCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicModList> $mapper =
      PublicModListMapper.ensureInitialized();
  @override
  ListCopyWith<$R, PublicMod, PublicModCopyWith<$R, PublicMod, PublicMod>>
  get mods => ListCopyWith(
    $value.mods,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(mods: v),
  );
  @override
  $R call({DateTime? generatedAt, List<PublicMod>? mods}) => $apply(
    FieldCopyWithData({
      if (generatedAt != null) #generatedAt: generatedAt,
      if (mods != null) #mods: mods,
    }),
  );
  @override
  PublicModList $make(CopyWithData data) => PublicModList(
    generatedAt: data.get(#generatedAt, or: $value.generatedAt),
    mods: data.get(#mods, or: $value.mods),
  );

  @override
  PublicModListCopyWith<$R2, PublicModList, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicModListCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PublicModMapper extends ClassMapperBase<PublicMod> {
  PublicModMapper._();

  static PublicModMapper? _instance;
  static PublicModMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicModMapper._());
      PublicSaveCompatMapper.ensureInitialized();
      PublicBestDownloadMapper.ensureInitialized();
      LlmAiUseEntryMapper.ensureInitialized();
      PublicRequirementsMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PublicMod';

  static String _$id(PublicMod v) => v.id;
  static const Field<PublicMod, String> _f$id = Field('id', _$id);
  static String? _$gameModId(PublicMod v) => v.gameModId;
  static const Field<PublicMod, String> _f$gameModId = Field(
    'gameModId',
    _$gameModId,
    opt: true,
  );
  static String _$name(PublicMod v) => v.name;
  static const Field<PublicMod, String> _f$name = Field('name', _$name);
  static String? _$displayName(PublicMod v) => v.displayName;
  static const Field<PublicMod, String> _f$displayName = Field(
    'displayName',
    _$displayName,
    opt: true,
  );
  static List<String> _$authors(PublicMod v) => v.authors;
  static const Field<PublicMod, List<String>> _f$authors = Field(
    'authors',
    _$authors,
    opt: true,
    def: const [],
  );
  static Map<String, List<String>> _$otherAuthorNames(PublicMod v) =>
      v.otherAuthorNames;
  static const Field<PublicMod, Map<String, List<String>>> _f$otherAuthorNames =
      Field('otherAuthorNames', _$otherAuthorNames, opt: true, def: const {});
  static List<String> _$categories(PublicMod v) => v.categories;
  static const Field<PublicMod, List<String>> _f$categories = Field(
    'categories',
    _$categories,
    opt: true,
    def: const [],
  );
  static List<String> _$sources(PublicMod v) => v.sources;
  static const Field<PublicMod, List<String>> _f$sources = Field(
    'sources',
    _$sources,
    opt: true,
    def: const [],
  );
  static bool? _$onModIndex(PublicMod v) => v.onModIndex;
  static const Field<PublicMod, bool> _f$onModIndex = Field(
    'onModIndex',
    _$onModIndex,
    opt: true,
  );
  static String? _$gameVersion(PublicMod v) => v.gameVersion;
  static const Field<PublicMod, String> _f$gameVersion = Field(
    'gameVersion',
    _$gameVersion,
    opt: true,
  );
  static String? _$modVersion(PublicMod v) => v.modVersion;
  static const Field<PublicMod, String> _f$modVersion = Field(
    'modVersion',
    _$modVersion,
    opt: true,
  );
  static String? _$imageUrl(PublicMod v) => v.imageUrl;
  static const Field<PublicMod, String> _f$imageUrl = Field(
    'imageUrl',
    _$imageUrl,
    opt: true,
  );
  static String? _$announcementImageUrl(PublicMod v) => v.announcementImageUrl;
  static const Field<PublicMod, String> _f$announcementImageUrl = Field(
    'announcementImageUrl',
    _$announcementImageUrl,
    opt: true,
  );
  static String? _$summary(PublicMod v) => v.summary;
  static const Field<PublicMod, String> _f$summary = Field(
    'summary',
    _$summary,
    opt: true,
  );
  static bool _$summaryIsGenerated(PublicMod v) => v.summaryIsGenerated;
  static const Field<PublicMod, bool> _f$summaryIsGenerated = Field(
    'summaryIsGenerated',
    _$summaryIsGenerated,
    opt: true,
    def: false,
  );
  static String? _$aiSummary(PublicMod v) => v.aiSummary;
  static const Field<PublicMod, String> _f$aiSummary = Field(
    'aiSummary',
    _$aiSummary,
    opt: true,
  );
  static PublicSaveCompat? _$saveCompat(PublicMod v) => v.saveCompat;
  static const Field<PublicMod, PublicSaveCompat> _f$saveCompat = Field(
    'saveCompat',
    _$saveCompat,
    opt: true,
  );
  static bool _$hasDirectDownload(PublicMod v) => v.hasDirectDownload;
  static const Field<PublicMod, bool> _f$hasDirectDownload = Field(
    'hasDirectDownload',
    _$hasDirectDownload,
    opt: true,
    def: false,
  );
  static PublicBestDownload? _$bestDownload(PublicMod v) => v.bestDownload;
  static const Field<PublicMod, PublicBestDownload> _f$bestDownload = Field(
    'bestDownload',
    _$bestDownload,
    opt: true,
  );
  static PublicBestDownload? _$plainDownload(PublicMod v) => v.plainDownload;
  static const Field<PublicMod, PublicBestDownload> _f$plainDownload = Field(
    'plainDownload',
    _$plainDownload,
    opt: true,
  );
  static int _$downloadCount(PublicMod v) => v.downloadCount;
  static const Field<PublicMod, int> _f$downloadCount = Field(
    'downloadCount',
    _$downloadCount,
    opt: true,
    def: 0,
  );
  static String? _$forumUrl(PublicMod v) => v.forumUrl;
  static const Field<PublicMod, String> _f$forumUrl = Field(
    'forumUrl',
    _$forumUrl,
    opt: true,
  );
  static String? _$discordUrl(PublicMod v) => v.discordUrl;
  static const Field<PublicMod, String> _f$discordUrl = Field(
    'discordUrl',
    _$discordUrl,
    opt: true,
  );
  static String? _$nexusUrl(PublicMod v) => v.nexusUrl;
  static const Field<PublicMod, String> _f$nexusUrl = Field(
    'nexusUrl',
    _$nexusUrl,
    opt: true,
  );
  static bool _$sourceIsPublic(PublicMod v) => v.sourceIsPublic;
  static const Field<PublicMod, bool> _f$sourceIsPublic = Field(
    'sourceIsPublic',
    _$sourceIsPublic,
    opt: true,
    def: false,
  );
  static bool _$isWorkInProgress(PublicMod v) => v.isWorkInProgress;
  static const Field<PublicMod, bool> _f$isWorkInProgress = Field(
    'isWorkInProgress',
    _$isWorkInProgress,
    opt: true,
    def: false,
  );
  static List<String>? _$types(PublicMod v) => v.types;
  static const Field<PublicMod, List<String>> _f$types = Field(
    'types',
    _$types,
    opt: true,
  );
  static List<String>? _$nicknames(PublicMod v) => v.nicknames;
  static const Field<PublicMod, List<String>> _f$nicknames = Field(
    'nicknames',
    _$nicknames,
    opt: true,
  );
  static bool? _$usesAi(PublicMod v) => v.usesAi;
  static const Field<PublicMod, bool> _f$usesAi = Field(
    'usesAi',
    _$usesAi,
    opt: true,
  );
  static List<LlmAiUseEntry>? _$aiUses(PublicMod v) => v.aiUses;
  static const Field<PublicMod, List<LlmAiUseEntry>> _f$aiUses = Field(
    'aiUses',
    _$aiUses,
    opt: true,
  );
  static DateTime? _$lastReleaseDate(PublicMod v) => v.lastReleaseDate;
  static const Field<PublicMod, DateTime> _f$lastReleaseDate = Field(
    'lastReleaseDate',
    _$lastReleaseDate,
    opt: true,
  );
  static String? _$addedOn(PublicMod v) => v.addedOn;
  static const Field<PublicMod, String> _f$addedOn = Field(
    'addedOn',
    _$addedOn,
    opt: true,
  );
  static String? _$threadLastPostOn(PublicMod v) => v.threadLastPostOn;
  static const Field<PublicMod, String> _f$threadLastPostOn = Field(
    'threadLastPostOn',
    _$threadLastPostOn,
    opt: true,
  );
  static String? _$editedOn(PublicMod v) => v.editedOn;
  static const Field<PublicMod, String> _f$editedOn = Field(
    'editedOn',
    _$editedOn,
    opt: true,
  );
  static PublicRequirements? _$requirements(PublicMod v) => v.requirements;
  static const Field<PublicMod, PublicRequirements> _f$requirements = Field(
    'requirements',
    _$requirements,
    opt: true,
  );
  static String? _$partOfThreadTitle(PublicMod v) => v.partOfThreadTitle;
  static const Field<PublicMod, String> _f$partOfThreadTitle = Field(
    'partOfThreadTitle',
    _$partOfThreadTitle,
    opt: true,
  );

  @override
  final MappableFields<PublicMod> fields = const {
    #id: _f$id,
    #gameModId: _f$gameModId,
    #name: _f$name,
    #displayName: _f$displayName,
    #authors: _f$authors,
    #otherAuthorNames: _f$otherAuthorNames,
    #categories: _f$categories,
    #sources: _f$sources,
    #onModIndex: _f$onModIndex,
    #gameVersion: _f$gameVersion,
    #modVersion: _f$modVersion,
    #imageUrl: _f$imageUrl,
    #announcementImageUrl: _f$announcementImageUrl,
    #summary: _f$summary,
    #summaryIsGenerated: _f$summaryIsGenerated,
    #aiSummary: _f$aiSummary,
    #saveCompat: _f$saveCompat,
    #hasDirectDownload: _f$hasDirectDownload,
    #bestDownload: _f$bestDownload,
    #plainDownload: _f$plainDownload,
    #downloadCount: _f$downloadCount,
    #forumUrl: _f$forumUrl,
    #discordUrl: _f$discordUrl,
    #nexusUrl: _f$nexusUrl,
    #sourceIsPublic: _f$sourceIsPublic,
    #isWorkInProgress: _f$isWorkInProgress,
    #types: _f$types,
    #nicknames: _f$nicknames,
    #usesAi: _f$usesAi,
    #aiUses: _f$aiUses,
    #lastReleaseDate: _f$lastReleaseDate,
    #addedOn: _f$addedOn,
    #threadLastPostOn: _f$threadLastPostOn,
    #editedOn: _f$editedOn,
    #requirements: _f$requirements,
    #partOfThreadTitle: _f$partOfThreadTitle,
  };
  @override
  final bool ignoreNull = true;

  static PublicMod _instantiate(DecodingData data) {
    return PublicMod(
      id: data.dec(_f$id),
      gameModId: data.dec(_f$gameModId),
      name: data.dec(_f$name),
      displayName: data.dec(_f$displayName),
      authors: data.dec(_f$authors),
      otherAuthorNames: data.dec(_f$otherAuthorNames),
      categories: data.dec(_f$categories),
      sources: data.dec(_f$sources),
      onModIndex: data.dec(_f$onModIndex),
      gameVersion: data.dec(_f$gameVersion),
      modVersion: data.dec(_f$modVersion),
      imageUrl: data.dec(_f$imageUrl),
      announcementImageUrl: data.dec(_f$announcementImageUrl),
      summary: data.dec(_f$summary),
      summaryIsGenerated: data.dec(_f$summaryIsGenerated),
      aiSummary: data.dec(_f$aiSummary),
      saveCompat: data.dec(_f$saveCompat),
      hasDirectDownload: data.dec(_f$hasDirectDownload),
      bestDownload: data.dec(_f$bestDownload),
      plainDownload: data.dec(_f$plainDownload),
      downloadCount: data.dec(_f$downloadCount),
      forumUrl: data.dec(_f$forumUrl),
      discordUrl: data.dec(_f$discordUrl),
      nexusUrl: data.dec(_f$nexusUrl),
      sourceIsPublic: data.dec(_f$sourceIsPublic),
      isWorkInProgress: data.dec(_f$isWorkInProgress),
      types: data.dec(_f$types),
      nicknames: data.dec(_f$nicknames),
      usesAi: data.dec(_f$usesAi),
      aiUses: data.dec(_f$aiUses),
      lastReleaseDate: data.dec(_f$lastReleaseDate),
      addedOn: data.dec(_f$addedOn),
      threadLastPostOn: data.dec(_f$threadLastPostOn),
      editedOn: data.dec(_f$editedOn),
      requirements: data.dec(_f$requirements),
      partOfThreadTitle: data.dec(_f$partOfThreadTitle),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicMod fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicMod>(map);
  }

  static PublicMod fromJson(String json) {
    return ensureInitialized().decodeJson<PublicMod>(json);
  }
}

mixin PublicModMappable {
  String toJson() {
    return PublicModMapper.ensureInitialized().encodeJson<PublicMod>(
      this as PublicMod,
    );
  }

  Map<String, dynamic> toMap() {
    return PublicModMapper.ensureInitialized().encodeMap<PublicMod>(
      this as PublicMod,
    );
  }

  PublicModCopyWith<PublicMod, PublicMod, PublicMod> get copyWith =>
      _PublicModCopyWithImpl<PublicMod, PublicMod>(
        this as PublicMod,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PublicModMapper.ensureInitialized().stringifyValue(
      this as PublicMod,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicModMapper.ensureInitialized().equalsValue(
      this as PublicMod,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicModMapper.ensureInitialized().hashValue(this as PublicMod);
  }
}

extension PublicModValueCopy<$R, $Out> on ObjectCopyWith<$R, PublicMod, $Out> {
  PublicModCopyWith<$R, PublicMod, $Out> get $asPublicMod =>
      $base.as((v, t, t2) => _PublicModCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PublicModCopyWith<$R, $In extends PublicMod, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get authors;
  MapCopyWith<
    $R,
    String,
    List<String>,
    ObjectCopyWith<$R, List<String>, List<String>>
  >
  get otherAuthorNames;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get categories;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get sources;
  PublicSaveCompatCopyWith<$R, PublicSaveCompat, PublicSaveCompat>?
  get saveCompat;
  PublicBestDownloadCopyWith<$R, PublicBestDownload, PublicBestDownload>?
  get bestDownload;
  PublicBestDownloadCopyWith<$R, PublicBestDownload, PublicBestDownload>?
  get plainDownload;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get types;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get nicknames;
  ListCopyWith<
    $R,
    LlmAiUseEntry,
    LlmAiUseEntryCopyWith<$R, LlmAiUseEntry, LlmAiUseEntry>
  >?
  get aiUses;
  PublicRequirementsCopyWith<$R, PublicRequirements, PublicRequirements>?
  get requirements;
  $R call({
    String? id,
    String? gameModId,
    String? name,
    String? displayName,
    List<String>? authors,
    Map<String, List<String>>? otherAuthorNames,
    List<String>? categories,
    List<String>? sources,
    bool? onModIndex,
    String? gameVersion,
    String? modVersion,
    String? imageUrl,
    String? announcementImageUrl,
    String? summary,
    bool? summaryIsGenerated,
    String? aiSummary,
    PublicSaveCompat? saveCompat,
    bool? hasDirectDownload,
    PublicBestDownload? bestDownload,
    PublicBestDownload? plainDownload,
    int? downloadCount,
    String? forumUrl,
    String? discordUrl,
    String? nexusUrl,
    bool? sourceIsPublic,
    bool? isWorkInProgress,
    List<String>? types,
    List<String>? nicknames,
    bool? usesAi,
    List<LlmAiUseEntry>? aiUses,
    DateTime? lastReleaseDate,
    String? addedOn,
    String? threadLastPostOn,
    String? editedOn,
    PublicRequirements? requirements,
    String? partOfThreadTitle,
  });
  PublicModCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _PublicModCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicMod, $Out>
    implements PublicModCopyWith<$R, PublicMod, $Out> {
  _PublicModCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicMod> $mapper =
      PublicModMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get authors =>
      ListCopyWith(
        $value.authors,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(authors: v),
      );
  @override
  MapCopyWith<
    $R,
    String,
    List<String>,
    ObjectCopyWith<$R, List<String>, List<String>>
  >
  get otherAuthorNames => MapCopyWith(
    $value.otherAuthorNames,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(otherAuthorNames: v),
  );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get categories =>
      ListCopyWith(
        $value.categories,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(categories: v),
      );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get sources =>
      ListCopyWith(
        $value.sources,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(sources: v),
      );
  @override
  PublicSaveCompatCopyWith<$R, PublicSaveCompat, PublicSaveCompat>?
  get saveCompat =>
      $value.saveCompat?.copyWith.$chain((v) => call(saveCompat: v));
  @override
  PublicBestDownloadCopyWith<$R, PublicBestDownload, PublicBestDownload>?
  get bestDownload =>
      $value.bestDownload?.copyWith.$chain((v) => call(bestDownload: v));
  @override
  PublicBestDownloadCopyWith<$R, PublicBestDownload, PublicBestDownload>?
  get plainDownload =>
      $value.plainDownload?.copyWith.$chain((v) => call(plainDownload: v));
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get types =>
      $value.types != null
      ? ListCopyWith(
          $value.types!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(types: v),
        )
      : null;
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get nicknames =>
      $value.nicknames != null
      ? ListCopyWith(
          $value.nicknames!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(nicknames: v),
        )
      : null;
  @override
  ListCopyWith<
    $R,
    LlmAiUseEntry,
    LlmAiUseEntryCopyWith<$R, LlmAiUseEntry, LlmAiUseEntry>
  >?
  get aiUses => $value.aiUses != null
      ? ListCopyWith(
          $value.aiUses!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(aiUses: v),
        )
      : null;
  @override
  PublicRequirementsCopyWith<$R, PublicRequirements, PublicRequirements>?
  get requirements =>
      $value.requirements?.copyWith.$chain((v) => call(requirements: v));
  @override
  $R call({
    String? id,
    Object? gameModId = $none,
    String? name,
    Object? displayName = $none,
    List<String>? authors,
    Map<String, List<String>>? otherAuthorNames,
    List<String>? categories,
    List<String>? sources,
    Object? onModIndex = $none,
    Object? gameVersion = $none,
    Object? modVersion = $none,
    Object? imageUrl = $none,
    Object? announcementImageUrl = $none,
    Object? summary = $none,
    bool? summaryIsGenerated,
    Object? aiSummary = $none,
    Object? saveCompat = $none,
    bool? hasDirectDownload,
    Object? bestDownload = $none,
    Object? plainDownload = $none,
    int? downloadCount,
    Object? forumUrl = $none,
    Object? discordUrl = $none,
    Object? nexusUrl = $none,
    bool? sourceIsPublic,
    bool? isWorkInProgress,
    Object? types = $none,
    Object? nicknames = $none,
    Object? usesAi = $none,
    Object? aiUses = $none,
    Object? lastReleaseDate = $none,
    Object? addedOn = $none,
    Object? threadLastPostOn = $none,
    Object? editedOn = $none,
    Object? requirements = $none,
    Object? partOfThreadTitle = $none,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (gameModId != $none) #gameModId: gameModId,
      if (name != null) #name: name,
      if (displayName != $none) #displayName: displayName,
      if (authors != null) #authors: authors,
      if (otherAuthorNames != null) #otherAuthorNames: otherAuthorNames,
      if (categories != null) #categories: categories,
      if (sources != null) #sources: sources,
      if (onModIndex != $none) #onModIndex: onModIndex,
      if (gameVersion != $none) #gameVersion: gameVersion,
      if (modVersion != $none) #modVersion: modVersion,
      if (imageUrl != $none) #imageUrl: imageUrl,
      if (announcementImageUrl != $none)
        #announcementImageUrl: announcementImageUrl,
      if (summary != $none) #summary: summary,
      if (summaryIsGenerated != null) #summaryIsGenerated: summaryIsGenerated,
      if (aiSummary != $none) #aiSummary: aiSummary,
      if (saveCompat != $none) #saveCompat: saveCompat,
      if (hasDirectDownload != null) #hasDirectDownload: hasDirectDownload,
      if (bestDownload != $none) #bestDownload: bestDownload,
      if (plainDownload != $none) #plainDownload: plainDownload,
      if (downloadCount != null) #downloadCount: downloadCount,
      if (forumUrl != $none) #forumUrl: forumUrl,
      if (discordUrl != $none) #discordUrl: discordUrl,
      if (nexusUrl != $none) #nexusUrl: nexusUrl,
      if (sourceIsPublic != null) #sourceIsPublic: sourceIsPublic,
      if (isWorkInProgress != null) #isWorkInProgress: isWorkInProgress,
      if (types != $none) #types: types,
      if (nicknames != $none) #nicknames: nicknames,
      if (usesAi != $none) #usesAi: usesAi,
      if (aiUses != $none) #aiUses: aiUses,
      if (lastReleaseDate != $none) #lastReleaseDate: lastReleaseDate,
      if (addedOn != $none) #addedOn: addedOn,
      if (threadLastPostOn != $none) #threadLastPostOn: threadLastPostOn,
      if (editedOn != $none) #editedOn: editedOn,
      if (requirements != $none) #requirements: requirements,
      if (partOfThreadTitle != $none) #partOfThreadTitle: partOfThreadTitle,
    }),
  );
  @override
  PublicMod $make(CopyWithData data) => PublicMod(
    id: data.get(#id, or: $value.id),
    gameModId: data.get(#gameModId, or: $value.gameModId),
    name: data.get(#name, or: $value.name),
    displayName: data.get(#displayName, or: $value.displayName),
    authors: data.get(#authors, or: $value.authors),
    otherAuthorNames: data.get(#otherAuthorNames, or: $value.otherAuthorNames),
    categories: data.get(#categories, or: $value.categories),
    sources: data.get(#sources, or: $value.sources),
    onModIndex: data.get(#onModIndex, or: $value.onModIndex),
    gameVersion: data.get(#gameVersion, or: $value.gameVersion),
    modVersion: data.get(#modVersion, or: $value.modVersion),
    imageUrl: data.get(#imageUrl, or: $value.imageUrl),
    announcementImageUrl: data.get(
      #announcementImageUrl,
      or: $value.announcementImageUrl,
    ),
    summary: data.get(#summary, or: $value.summary),
    summaryIsGenerated: data.get(
      #summaryIsGenerated,
      or: $value.summaryIsGenerated,
    ),
    aiSummary: data.get(#aiSummary, or: $value.aiSummary),
    saveCompat: data.get(#saveCompat, or: $value.saveCompat),
    hasDirectDownload: data.get(
      #hasDirectDownload,
      or: $value.hasDirectDownload,
    ),
    bestDownload: data.get(#bestDownload, or: $value.bestDownload),
    plainDownload: data.get(#plainDownload, or: $value.plainDownload),
    downloadCount: data.get(#downloadCount, or: $value.downloadCount),
    forumUrl: data.get(#forumUrl, or: $value.forumUrl),
    discordUrl: data.get(#discordUrl, or: $value.discordUrl),
    nexusUrl: data.get(#nexusUrl, or: $value.nexusUrl),
    sourceIsPublic: data.get(#sourceIsPublic, or: $value.sourceIsPublic),
    isWorkInProgress: data.get(#isWorkInProgress, or: $value.isWorkInProgress),
    types: data.get(#types, or: $value.types),
    nicknames: data.get(#nicknames, or: $value.nicknames),
    usesAi: data.get(#usesAi, or: $value.usesAi),
    aiUses: data.get(#aiUses, or: $value.aiUses),
    lastReleaseDate: data.get(#lastReleaseDate, or: $value.lastReleaseDate),
    addedOn: data.get(#addedOn, or: $value.addedOn),
    threadLastPostOn: data.get(#threadLastPostOn, or: $value.threadLastPostOn),
    editedOn: data.get(#editedOn, or: $value.editedOn),
    requirements: data.get(#requirements, or: $value.requirements),
    partOfThreadTitle: data.get(
      #partOfThreadTitle,
      or: $value.partOfThreadTitle,
    ),
  );

  @override
  PublicModCopyWith<$R2, PublicMod, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicModCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PublicSaveCompatMapper extends ClassMapperBase<PublicSaveCompat> {
  PublicSaveCompatMapper._();

  static PublicSaveCompatMapper? _instance;
  static PublicSaveCompatMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicSaveCompatMapper._());
      PublicSaveAnswerMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PublicSaveCompat';

  static PublicSaveAnswer? _$adding(PublicSaveCompat v) => v.adding;
  static const Field<PublicSaveCompat, PublicSaveAnswer> _f$adding = Field(
    'adding',
    _$adding,
    opt: true,
  );
  static PublicSaveAnswer? _$removing(PublicSaveCompat v) => v.removing;
  static const Field<PublicSaveCompat, PublicSaveAnswer> _f$removing = Field(
    'removing',
    _$removing,
    opt: true,
  );
  static PublicSaveAnswer? _$latestUpdateNote(PublicSaveCompat v) =>
      v.latestUpdateNote;
  static const Field<PublicSaveCompat, PublicSaveAnswer> _f$latestUpdateNote =
      Field('latestUpdateNote', _$latestUpdateNote, opt: true);

  @override
  final MappableFields<PublicSaveCompat> fields = const {
    #adding: _f$adding,
    #removing: _f$removing,
    #latestUpdateNote: _f$latestUpdateNote,
  };
  @override
  final bool ignoreNull = true;

  static PublicSaveCompat _instantiate(DecodingData data) {
    return PublicSaveCompat(
      adding: data.dec(_f$adding),
      removing: data.dec(_f$removing),
      latestUpdateNote: data.dec(_f$latestUpdateNote),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicSaveCompat fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicSaveCompat>(map);
  }

  static PublicSaveCompat fromJson(String json) {
    return ensureInitialized().decodeJson<PublicSaveCompat>(json);
  }
}

mixin PublicSaveCompatMappable {
  String toJson() {
    return PublicSaveCompatMapper.ensureInitialized()
        .encodeJson<PublicSaveCompat>(this as PublicSaveCompat);
  }

  Map<String, dynamic> toMap() {
    return PublicSaveCompatMapper.ensureInitialized()
        .encodeMap<PublicSaveCompat>(this as PublicSaveCompat);
  }

  PublicSaveCompatCopyWith<PublicSaveCompat, PublicSaveCompat, PublicSaveCompat>
  get copyWith =>
      _PublicSaveCompatCopyWithImpl<PublicSaveCompat, PublicSaveCompat>(
        this as PublicSaveCompat,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PublicSaveCompatMapper.ensureInitialized().stringifyValue(
      this as PublicSaveCompat,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicSaveCompatMapper.ensureInitialized().equalsValue(
      this as PublicSaveCompat,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicSaveCompatMapper.ensureInitialized().hashValue(
      this as PublicSaveCompat,
    );
  }
}

extension PublicSaveCompatValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PublicSaveCompat, $Out> {
  PublicSaveCompatCopyWith<$R, PublicSaveCompat, $Out>
  get $asPublicSaveCompat =>
      $base.as((v, t, t2) => _PublicSaveCompatCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PublicSaveCompatCopyWith<$R, $In extends PublicSaveCompat, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, PublicSaveAnswer>? get adding;
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, PublicSaveAnswer>?
  get removing;
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, PublicSaveAnswer>?
  get latestUpdateNote;
  $R call({
    PublicSaveAnswer? adding,
    PublicSaveAnswer? removing,
    PublicSaveAnswer? latestUpdateNote,
  });
  PublicSaveCompatCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PublicSaveCompatCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicSaveCompat, $Out>
    implements PublicSaveCompatCopyWith<$R, PublicSaveCompat, $Out> {
  _PublicSaveCompatCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicSaveCompat> $mapper =
      PublicSaveCompatMapper.ensureInitialized();
  @override
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, PublicSaveAnswer>?
  get adding => $value.adding?.copyWith.$chain((v) => call(adding: v));
  @override
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, PublicSaveAnswer>?
  get removing => $value.removing?.copyWith.$chain((v) => call(removing: v));
  @override
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, PublicSaveAnswer>?
  get latestUpdateNote => $value.latestUpdateNote?.copyWith.$chain(
    (v) => call(latestUpdateNote: v),
  );
  @override
  $R call({
    Object? adding = $none,
    Object? removing = $none,
    Object? latestUpdateNote = $none,
  }) => $apply(
    FieldCopyWithData({
      if (adding != $none) #adding: adding,
      if (removing != $none) #removing: removing,
      if (latestUpdateNote != $none) #latestUpdateNote: latestUpdateNote,
    }),
  );
  @override
  PublicSaveCompat $make(CopyWithData data) => PublicSaveCompat(
    adding: data.get(#adding, or: $value.adding),
    removing: data.get(#removing, or: $value.removing),
    latestUpdateNote: data.get(#latestUpdateNote, or: $value.latestUpdateNote),
  );

  @override
  PublicSaveCompatCopyWith<$R2, PublicSaveCompat, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicSaveCompatCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PublicSaveAnswerMapper extends ClassMapperBase<PublicSaveAnswer> {
  PublicSaveAnswerMapper._();

  static PublicSaveAnswerMapper? _instance;
  static PublicSaveAnswerMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicSaveAnswerMapper._());
      SaveAnswerMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PublicSaveAnswer';

  static String? _$quote(PublicSaveAnswer v) => v.quote;
  static const Field<PublicSaveAnswer, String> _f$quote = Field(
    'quote',
    _$quote,
    opt: true,
  );
  static SaveAnswer? _$answer(PublicSaveAnswer v) => v.answer;
  static const Field<PublicSaveAnswer, SaveAnswer> _f$answer = Field(
    'answer',
    _$answer,
    opt: true,
  );

  @override
  final MappableFields<PublicSaveAnswer> fields = const {
    #quote: _f$quote,
    #answer: _f$answer,
  };
  @override
  final bool ignoreNull = true;

  static PublicSaveAnswer _instantiate(DecodingData data) {
    return PublicSaveAnswer(
      quote: data.dec(_f$quote),
      answer: data.dec(_f$answer),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicSaveAnswer fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicSaveAnswer>(map);
  }

  static PublicSaveAnswer fromJson(String json) {
    return ensureInitialized().decodeJson<PublicSaveAnswer>(json);
  }
}

mixin PublicSaveAnswerMappable {
  String toJson() {
    return PublicSaveAnswerMapper.ensureInitialized()
        .encodeJson<PublicSaveAnswer>(this as PublicSaveAnswer);
  }

  Map<String, dynamic> toMap() {
    return PublicSaveAnswerMapper.ensureInitialized()
        .encodeMap<PublicSaveAnswer>(this as PublicSaveAnswer);
  }

  PublicSaveAnswerCopyWith<PublicSaveAnswer, PublicSaveAnswer, PublicSaveAnswer>
  get copyWith =>
      _PublicSaveAnswerCopyWithImpl<PublicSaveAnswer, PublicSaveAnswer>(
        this as PublicSaveAnswer,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PublicSaveAnswerMapper.ensureInitialized().stringifyValue(
      this as PublicSaveAnswer,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicSaveAnswerMapper.ensureInitialized().equalsValue(
      this as PublicSaveAnswer,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicSaveAnswerMapper.ensureInitialized().hashValue(
      this as PublicSaveAnswer,
    );
  }
}

extension PublicSaveAnswerValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PublicSaveAnswer, $Out> {
  PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, $Out>
  get $asPublicSaveAnswer =>
      $base.as((v, t, t2) => _PublicSaveAnswerCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PublicSaveAnswerCopyWith<$R, $In extends PublicSaveAnswer, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? quote, SaveAnswer? answer});
  PublicSaveAnswerCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PublicSaveAnswerCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicSaveAnswer, $Out>
    implements PublicSaveAnswerCopyWith<$R, PublicSaveAnswer, $Out> {
  _PublicSaveAnswerCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicSaveAnswer> $mapper =
      PublicSaveAnswerMapper.ensureInitialized();
  @override
  $R call({Object? quote = $none, Object? answer = $none}) => $apply(
    FieldCopyWithData({
      if (quote != $none) #quote: quote,
      if (answer != $none) #answer: answer,
    }),
  );
  @override
  PublicSaveAnswer $make(CopyWithData data) => PublicSaveAnswer(
    quote: data.get(#quote, or: $value.quote),
    answer: data.get(#answer, or: $value.answer),
  );

  @override
  PublicSaveAnswerCopyWith<$R2, PublicSaveAnswer, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicSaveAnswerCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PublicBestDownloadMapper extends ClassMapperBase<PublicBestDownload> {
  PublicBestDownloadMapper._();

  static PublicBestDownloadMapper? _instance;
  static PublicBestDownloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicBestDownloadMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'PublicBestDownload';

  static String _$url(PublicBestDownload v) => v.url;
  static const Field<PublicBestDownload, String> _f$url = Field('url', _$url);
  static String _$type(PublicBestDownload v) => v.type;
  static const Field<PublicBestDownload, String> _f$type = Field(
    'type',
    _$type,
    opt: true,
    def: 'direct',
  );
  static bool _$needsAnotherStep(PublicBestDownload v) => v.needsAnotherStep;
  static const Field<PublicBestDownload, bool> _f$needsAnotherStep = Field(
    'needsAnotherStep',
    _$needsAnotherStep,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<PublicBestDownload> fields = const {
    #url: _f$url,
    #type: _f$type,
    #needsAnotherStep: _f$needsAnotherStep,
  };
  @override
  final bool ignoreNull = true;

  static PublicBestDownload _instantiate(DecodingData data) {
    return PublicBestDownload(
      url: data.dec(_f$url),
      type: data.dec(_f$type),
      needsAnotherStep: data.dec(_f$needsAnotherStep),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicBestDownload fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicBestDownload>(map);
  }

  static PublicBestDownload fromJson(String json) {
    return ensureInitialized().decodeJson<PublicBestDownload>(json);
  }
}

mixin PublicBestDownloadMappable {
  String toJson() {
    return PublicBestDownloadMapper.ensureInitialized()
        .encodeJson<PublicBestDownload>(this as PublicBestDownload);
  }

  Map<String, dynamic> toMap() {
    return PublicBestDownloadMapper.ensureInitialized()
        .encodeMap<PublicBestDownload>(this as PublicBestDownload);
  }

  PublicBestDownloadCopyWith<
    PublicBestDownload,
    PublicBestDownload,
    PublicBestDownload
  >
  get copyWith =>
      _PublicBestDownloadCopyWithImpl<PublicBestDownload, PublicBestDownload>(
        this as PublicBestDownload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PublicBestDownloadMapper.ensureInitialized().stringifyValue(
      this as PublicBestDownload,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicBestDownloadMapper.ensureInitialized().equalsValue(
      this as PublicBestDownload,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicBestDownloadMapper.ensureInitialized().hashValue(
      this as PublicBestDownload,
    );
  }
}

extension PublicBestDownloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PublicBestDownload, $Out> {
  PublicBestDownloadCopyWith<$R, PublicBestDownload, $Out>
  get $asPublicBestDownload => $base.as(
    (v, t, t2) => _PublicBestDownloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PublicBestDownloadCopyWith<
  $R,
  $In extends PublicBestDownload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? url, String? type, bool? needsAnotherStep});
  PublicBestDownloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PublicBestDownloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicBestDownload, $Out>
    implements PublicBestDownloadCopyWith<$R, PublicBestDownload, $Out> {
  _PublicBestDownloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicBestDownload> $mapper =
      PublicBestDownloadMapper.ensureInitialized();
  @override
  $R call({String? url, String? type, bool? needsAnotherStep}) => $apply(
    FieldCopyWithData({
      if (url != null) #url: url,
      if (type != null) #type: type,
      if (needsAnotherStep != null) #needsAnotherStep: needsAnotherStep,
    }),
  );
  @override
  PublicBestDownload $make(CopyWithData data) => PublicBestDownload(
    url: data.get(#url, or: $value.url),
    type: data.get(#type, or: $value.type),
    needsAnotherStep: data.get(#needsAnotherStep, or: $value.needsAnotherStep),
  );

  @override
  PublicBestDownloadCopyWith<$R2, PublicBestDownload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicBestDownloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PublicRequirementsMapper extends ClassMapperBase<PublicRequirements> {
  PublicRequirementsMapper._();

  static PublicRequirementsMapper? _instance;
  static PublicRequirementsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicRequirementsMapper._());
      PublicNeededModMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PublicRequirements';

  static List<PublicNeededMod>? _$required(PublicRequirements v) => v.required;
  static const Field<PublicRequirements, List<PublicNeededMod>> _f$required =
      Field('required', _$required, opt: true);
  static List<PublicNeededMod>? _$optional(PublicRequirements v) => v.optional;
  static const Field<PublicRequirements, List<PublicNeededMod>> _f$optional =
      Field('optional', _$optional, opt: true);

  @override
  final MappableFields<PublicRequirements> fields = const {
    #required: _f$required,
    #optional: _f$optional,
  };
  @override
  final bool ignoreNull = true;

  static PublicRequirements _instantiate(DecodingData data) {
    return PublicRequirements(
      required: data.dec(_f$required),
      optional: data.dec(_f$optional),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicRequirements fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicRequirements>(map);
  }

  static PublicRequirements fromJson(String json) {
    return ensureInitialized().decodeJson<PublicRequirements>(json);
  }
}

mixin PublicRequirementsMappable {
  String toJson() {
    return PublicRequirementsMapper.ensureInitialized()
        .encodeJson<PublicRequirements>(this as PublicRequirements);
  }

  Map<String, dynamic> toMap() {
    return PublicRequirementsMapper.ensureInitialized()
        .encodeMap<PublicRequirements>(this as PublicRequirements);
  }

  PublicRequirementsCopyWith<
    PublicRequirements,
    PublicRequirements,
    PublicRequirements
  >
  get copyWith =>
      _PublicRequirementsCopyWithImpl<PublicRequirements, PublicRequirements>(
        this as PublicRequirements,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PublicRequirementsMapper.ensureInitialized().stringifyValue(
      this as PublicRequirements,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicRequirementsMapper.ensureInitialized().equalsValue(
      this as PublicRequirements,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicRequirementsMapper.ensureInitialized().hashValue(
      this as PublicRequirements,
    );
  }
}

extension PublicRequirementsValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PublicRequirements, $Out> {
  PublicRequirementsCopyWith<$R, PublicRequirements, $Out>
  get $asPublicRequirements => $base.as(
    (v, t, t2) => _PublicRequirementsCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PublicRequirementsCopyWith<
  $R,
  $In extends PublicRequirements,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    PublicNeededMod,
    PublicNeededModCopyWith<$R, PublicNeededMod, PublicNeededMod>
  >?
  get required;
  ListCopyWith<
    $R,
    PublicNeededMod,
    PublicNeededModCopyWith<$R, PublicNeededMod, PublicNeededMod>
  >?
  get optional;
  $R call({List<PublicNeededMod>? required, List<PublicNeededMod>? optional});
  PublicRequirementsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PublicRequirementsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicRequirements, $Out>
    implements PublicRequirementsCopyWith<$R, PublicRequirements, $Out> {
  _PublicRequirementsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicRequirements> $mapper =
      PublicRequirementsMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    PublicNeededMod,
    PublicNeededModCopyWith<$R, PublicNeededMod, PublicNeededMod>
  >?
  get required => $value.required != null
      ? ListCopyWith(
          $value.required!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(required: v),
        )
      : null;
  @override
  ListCopyWith<
    $R,
    PublicNeededMod,
    PublicNeededModCopyWith<$R, PublicNeededMod, PublicNeededMod>
  >?
  get optional => $value.optional != null
      ? ListCopyWith(
          $value.optional!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(optional: v),
        )
      : null;
  @override
  $R call({Object? required = $none, Object? optional = $none}) => $apply(
    FieldCopyWithData({
      if (required != $none) #required: required,
      if (optional != $none) #optional: optional,
    }),
  );
  @override
  PublicRequirements $make(CopyWithData data) => PublicRequirements(
    required: data.get(#required, or: $value.required),
    optional: data.get(#optional, or: $value.optional),
  );

  @override
  PublicRequirementsCopyWith<$R2, PublicRequirements, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicRequirementsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PublicNeededModMapper extends ClassMapperBase<PublicNeededMod> {
  PublicNeededModMapper._();

  static PublicNeededModMapper? _instance;
  static PublicNeededModMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PublicNeededModMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'PublicNeededMod';

  static String _$name(PublicNeededMod v) => v.name;
  static const Field<PublicNeededMod, String> _f$name = Field('name', _$name);
  static String? _$id(PublicNeededMod v) => v.id;
  static const Field<PublicNeededMod, String> _f$id = Field(
    'id',
    _$id,
    opt: true,
  );
  static String? _$via(PublicNeededMod v) => v.via;
  static const Field<PublicNeededMod, String> _f$via = Field(
    'via',
    _$via,
    opt: true,
  );
  static int? _$oneOf(PublicNeededMod v) => v.oneOf;
  static const Field<PublicNeededMod, int> _f$oneOf = Field(
    'oneOf',
    _$oneOf,
    opt: true,
  );

  @override
  final MappableFields<PublicNeededMod> fields = const {
    #name: _f$name,
    #id: _f$id,
    #via: _f$via,
    #oneOf: _f$oneOf,
  };
  @override
  final bool ignoreNull = true;

  static PublicNeededMod _instantiate(DecodingData data) {
    return PublicNeededMod(
      name: data.dec(_f$name),
      id: data.dec(_f$id),
      via: data.dec(_f$via),
      oneOf: data.dec(_f$oneOf),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PublicNeededMod fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PublicNeededMod>(map);
  }

  static PublicNeededMod fromJson(String json) {
    return ensureInitialized().decodeJson<PublicNeededMod>(json);
  }
}

mixin PublicNeededModMappable {
  String toJson() {
    return PublicNeededModMapper.ensureInitialized()
        .encodeJson<PublicNeededMod>(this as PublicNeededMod);
  }

  Map<String, dynamic> toMap() {
    return PublicNeededModMapper.ensureInitialized().encodeMap<PublicNeededMod>(
      this as PublicNeededMod,
    );
  }

  PublicNeededModCopyWith<PublicNeededMod, PublicNeededMod, PublicNeededMod>
  get copyWith =>
      _PublicNeededModCopyWithImpl<PublicNeededMod, PublicNeededMod>(
        this as PublicNeededMod,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PublicNeededModMapper.ensureInitialized().stringifyValue(
      this as PublicNeededMod,
    );
  }

  @override
  bool operator ==(Object other) {
    return PublicNeededModMapper.ensureInitialized().equalsValue(
      this as PublicNeededMod,
      other,
    );
  }

  @override
  int get hashCode {
    return PublicNeededModMapper.ensureInitialized().hashValue(
      this as PublicNeededMod,
    );
  }
}

extension PublicNeededModValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PublicNeededMod, $Out> {
  PublicNeededModCopyWith<$R, PublicNeededMod, $Out> get $asPublicNeededMod =>
      $base.as((v, t, t2) => _PublicNeededModCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PublicNeededModCopyWith<$R, $In extends PublicNeededMod, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? name, String? id, String? via, int? oneOf});
  PublicNeededModCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PublicNeededModCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PublicNeededMod, $Out>
    implements PublicNeededModCopyWith<$R, PublicNeededMod, $Out> {
  _PublicNeededModCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PublicNeededMod> $mapper =
      PublicNeededModMapper.ensureInitialized();
  @override
  $R call({
    String? name,
    Object? id = $none,
    Object? via = $none,
    Object? oneOf = $none,
  }) => $apply(
    FieldCopyWithData({
      if (name != null) #name: name,
      if (id != $none) #id: id,
      if (via != $none) #via: via,
      if (oneOf != $none) #oneOf: oneOf,
    }),
  );
  @override
  PublicNeededMod $make(CopyWithData data) => PublicNeededMod(
    name: data.get(#name, or: $value.name),
    id: data.get(#id, or: $value.id),
    via: data.get(#via, or: $value.via),
    oneOf: data.get(#oneOf, or: $value.oneOf),
  );

  @override
  PublicNeededModCopyWith<$R2, PublicNeededMod, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PublicNeededModCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

