// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'mod_file_models.dart';

class FoundByMapper extends EnumMapper<FoundBy> {
  FoundByMapper._();

  static FoundByMapper? _instance;
  static FoundByMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = FoundByMapper._());
    }
    return _instance!;
  }

  static FoundBy fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  FoundBy decode(dynamic value) {
    switch (value) {
      case r'direct':
        return FoundBy.direct;
      case r'triosLink':
        return FoundBy.triosLink;
      case r'githubRelease':
        return FoundBy.githubRelease;
      case r'mediafire':
        return FoundBy.mediafire;
      case r'googleDrive':
        return FoundBy.googleDrive;
      case r'llmPick':
        return FoundBy.llmPick;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(FoundBy self) {
    switch (self) {
      case FoundBy.direct:
        return r'direct';
      case FoundBy.triosLink:
        return r'triosLink';
      case FoundBy.githubRelease:
        return r'githubRelease';
      case FoundBy.mediafire:
        return r'mediafire';
      case FoundBy.googleDrive:
        return r'googleDrive';
      case FoundBy.llmPick:
        return r'llmPick';
    }
  }
}

extension FoundByMapperExtension on FoundBy {
  String toValue() {
    FoundByMapper.ensureInitialized();
    return MapperContainer.globals.toValue<FoundBy>(this) as String;
  }
}

class ReadResultMapper extends EnumMapper<ReadResult> {
  ReadResultMapper._();

  static ReadResultMapper? _instance;
  static ReadResultMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReadResultMapper._());
    }
    return _instance!;
  }

  static ReadResult fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ReadResult decode(dynamic value) {
    switch (value) {
      case r'read':
        return ReadResult.read;
      case r'noModInfo':
        return ReadResult.noModInfo;
      case r'webPage':
        return ReadResult.webPage;
      case r'notArchive':
        return ReadResult.notArchive;
      case r'failed':
        return ReadResult.failed;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ReadResult self) {
    switch (self) {
      case ReadResult.read:
        return r'read';
      case ReadResult.noModInfo:
        return r'noModInfo';
      case ReadResult.webPage:
        return r'webPage';
      case ReadResult.notArchive:
        return r'notArchive';
      case ReadResult.failed:
        return r'failed';
    }
  }
}

extension ReadResultMapperExtension on ReadResult {
  String toValue() {
    ReadResultMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ReadResult>(this) as String;
  }
}

class ReadReasonMapper extends EnumMapper<ReadReason> {
  ReadReasonMapper._();

  static ReadReasonMapper? _instance;
  static ReadReasonMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReadReasonMapper._());
    }
    return _instance!;
  }

  static ReadReason fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ReadReason decode(dynamic value) {
    switch (value) {
      case 'new':
        return ReadReason.newMod;
      case r'postChanged':
        return ReadReason.postChanged;
      case r'addressChanged':
        return ReadReason.addressChanged;
      case r'readerVersion':
        return ReadReason.readerVersion;
      case r'retry':
        return ReadReason.retry;
      case r'chosen':
        return ReadReason.chosen;
      case r'all':
        return ReadReason.all;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ReadReason self) {
    switch (self) {
      case ReadReason.newMod:
        return 'new';
      case ReadReason.postChanged:
        return r'postChanged';
      case ReadReason.addressChanged:
        return r'addressChanged';
      case ReadReason.readerVersion:
        return r'readerVersion';
      case ReadReason.retry:
        return r'retry';
      case ReadReason.chosen:
        return r'chosen';
      case ReadReason.all:
        return r'all';
    }
  }
}

extension ReadReasonMapperExtension on ReadReason {
  dynamic toValue() {
    ReadReasonMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ReadReason>(this);
  }
}

class ModInfoEntryMapper extends ClassMapperBase<ModInfoEntry> {
  ModInfoEntryMapper._();

  static ModInfoEntryMapper? _instance;
  static ModInfoEntryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModInfoEntryMapper._());
      ModInfoDependencyMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ModInfoEntry';

  static String _$path(ModInfoEntry v) => v.path;
  static const Field<ModInfoEntry, String> _f$path = Field('path', _$path);
  static String? _$id(ModInfoEntry v) => v.id;
  static const Field<ModInfoEntry, String> _f$id = Field('id', _$id, opt: true);
  static String? _$name(ModInfoEntry v) => v.name;
  static const Field<ModInfoEntry, String> _f$name = Field(
    'name',
    _$name,
    opt: true,
  );
  static String? _$version(ModInfoEntry v) => v.version;
  static const Field<ModInfoEntry, String> _f$version = Field(
    'version',
    _$version,
    opt: true,
  );
  static String? _$gameVersion(ModInfoEntry v) => v.gameVersion;
  static const Field<ModInfoEntry, String> _f$gameVersion = Field(
    'gameVersion',
    _$gameVersion,
    opt: true,
  );
  static String? _$author(ModInfoEntry v) => v.author;
  static const Field<ModInfoEntry, String> _f$author = Field(
    'author',
    _$author,
    opt: true,
  );
  static List<ModInfoDependency> _$dependencies(ModInfoEntry v) =>
      v.dependencies;
  static const Field<ModInfoEntry, List<ModInfoDependency>> _f$dependencies =
      Field('dependencies', _$dependencies, opt: true, def: const []);
  static bool? _$utility(ModInfoEntry v) => v.utility;
  static const Field<ModInfoEntry, bool> _f$utility = Field(
    'utility',
    _$utility,
    opt: true,
  );
  static bool? _$totalConversion(ModInfoEntry v) => v.totalConversion;
  static const Field<ModInfoEntry, bool> _f$totalConversion = Field(
    'totalConversion',
    _$totalConversion,
    opt: true,
  );
  static bool _$loose(ModInfoEntry v) => v.loose;
  static const Field<ModInfoEntry, bool> _f$loose = Field(
    'loose',
    _$loose,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<ModInfoEntry> fields = const {
    #path: _f$path,
    #id: _f$id,
    #name: _f$name,
    #version: _f$version,
    #gameVersion: _f$gameVersion,
    #author: _f$author,
    #dependencies: _f$dependencies,
    #utility: _f$utility,
    #totalConversion: _f$totalConversion,
    #loose: _f$loose,
  };
  @override
  final bool ignoreNull = true;

  static ModInfoEntry _instantiate(DecodingData data) {
    return ModInfoEntry(
      path: data.dec(_f$path),
      id: data.dec(_f$id),
      name: data.dec(_f$name),
      version: data.dec(_f$version),
      gameVersion: data.dec(_f$gameVersion),
      author: data.dec(_f$author),
      dependencies: data.dec(_f$dependencies),
      utility: data.dec(_f$utility),
      totalConversion: data.dec(_f$totalConversion),
      loose: data.dec(_f$loose),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModInfoEntry fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModInfoEntry>(map);
  }

  static ModInfoEntry fromJson(String json) {
    return ensureInitialized().decodeJson<ModInfoEntry>(json);
  }
}

mixin ModInfoEntryMappable {
  String toJson() {
    return ModInfoEntryMapper.ensureInitialized().encodeJson<ModInfoEntry>(
      this as ModInfoEntry,
    );
  }

  Map<String, dynamic> toMap() {
    return ModInfoEntryMapper.ensureInitialized().encodeMap<ModInfoEntry>(
      this as ModInfoEntry,
    );
  }

  ModInfoEntryCopyWith<ModInfoEntry, ModInfoEntry, ModInfoEntry> get copyWith =>
      _ModInfoEntryCopyWithImpl<ModInfoEntry, ModInfoEntry>(
        this as ModInfoEntry,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModInfoEntryMapper.ensureInitialized().stringifyValue(
      this as ModInfoEntry,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModInfoEntryMapper.ensureInitialized().equalsValue(
      this as ModInfoEntry,
      other,
    );
  }

  @override
  int get hashCode {
    return ModInfoEntryMapper.ensureInitialized().hashValue(
      this as ModInfoEntry,
    );
  }
}

extension ModInfoEntryValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModInfoEntry, $Out> {
  ModInfoEntryCopyWith<$R, ModInfoEntry, $Out> get $asModInfoEntry =>
      $base.as((v, t, t2) => _ModInfoEntryCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ModInfoEntryCopyWith<$R, $In extends ModInfoEntry, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    ModInfoDependency,
    ModInfoDependencyCopyWith<$R, ModInfoDependency, ModInfoDependency>
  >
  get dependencies;
  $R call({
    String? path,
    String? id,
    String? name,
    String? version,
    String? gameVersion,
    String? author,
    List<ModInfoDependency>? dependencies,
    bool? utility,
    bool? totalConversion,
    bool? loose,
  });
  ModInfoEntryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ModInfoEntryCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModInfoEntry, $Out>
    implements ModInfoEntryCopyWith<$R, ModInfoEntry, $Out> {
  _ModInfoEntryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModInfoEntry> $mapper =
      ModInfoEntryMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    ModInfoDependency,
    ModInfoDependencyCopyWith<$R, ModInfoDependency, ModInfoDependency>
  >
  get dependencies => ListCopyWith(
    $value.dependencies,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(dependencies: v),
  );
  @override
  $R call({
    String? path,
    Object? id = $none,
    Object? name = $none,
    Object? version = $none,
    Object? gameVersion = $none,
    Object? author = $none,
    List<ModInfoDependency>? dependencies,
    Object? utility = $none,
    Object? totalConversion = $none,
    bool? loose,
  }) => $apply(
    FieldCopyWithData({
      if (path != null) #path: path,
      if (id != $none) #id: id,
      if (name != $none) #name: name,
      if (version != $none) #version: version,
      if (gameVersion != $none) #gameVersion: gameVersion,
      if (author != $none) #author: author,
      if (dependencies != null) #dependencies: dependencies,
      if (utility != $none) #utility: utility,
      if (totalConversion != $none) #totalConversion: totalConversion,
      if (loose != null) #loose: loose,
    }),
  );
  @override
  ModInfoEntry $make(CopyWithData data) => ModInfoEntry(
    path: data.get(#path, or: $value.path),
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
    version: data.get(#version, or: $value.version),
    gameVersion: data.get(#gameVersion, or: $value.gameVersion),
    author: data.get(#author, or: $value.author),
    dependencies: data.get(#dependencies, or: $value.dependencies),
    utility: data.get(#utility, or: $value.utility),
    totalConversion: data.get(#totalConversion, or: $value.totalConversion),
    loose: data.get(#loose, or: $value.loose),
  );

  @override
  ModInfoEntryCopyWith<$R2, ModInfoEntry, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModInfoEntryCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModInfoDependencyMapper extends ClassMapperBase<ModInfoDependency> {
  ModInfoDependencyMapper._();

  static ModInfoDependencyMapper? _instance;
  static ModInfoDependencyMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModInfoDependencyMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ModInfoDependency';

  static String _$id(ModInfoDependency v) => v.id;
  static const Field<ModInfoDependency, String> _f$id = Field('id', _$id);
  static String? _$name(ModInfoDependency v) => v.name;
  static const Field<ModInfoDependency, String> _f$name = Field(
    'name',
    _$name,
    opt: true,
  );
  static String? _$version(ModInfoDependency v) => v.version;
  static const Field<ModInfoDependency, String> _f$version = Field(
    'version',
    _$version,
    opt: true,
  );

  @override
  final MappableFields<ModInfoDependency> fields = const {
    #id: _f$id,
    #name: _f$name,
    #version: _f$version,
  };
  @override
  final bool ignoreNull = true;

  static ModInfoDependency _instantiate(DecodingData data) {
    return ModInfoDependency(
      id: data.dec(_f$id),
      name: data.dec(_f$name),
      version: data.dec(_f$version),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModInfoDependency fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModInfoDependency>(map);
  }

  static ModInfoDependency fromJson(String json) {
    return ensureInitialized().decodeJson<ModInfoDependency>(json);
  }
}

mixin ModInfoDependencyMappable {
  String toJson() {
    return ModInfoDependencyMapper.ensureInitialized()
        .encodeJson<ModInfoDependency>(this as ModInfoDependency);
  }

  Map<String, dynamic> toMap() {
    return ModInfoDependencyMapper.ensureInitialized()
        .encodeMap<ModInfoDependency>(this as ModInfoDependency);
  }

  ModInfoDependencyCopyWith<
    ModInfoDependency,
    ModInfoDependency,
    ModInfoDependency
  >
  get copyWith =>
      _ModInfoDependencyCopyWithImpl<ModInfoDependency, ModInfoDependency>(
        this as ModInfoDependency,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModInfoDependencyMapper.ensureInitialized().stringifyValue(
      this as ModInfoDependency,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModInfoDependencyMapper.ensureInitialized().equalsValue(
      this as ModInfoDependency,
      other,
    );
  }

  @override
  int get hashCode {
    return ModInfoDependencyMapper.ensureInitialized().hashValue(
      this as ModInfoDependency,
    );
  }
}

extension ModInfoDependencyValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModInfoDependency, $Out> {
  ModInfoDependencyCopyWith<$R, ModInfoDependency, $Out>
  get $asModInfoDependency => $base.as(
    (v, t, t2) => _ModInfoDependencyCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ModInfoDependencyCopyWith<
  $R,
  $In extends ModInfoDependency,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? id, String? name, String? version});
  ModInfoDependencyCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ModInfoDependencyCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModInfoDependency, $Out>
    implements ModInfoDependencyCopyWith<$R, ModInfoDependency, $Out> {
  _ModInfoDependencyCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModInfoDependency> $mapper =
      ModInfoDependencyMapper.ensureInitialized();
  @override
  $R call({String? id, Object? name = $none, Object? version = $none}) =>
      $apply(
        FieldCopyWithData({
          if (id != null) #id: id,
          if (name != $none) #name: name,
          if (version != $none) #version: version,
        }),
      );
  @override
  ModInfoDependency $make(CopyWithData data) => ModInfoDependency(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
    version: data.get(#version, or: $value.version),
  );

  @override
  ModInfoDependencyCopyWith<$R2, ModInfoDependency, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModInfoDependencyCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class VersionFileEntryMapper extends ClassMapperBase<VersionFileEntry> {
  VersionFileEntryMapper._();

  static VersionFileEntryMapper? _instance;
  static VersionFileEntryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = VersionFileEntryMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'VersionFileEntry';

  static String _$path(VersionFileEntry v) => v.path;
  static const Field<VersionFileEntry, String> _f$path = Field('path', _$path);
  static String? _$masterVersionFile(VersionFileEntry v) => v.masterVersionFile;
  static const Field<VersionFileEntry, String> _f$masterVersionFile = Field(
    'masterVersionFile',
    _$masterVersionFile,
    opt: true,
  );
  static String? _$modThreadId(VersionFileEntry v) => v.modThreadId;
  static const Field<VersionFileEntry, String> _f$modThreadId = Field(
    'modThreadId',
    _$modThreadId,
    opt: true,
  );
  static String? _$modNexusId(VersionFileEntry v) => v.modNexusId;
  static const Field<VersionFileEntry, String> _f$modNexusId = Field(
    'modNexusId',
    _$modNexusId,
    opt: true,
  );
  static String? _$directDownloadURL(VersionFileEntry v) => v.directDownloadURL;
  static const Field<VersionFileEntry, String> _f$directDownloadURL = Field(
    'directDownloadURL',
    _$directDownloadURL,
    opt: true,
  );
  static String? _$modVersion(VersionFileEntry v) => v.modVersion;
  static const Field<VersionFileEntry, String> _f$modVersion = Field(
    'modVersion',
    _$modVersion,
    opt: true,
  );
  static Map<String, dynamic>? _$fields(VersionFileEntry v) => v.fields;
  static const Field<VersionFileEntry, Map<String, dynamic>> _f$fields = Field(
    'fields',
    _$fields,
    opt: true,
  );

  @override
  final MappableFields<VersionFileEntry> fields = const {
    #path: _f$path,
    #masterVersionFile: _f$masterVersionFile,
    #modThreadId: _f$modThreadId,
    #modNexusId: _f$modNexusId,
    #directDownloadURL: _f$directDownloadURL,
    #modVersion: _f$modVersion,
    #fields: _f$fields,
  };
  @override
  final bool ignoreNull = true;

  static VersionFileEntry _instantiate(DecodingData data) {
    return VersionFileEntry(
      path: data.dec(_f$path),
      masterVersionFile: data.dec(_f$masterVersionFile),
      modThreadId: data.dec(_f$modThreadId),
      modNexusId: data.dec(_f$modNexusId),
      directDownloadURL: data.dec(_f$directDownloadURL),
      modVersion: data.dec(_f$modVersion),
      fields: data.dec(_f$fields),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static VersionFileEntry fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<VersionFileEntry>(map);
  }

  static VersionFileEntry fromJson(String json) {
    return ensureInitialized().decodeJson<VersionFileEntry>(json);
  }
}

mixin VersionFileEntryMappable {
  String toJson() {
    return VersionFileEntryMapper.ensureInitialized()
        .encodeJson<VersionFileEntry>(this as VersionFileEntry);
  }

  Map<String, dynamic> toMap() {
    return VersionFileEntryMapper.ensureInitialized()
        .encodeMap<VersionFileEntry>(this as VersionFileEntry);
  }

  VersionFileEntryCopyWith<VersionFileEntry, VersionFileEntry, VersionFileEntry>
  get copyWith =>
      _VersionFileEntryCopyWithImpl<VersionFileEntry, VersionFileEntry>(
        this as VersionFileEntry,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return VersionFileEntryMapper.ensureInitialized().stringifyValue(
      this as VersionFileEntry,
    );
  }

  @override
  bool operator ==(Object other) {
    return VersionFileEntryMapper.ensureInitialized().equalsValue(
      this as VersionFileEntry,
      other,
    );
  }

  @override
  int get hashCode {
    return VersionFileEntryMapper.ensureInitialized().hashValue(
      this as VersionFileEntry,
    );
  }
}

extension VersionFileEntryValueCopy<$R, $Out>
    on ObjectCopyWith<$R, VersionFileEntry, $Out> {
  VersionFileEntryCopyWith<$R, VersionFileEntry, $Out>
  get $asVersionFileEntry =>
      $base.as((v, t, t2) => _VersionFileEntryCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class VersionFileEntryCopyWith<$R, $In extends VersionFileEntry, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>>?
  get fields;
  $R call({
    String? path,
    String? masterVersionFile,
    String? modThreadId,
    String? modNexusId,
    String? directDownloadURL,
    String? modVersion,
    Map<String, dynamic>? fields,
  });
  VersionFileEntryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _VersionFileEntryCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, VersionFileEntry, $Out>
    implements VersionFileEntryCopyWith<$R, VersionFileEntry, $Out> {
  _VersionFileEntryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<VersionFileEntry> $mapper =
      VersionFileEntryMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>>?
  get fields => $value.fields != null
      ? MapCopyWith(
          $value.fields!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(fields: v),
        )
      : null;
  @override
  $R call({
    String? path,
    Object? masterVersionFile = $none,
    Object? modThreadId = $none,
    Object? modNexusId = $none,
    Object? directDownloadURL = $none,
    Object? modVersion = $none,
    Object? fields = $none,
  }) => $apply(
    FieldCopyWithData({
      if (path != null) #path: path,
      if (masterVersionFile != $none) #masterVersionFile: masterVersionFile,
      if (modThreadId != $none) #modThreadId: modThreadId,
      if (modNexusId != $none) #modNexusId: modNexusId,
      if (directDownloadURL != $none) #directDownloadURL: directDownloadURL,
      if (modVersion != $none) #modVersion: modVersion,
      if (fields != $none) #fields: fields,
    }),
  );
  @override
  VersionFileEntry $make(CopyWithData data) => VersionFileEntry(
    path: data.get(#path, or: $value.path),
    masterVersionFile: data.get(
      #masterVersionFile,
      or: $value.masterVersionFile,
    ),
    modThreadId: data.get(#modThreadId, or: $value.modThreadId),
    modNexusId: data.get(#modNexusId, or: $value.modNexusId),
    directDownloadURL: data.get(
      #directDownloadURL,
      or: $value.directDownloadURL,
    ),
    modVersion: data.get(#modVersion, or: $value.modVersion),
    fields: data.get(#fields, or: $value.fields),
  );

  @override
  VersionFileEntryCopyWith<$R2, VersionFileEntry, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _VersionFileEntryCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModFileTryMapper extends ClassMapperBase<ModFileTry> {
  ModFileTryMapper._();

  static ModFileTryMapper? _instance;
  static ModFileTryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModFileTryMapper._());
      FoundByMapper.ensureInitialized();
      ReadResultMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ModFileTry';

  static DateTime _$at(ModFileTry v) => v.at;
  static const Field<ModFileTry, DateTime> _f$at = Field('at', _$at);
  static String _$address(ModFileTry v) => v.address;
  static const Field<ModFileTry, String> _f$address = Field(
    'address',
    _$address,
  );
  static String? _$fileUrl(ModFileTry v) => v.fileUrl;
  static const Field<ModFileTry, String> _f$fileUrl = Field(
    'fileUrl',
    _$fileUrl,
    opt: true,
  );
  static FoundBy _$foundBy(ModFileTry v) => v.foundBy;
  static const Field<ModFileTry, FoundBy> _f$foundBy = Field(
    'foundBy',
    _$foundBy,
    opt: true,
    def: FoundBy.direct,
  );
  static String? _$page(ModFileTry v) => v.page;
  static const Field<ModFileTry, String> _f$page = Field(
    'page',
    _$page,
    opt: true,
  );
  static ReadResult _$result(ModFileTry v) => v.result;
  static const Field<ModFileTry, ReadResult> _f$result = Field(
    'result',
    _$result,
  );
  static String? _$reason(ModFileTry v) => v.reason;
  static const Field<ModFileTry, String> _f$reason = Field(
    'reason',
    _$reason,
    opt: true,
  );
  static int? _$status(ModFileTry v) => v.status;
  static const Field<ModFileTry, int> _f$status = Field(
    'status',
    _$status,
    opt: true,
  );
  static bool _$mayPass(ModFileTry v) => v.mayPass;
  static const Field<ModFileTry, bool> _f$mayPass = Field(
    'mayPass',
    _$mayPass,
    opt: true,
    def: false,
  );
  static int _$readerVersion(ModFileTry v) => v.readerVersion;
  static const Field<ModFileTry, int> _f$readerVersion = Field(
    'readerVersion',
    _$readerVersion,
  );

  @override
  final MappableFields<ModFileTry> fields = const {
    #at: _f$at,
    #address: _f$address,
    #fileUrl: _f$fileUrl,
    #foundBy: _f$foundBy,
    #page: _f$page,
    #result: _f$result,
    #reason: _f$reason,
    #status: _f$status,
    #mayPass: _f$mayPass,
    #readerVersion: _f$readerVersion,
  };
  @override
  final bool ignoreNull = true;

  static ModFileTry _instantiate(DecodingData data) {
    return ModFileTry(
      at: data.dec(_f$at),
      address: data.dec(_f$address),
      fileUrl: data.dec(_f$fileUrl),
      foundBy: data.dec(_f$foundBy),
      page: data.dec(_f$page),
      result: data.dec(_f$result),
      reason: data.dec(_f$reason),
      status: data.dec(_f$status),
      mayPass: data.dec(_f$mayPass),
      readerVersion: data.dec(_f$readerVersion),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModFileTry fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModFileTry>(map);
  }

  static ModFileTry fromJson(String json) {
    return ensureInitialized().decodeJson<ModFileTry>(json);
  }
}

mixin ModFileTryMappable {
  String toJson() {
    return ModFileTryMapper.ensureInitialized().encodeJson<ModFileTry>(
      this as ModFileTry,
    );
  }

  Map<String, dynamic> toMap() {
    return ModFileTryMapper.ensureInitialized().encodeMap<ModFileTry>(
      this as ModFileTry,
    );
  }

  ModFileTryCopyWith<ModFileTry, ModFileTry, ModFileTry> get copyWith =>
      _ModFileTryCopyWithImpl<ModFileTry, ModFileTry>(
        this as ModFileTry,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModFileTryMapper.ensureInitialized().stringifyValue(
      this as ModFileTry,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModFileTryMapper.ensureInitialized().equalsValue(
      this as ModFileTry,
      other,
    );
  }

  @override
  int get hashCode {
    return ModFileTryMapper.ensureInitialized().hashValue(this as ModFileTry);
  }
}

extension ModFileTryValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModFileTry, $Out> {
  ModFileTryCopyWith<$R, ModFileTry, $Out> get $asModFileTry =>
      $base.as((v, t, t2) => _ModFileTryCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ModFileTryCopyWith<$R, $In extends ModFileTry, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    DateTime? at,
    String? address,
    String? fileUrl,
    FoundBy? foundBy,
    String? page,
    ReadResult? result,
    String? reason,
    int? status,
    bool? mayPass,
    int? readerVersion,
  });
  ModFileTryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ModFileTryCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModFileTry, $Out>
    implements ModFileTryCopyWith<$R, ModFileTry, $Out> {
  _ModFileTryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModFileTry> $mapper =
      ModFileTryMapper.ensureInitialized();
  @override
  $R call({
    DateTime? at,
    String? address,
    Object? fileUrl = $none,
    FoundBy? foundBy,
    Object? page = $none,
    ReadResult? result,
    Object? reason = $none,
    Object? status = $none,
    bool? mayPass,
    int? readerVersion,
  }) => $apply(
    FieldCopyWithData({
      if (at != null) #at: at,
      if (address != null) #address: address,
      if (fileUrl != $none) #fileUrl: fileUrl,
      if (foundBy != null) #foundBy: foundBy,
      if (page != $none) #page: page,
      if (result != null) #result: result,
      if (reason != $none) #reason: reason,
      if (status != $none) #status: status,
      if (mayPass != null) #mayPass: mayPass,
      if (readerVersion != null) #readerVersion: readerVersion,
    }),
  );
  @override
  ModFileTry $make(CopyWithData data) => ModFileTry(
    at: data.get(#at, or: $value.at),
    address: data.get(#address, or: $value.address),
    fileUrl: data.get(#fileUrl, or: $value.fileUrl),
    foundBy: data.get(#foundBy, or: $value.foundBy),
    page: data.get(#page, or: $value.page),
    result: data.get(#result, or: $value.result),
    reason: data.get(#reason, or: $value.reason),
    status: data.get(#status, or: $value.status),
    mayPass: data.get(#mayPass, or: $value.mayPass),
    readerVersion: data.get(#readerVersion, or: $value.readerVersion),
  );

  @override
  ModFileTryCopyWith<$R2, ModFileTry, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModFileTryCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModFileReadMapper extends ClassMapperBase<ModFileRead> {
  ModFileReadMapper._();

  static ModFileReadMapper? _instance;
  static ModFileReadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModFileReadMapper._());
      FoundByMapper.ensureInitialized();
      ModInfoEntryMapper.ensureInitialized();
      VersionFileEntryMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ModFileRead';

  static DateTime _$at(ModFileRead v) => v.at;
  static const Field<ModFileRead, DateTime> _f$at = Field('at', _$at);
  static String _$fileUrl(ModFileRead v) => v.fileUrl;
  static const Field<ModFileRead, String> _f$fileUrl = Field(
    'fileUrl',
    _$fileUrl,
  );
  static FoundBy _$foundBy(ModFileRead v) => v.foundBy;
  static const Field<ModFileRead, FoundBy> _f$foundBy = Field(
    'foundBy',
    _$foundBy,
    opt: true,
    def: FoundBy.direct,
  );
  static String? _$page(ModFileRead v) => v.page;
  static const Field<ModFileRead, String> _f$page = Field(
    'page',
    _$page,
    opt: true,
  );
  static String _$fileType(ModFileRead v) => v.fileType;
  static const Field<ModFileRead, String> _f$fileType = Field(
    'fileType',
    _$fileType,
  );
  static String? _$fileName(ModFileRead v) => v.fileName;
  static const Field<ModFileRead, String> _f$fileName = Field(
    'fileName',
    _$fileName,
    opt: true,
  );
  static int? _$size(ModFileRead v) => v.size;
  static const Field<ModFileRead, int> _f$size = Field(
    'size',
    _$size,
    opt: true,
  );
  static String? _$etag(ModFileRead v) => v.etag;
  static const Field<ModFileRead, String> _f$etag = Field(
    'etag',
    _$etag,
    opt: true,
  );
  static String? _$lastModified(ModFileRead v) => v.lastModified;
  static const Field<ModFileRead, String> _f$lastModified = Field(
    'lastModified',
    _$lastModified,
    opt: true,
  );
  static bool _$partial(ModFileRead v) => v.partial;
  static const Field<ModFileRead, bool> _f$partial = Field(
    'partial',
    _$partial,
  );
  static int _$bytesFetched(ModFileRead v) => v.bytesFetched;
  static const Field<ModFileRead, int> _f$bytesFetched = Field(
    'bytesFetched',
    _$bytesFetched,
  );
  static List<ModInfoEntry> _$modInfos(ModFileRead v) => v.modInfos;
  static const Field<ModFileRead, List<ModInfoEntry>> _f$modInfos = Field(
    'modInfos',
    _$modInfos,
    opt: true,
    def: const [],
  );
  static List<VersionFileEntry> _$versionFiles(ModFileRead v) => v.versionFiles;
  static const Field<ModFileRead, List<VersionFileEntry>> _f$versionFiles =
      Field('versionFiles', _$versionFiles, opt: true, def: const []);

  @override
  final MappableFields<ModFileRead> fields = const {
    #at: _f$at,
    #fileUrl: _f$fileUrl,
    #foundBy: _f$foundBy,
    #page: _f$page,
    #fileType: _f$fileType,
    #fileName: _f$fileName,
    #size: _f$size,
    #etag: _f$etag,
    #lastModified: _f$lastModified,
    #partial: _f$partial,
    #bytesFetched: _f$bytesFetched,
    #modInfos: _f$modInfos,
    #versionFiles: _f$versionFiles,
  };
  @override
  final bool ignoreNull = true;

  static ModFileRead _instantiate(DecodingData data) {
    return ModFileRead(
      at: data.dec(_f$at),
      fileUrl: data.dec(_f$fileUrl),
      foundBy: data.dec(_f$foundBy),
      page: data.dec(_f$page),
      fileType: data.dec(_f$fileType),
      fileName: data.dec(_f$fileName),
      size: data.dec(_f$size),
      etag: data.dec(_f$etag),
      lastModified: data.dec(_f$lastModified),
      partial: data.dec(_f$partial),
      bytesFetched: data.dec(_f$bytesFetched),
      modInfos: data.dec(_f$modInfos),
      versionFiles: data.dec(_f$versionFiles),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModFileRead fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModFileRead>(map);
  }

  static ModFileRead fromJson(String json) {
    return ensureInitialized().decodeJson<ModFileRead>(json);
  }
}

mixin ModFileReadMappable {
  String toJson() {
    return ModFileReadMapper.ensureInitialized().encodeJson<ModFileRead>(
      this as ModFileRead,
    );
  }

  Map<String, dynamic> toMap() {
    return ModFileReadMapper.ensureInitialized().encodeMap<ModFileRead>(
      this as ModFileRead,
    );
  }

  ModFileReadCopyWith<ModFileRead, ModFileRead, ModFileRead> get copyWith =>
      _ModFileReadCopyWithImpl<ModFileRead, ModFileRead>(
        this as ModFileRead,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModFileReadMapper.ensureInitialized().stringifyValue(
      this as ModFileRead,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModFileReadMapper.ensureInitialized().equalsValue(
      this as ModFileRead,
      other,
    );
  }

  @override
  int get hashCode {
    return ModFileReadMapper.ensureInitialized().hashValue(this as ModFileRead);
  }
}

extension ModFileReadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModFileRead, $Out> {
  ModFileReadCopyWith<$R, ModFileRead, $Out> get $asModFileRead =>
      $base.as((v, t, t2) => _ModFileReadCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ModFileReadCopyWith<$R, $In extends ModFileRead, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    ModInfoEntry,
    ModInfoEntryCopyWith<$R, ModInfoEntry, ModInfoEntry>
  >
  get modInfos;
  ListCopyWith<
    $R,
    VersionFileEntry,
    VersionFileEntryCopyWith<$R, VersionFileEntry, VersionFileEntry>
  >
  get versionFiles;
  $R call({
    DateTime? at,
    String? fileUrl,
    FoundBy? foundBy,
    String? page,
    String? fileType,
    String? fileName,
    int? size,
    String? etag,
    String? lastModified,
    bool? partial,
    int? bytesFetched,
    List<ModInfoEntry>? modInfos,
    List<VersionFileEntry>? versionFiles,
  });
  ModFileReadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ModFileReadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModFileRead, $Out>
    implements ModFileReadCopyWith<$R, ModFileRead, $Out> {
  _ModFileReadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModFileRead> $mapper =
      ModFileReadMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    ModInfoEntry,
    ModInfoEntryCopyWith<$R, ModInfoEntry, ModInfoEntry>
  >
  get modInfos => ListCopyWith(
    $value.modInfos,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(modInfos: v),
  );
  @override
  ListCopyWith<
    $R,
    VersionFileEntry,
    VersionFileEntryCopyWith<$R, VersionFileEntry, VersionFileEntry>
  >
  get versionFiles => ListCopyWith(
    $value.versionFiles,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(versionFiles: v),
  );
  @override
  $R call({
    DateTime? at,
    String? fileUrl,
    FoundBy? foundBy,
    Object? page = $none,
    String? fileType,
    Object? fileName = $none,
    Object? size = $none,
    Object? etag = $none,
    Object? lastModified = $none,
    bool? partial,
    int? bytesFetched,
    List<ModInfoEntry>? modInfos,
    List<VersionFileEntry>? versionFiles,
  }) => $apply(
    FieldCopyWithData({
      if (at != null) #at: at,
      if (fileUrl != null) #fileUrl: fileUrl,
      if (foundBy != null) #foundBy: foundBy,
      if (page != $none) #page: page,
      if (fileType != null) #fileType: fileType,
      if (fileName != $none) #fileName: fileName,
      if (size != $none) #size: size,
      if (etag != $none) #etag: etag,
      if (lastModified != $none) #lastModified: lastModified,
      if (partial != null) #partial: partial,
      if (bytesFetched != null) #bytesFetched: bytesFetched,
      if (modInfos != null) #modInfos: modInfos,
      if (versionFiles != null) #versionFiles: versionFiles,
    }),
  );
  @override
  ModFileRead $make(CopyWithData data) => ModFileRead(
    at: data.get(#at, or: $value.at),
    fileUrl: data.get(#fileUrl, or: $value.fileUrl),
    foundBy: data.get(#foundBy, or: $value.foundBy),
    page: data.get(#page, or: $value.page),
    fileType: data.get(#fileType, or: $value.fileType),
    fileName: data.get(#fileName, or: $value.fileName),
    size: data.get(#size, or: $value.size),
    etag: data.get(#etag, or: $value.etag),
    lastModified: data.get(#lastModified, or: $value.lastModified),
    partial: data.get(#partial, or: $value.partial),
    bytesFetched: data.get(#bytesFetched, or: $value.bytesFetched),
    modInfos: data.get(#modInfos, or: $value.modInfos),
    versionFiles: data.get(#versionFiles, or: $value.versionFiles),
  );

  @override
  ModFileReadCopyWith<$R2, ModFileRead, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModFileReadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModFileRecordMapper extends ClassMapperBase<ModFileRecord> {
  ModFileRecordMapper._();

  static ModFileRecordMapper? _instance;
  static ModFileRecordMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModFileRecordMapper._());
      ModFileTryMapper.ensureInitialized();
      ModFileReadMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ModFileRecord';

  static String _$key(ModFileRecord v) => v.key;
  static const Field<ModFileRecord, String> _f$key = Field('key', _$key);
  static ModFileTry _$lastTry(ModFileRecord v) => v.lastTry;
  static const Field<ModFileRecord, ModFileTry> _f$lastTry = Field(
    'lastTry',
    _$lastTry,
  );
  static ModFileRead? _$good(ModFileRecord v) => v.good;
  static const Field<ModFileRecord, ModFileRead> _f$good = Field(
    'good',
    _$good,
    opt: true,
  );

  @override
  final MappableFields<ModFileRecord> fields = const {
    #key: _f$key,
    #lastTry: _f$lastTry,
    #good: _f$good,
  };
  @override
  final bool ignoreNull = true;

  static ModFileRecord _instantiate(DecodingData data) {
    return ModFileRecord(
      key: data.dec(_f$key),
      lastTry: data.dec(_f$lastTry),
      good: data.dec(_f$good),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModFileRecord fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModFileRecord>(map);
  }

  static ModFileRecord fromJson(String json) {
    return ensureInitialized().decodeJson<ModFileRecord>(json);
  }
}

mixin ModFileRecordMappable {
  String toJson() {
    return ModFileRecordMapper.ensureInitialized().encodeJson<ModFileRecord>(
      this as ModFileRecord,
    );
  }

  Map<String, dynamic> toMap() {
    return ModFileRecordMapper.ensureInitialized().encodeMap<ModFileRecord>(
      this as ModFileRecord,
    );
  }

  ModFileRecordCopyWith<ModFileRecord, ModFileRecord, ModFileRecord>
  get copyWith => _ModFileRecordCopyWithImpl<ModFileRecord, ModFileRecord>(
    this as ModFileRecord,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return ModFileRecordMapper.ensureInitialized().stringifyValue(
      this as ModFileRecord,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModFileRecordMapper.ensureInitialized().equalsValue(
      this as ModFileRecord,
      other,
    );
  }

  @override
  int get hashCode {
    return ModFileRecordMapper.ensureInitialized().hashValue(
      this as ModFileRecord,
    );
  }
}

extension ModFileRecordValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModFileRecord, $Out> {
  ModFileRecordCopyWith<$R, ModFileRecord, $Out> get $asModFileRecord =>
      $base.as((v, t, t2) => _ModFileRecordCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ModFileRecordCopyWith<$R, $In extends ModFileRecord, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ModFileTryCopyWith<$R, ModFileTry, ModFileTry> get lastTry;
  ModFileReadCopyWith<$R, ModFileRead, ModFileRead>? get good;
  $R call({String? key, ModFileTry? lastTry, ModFileRead? good});
  ModFileRecordCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ModFileRecordCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModFileRecord, $Out>
    implements ModFileRecordCopyWith<$R, ModFileRecord, $Out> {
  _ModFileRecordCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModFileRecord> $mapper =
      ModFileRecordMapper.ensureInitialized();
  @override
  ModFileTryCopyWith<$R, ModFileTry, ModFileTry> get lastTry =>
      $value.lastTry.copyWith.$chain((v) => call(lastTry: v));
  @override
  ModFileReadCopyWith<$R, ModFileRead, ModFileRead>? get good =>
      $value.good?.copyWith.$chain((v) => call(good: v));
  @override
  $R call({String? key, ModFileTry? lastTry, Object? good = $none}) => $apply(
    FieldCopyWithData({
      if (key != null) #key: key,
      if (lastTry != null) #lastTry: lastTry,
      if (good != $none) #good: good,
    }),
  );
  @override
  ModFileRecord $make(CopyWithData data) => ModFileRecord(
    key: data.get(#key, or: $value.key),
    lastTry: data.get(#lastTry, or: $value.lastTry),
    good: data.get(#good, or: $value.good),
  );

  @override
  ModFileRecordCopyWith<$R2, ModFileRecord, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModFileRecordCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModReadHistoryItemMapper extends ClassMapperBase<ModReadHistoryItem> {
  ModReadHistoryItemMapper._();

  static ModReadHistoryItemMapper? _instance;
  static ModReadHistoryItemMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModReadHistoryItemMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ModReadHistoryItem';

  static DateTime _$at(ModReadHistoryItem v) => v.at;
  static const Field<ModReadHistoryItem, DateTime> _f$at = Field('at', _$at);
  static String _$fileKey(ModReadHistoryItem v) => v.fileKey;
  static const Field<ModReadHistoryItem, String> _f$fileKey = Field(
    'fileKey',
    _$fileKey,
  );
  static String? _$fileName(ModReadHistoryItem v) => v.fileName;
  static const Field<ModReadHistoryItem, String> _f$fileName = Field(
    'fileName',
    _$fileName,
    opt: true,
  );
  static int? _$size(ModReadHistoryItem v) => v.size;
  static const Field<ModReadHistoryItem, int> _f$size = Field(
    'size',
    _$size,
    opt: true,
  );
  static List<String> _$ids(ModReadHistoryItem v) => v.ids;
  static const Field<ModReadHistoryItem, List<String>> _f$ids = Field(
    'ids',
    _$ids,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<ModReadHistoryItem> fields = const {
    #at: _f$at,
    #fileKey: _f$fileKey,
    #fileName: _f$fileName,
    #size: _f$size,
    #ids: _f$ids,
  };
  @override
  final bool ignoreNull = true;

  static ModReadHistoryItem _instantiate(DecodingData data) {
    return ModReadHistoryItem(
      at: data.dec(_f$at),
      fileKey: data.dec(_f$fileKey),
      fileName: data.dec(_f$fileName),
      size: data.dec(_f$size),
      ids: data.dec(_f$ids),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModReadHistoryItem fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModReadHistoryItem>(map);
  }

  static ModReadHistoryItem fromJson(String json) {
    return ensureInitialized().decodeJson<ModReadHistoryItem>(json);
  }
}

mixin ModReadHistoryItemMappable {
  String toJson() {
    return ModReadHistoryItemMapper.ensureInitialized()
        .encodeJson<ModReadHistoryItem>(this as ModReadHistoryItem);
  }

  Map<String, dynamic> toMap() {
    return ModReadHistoryItemMapper.ensureInitialized()
        .encodeMap<ModReadHistoryItem>(this as ModReadHistoryItem);
  }

  ModReadHistoryItemCopyWith<
    ModReadHistoryItem,
    ModReadHistoryItem,
    ModReadHistoryItem
  >
  get copyWith =>
      _ModReadHistoryItemCopyWithImpl<ModReadHistoryItem, ModReadHistoryItem>(
        this as ModReadHistoryItem,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModReadHistoryItemMapper.ensureInitialized().stringifyValue(
      this as ModReadHistoryItem,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModReadHistoryItemMapper.ensureInitialized().equalsValue(
      this as ModReadHistoryItem,
      other,
    );
  }

  @override
  int get hashCode {
    return ModReadHistoryItemMapper.ensureInitialized().hashValue(
      this as ModReadHistoryItem,
    );
  }
}

extension ModReadHistoryItemValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModReadHistoryItem, $Out> {
  ModReadHistoryItemCopyWith<$R, ModReadHistoryItem, $Out>
  get $asModReadHistoryItem => $base.as(
    (v, t, t2) => _ModReadHistoryItemCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ModReadHistoryItemCopyWith<
  $R,
  $In extends ModReadHistoryItem,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get ids;
  $R call({
    DateTime? at,
    String? fileKey,
    String? fileName,
    int? size,
    List<String>? ids,
  });
  ModReadHistoryItemCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ModReadHistoryItemCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModReadHistoryItem, $Out>
    implements ModReadHistoryItemCopyWith<$R, ModReadHistoryItem, $Out> {
  _ModReadHistoryItemCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModReadHistoryItem> $mapper =
      ModReadHistoryItemMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get ids =>
      ListCopyWith(
        $value.ids,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(ids: v),
      );
  @override
  $R call({
    DateTime? at,
    String? fileKey,
    Object? fileName = $none,
    Object? size = $none,
    List<String>? ids,
  }) => $apply(
    FieldCopyWithData({
      if (at != null) #at: at,
      if (fileKey != null) #fileKey: fileKey,
      if (fileName != $none) #fileName: fileName,
      if (size != $none) #size: size,
      if (ids != null) #ids: ids,
    }),
  );
  @override
  ModReadHistoryItem $make(CopyWithData data) => ModReadHistoryItem(
    at: data.get(#at, or: $value.at),
    fileKey: data.get(#fileKey, or: $value.fileKey),
    fileName: data.get(#fileName, or: $value.fileName),
    size: data.get(#size, or: $value.size),
    ids: data.get(#ids, or: $value.ids),
  );

  @override
  ModReadHistoryItemCopyWith<$R2, ModReadHistoryItem, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModReadHistoryItemCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModFileModEntryMapper extends ClassMapperBase<ModFileModEntry> {
  ModFileModEntryMapper._();

  static ModFileModEntryMapper? _instance;
  static ModFileModEntryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModFileModEntryMapper._());
      ReadReasonMapper.ensureInitialized();
      ModReadHistoryItemMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ModFileModEntry';

  static String? _$fileKey(ModFileModEntry v) => v.fileKey;
  static const Field<ModFileModEntry, String> _f$fileKey = Field(
    'fileKey',
    _$fileKey,
    opt: true,
  );
  static List<String> _$addresses(ModFileModEntry v) => v.addresses;
  static const Field<ModFileModEntry, List<String>> _f$addresses = Field(
    'addresses',
    _$addresses,
    opt: true,
    def: const [],
  );
  static Map<String, String> _$postFingerprints(ModFileModEntry v) =>
      v.postFingerprints;
  static const Field<ModFileModEntry, Map<String, String>> _f$postFingerprints =
      Field('postFingerprints', _$postFingerprints, opt: true, def: const {});
  static ReadReason _$reason(ModFileModEntry v) => v.reason;
  static const Field<ModFileModEntry, ReadReason> _f$reason = Field(
    'reason',
    _$reason,
  );
  static DateTime _$at(ModFileModEntry v) => v.at;
  static const Field<ModFileModEntry, DateTime> _f$at = Field('at', _$at);
  static List<ModReadHistoryItem> _$reads(ModFileModEntry v) => v.reads;
  static const Field<ModFileModEntry, List<ModReadHistoryItem>> _f$reads =
      Field('reads', _$reads, opt: true, def: const []);
  static Map<String, String> _$skipped(ModFileModEntry v) => v.skipped;
  static const Field<ModFileModEntry, Map<String, String>> _f$skipped = Field(
    'skipped',
    _$skipped,
    opt: true,
    def: const {},
  );
  static String? _$triosId(ModFileModEntry v) => v.triosId;
  static const Field<ModFileModEntry, String> _f$triosId = Field(
    'triosId',
    _$triosId,
    opt: true,
  );

  @override
  final MappableFields<ModFileModEntry> fields = const {
    #fileKey: _f$fileKey,
    #addresses: _f$addresses,
    #postFingerprints: _f$postFingerprints,
    #reason: _f$reason,
    #at: _f$at,
    #reads: _f$reads,
    #skipped: _f$skipped,
    #triosId: _f$triosId,
  };
  @override
  final bool ignoreNull = true;

  static ModFileModEntry _instantiate(DecodingData data) {
    return ModFileModEntry(
      fileKey: data.dec(_f$fileKey),
      addresses: data.dec(_f$addresses),
      postFingerprints: data.dec(_f$postFingerprints),
      reason: data.dec(_f$reason),
      at: data.dec(_f$at),
      reads: data.dec(_f$reads),
      skipped: data.dec(_f$skipped),
      triosId: data.dec(_f$triosId),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModFileModEntry fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModFileModEntry>(map);
  }

  static ModFileModEntry fromJson(String json) {
    return ensureInitialized().decodeJson<ModFileModEntry>(json);
  }
}

mixin ModFileModEntryMappable {
  String toJson() {
    return ModFileModEntryMapper.ensureInitialized()
        .encodeJson<ModFileModEntry>(this as ModFileModEntry);
  }

  Map<String, dynamic> toMap() {
    return ModFileModEntryMapper.ensureInitialized().encodeMap<ModFileModEntry>(
      this as ModFileModEntry,
    );
  }

  ModFileModEntryCopyWith<ModFileModEntry, ModFileModEntry, ModFileModEntry>
  get copyWith =>
      _ModFileModEntryCopyWithImpl<ModFileModEntry, ModFileModEntry>(
        this as ModFileModEntry,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModFileModEntryMapper.ensureInitialized().stringifyValue(
      this as ModFileModEntry,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModFileModEntryMapper.ensureInitialized().equalsValue(
      this as ModFileModEntry,
      other,
    );
  }

  @override
  int get hashCode {
    return ModFileModEntryMapper.ensureInitialized().hashValue(
      this as ModFileModEntry,
    );
  }
}

extension ModFileModEntryValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModFileModEntry, $Out> {
  ModFileModEntryCopyWith<$R, ModFileModEntry, $Out> get $asModFileModEntry =>
      $base.as((v, t, t2) => _ModFileModEntryCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ModFileModEntryCopyWith<$R, $In extends ModFileModEntry, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get addresses;
  MapCopyWith<$R, String, String, ObjectCopyWith<$R, String, String>>
  get postFingerprints;
  ListCopyWith<
    $R,
    ModReadHistoryItem,
    ModReadHistoryItemCopyWith<$R, ModReadHistoryItem, ModReadHistoryItem>
  >
  get reads;
  MapCopyWith<$R, String, String, ObjectCopyWith<$R, String, String>>
  get skipped;
  $R call({
    String? fileKey,
    List<String>? addresses,
    Map<String, String>? postFingerprints,
    ReadReason? reason,
    DateTime? at,
    List<ModReadHistoryItem>? reads,
    Map<String, String>? skipped,
    String? triosId,
  });
  ModFileModEntryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ModFileModEntryCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModFileModEntry, $Out>
    implements ModFileModEntryCopyWith<$R, ModFileModEntry, $Out> {
  _ModFileModEntryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModFileModEntry> $mapper =
      ModFileModEntryMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get addresses =>
      ListCopyWith(
        $value.addresses,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(addresses: v),
      );
  @override
  MapCopyWith<$R, String, String, ObjectCopyWith<$R, String, String>>
  get postFingerprints => MapCopyWith(
    $value.postFingerprints,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(postFingerprints: v),
  );
  @override
  ListCopyWith<
    $R,
    ModReadHistoryItem,
    ModReadHistoryItemCopyWith<$R, ModReadHistoryItem, ModReadHistoryItem>
  >
  get reads => ListCopyWith(
    $value.reads,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(reads: v),
  );
  @override
  MapCopyWith<$R, String, String, ObjectCopyWith<$R, String, String>>
  get skipped => MapCopyWith(
    $value.skipped,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(skipped: v),
  );
  @override
  $R call({
    Object? fileKey = $none,
    List<String>? addresses,
    Map<String, String>? postFingerprints,
    ReadReason? reason,
    DateTime? at,
    List<ModReadHistoryItem>? reads,
    Map<String, String>? skipped,
    Object? triosId = $none,
  }) => $apply(
    FieldCopyWithData({
      if (fileKey != $none) #fileKey: fileKey,
      if (addresses != null) #addresses: addresses,
      if (postFingerprints != null) #postFingerprints: postFingerprints,
      if (reason != null) #reason: reason,
      if (at != null) #at: at,
      if (reads != null) #reads: reads,
      if (skipped != null) #skipped: skipped,
      if (triosId != $none) #triosId: triosId,
    }),
  );
  @override
  ModFileModEntry $make(CopyWithData data) => ModFileModEntry(
    fileKey: data.get(#fileKey, or: $value.fileKey),
    addresses: data.get(#addresses, or: $value.addresses),
    postFingerprints: data.get(#postFingerprints, or: $value.postFingerprints),
    reason: data.get(#reason, or: $value.reason),
    at: data.get(#at, or: $value.at),
    reads: data.get(#reads, or: $value.reads),
    skipped: data.get(#skipped, or: $value.skipped),
    triosId: data.get(#triosId, or: $value.triosId),
  );

  @override
  ModFileModEntryCopyWith<$R2, ModFileModEntry, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModFileModEntryCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class PickedPageLinkMapper extends ClassMapperBase<PickedPageLink> {
  PickedPageLinkMapper._();

  static PickedPageLinkMapper? _instance;
  static PickedPageLinkMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PickedPageLinkMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'PickedPageLink';

  static String _$url(PickedPageLink v) => v.url;
  static const Field<PickedPageLink, String> _f$url = Field('url', _$url);
  static String _$text(PickedPageLink v) => v.text;
  static const Field<PickedPageLink, String> _f$text = Field(
    'text',
    _$text,
    opt: true,
    def: '',
  );

  @override
  final MappableFields<PickedPageLink> fields = const {
    #url: _f$url,
    #text: _f$text,
  };
  @override
  final bool ignoreNull = true;

  static PickedPageLink _instantiate(DecodingData data) {
    return PickedPageLink(url: data.dec(_f$url), text: data.dec(_f$text));
  }

  @override
  final Function instantiate = _instantiate;

  static PickedPageLink fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PickedPageLink>(map);
  }

  static PickedPageLink fromJson(String json) {
    return ensureInitialized().decodeJson<PickedPageLink>(json);
  }
}

mixin PickedPageLinkMappable {
  String toJson() {
    return PickedPageLinkMapper.ensureInitialized().encodeJson<PickedPageLink>(
      this as PickedPageLink,
    );
  }

  Map<String, dynamic> toMap() {
    return PickedPageLinkMapper.ensureInitialized().encodeMap<PickedPageLink>(
      this as PickedPageLink,
    );
  }

  PickedPageLinkCopyWith<PickedPageLink, PickedPageLink, PickedPageLink>
  get copyWith => _PickedPageLinkCopyWithImpl<PickedPageLink, PickedPageLink>(
    this as PickedPageLink,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return PickedPageLinkMapper.ensureInitialized().stringifyValue(
      this as PickedPageLink,
    );
  }

  @override
  bool operator ==(Object other) {
    return PickedPageLinkMapper.ensureInitialized().equalsValue(
      this as PickedPageLink,
      other,
    );
  }

  @override
  int get hashCode {
    return PickedPageLinkMapper.ensureInitialized().hashValue(
      this as PickedPageLink,
    );
  }
}

extension PickedPageLinkValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PickedPageLink, $Out> {
  PickedPageLinkCopyWith<$R, PickedPageLink, $Out> get $asPickedPageLink =>
      $base.as((v, t, t2) => _PickedPageLinkCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PickedPageLinkCopyWith<$R, $In extends PickedPageLink, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? url, String? text});
  PickedPageLinkCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PickedPageLinkCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PickedPageLink, $Out>
    implements PickedPageLinkCopyWith<$R, PickedPageLink, $Out> {
  _PickedPageLinkCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PickedPageLink> $mapper =
      PickedPageLinkMapper.ensureInitialized();
  @override
  $R call({String? url, String? text}) => $apply(
    FieldCopyWithData({
      if (url != null) #url: url,
      if (text != null) #text: text,
    }),
  );
  @override
  PickedPageLink $make(CopyWithData data) => PickedPageLink(
    url: data.get(#url, or: $value.url),
    text: data.get(#text, or: $value.text),
  );

  @override
  PickedPageLinkCopyWith<$R2, PickedPageLink, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PickedPageLinkCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class DownloadPagePickMapper extends ClassMapperBase<DownloadPagePick> {
  DownloadPagePickMapper._();

  static DownloadPagePickMapper? _instance;
  static DownloadPagePickMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DownloadPagePickMapper._());
      PickedPageLinkMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DownloadPagePick';

  static String _$linksFingerprint(DownloadPagePick v) => v.linksFingerprint;
  static const Field<DownloadPagePick, String> _f$linksFingerprint = Field(
    'linksFingerprint',
    _$linksFingerprint,
  );
  static List<PickedPageLink> _$links(DownloadPagePick v) => v.links;
  static const Field<DownloadPagePick, List<PickedPageLink>> _f$links = Field(
    'links',
    _$links,
    opt: true,
    def: const [],
  );
  static String? _$pick(DownloadPagePick v) => v.pick;
  static const Field<DownloadPagePick, String> _f$pick = Field(
    'pick',
    _$pick,
    opt: true,
  );
  static int? _$answer(DownloadPagePick v) => v.answer;
  static const Field<DownloadPagePick, int> _f$answer = Field(
    'answer',
    _$answer,
    opt: true,
  );
  static String? _$model(DownloadPagePick v) => v.model;
  static const Field<DownloadPagePick, String> _f$model = Field(
    'model',
    _$model,
    opt: true,
  );
  static String? _$endpoint(DownloadPagePick v) => v.endpoint;
  static const Field<DownloadPagePick, String> _f$endpoint = Field(
    'endpoint',
    _$endpoint,
    opt: true,
  );
  static int _$promptVersion(DownloadPagePick v) => v.promptVersion;
  static const Field<DownloadPagePick, int> _f$promptVersion = Field(
    'promptVersion',
    _$promptVersion,
  );
  static DateTime _$at(DownloadPagePick v) => v.at;
  static const Field<DownloadPagePick, DateTime> _f$at = Field('at', _$at);

  @override
  final MappableFields<DownloadPagePick> fields = const {
    #linksFingerprint: _f$linksFingerprint,
    #links: _f$links,
    #pick: _f$pick,
    #answer: _f$answer,
    #model: _f$model,
    #endpoint: _f$endpoint,
    #promptVersion: _f$promptVersion,
    #at: _f$at,
  };
  @override
  final bool ignoreNull = true;

  static DownloadPagePick _instantiate(DecodingData data) {
    return DownloadPagePick(
      linksFingerprint: data.dec(_f$linksFingerprint),
      links: data.dec(_f$links),
      pick: data.dec(_f$pick),
      answer: data.dec(_f$answer),
      model: data.dec(_f$model),
      endpoint: data.dec(_f$endpoint),
      promptVersion: data.dec(_f$promptVersion),
      at: data.dec(_f$at),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static DownloadPagePick fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<DownloadPagePick>(map);
  }

  static DownloadPagePick fromJson(String json) {
    return ensureInitialized().decodeJson<DownloadPagePick>(json);
  }
}

mixin DownloadPagePickMappable {
  String toJson() {
    return DownloadPagePickMapper.ensureInitialized()
        .encodeJson<DownloadPagePick>(this as DownloadPagePick);
  }

  Map<String, dynamic> toMap() {
    return DownloadPagePickMapper.ensureInitialized()
        .encodeMap<DownloadPagePick>(this as DownloadPagePick);
  }

  DownloadPagePickCopyWith<DownloadPagePick, DownloadPagePick, DownloadPagePick>
  get copyWith =>
      _DownloadPagePickCopyWithImpl<DownloadPagePick, DownloadPagePick>(
        this as DownloadPagePick,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return DownloadPagePickMapper.ensureInitialized().stringifyValue(
      this as DownloadPagePick,
    );
  }

  @override
  bool operator ==(Object other) {
    return DownloadPagePickMapper.ensureInitialized().equalsValue(
      this as DownloadPagePick,
      other,
    );
  }

  @override
  int get hashCode {
    return DownloadPagePickMapper.ensureInitialized().hashValue(
      this as DownloadPagePick,
    );
  }
}

extension DownloadPagePickValueCopy<$R, $Out>
    on ObjectCopyWith<$R, DownloadPagePick, $Out> {
  DownloadPagePickCopyWith<$R, DownloadPagePick, $Out>
  get $asDownloadPagePick =>
      $base.as((v, t, t2) => _DownloadPagePickCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class DownloadPagePickCopyWith<$R, $In extends DownloadPagePick, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    PickedPageLink,
    PickedPageLinkCopyWith<$R, PickedPageLink, PickedPageLink>
  >
  get links;
  $R call({
    String? linksFingerprint,
    List<PickedPageLink>? links,
    String? pick,
    int? answer,
    String? model,
    String? endpoint,
    int? promptVersion,
    DateTime? at,
  });
  DownloadPagePickCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _DownloadPagePickCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, DownloadPagePick, $Out>
    implements DownloadPagePickCopyWith<$R, DownloadPagePick, $Out> {
  _DownloadPagePickCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<DownloadPagePick> $mapper =
      DownloadPagePickMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    PickedPageLink,
    PickedPageLinkCopyWith<$R, PickedPageLink, PickedPageLink>
  >
  get links => ListCopyWith(
    $value.links,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(links: v),
  );
  @override
  $R call({
    String? linksFingerprint,
    List<PickedPageLink>? links,
    Object? pick = $none,
    Object? answer = $none,
    Object? model = $none,
    Object? endpoint = $none,
    int? promptVersion,
    DateTime? at,
  }) => $apply(
    FieldCopyWithData({
      if (linksFingerprint != null) #linksFingerprint: linksFingerprint,
      if (links != null) #links: links,
      if (pick != $none) #pick: pick,
      if (answer != $none) #answer: answer,
      if (model != $none) #model: model,
      if (endpoint != $none) #endpoint: endpoint,
      if (promptVersion != null) #promptVersion: promptVersion,
      if (at != null) #at: at,
    }),
  );
  @override
  DownloadPagePick $make(CopyWithData data) => DownloadPagePick(
    linksFingerprint: data.get(#linksFingerprint, or: $value.linksFingerprint),
    links: data.get(#links, or: $value.links),
    pick: data.get(#pick, or: $value.pick),
    answer: data.get(#answer, or: $value.answer),
    model: data.get(#model, or: $value.model),
    endpoint: data.get(#endpoint, or: $value.endpoint),
    promptVersion: data.get(#promptVersion, or: $value.promptVersion),
    at: data.get(#at, or: $value.at),
  );

  @override
  DownloadPagePickCopyWith<$R2, DownloadPagePick, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _DownloadPagePickCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class DownloadPagePicksFileMapper
    extends ClassMapperBase<DownloadPagePicksFile> {
  DownloadPagePicksFileMapper._();

  static DownloadPagePicksFileMapper? _instance;
  static DownloadPagePicksFileMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DownloadPagePicksFileMapper._());
      DownloadPagePickMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DownloadPagePicksFile';

  static int _$schemaVersion(DownloadPagePicksFile v) => v.schemaVersion;
  static const Field<DownloadPagePicksFile, int> _f$schemaVersion = Field(
    'schemaVersion',
    _$schemaVersion,
    opt: true,
    def: 1,
  );
  static Map<String, DownloadPagePick> _$pages(DownloadPagePicksFile v) =>
      v.pages;
  static const Field<DownloadPagePicksFile, Map<String, DownloadPagePick>>
  _f$pages = Field('pages', _$pages, opt: true, def: const {});

  @override
  final MappableFields<DownloadPagePicksFile> fields = const {
    #schemaVersion: _f$schemaVersion,
    #pages: _f$pages,
  };
  @override
  final bool ignoreNull = true;

  static DownloadPagePicksFile _instantiate(DecodingData data) {
    return DownloadPagePicksFile(
      schemaVersion: data.dec(_f$schemaVersion),
      pages: data.dec(_f$pages),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static DownloadPagePicksFile fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<DownloadPagePicksFile>(map);
  }

  static DownloadPagePicksFile fromJson(String json) {
    return ensureInitialized().decodeJson<DownloadPagePicksFile>(json);
  }
}

mixin DownloadPagePicksFileMappable {
  String toJson() {
    return DownloadPagePicksFileMapper.ensureInitialized()
        .encodeJson<DownloadPagePicksFile>(this as DownloadPagePicksFile);
  }

  Map<String, dynamic> toMap() {
    return DownloadPagePicksFileMapper.ensureInitialized()
        .encodeMap<DownloadPagePicksFile>(this as DownloadPagePicksFile);
  }

  DownloadPagePicksFileCopyWith<
    DownloadPagePicksFile,
    DownloadPagePicksFile,
    DownloadPagePicksFile
  >
  get copyWith =>
      _DownloadPagePicksFileCopyWithImpl<
        DownloadPagePicksFile,
        DownloadPagePicksFile
      >(this as DownloadPagePicksFile, $identity, $identity);
  @override
  String toString() {
    return DownloadPagePicksFileMapper.ensureInitialized().stringifyValue(
      this as DownloadPagePicksFile,
    );
  }

  @override
  bool operator ==(Object other) {
    return DownloadPagePicksFileMapper.ensureInitialized().equalsValue(
      this as DownloadPagePicksFile,
      other,
    );
  }

  @override
  int get hashCode {
    return DownloadPagePicksFileMapper.ensureInitialized().hashValue(
      this as DownloadPagePicksFile,
    );
  }
}

extension DownloadPagePicksFileValueCopy<$R, $Out>
    on ObjectCopyWith<$R, DownloadPagePicksFile, $Out> {
  DownloadPagePicksFileCopyWith<$R, DownloadPagePicksFile, $Out>
  get $asDownloadPagePicksFile => $base.as(
    (v, t, t2) => _DownloadPagePicksFileCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class DownloadPagePicksFileCopyWith<
  $R,
  $In extends DownloadPagePicksFile,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<
    $R,
    String,
    DownloadPagePick,
    DownloadPagePickCopyWith<$R, DownloadPagePick, DownloadPagePick>
  >
  get pages;
  $R call({int? schemaVersion, Map<String, DownloadPagePick>? pages});
  DownloadPagePicksFileCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _DownloadPagePicksFileCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, DownloadPagePicksFile, $Out>
    implements DownloadPagePicksFileCopyWith<$R, DownloadPagePicksFile, $Out> {
  _DownloadPagePicksFileCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<DownloadPagePicksFile> $mapper =
      DownloadPagePicksFileMapper.ensureInitialized();
  @override
  MapCopyWith<
    $R,
    String,
    DownloadPagePick,
    DownloadPagePickCopyWith<$R, DownloadPagePick, DownloadPagePick>
  >
  get pages => MapCopyWith(
    $value.pages,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(pages: v),
  );
  @override
  $R call({int? schemaVersion, Map<String, DownloadPagePick>? pages}) => $apply(
    FieldCopyWithData({
      if (schemaVersion != null) #schemaVersion: schemaVersion,
      if (pages != null) #pages: pages,
    }),
  );
  @override
  DownloadPagePicksFile $make(CopyWithData data) => DownloadPagePicksFile(
    schemaVersion: data.get(#schemaVersion, or: $value.schemaVersion),
    pages: data.get(#pages, or: $value.pages),
  );

  @override
  DownloadPagePicksFileCopyWith<$R2, DownloadPagePicksFile, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _DownloadPagePicksFileCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ModFilesFileMapper extends ClassMapperBase<ModFilesFile> {
  ModFilesFileMapper._();

  static ModFilesFileMapper? _instance;
  static ModFilesFileMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModFilesFileMapper._());
      ModFileRecordMapper.ensureInitialized();
      ModFileModEntryMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ModFilesFile';

  static int _$schemaVersion(ModFilesFile v) => v.schemaVersion;
  static const Field<ModFilesFile, int> _f$schemaVersion = Field(
    'schemaVersion',
    _$schemaVersion,
    opt: true,
    def: 1,
  );
  static Map<String, ModFileRecord> _$files(ModFilesFile v) => v.files;
  static const Field<ModFilesFile, Map<String, ModFileRecord>> _f$files = Field(
    'files',
    _$files,
    opt: true,
    def: const {},
  );
  static Map<String, ModFileModEntry> _$mods(ModFilesFile v) => v.mods;
  static const Field<ModFilesFile, Map<String, ModFileModEntry>> _f$mods =
      Field('mods', _$mods, opt: true, def: const {});

  @override
  final MappableFields<ModFilesFile> fields = const {
    #schemaVersion: _f$schemaVersion,
    #files: _f$files,
    #mods: _f$mods,
  };
  @override
  final bool ignoreNull = true;

  static ModFilesFile _instantiate(DecodingData data) {
    return ModFilesFile(
      schemaVersion: data.dec(_f$schemaVersion),
      files: data.dec(_f$files),
      mods: data.dec(_f$mods),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ModFilesFile fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ModFilesFile>(map);
  }

  static ModFilesFile fromJson(String json) {
    return ensureInitialized().decodeJson<ModFilesFile>(json);
  }
}

mixin ModFilesFileMappable {
  String toJson() {
    return ModFilesFileMapper.ensureInitialized().encodeJson<ModFilesFile>(
      this as ModFilesFile,
    );
  }

  Map<String, dynamic> toMap() {
    return ModFilesFileMapper.ensureInitialized().encodeMap<ModFilesFile>(
      this as ModFilesFile,
    );
  }

  ModFilesFileCopyWith<ModFilesFile, ModFilesFile, ModFilesFile> get copyWith =>
      _ModFilesFileCopyWithImpl<ModFilesFile, ModFilesFile>(
        this as ModFilesFile,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ModFilesFileMapper.ensureInitialized().stringifyValue(
      this as ModFilesFile,
    );
  }

  @override
  bool operator ==(Object other) {
    return ModFilesFileMapper.ensureInitialized().equalsValue(
      this as ModFilesFile,
      other,
    );
  }

  @override
  int get hashCode {
    return ModFilesFileMapper.ensureInitialized().hashValue(
      this as ModFilesFile,
    );
  }
}

extension ModFilesFileValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ModFilesFile, $Out> {
  ModFilesFileCopyWith<$R, ModFilesFile, $Out> get $asModFilesFile =>
      $base.as((v, t, t2) => _ModFilesFileCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ModFilesFileCopyWith<$R, $In extends ModFilesFile, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<
    $R,
    String,
    ModFileRecord,
    ModFileRecordCopyWith<$R, ModFileRecord, ModFileRecord>
  >
  get files;
  MapCopyWith<
    $R,
    String,
    ModFileModEntry,
    ModFileModEntryCopyWith<$R, ModFileModEntry, ModFileModEntry>
  >
  get mods;
  $R call({
    int? schemaVersion,
    Map<String, ModFileRecord>? files,
    Map<String, ModFileModEntry>? mods,
  });
  ModFilesFileCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ModFilesFileCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ModFilesFile, $Out>
    implements ModFilesFileCopyWith<$R, ModFilesFile, $Out> {
  _ModFilesFileCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ModFilesFile> $mapper =
      ModFilesFileMapper.ensureInitialized();
  @override
  MapCopyWith<
    $R,
    String,
    ModFileRecord,
    ModFileRecordCopyWith<$R, ModFileRecord, ModFileRecord>
  >
  get files => MapCopyWith(
    $value.files,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(files: v),
  );
  @override
  MapCopyWith<
    $R,
    String,
    ModFileModEntry,
    ModFileModEntryCopyWith<$R, ModFileModEntry, ModFileModEntry>
  >
  get mods => MapCopyWith(
    $value.mods,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(mods: v),
  );
  @override
  $R call({
    int? schemaVersion,
    Map<String, ModFileRecord>? files,
    Map<String, ModFileModEntry>? mods,
  }) => $apply(
    FieldCopyWithData({
      if (schemaVersion != null) #schemaVersion: schemaVersion,
      if (files != null) #files: files,
      if (mods != null) #mods: mods,
    }),
  );
  @override
  ModFilesFile $make(CopyWithData data) => ModFilesFile(
    schemaVersion: data.get(#schemaVersion, or: $value.schemaVersion),
    files: data.get(#files, or: $value.files),
    mods: data.get(#mods, or: $value.mods),
  );

  @override
  ModFilesFileCopyWith<$R2, ModFilesFile, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ModFilesFileCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

