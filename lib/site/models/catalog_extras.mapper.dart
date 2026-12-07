// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'catalog_extras.dart';

class CatalogExtrasMapper extends ClassMapperBase<CatalogExtras> {
  CatalogExtrasMapper._();

  static CatalogExtrasMapper? _instance;
  static CatalogExtrasMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CatalogExtrasMapper._());
      CatalogExtrasModMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CatalogExtras';

  static int _$schemaVersion(CatalogExtras v) => v.schemaVersion;
  static const Field<CatalogExtras, int> _f$schemaVersion = Field(
    'schemaVersion',
    _$schemaVersion,
    opt: true,
    def: CatalogExtras.currentSchemaVersion,
  );
  static DateTime _$generatedAt(CatalogExtras v) => v.generatedAt;
  static const Field<CatalogExtras, DateTime> _f$generatedAt = Field(
    'generatedAt',
    _$generatedAt,
  );
  static Map<String, CatalogExtrasMod> _$mods(CatalogExtras v) => v.mods;
  static const Field<CatalogExtras, Map<String, CatalogExtrasMod>> _f$mods =
      Field('mods', _$mods, opt: true, def: const {});

  @override
  final MappableFields<CatalogExtras> fields = const {
    #schemaVersion: _f$schemaVersion,
    #generatedAt: _f$generatedAt,
    #mods: _f$mods,
  };
  @override
  final bool ignoreNull = true;

  static CatalogExtras _instantiate(DecodingData data) {
    return CatalogExtras(
      schemaVersion: data.dec(_f$schemaVersion),
      generatedAt: data.dec(_f$generatedAt),
      mods: data.dec(_f$mods),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CatalogExtras fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CatalogExtras>(map);
  }

  static CatalogExtras fromJson(String json) {
    return ensureInitialized().decodeJson<CatalogExtras>(json);
  }
}

mixin CatalogExtrasMappable {
  String toJson() {
    return CatalogExtrasMapper.ensureInitialized().encodeJson<CatalogExtras>(
      this as CatalogExtras,
    );
  }

  Map<String, dynamic> toMap() {
    return CatalogExtrasMapper.ensureInitialized().encodeMap<CatalogExtras>(
      this as CatalogExtras,
    );
  }

  CatalogExtrasCopyWith<CatalogExtras, CatalogExtras, CatalogExtras>
  get copyWith => _CatalogExtrasCopyWithImpl<CatalogExtras, CatalogExtras>(
    this as CatalogExtras,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return CatalogExtrasMapper.ensureInitialized().stringifyValue(
      this as CatalogExtras,
    );
  }

  @override
  bool operator ==(Object other) {
    return CatalogExtrasMapper.ensureInitialized().equalsValue(
      this as CatalogExtras,
      other,
    );
  }

  @override
  int get hashCode {
    return CatalogExtrasMapper.ensureInitialized().hashValue(
      this as CatalogExtras,
    );
  }
}

extension CatalogExtrasValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CatalogExtras, $Out> {
  CatalogExtrasCopyWith<$R, CatalogExtras, $Out> get $asCatalogExtras =>
      $base.as((v, t, t2) => _CatalogExtrasCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CatalogExtrasCopyWith<$R, $In extends CatalogExtras, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<
    $R,
    String,
    CatalogExtrasMod,
    CatalogExtrasModCopyWith<$R, CatalogExtrasMod, CatalogExtrasMod>
  >
  get mods;
  $R call({
    int? schemaVersion,
    DateTime? generatedAt,
    Map<String, CatalogExtrasMod>? mods,
  });
  CatalogExtrasCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _CatalogExtrasCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CatalogExtras, $Out>
    implements CatalogExtrasCopyWith<$R, CatalogExtras, $Out> {
  _CatalogExtrasCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CatalogExtras> $mapper =
      CatalogExtrasMapper.ensureInitialized();
  @override
  MapCopyWith<
    $R,
    String,
    CatalogExtrasMod,
    CatalogExtrasModCopyWith<$R, CatalogExtrasMod, CatalogExtrasMod>
  >
  get mods => MapCopyWith(
    $value.mods,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(mods: v),
  );
  @override
  $R call({
    int? schemaVersion,
    DateTime? generatedAt,
    Map<String, CatalogExtrasMod>? mods,
  }) => $apply(
    FieldCopyWithData({
      if (schemaVersion != null) #schemaVersion: schemaVersion,
      if (generatedAt != null) #generatedAt: generatedAt,
      if (mods != null) #mods: mods,
    }),
  );
  @override
  CatalogExtras $make(CopyWithData data) => CatalogExtras(
    schemaVersion: data.get(#schemaVersion, or: $value.schemaVersion),
    generatedAt: data.get(#generatedAt, or: $value.generatedAt),
    mods: data.get(#mods, or: $value.mods),
  );

  @override
  CatalogExtrasCopyWith<$R2, CatalogExtras, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CatalogExtrasCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class CatalogExtrasModMapper extends ClassMapperBase<CatalogExtrasMod> {
  CatalogExtrasModMapper._();

  static CatalogExtrasModMapper? _instance;
  static CatalogExtrasModMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CatalogExtrasModMapper._());
      ModReleaseMapper.ensureInitialized();
      PublicRequirementsMapper.ensureInitialized();
      PublicConflictMapper.ensureInitialized();
      PublicSaveCompatMapper.ensureInitialized();
      LlmAiUseMapper.ensureInitialized();
      PublicSameNameModMapper.ensureInitialized();
      PublicImageMapper.ensureInitialized();
      CatalogModFileMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CatalogExtrasMod';

  static String? _$displayName(CatalogExtrasMod v) => v.displayName;
  static const Field<CatalogExtrasMod, String> _f$displayName = Field(
    'displayName',
    _$displayName,
    opt: true,
  );
  static String? _$summary(CatalogExtrasMod v) => v.summary;
  static const Field<CatalogExtrasMod, String> _f$summary = Field(
    'summary',
    _$summary,
    opt: true,
  );
  static List<String>? _$categories(CatalogExtrasMod v) => v.categories;
  static const Field<CatalogExtrasMod, List<String>> _f$categories = Field(
    'categories',
    _$categories,
    opt: true,
  );
  static List<String>? _$rawCategories(CatalogExtrasMod v) => v.rawCategories;
  static const Field<CatalogExtrasMod, List<String>> _f$rawCategories = Field(
    'rawCategories',
    _$rawCategories,
    opt: true,
  );
  static Map<String, List<String>>? _$otherAuthorNames(CatalogExtrasMod v) =>
      v.otherAuthorNames;
  static const Field<CatalogExtrasMod, Map<String, List<String>>>
  _f$otherAuthorNames = Field(
    'otherAuthorNames',
    _$otherAuthorNames,
    opt: true,
  );
  static String? _$addedOn(CatalogExtrasMod v) => v.addedOn;
  static const Field<CatalogExtrasMod, String> _f$addedOn = Field(
    'addedOn',
    _$addedOn,
    opt: true,
  );
  static String? _$editedOn(CatalogExtrasMod v) => v.editedOn;
  static const Field<CatalogExtrasMod, String> _f$editedOn = Field(
    'editedOn',
    _$editedOn,
    opt: true,
  );
  static DateTime? _$lastReleaseDate(CatalogExtrasMod v) => v.lastReleaseDate;
  static const Field<CatalogExtrasMod, DateTime> _f$lastReleaseDate = Field(
    'lastReleaseDate',
    _$lastReleaseDate,
    opt: true,
  );
  static List<ModRelease>? _$releases(CatalogExtrasMod v) => v.releases;
  static const Field<CatalogExtrasMod, List<ModRelease>> _f$releases = Field(
    'releases',
    _$releases,
    opt: true,
  );
  static PublicRequirements? _$requirements(CatalogExtrasMod v) =>
      v.requirements;
  static const Field<CatalogExtrasMod, PublicRequirements> _f$requirements =
      Field('requirements', _$requirements, opt: true);
  static List<PublicConflict>? _$conflicts(CatalogExtrasMod v) => v.conflicts;
  static const Field<CatalogExtrasMod, List<PublicConflict>> _f$conflicts =
      Field('conflicts', _$conflicts, opt: true);
  static List<String>? _$types(CatalogExtrasMod v) => v.types;
  static const Field<CatalogExtrasMod, List<String>> _f$types = Field(
    'types',
    _$types,
    opt: true,
  );
  static PublicSaveCompat? _$saveCompat(CatalogExtrasMod v) => v.saveCompat;
  static const Field<CatalogExtrasMod, PublicSaveCompat> _f$saveCompat = Field(
    'saveCompat',
    _$saveCompat,
    opt: true,
  );
  static LlmAiUse? _$aiUse(CatalogExtrasMod v) => v.aiUse;
  static const Field<CatalogExtrasMod, LlmAiUse> _f$aiUse = Field(
    'aiUse',
    _$aiUse,
    opt: true,
  );
  static List<PublicSameNameMod>? _$sameNameMods(CatalogExtrasMod v) =>
      v.sameNameMods;
  static const Field<CatalogExtrasMod, List<PublicSameNameMod>>
  _f$sameNameMods = Field('sameNameMods', _$sameNameMods, opt: true);
  static List<PublicImage>? _$gallery(CatalogExtrasMod v) => v.gallery;
  static const Field<CatalogExtrasMod, List<PublicImage>> _f$gallery = Field(
    'gallery',
    _$gallery,
    opt: true,
  );
  static CatalogModFile? _$modFile(CatalogExtrasMod v) => v.modFile;
  static const Field<CatalogExtrasMod, CatalogModFile> _f$modFile = Field(
    'modFile',
    _$modFile,
    opt: true,
  );

  @override
  final MappableFields<CatalogExtrasMod> fields = const {
    #displayName: _f$displayName,
    #summary: _f$summary,
    #categories: _f$categories,
    #rawCategories: _f$rawCategories,
    #otherAuthorNames: _f$otherAuthorNames,
    #addedOn: _f$addedOn,
    #editedOn: _f$editedOn,
    #lastReleaseDate: _f$lastReleaseDate,
    #releases: _f$releases,
    #requirements: _f$requirements,
    #conflicts: _f$conflicts,
    #types: _f$types,
    #saveCompat: _f$saveCompat,
    #aiUse: _f$aiUse,
    #sameNameMods: _f$sameNameMods,
    #gallery: _f$gallery,
    #modFile: _f$modFile,
  };
  @override
  final bool ignoreNull = true;

  static CatalogExtrasMod _instantiate(DecodingData data) {
    return CatalogExtrasMod(
      displayName: data.dec(_f$displayName),
      summary: data.dec(_f$summary),
      categories: data.dec(_f$categories),
      rawCategories: data.dec(_f$rawCategories),
      otherAuthorNames: data.dec(_f$otherAuthorNames),
      addedOn: data.dec(_f$addedOn),
      editedOn: data.dec(_f$editedOn),
      lastReleaseDate: data.dec(_f$lastReleaseDate),
      releases: data.dec(_f$releases),
      requirements: data.dec(_f$requirements),
      conflicts: data.dec(_f$conflicts),
      types: data.dec(_f$types),
      saveCompat: data.dec(_f$saveCompat),
      aiUse: data.dec(_f$aiUse),
      sameNameMods: data.dec(_f$sameNameMods),
      gallery: data.dec(_f$gallery),
      modFile: data.dec(_f$modFile),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CatalogExtrasMod fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CatalogExtrasMod>(map);
  }

  static CatalogExtrasMod fromJson(String json) {
    return ensureInitialized().decodeJson<CatalogExtrasMod>(json);
  }
}

mixin CatalogExtrasModMappable {
  String toJson() {
    return CatalogExtrasModMapper.ensureInitialized()
        .encodeJson<CatalogExtrasMod>(this as CatalogExtrasMod);
  }

  Map<String, dynamic> toMap() {
    return CatalogExtrasModMapper.ensureInitialized()
        .encodeMap<CatalogExtrasMod>(this as CatalogExtrasMod);
  }

  CatalogExtrasModCopyWith<CatalogExtrasMod, CatalogExtrasMod, CatalogExtrasMod>
  get copyWith =>
      _CatalogExtrasModCopyWithImpl<CatalogExtrasMod, CatalogExtrasMod>(
        this as CatalogExtrasMod,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return CatalogExtrasModMapper.ensureInitialized().stringifyValue(
      this as CatalogExtrasMod,
    );
  }

  @override
  bool operator ==(Object other) {
    return CatalogExtrasModMapper.ensureInitialized().equalsValue(
      this as CatalogExtrasMod,
      other,
    );
  }

  @override
  int get hashCode {
    return CatalogExtrasModMapper.ensureInitialized().hashValue(
      this as CatalogExtrasMod,
    );
  }
}

extension CatalogExtrasModValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CatalogExtrasMod, $Out> {
  CatalogExtrasModCopyWith<$R, CatalogExtrasMod, $Out>
  get $asCatalogExtrasMod =>
      $base.as((v, t, t2) => _CatalogExtrasModCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CatalogExtrasModCopyWith<$R, $In extends CatalogExtrasMod, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get categories;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>?
  get rawCategories;
  MapCopyWith<
    $R,
    String,
    List<String>,
    ObjectCopyWith<$R, List<String>, List<String>>
  >?
  get otherAuthorNames;
  ListCopyWith<$R, ModRelease, ModReleaseCopyWith<$R, ModRelease, ModRelease>>?
  get releases;
  PublicRequirementsCopyWith<$R, PublicRequirements, PublicRequirements>?
  get requirements;
  ListCopyWith<
    $R,
    PublicConflict,
    PublicConflictCopyWith<$R, PublicConflict, PublicConflict>
  >?
  get conflicts;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get types;
  PublicSaveCompatCopyWith<$R, PublicSaveCompat, PublicSaveCompat>?
  get saveCompat;
  LlmAiUseCopyWith<$R, LlmAiUse, LlmAiUse>? get aiUse;
  ListCopyWith<
    $R,
    PublicSameNameMod,
    PublicSameNameModCopyWith<$R, PublicSameNameMod, PublicSameNameMod>
  >?
  get sameNameMods;
  ListCopyWith<
    $R,
    PublicImage,
    PublicImageCopyWith<$R, PublicImage, PublicImage>
  >?
  get gallery;
  CatalogModFileCopyWith<$R, CatalogModFile, CatalogModFile>? get modFile;
  $R call({
    String? displayName,
    String? summary,
    List<String>? categories,
    List<String>? rawCategories,
    Map<String, List<String>>? otherAuthorNames,
    String? addedOn,
    String? editedOn,
    DateTime? lastReleaseDate,
    List<ModRelease>? releases,
    PublicRequirements? requirements,
    List<PublicConflict>? conflicts,
    List<String>? types,
    PublicSaveCompat? saveCompat,
    LlmAiUse? aiUse,
    List<PublicSameNameMod>? sameNameMods,
    List<PublicImage>? gallery,
    CatalogModFile? modFile,
  });
  CatalogExtrasModCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CatalogExtrasModCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CatalogExtrasMod, $Out>
    implements CatalogExtrasModCopyWith<$R, CatalogExtrasMod, $Out> {
  _CatalogExtrasModCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CatalogExtrasMod> $mapper =
      CatalogExtrasModMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>?
  get categories => $value.categories != null
      ? ListCopyWith(
          $value.categories!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(categories: v),
        )
      : null;
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>?
  get rawCategories => $value.rawCategories != null
      ? ListCopyWith(
          $value.rawCategories!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(rawCategories: v),
        )
      : null;
  @override
  MapCopyWith<
    $R,
    String,
    List<String>,
    ObjectCopyWith<$R, List<String>, List<String>>
  >?
  get otherAuthorNames => $value.otherAuthorNames != null
      ? MapCopyWith(
          $value.otherAuthorNames!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(otherAuthorNames: v),
        )
      : null;
  @override
  ListCopyWith<$R, ModRelease, ModReleaseCopyWith<$R, ModRelease, ModRelease>>?
  get releases => $value.releases != null
      ? ListCopyWith(
          $value.releases!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(releases: v),
        )
      : null;
  @override
  PublicRequirementsCopyWith<$R, PublicRequirements, PublicRequirements>?
  get requirements =>
      $value.requirements?.copyWith.$chain((v) => call(requirements: v));
  @override
  ListCopyWith<
    $R,
    PublicConflict,
    PublicConflictCopyWith<$R, PublicConflict, PublicConflict>
  >?
  get conflicts => $value.conflicts != null
      ? ListCopyWith(
          $value.conflicts!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(conflicts: v),
        )
      : null;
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
  PublicSaveCompatCopyWith<$R, PublicSaveCompat, PublicSaveCompat>?
  get saveCompat =>
      $value.saveCompat?.copyWith.$chain((v) => call(saveCompat: v));
  @override
  LlmAiUseCopyWith<$R, LlmAiUse, LlmAiUse>? get aiUse =>
      $value.aiUse?.copyWith.$chain((v) => call(aiUse: v));
  @override
  ListCopyWith<
    $R,
    PublicSameNameMod,
    PublicSameNameModCopyWith<$R, PublicSameNameMod, PublicSameNameMod>
  >?
  get sameNameMods => $value.sameNameMods != null
      ? ListCopyWith(
          $value.sameNameMods!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(sameNameMods: v),
        )
      : null;
  @override
  ListCopyWith<
    $R,
    PublicImage,
    PublicImageCopyWith<$R, PublicImage, PublicImage>
  >?
  get gallery => $value.gallery != null
      ? ListCopyWith(
          $value.gallery!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(gallery: v),
        )
      : null;
  @override
  CatalogModFileCopyWith<$R, CatalogModFile, CatalogModFile>? get modFile =>
      $value.modFile?.copyWith.$chain((v) => call(modFile: v));
  @override
  $R call({
    Object? displayName = $none,
    Object? summary = $none,
    Object? categories = $none,
    Object? rawCategories = $none,
    Object? otherAuthorNames = $none,
    Object? addedOn = $none,
    Object? editedOn = $none,
    Object? lastReleaseDate = $none,
    Object? releases = $none,
    Object? requirements = $none,
    Object? conflicts = $none,
    Object? types = $none,
    Object? saveCompat = $none,
    Object? aiUse = $none,
    Object? sameNameMods = $none,
    Object? gallery = $none,
    Object? modFile = $none,
  }) => $apply(
    FieldCopyWithData({
      if (displayName != $none) #displayName: displayName,
      if (summary != $none) #summary: summary,
      if (categories != $none) #categories: categories,
      if (rawCategories != $none) #rawCategories: rawCategories,
      if (otherAuthorNames != $none) #otherAuthorNames: otherAuthorNames,
      if (addedOn != $none) #addedOn: addedOn,
      if (editedOn != $none) #editedOn: editedOn,
      if (lastReleaseDate != $none) #lastReleaseDate: lastReleaseDate,
      if (releases != $none) #releases: releases,
      if (requirements != $none) #requirements: requirements,
      if (conflicts != $none) #conflicts: conflicts,
      if (types != $none) #types: types,
      if (saveCompat != $none) #saveCompat: saveCompat,
      if (aiUse != $none) #aiUse: aiUse,
      if (sameNameMods != $none) #sameNameMods: sameNameMods,
      if (gallery != $none) #gallery: gallery,
      if (modFile != $none) #modFile: modFile,
    }),
  );
  @override
  CatalogExtrasMod $make(CopyWithData data) => CatalogExtrasMod(
    displayName: data.get(#displayName, or: $value.displayName),
    summary: data.get(#summary, or: $value.summary),
    categories: data.get(#categories, or: $value.categories),
    rawCategories: data.get(#rawCategories, or: $value.rawCategories),
    otherAuthorNames: data.get(#otherAuthorNames, or: $value.otherAuthorNames),
    addedOn: data.get(#addedOn, or: $value.addedOn),
    editedOn: data.get(#editedOn, or: $value.editedOn),
    lastReleaseDate: data.get(#lastReleaseDate, or: $value.lastReleaseDate),
    releases: data.get(#releases, or: $value.releases),
    requirements: data.get(#requirements, or: $value.requirements),
    conflicts: data.get(#conflicts, or: $value.conflicts),
    types: data.get(#types, or: $value.types),
    saveCompat: data.get(#saveCompat, or: $value.saveCompat),
    aiUse: data.get(#aiUse, or: $value.aiUse),
    sameNameMods: data.get(#sameNameMods, or: $value.sameNameMods),
    gallery: data.get(#gallery, or: $value.gallery),
    modFile: data.get(#modFile, or: $value.modFile),
  );

  @override
  CatalogExtrasModCopyWith<$R2, CatalogExtrasMod, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CatalogExtrasModCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class CatalogModFileMapper extends ClassMapperBase<CatalogModFile> {
  CatalogModFileMapper._();

  static CatalogModFileMapper? _instance;
  static CatalogModFileMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CatalogModFileMapper._());
      CatalogModFileDependencyMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CatalogModFile';

  static String _$gameModId(CatalogModFile v) => v.gameModId;
  static const Field<CatalogModFile, String> _f$gameModId = Field(
    'gameModId',
    _$gameModId,
  );
  static String? _$version(CatalogModFile v) => v.version;
  static const Field<CatalogModFile, String> _f$version = Field(
    'version',
    _$version,
    opt: true,
  );
  static String? _$gameVersion(CatalogModFile v) => v.gameVersion;
  static const Field<CatalogModFile, String> _f$gameVersion = Field(
    'gameVersion',
    _$gameVersion,
    opt: true,
  );
  static List<CatalogModFileDependency>? _$dependencies(CatalogModFile v) =>
      v.dependencies;
  static const Field<CatalogModFile, List<CatalogModFileDependency>>
  _f$dependencies = Field('dependencies', _$dependencies, opt: true);
  static String? _$versionFileUrl(CatalogModFile v) => v.versionFileUrl;
  static const Field<CatalogModFile, String> _f$versionFileUrl = Field(
    'versionFileUrl',
    _$versionFileUrl,
    opt: true,
  );

  @override
  final MappableFields<CatalogModFile> fields = const {
    #gameModId: _f$gameModId,
    #version: _f$version,
    #gameVersion: _f$gameVersion,
    #dependencies: _f$dependencies,
    #versionFileUrl: _f$versionFileUrl,
  };
  @override
  final bool ignoreNull = true;

  static CatalogModFile _instantiate(DecodingData data) {
    return CatalogModFile(
      gameModId: data.dec(_f$gameModId),
      version: data.dec(_f$version),
      gameVersion: data.dec(_f$gameVersion),
      dependencies: data.dec(_f$dependencies),
      versionFileUrl: data.dec(_f$versionFileUrl),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CatalogModFile fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CatalogModFile>(map);
  }

  static CatalogModFile fromJson(String json) {
    return ensureInitialized().decodeJson<CatalogModFile>(json);
  }
}

mixin CatalogModFileMappable {
  String toJson() {
    return CatalogModFileMapper.ensureInitialized().encodeJson<CatalogModFile>(
      this as CatalogModFile,
    );
  }

  Map<String, dynamic> toMap() {
    return CatalogModFileMapper.ensureInitialized().encodeMap<CatalogModFile>(
      this as CatalogModFile,
    );
  }

  CatalogModFileCopyWith<CatalogModFile, CatalogModFile, CatalogModFile>
  get copyWith => _CatalogModFileCopyWithImpl<CatalogModFile, CatalogModFile>(
    this as CatalogModFile,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return CatalogModFileMapper.ensureInitialized().stringifyValue(
      this as CatalogModFile,
    );
  }

  @override
  bool operator ==(Object other) {
    return CatalogModFileMapper.ensureInitialized().equalsValue(
      this as CatalogModFile,
      other,
    );
  }

  @override
  int get hashCode {
    return CatalogModFileMapper.ensureInitialized().hashValue(
      this as CatalogModFile,
    );
  }
}

extension CatalogModFileValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CatalogModFile, $Out> {
  CatalogModFileCopyWith<$R, CatalogModFile, $Out> get $asCatalogModFile =>
      $base.as((v, t, t2) => _CatalogModFileCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CatalogModFileCopyWith<$R, $In extends CatalogModFile, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    CatalogModFileDependency,
    CatalogModFileDependencyCopyWith<
      $R,
      CatalogModFileDependency,
      CatalogModFileDependency
    >
  >?
  get dependencies;
  $R call({
    String? gameModId,
    String? version,
    String? gameVersion,
    List<CatalogModFileDependency>? dependencies,
    String? versionFileUrl,
  });
  CatalogModFileCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CatalogModFileCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CatalogModFile, $Out>
    implements CatalogModFileCopyWith<$R, CatalogModFile, $Out> {
  _CatalogModFileCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CatalogModFile> $mapper =
      CatalogModFileMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    CatalogModFileDependency,
    CatalogModFileDependencyCopyWith<
      $R,
      CatalogModFileDependency,
      CatalogModFileDependency
    >
  >?
  get dependencies => $value.dependencies != null
      ? ListCopyWith(
          $value.dependencies!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(dependencies: v),
        )
      : null;
  @override
  $R call({
    String? gameModId,
    Object? version = $none,
    Object? gameVersion = $none,
    Object? dependencies = $none,
    Object? versionFileUrl = $none,
  }) => $apply(
    FieldCopyWithData({
      if (gameModId != null) #gameModId: gameModId,
      if (version != $none) #version: version,
      if (gameVersion != $none) #gameVersion: gameVersion,
      if (dependencies != $none) #dependencies: dependencies,
      if (versionFileUrl != $none) #versionFileUrl: versionFileUrl,
    }),
  );
  @override
  CatalogModFile $make(CopyWithData data) => CatalogModFile(
    gameModId: data.get(#gameModId, or: $value.gameModId),
    version: data.get(#version, or: $value.version),
    gameVersion: data.get(#gameVersion, or: $value.gameVersion),
    dependencies: data.get(#dependencies, or: $value.dependencies),
    versionFileUrl: data.get(#versionFileUrl, or: $value.versionFileUrl),
  );

  @override
  CatalogModFileCopyWith<$R2, CatalogModFile, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CatalogModFileCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class CatalogModFileDependencyMapper
    extends ClassMapperBase<CatalogModFileDependency> {
  CatalogModFileDependencyMapper._();

  static CatalogModFileDependencyMapper? _instance;
  static CatalogModFileDependencyMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = CatalogModFileDependencyMapper._(),
      );
    }
    return _instance!;
  }

  @override
  final String id = 'CatalogModFileDependency';

  static String _$id(CatalogModFileDependency v) => v.id;
  static const Field<CatalogModFileDependency, String> _f$id = Field(
    'id',
    _$id,
  );
  static String? _$name(CatalogModFileDependency v) => v.name;
  static const Field<CatalogModFileDependency, String> _f$name = Field(
    'name',
    _$name,
    opt: true,
  );
  static String? _$version(CatalogModFileDependency v) => v.version;
  static const Field<CatalogModFileDependency, String> _f$version = Field(
    'version',
    _$version,
    opt: true,
  );
  static String? _$catalogId(CatalogModFileDependency v) => v.catalogId;
  static const Field<CatalogModFileDependency, String> _f$catalogId = Field(
    'catalogId',
    _$catalogId,
    opt: true,
  );

  @override
  final MappableFields<CatalogModFileDependency> fields = const {
    #id: _f$id,
    #name: _f$name,
    #version: _f$version,
    #catalogId: _f$catalogId,
  };
  @override
  final bool ignoreNull = true;

  static CatalogModFileDependency _instantiate(DecodingData data) {
    return CatalogModFileDependency(
      id: data.dec(_f$id),
      name: data.dec(_f$name),
      version: data.dec(_f$version),
      catalogId: data.dec(_f$catalogId),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CatalogModFileDependency fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CatalogModFileDependency>(map);
  }

  static CatalogModFileDependency fromJson(String json) {
    return ensureInitialized().decodeJson<CatalogModFileDependency>(json);
  }
}

mixin CatalogModFileDependencyMappable {
  String toJson() {
    return CatalogModFileDependencyMapper.ensureInitialized()
        .encodeJson<CatalogModFileDependency>(this as CatalogModFileDependency);
  }

  Map<String, dynamic> toMap() {
    return CatalogModFileDependencyMapper.ensureInitialized()
        .encodeMap<CatalogModFileDependency>(this as CatalogModFileDependency);
  }

  CatalogModFileDependencyCopyWith<
    CatalogModFileDependency,
    CatalogModFileDependency,
    CatalogModFileDependency
  >
  get copyWith =>
      _CatalogModFileDependencyCopyWithImpl<
        CatalogModFileDependency,
        CatalogModFileDependency
      >(this as CatalogModFileDependency, $identity, $identity);
  @override
  String toString() {
    return CatalogModFileDependencyMapper.ensureInitialized().stringifyValue(
      this as CatalogModFileDependency,
    );
  }

  @override
  bool operator ==(Object other) {
    return CatalogModFileDependencyMapper.ensureInitialized().equalsValue(
      this as CatalogModFileDependency,
      other,
    );
  }

  @override
  int get hashCode {
    return CatalogModFileDependencyMapper.ensureInitialized().hashValue(
      this as CatalogModFileDependency,
    );
  }
}

extension CatalogModFileDependencyValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CatalogModFileDependency, $Out> {
  CatalogModFileDependencyCopyWith<$R, CatalogModFileDependency, $Out>
  get $asCatalogModFileDependency => $base.as(
    (v, t, t2) => _CatalogModFileDependencyCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class CatalogModFileDependencyCopyWith<
  $R,
  $In extends CatalogModFileDependency,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? id, String? name, String? version, String? catalogId});
  CatalogModFileDependencyCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CatalogModFileDependencyCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CatalogModFileDependency, $Out>
    implements
        CatalogModFileDependencyCopyWith<$R, CatalogModFileDependency, $Out> {
  _CatalogModFileDependencyCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CatalogModFileDependency> $mapper =
      CatalogModFileDependencyMapper.ensureInitialized();
  @override
  $R call({
    String? id,
    Object? name = $none,
    Object? version = $none,
    Object? catalogId = $none,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (name != $none) #name: name,
      if (version != $none) #version: version,
      if (catalogId != $none) #catalogId: catalogId,
    }),
  );
  @override
  CatalogModFileDependency $make(CopyWithData data) => CatalogModFileDependency(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
    version: data.get(#version, or: $value.version),
    catalogId: data.get(#catalogId, or: $value.catalogId),
  );

  @override
  CatalogModFileDependencyCopyWith<$R2, CatalogModFileDependency, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _CatalogModFileDependencyCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

