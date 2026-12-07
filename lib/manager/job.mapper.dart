// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'job.dart';

class JobKindMapper extends EnumMapper<JobKind> {
  JobKindMapper._();

  static JobKindMapper? _instance;
  static JobKindMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = JobKindMapper._());
    }
    return _instance!;
  }

  static JobKind fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  JobKind decode(dynamic value) {
    switch (value) {
      case r'fullRun':
        return JobKind.fullRun;
      case r'rescrapeTopics':
        return JobKind.rescrapeTopics;
      case r'resolveDownloads':
        return JobKind.resolveDownloads;
      case r'extractLlm':
        return JobKind.extractLlm;
      case r'llmCoveragePass':
        return JobKind.llmCoveragePass;
      case r'describePictures':
        return JobKind.describePictures;
      case r'matchRequirements':
        return JobKind.matchRequirements;
      case r'setRequirementNames':
        return JobKind.setRequirementNames;
      case r'setAuthorAliases':
        return JobKind.setAuthorAliases;
      case r'llmTest':
        return JobKind.llmTest;
      case r'rebuildBundle':
        return JobKind.rebuildBundle;
      case r'mergeModRepo':
        return JobKind.mergeModRepo;
      case r'scrapeAndMerge':
        return JobKind.scrapeAndMerge;
      case r'publishOutputs':
        return JobKind.publishOutputs;
      case r'fetchAndUpdate':
        return JobKind.fetchAndUpdate;
      case r'rebuildFromSaved':
        return JobKind.rebuildFromSaved;
      case r'takeDown':
        return JobKind.takeDown;
      case r'restoreTakedown':
        return JobKind.restoreTakedown;
      case r'saveCorrections':
        return JobKind.saveCorrections;
      case r'readModFiles':
        return JobKind.readModFiles;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(JobKind self) {
    switch (self) {
      case JobKind.fullRun:
        return r'fullRun';
      case JobKind.rescrapeTopics:
        return r'rescrapeTopics';
      case JobKind.resolveDownloads:
        return r'resolveDownloads';
      case JobKind.extractLlm:
        return r'extractLlm';
      case JobKind.llmCoveragePass:
        return r'llmCoveragePass';
      case JobKind.describePictures:
        return r'describePictures';
      case JobKind.matchRequirements:
        return r'matchRequirements';
      case JobKind.setRequirementNames:
        return r'setRequirementNames';
      case JobKind.setAuthorAliases:
        return r'setAuthorAliases';
      case JobKind.llmTest:
        return r'llmTest';
      case JobKind.rebuildBundle:
        return r'rebuildBundle';
      case JobKind.mergeModRepo:
        return r'mergeModRepo';
      case JobKind.scrapeAndMerge:
        return r'scrapeAndMerge';
      case JobKind.publishOutputs:
        return r'publishOutputs';
      case JobKind.fetchAndUpdate:
        return r'fetchAndUpdate';
      case JobKind.rebuildFromSaved:
        return r'rebuildFromSaved';
      case JobKind.takeDown:
        return r'takeDown';
      case JobKind.restoreTakedown:
        return r'restoreTakedown';
      case JobKind.saveCorrections:
        return r'saveCorrections';
      case JobKind.readModFiles:
        return r'readModFiles';
    }
  }
}

extension JobKindMapperExtension on JobKind {
  String toValue() {
    JobKindMapper.ensureInitialized();
    return MapperContainer.globals.toValue<JobKind>(this) as String;
  }
}

class ModFileScopeMapper extends EnumMapper<ModFileScope> {
  ModFileScopeMapper._();

  static ModFileScopeMapper? _instance;
  static ModFileScopeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModFileScopeMapper._());
    }
    return _instance!;
  }

  static ModFileScope fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ModFileScope decode(dynamic value) {
    switch (value) {
      case r'changed':
        return ModFileScope.changed;
      case r'all':
        return ModFileScope.all;
      case r'chosen':
        return ModFileScope.chosen;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ModFileScope self) {
    switch (self) {
      case ModFileScope.changed:
        return r'changed';
      case ModFileScope.all:
        return r'all';
      case ModFileScope.chosen:
        return r'chosen';
    }
  }
}

extension ModFileScopeMapperExtension on ModFileScope {
  String toValue() {
    ModFileScopeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ModFileScope>(this) as String;
  }
}

class CorrectionKindMapper extends EnumMapper<CorrectionKind> {
  CorrectionKindMapper._();

  static CorrectionKindMapper? _instance;
  static CorrectionKindMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CorrectionKindMapper._());
    }
    return _instance!;
  }

  static CorrectionKind fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  CorrectionKind decode(dynamic value) {
    switch (value) {
      case r'takeDownMod':
        return CorrectionKind.takeDownMod;
      case r'takeDownAuthor':
        return CorrectionKind.takeDownAuthor;
      case r'restore':
        return CorrectionKind.restore;
      case r'sameAuthor':
        return CorrectionKind.sameAuthor;
      case r'differentAuthors':
        return CorrectionKind.differentAuthors;
      case r'removeAuthorName':
        return CorrectionKind.removeAuthorName;
      case r'publishAuthorAs':
        return CorrectionKind.publishAuthorAs;
      case r'matchRequirement':
        return CorrectionKind.matchRequirement;
      case r'setGameModId':
        return CorrectionKind.setGameModId;
      case r'resetGameModId':
        return CorrectionKind.resetGameModId;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(CorrectionKind self) {
    switch (self) {
      case CorrectionKind.takeDownMod:
        return r'takeDownMod';
      case CorrectionKind.takeDownAuthor:
        return r'takeDownAuthor';
      case CorrectionKind.restore:
        return r'restore';
      case CorrectionKind.sameAuthor:
        return r'sameAuthor';
      case CorrectionKind.differentAuthors:
        return r'differentAuthors';
      case CorrectionKind.removeAuthorName:
        return r'removeAuthorName';
      case CorrectionKind.publishAuthorAs:
        return r'publishAuthorAs';
      case CorrectionKind.matchRequirement:
        return r'matchRequirement';
      case CorrectionKind.setGameModId:
        return r'setGameModId';
      case CorrectionKind.resetGameModId:
        return r'resetGameModId';
    }
  }
}

extension CorrectionKindMapperExtension on CorrectionKind {
  String toValue() {
    CorrectionKindMapper.ensureInitialized();
    return MapperContainer.globals.toValue<CorrectionKind>(this) as String;
  }
}

class ModSourceKindMapper extends EnumMapper<ModSourceKind> {
  ModSourceKindMapper._();

  static ModSourceKindMapper? _instance;
  static ModSourceKindMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ModSourceKindMapper._());
    }
    return _instance!;
  }

  static ModSourceKind fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ModSourceKind decode(dynamic value) {
    switch (value) {
      case r'forum':
        return ModSourceKind.forum;
      case r'discord':
        return ModSourceKind.discord;
      case r'nexus':
        return ModSourceKind.nexus;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ModSourceKind self) {
    switch (self) {
      case ModSourceKind.forum:
        return r'forum';
      case ModSourceKind.discord:
        return r'discord';
      case ModSourceKind.nexus:
        return r'nexus';
    }
  }
}

extension ModSourceKindMapperExtension on ModSourceKind {
  String toValue() {
    ModSourceKindMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ModSourceKind>(this) as String;
  }
}

class RunStateMapper extends EnumMapper<RunState> {
  RunStateMapper._();

  static RunStateMapper? _instance;
  static RunStateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = RunStateMapper._());
    }
    return _instance!;
  }

  static RunState fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  RunState decode(dynamic value) {
    switch (value) {
      case r'queued':
        return RunState.queued;
      case r'running':
        return RunState.running;
      case r'completed':
        return RunState.completed;
      case r'failed':
        return RunState.failed;
      case r'cancelled':
        return RunState.cancelled;
      case r'interrupted':
        return RunState.interrupted;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(RunState self) {
    switch (self) {
      case RunState.queued:
        return r'queued';
      case RunState.running:
        return r'running';
      case RunState.completed:
        return r'completed';
      case RunState.failed:
        return r'failed';
      case RunState.cancelled:
        return r'cancelled';
      case RunState.interrupted:
        return r'interrupted';
    }
  }
}

extension RunStateMapperExtension on RunState {
  String toValue() {
    RunStateMapper.ensureInitialized();
    return MapperContainer.globals.toValue<RunState>(this) as String;
  }
}

class CorrectionMapper extends ClassMapperBase<Correction> {
  CorrectionMapper._();

  static CorrectionMapper? _instance;
  static CorrectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CorrectionMapper._());
      CorrectionKindMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Correction';

  static CorrectionKind _$kind(Correction v) => v.kind;
  static const Field<Correction, CorrectionKind> _f$kind = Field(
    'kind',
    _$kind,
  );
  static String? _$modId(Correction v) => v.modId;
  static const Field<Correction, String> _f$modId = Field(
    'modId',
    _$modId,
    opt: true,
  );
  static List<String> _$names(Correction v) => v.names;
  static const Field<Correction, List<String>> _f$names = Field(
    'names',
    _$names,
    opt: true,
    def: const [],
  );
  static String? _$entry(Correction v) => v.entry;
  static const Field<Correction, String> _f$entry = Field(
    'entry',
    _$entry,
    opt: true,
  );
  static String? _$written(Correction v) => v.written;
  static const Field<Correction, String> _f$written = Field(
    'written',
    _$written,
    opt: true,
  );
  static bool _$forget(Correction v) => v.forget;
  static const Field<Correction, bool> _f$forget = Field(
    'forget',
    _$forget,
    opt: true,
    def: false,
  );
  static List<String> _$modIds(Correction v) => v.modIds;
  static const Field<Correction, List<String>> _f$modIds = Field(
    'modIds',
    _$modIds,
    opt: true,
    def: const [],
  );
  static bool _$anyOne(Correction v) => v.anyOne;
  static const Field<Correction, bool> _f$anyOne = Field(
    'anyOne',
    _$anyOne,
    opt: true,
    def: false,
  );
  static String? _$gameModId(Correction v) => v.gameModId;
  static const Field<Correction, String> _f$gameModId = Field(
    'gameModId',
    _$gameModId,
    opt: true,
  );
  static String? _$checkedId(Correction v) => v.checkedId;
  static const Field<Correction, String> _f$checkedId = Field(
    'checkedId',
    _$checkedId,
    opt: true,
  );

  @override
  final MappableFields<Correction> fields = const {
    #kind: _f$kind,
    #modId: _f$modId,
    #names: _f$names,
    #entry: _f$entry,
    #written: _f$written,
    #forget: _f$forget,
    #modIds: _f$modIds,
    #anyOne: _f$anyOne,
    #gameModId: _f$gameModId,
    #checkedId: _f$checkedId,
  };

  static Correction _instantiate(DecodingData data) {
    return Correction(
      kind: data.dec(_f$kind),
      modId: data.dec(_f$modId),
      names: data.dec(_f$names),
      entry: data.dec(_f$entry),
      written: data.dec(_f$written),
      forget: data.dec(_f$forget),
      modIds: data.dec(_f$modIds),
      anyOne: data.dec(_f$anyOne),
      gameModId: data.dec(_f$gameModId),
      checkedId: data.dec(_f$checkedId),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Correction fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Correction>(map);
  }

  static Correction fromJson(String json) {
    return ensureInitialized().decodeJson<Correction>(json);
  }
}

mixin CorrectionMappable {
  String toJson() {
    return CorrectionMapper.ensureInitialized().encodeJson<Correction>(
      this as Correction,
    );
  }

  Map<String, dynamic> toMap() {
    return CorrectionMapper.ensureInitialized().encodeMap<Correction>(
      this as Correction,
    );
  }

  CorrectionCopyWith<Correction, Correction, Correction> get copyWith =>
      _CorrectionCopyWithImpl<Correction, Correction>(
        this as Correction,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return CorrectionMapper.ensureInitialized().stringifyValue(
      this as Correction,
    );
  }

  @override
  bool operator ==(Object other) {
    return CorrectionMapper.ensureInitialized().equalsValue(
      this as Correction,
      other,
    );
  }

  @override
  int get hashCode {
    return CorrectionMapper.ensureInitialized().hashValue(this as Correction);
  }
}

extension CorrectionValueCopy<$R, $Out>
    on ObjectCopyWith<$R, Correction, $Out> {
  CorrectionCopyWith<$R, Correction, $Out> get $asCorrection =>
      $base.as((v, t, t2) => _CorrectionCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CorrectionCopyWith<$R, $In extends Correction, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get names;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get modIds;
  $R call({
    CorrectionKind? kind,
    String? modId,
    List<String>? names,
    String? entry,
    String? written,
    bool? forget,
    List<String>? modIds,
    bool? anyOne,
    String? gameModId,
    String? checkedId,
  });
  CorrectionCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _CorrectionCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, Correction, $Out>
    implements CorrectionCopyWith<$R, Correction, $Out> {
  _CorrectionCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<Correction> $mapper =
      CorrectionMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get names =>
      ListCopyWith(
        $value.names,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(names: v),
      );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get modIds =>
      ListCopyWith(
        $value.modIds,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(modIds: v),
      );
  @override
  $R call({
    CorrectionKind? kind,
    Object? modId = $none,
    List<String>? names,
    Object? entry = $none,
    Object? written = $none,
    bool? forget,
    List<String>? modIds,
    bool? anyOne,
    Object? gameModId = $none,
    Object? checkedId = $none,
  }) => $apply(
    FieldCopyWithData({
      if (kind != null) #kind: kind,
      if (modId != $none) #modId: modId,
      if (names != null) #names: names,
      if (entry != $none) #entry: entry,
      if (written != $none) #written: written,
      if (forget != null) #forget: forget,
      if (modIds != null) #modIds: modIds,
      if (anyOne != null) #anyOne: anyOne,
      if (gameModId != $none) #gameModId: gameModId,
      if (checkedId != $none) #checkedId: checkedId,
    }),
  );
  @override
  Correction $make(CopyWithData data) => Correction(
    kind: data.get(#kind, or: $value.kind),
    modId: data.get(#modId, or: $value.modId),
    names: data.get(#names, or: $value.names),
    entry: data.get(#entry, or: $value.entry),
    written: data.get(#written, or: $value.written),
    forget: data.get(#forget, or: $value.forget),
    modIds: data.get(#modIds, or: $value.modIds),
    anyOne: data.get(#anyOne, or: $value.anyOne),
    gameModId: data.get(#gameModId, or: $value.gameModId),
    checkedId: data.get(#checkedId, or: $value.checkedId),
  );

  @override
  CorrectionCopyWith<$R2, Correction, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CorrectionCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class RequirementChangeMapper extends ClassMapperBase<RequirementChange> {
  RequirementChangeMapper._();

  static RequirementChangeMapper? _instance;
  static RequirementChangeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = RequirementChangeMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'RequirementChange';

  static String _$written(RequirementChange v) => v.written;
  static const Field<RequirementChange, String> _f$written = Field(
    'written',
    _$written,
  );
  static String? _$id(RequirementChange v) => v.id;
  static const Field<RequirementChange, String> _f$id = Field(
    'id',
    _$id,
    opt: true,
  );
  static bool _$forget(RequirementChange v) => v.forget;
  static const Field<RequirementChange, bool> _f$forget = Field(
    'forget',
    _$forget,
    opt: true,
    def: false,
  );
  static List<String> _$ids(RequirementChange v) => v.ids;
  static const Field<RequirementChange, List<String>> _f$ids = Field(
    'ids',
    _$ids,
    opt: true,
    def: const [],
  );
  static bool _$anyOne(RequirementChange v) => v.anyOne;
  static const Field<RequirementChange, bool> _f$anyOne = Field(
    'anyOne',
    _$anyOne,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<RequirementChange> fields = const {
    #written: _f$written,
    #id: _f$id,
    #forget: _f$forget,
    #ids: _f$ids,
    #anyOne: _f$anyOne,
  };

  static RequirementChange _instantiate(DecodingData data) {
    return RequirementChange(
      written: data.dec(_f$written),
      id: data.dec(_f$id),
      forget: data.dec(_f$forget),
      ids: data.dec(_f$ids),
      anyOne: data.dec(_f$anyOne),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static RequirementChange fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<RequirementChange>(map);
  }

  static RequirementChange fromJson(String json) {
    return ensureInitialized().decodeJson<RequirementChange>(json);
  }
}

mixin RequirementChangeMappable {
  String toJson() {
    return RequirementChangeMapper.ensureInitialized()
        .encodeJson<RequirementChange>(this as RequirementChange);
  }

  Map<String, dynamic> toMap() {
    return RequirementChangeMapper.ensureInitialized()
        .encodeMap<RequirementChange>(this as RequirementChange);
  }

  RequirementChangeCopyWith<
    RequirementChange,
    RequirementChange,
    RequirementChange
  >
  get copyWith =>
      _RequirementChangeCopyWithImpl<RequirementChange, RequirementChange>(
        this as RequirementChange,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return RequirementChangeMapper.ensureInitialized().stringifyValue(
      this as RequirementChange,
    );
  }

  @override
  bool operator ==(Object other) {
    return RequirementChangeMapper.ensureInitialized().equalsValue(
      this as RequirementChange,
      other,
    );
  }

  @override
  int get hashCode {
    return RequirementChangeMapper.ensureInitialized().hashValue(
      this as RequirementChange,
    );
  }
}

extension RequirementChangeValueCopy<$R, $Out>
    on ObjectCopyWith<$R, RequirementChange, $Out> {
  RequirementChangeCopyWith<$R, RequirementChange, $Out>
  get $asRequirementChange => $base.as(
    (v, t, t2) => _RequirementChangeCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class RequirementChangeCopyWith<
  $R,
  $In extends RequirementChange,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get ids;
  $R call({
    String? written,
    String? id,
    bool? forget,
    List<String>? ids,
    bool? anyOne,
  });
  RequirementChangeCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _RequirementChangeCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, RequirementChange, $Out>
    implements RequirementChangeCopyWith<$R, RequirementChange, $Out> {
  _RequirementChangeCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<RequirementChange> $mapper =
      RequirementChangeMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get ids =>
      ListCopyWith(
        $value.ids,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(ids: v),
      );
  @override
  $R call({
    String? written,
    Object? id = $none,
    bool? forget,
    List<String>? ids,
    bool? anyOne,
  }) => $apply(
    FieldCopyWithData({
      if (written != null) #written: written,
      if (id != $none) #id: id,
      if (forget != null) #forget: forget,
      if (ids != null) #ids: ids,
      if (anyOne != null) #anyOne: anyOne,
    }),
  );
  @override
  RequirementChange $make(CopyWithData data) => RequirementChange(
    written: data.get(#written, or: $value.written),
    id: data.get(#id, or: $value.id),
    forget: data.get(#forget, or: $value.forget),
    ids: data.get(#ids, or: $value.ids),
    anyOne: data.get(#anyOne, or: $value.anyOne),
  );

  @override
  RequirementChangeCopyWith<$R2, RequirementChange, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _RequirementChangeCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class JobRequestMapper extends ClassMapperBase<JobRequest> {
  JobRequestMapper._();

  static JobRequestMapper? _instance;
  static JobRequestMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = JobRequestMapper._());
      JobKindMapper.ensureInitialized();
      ScopeTypeMapper.ensureInitialized();
      ScrapeBoardMapper.ensureInitialized();
      ModSourceKindMapper.ensureInitialized();
      RequirementChangeMapper.ensureInitialized();
      CorrectionMapper.ensureInitialized();
      ModFileScopeMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'JobRequest';

  static JobKind _$kind(JobRequest v) => v.kind;
  static const Field<JobRequest, JobKind> _f$kind = Field('kind', _$kind);
  static List<int> _$topicIds(JobRequest v) => v.topicIds;
  static const Field<JobRequest, List<int>> _f$topicIds = Field(
    'topicIds',
    _$topicIds,
    opt: true,
    def: const [],
  );
  static List<String> _$discordThreadIds(JobRequest v) => v.discordThreadIds;
  static const Field<JobRequest, List<String>> _f$discordThreadIds = Field(
    'discordThreadIds',
    _$discordThreadIds,
    opt: true,
    def: const [],
  );
  static ScopeType _$scope(JobRequest v) => v.scope;
  static const Field<JobRequest, ScopeType> _f$scope = Field(
    'scope',
    _$scope,
    opt: true,
    def: ScopeType.newData,
  );
  static Set<ScrapeBoard> _$boards(JobRequest v) => v.boards;
  static const Field<JobRequest, Set<ScrapeBoard>> _f$boards = Field(
    'boards',
    _$boards,
    opt: true,
    def: const {ScrapeBoard.main, ScrapeBoard.libraries},
  );
  static int? _$maxPagesMain(JobRequest v) => v.maxPagesMain;
  static const Field<JobRequest, int> _f$maxPagesMain = Field(
    'maxPagesMain',
    _$maxPagesMain,
    opt: true,
  );
  static int? _$maxPagesLesser(JobRequest v) => v.maxPagesLesser;
  static const Field<JobRequest, int> _f$maxPagesLesser = Field(
    'maxPagesLesser',
    _$maxPagesLesser,
    opt: true,
  );
  static int? _$maxPagesLibraries(JobRequest v) => v.maxPagesLibraries;
  static const Field<JobRequest, int> _f$maxPagesLibraries = Field(
    'maxPagesLibraries',
    _$maxPagesLibraries,
    opt: true,
  );
  static bool _$runLlm(JobRequest v) => v.runLlm;
  static const Field<JobRequest, bool> _f$runLlm = Field(
    'runLlm',
    _$runLlm,
    opt: true,
    def: false,
  );
  static bool _$replayAllowed(JobRequest v) => v.replayAllowed;
  static const Field<JobRequest, bool> _f$replayAllowed = Field(
    'replayAllowed',
    _$replayAllowed,
    opt: true,
    def: false,
  );
  static int _$testLimit(JobRequest v) => v.testLimit;
  static const Field<JobRequest, int> _f$testLimit = Field(
    'testLimit',
    _$testLimit,
    opt: true,
    def: 5,
  );
  static Set<ModSourceKind> _$modSources(JobRequest v) => v.modSources;
  static const Field<JobRequest, Set<ModSourceKind>> _f$modSources = Field(
    'modSources',
    _$modSources,
    opt: true,
    def: const {
      ModSourceKind.forum,
      ModSourceKind.discord,
      ModSourceKind.nexus,
    },
  );
  static List<String>? _$discordChannels(JobRequest v) => v.discordChannels;
  static const Field<JobRequest, List<String>> _f$discordChannels = Field(
    'discordChannels',
    _$discordChannels,
    opt: true,
  );
  static int? _$modForumPages(JobRequest v) => v.modForumPages;
  static const Field<JobRequest, int> _f$modForumPages = Field(
    'modForumPages',
    _$modForumPages,
    opt: true,
  );
  static int? _$moddingForumPages(JobRequest v) => v.moddingForumPages;
  static const Field<JobRequest, int> _f$moddingForumPages = Field(
    'moddingForumPages',
    _$moddingForumPages,
    opt: true,
  );
  static bool _$keepAllGameVersions(JobRequest v) => v.keepAllGameVersions;
  static const Field<JobRequest, bool> _f$keepAllGameVersions = Field(
    'keepAllGameVersions',
    _$keepAllGameVersions,
    opt: true,
    def: false,
  );
  static bool _$collectMergeDebug(JobRequest v) => v.collectMergeDebug;
  static const Field<JobRequest, bool> _f$collectMergeDebug = Field(
    'collectMergeDebug',
    _$collectMergeDebug,
    opt: true,
    def: false,
  );
  static bool _$oldRepoOnly(JobRequest v) => v.oldRepoOnly;
  static const Field<JobRequest, bool> _f$oldRepoOnly = Field(
    'oldRepoOnly',
    _$oldRepoOnly,
    opt: true,
    def: false,
  );
  static String? _$takedownModId(JobRequest v) => v.takedownModId;
  static const Field<JobRequest, String> _f$takedownModId = Field(
    'takedownModId',
    _$takedownModId,
    opt: true,
  );
  static List<String> _$takedownAuthors(JobRequest v) => v.takedownAuthors;
  static const Field<JobRequest, List<String>> _f$takedownAuthors = Field(
    'takedownAuthors',
    _$takedownAuthors,
    opt: true,
    def: const [],
  );
  static String? _$takedownEntry(JobRequest v) => v.takedownEntry;
  static const Field<JobRequest, String> _f$takedownEntry = Field(
    'takedownEntry',
    _$takedownEntry,
    opt: true,
  );
  static bool _$publishAfter(JobRequest v) => v.publishAfter;
  static const Field<JobRequest, bool> _f$publishAfter = Field(
    'publishAfter',
    _$publishAfter,
    opt: true,
    def: false,
  );
  static List<RequirementChange> _$requirementChanges(JobRequest v) =>
      v.requirementChanges;
  static const Field<JobRequest, List<RequirementChange>>
  _f$requirementChanges = Field(
    'requirementChanges',
    _$requirementChanges,
    opt: true,
    def: const [],
  );
  static List<List<String>> _$authorAliasPeople(JobRequest v) =>
      v.authorAliasPeople;
  static const Field<JobRequest, List<List<String>>> _f$authorAliasPeople =
      Field('authorAliasPeople', _$authorAliasPeople, opt: true, def: const []);
  static List<List<String>> _$authorAliasNotSame(JobRequest v) =>
      v.authorAliasNotSame;
  static const Field<JobRequest, List<List<String>>> _f$authorAliasNotSame =
      Field(
        'authorAliasNotSame',
        _$authorAliasNotSame,
        opt: true,
        def: const [],
      );
  static bool _$llmRereadAll(JobRequest v) => v.llmRereadAll;
  static const Field<JobRequest, bool> _f$llmRereadAll = Field(
    'llmRereadAll',
    _$llmRereadAll,
    opt: true,
    def: false,
  );
  static List<Correction> _$corrections(JobRequest v) => v.corrections;
  static const Field<JobRequest, List<Correction>> _f$corrections = Field(
    'corrections',
    _$corrections,
    opt: true,
    def: const [],
  );
  static ModFileScope _$modFileScope(JobRequest v) => v.modFileScope;
  static const Field<JobRequest, ModFileScope> _f$modFileScope = Field(
    'modFileScope',
    _$modFileScope,
    opt: true,
    def: ModFileScope.changed,
  );
  static List<String> _$modIds(JobRequest v) => v.modIds;
  static const Field<JobRequest, List<String>> _f$modIds = Field(
    'modIds',
    _$modIds,
    opt: true,
    def: const [],
  );
  static bool _$askAgain(JobRequest v) => v.askAgain;
  static const Field<JobRequest, bool> _f$askAgain = Field(
    'askAgain',
    _$askAgain,
    opt: true,
    def: false,
  );
  static bool _$readModFiles(JobRequest v) => v.readModFiles;
  static const Field<JobRequest, bool> _f$readModFiles = Field(
    'readModFiles',
    _$readModFiles,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<JobRequest> fields = const {
    #kind: _f$kind,
    #topicIds: _f$topicIds,
    #discordThreadIds: _f$discordThreadIds,
    #scope: _f$scope,
    #boards: _f$boards,
    #maxPagesMain: _f$maxPagesMain,
    #maxPagesLesser: _f$maxPagesLesser,
    #maxPagesLibraries: _f$maxPagesLibraries,
    #runLlm: _f$runLlm,
    #replayAllowed: _f$replayAllowed,
    #testLimit: _f$testLimit,
    #modSources: _f$modSources,
    #discordChannels: _f$discordChannels,
    #modForumPages: _f$modForumPages,
    #moddingForumPages: _f$moddingForumPages,
    #keepAllGameVersions: _f$keepAllGameVersions,
    #collectMergeDebug: _f$collectMergeDebug,
    #oldRepoOnly: _f$oldRepoOnly,
    #takedownModId: _f$takedownModId,
    #takedownAuthors: _f$takedownAuthors,
    #takedownEntry: _f$takedownEntry,
    #publishAfter: _f$publishAfter,
    #requirementChanges: _f$requirementChanges,
    #authorAliasPeople: _f$authorAliasPeople,
    #authorAliasNotSame: _f$authorAliasNotSame,
    #llmRereadAll: _f$llmRereadAll,
    #corrections: _f$corrections,
    #modFileScope: _f$modFileScope,
    #modIds: _f$modIds,
    #askAgain: _f$askAgain,
    #readModFiles: _f$readModFiles,
  };

  static JobRequest _instantiate(DecodingData data) {
    return JobRequest(
      kind: data.dec(_f$kind),
      topicIds: data.dec(_f$topicIds),
      discordThreadIds: data.dec(_f$discordThreadIds),
      scope: data.dec(_f$scope),
      boards: data.dec(_f$boards),
      maxPagesMain: data.dec(_f$maxPagesMain),
      maxPagesLesser: data.dec(_f$maxPagesLesser),
      maxPagesLibraries: data.dec(_f$maxPagesLibraries),
      runLlm: data.dec(_f$runLlm),
      replayAllowed: data.dec(_f$replayAllowed),
      testLimit: data.dec(_f$testLimit),
      modSources: data.dec(_f$modSources),
      discordChannels: data.dec(_f$discordChannels),
      modForumPages: data.dec(_f$modForumPages),
      moddingForumPages: data.dec(_f$moddingForumPages),
      keepAllGameVersions: data.dec(_f$keepAllGameVersions),
      collectMergeDebug: data.dec(_f$collectMergeDebug),
      oldRepoOnly: data.dec(_f$oldRepoOnly),
      takedownModId: data.dec(_f$takedownModId),
      takedownAuthors: data.dec(_f$takedownAuthors),
      takedownEntry: data.dec(_f$takedownEntry),
      publishAfter: data.dec(_f$publishAfter),
      requirementChanges: data.dec(_f$requirementChanges),
      authorAliasPeople: data.dec(_f$authorAliasPeople),
      authorAliasNotSame: data.dec(_f$authorAliasNotSame),
      llmRereadAll: data.dec(_f$llmRereadAll),
      corrections: data.dec(_f$corrections),
      modFileScope: data.dec(_f$modFileScope),
      modIds: data.dec(_f$modIds),
      askAgain: data.dec(_f$askAgain),
      readModFiles: data.dec(_f$readModFiles),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static JobRequest fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<JobRequest>(map);
  }

  static JobRequest fromJson(String json) {
    return ensureInitialized().decodeJson<JobRequest>(json);
  }
}

mixin JobRequestMappable {
  String toJson() {
    return JobRequestMapper.ensureInitialized().encodeJson<JobRequest>(
      this as JobRequest,
    );
  }

  Map<String, dynamic> toMap() {
    return JobRequestMapper.ensureInitialized().encodeMap<JobRequest>(
      this as JobRequest,
    );
  }

  JobRequestCopyWith<JobRequest, JobRequest, JobRequest> get copyWith =>
      _JobRequestCopyWithImpl<JobRequest, JobRequest>(
        this as JobRequest,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return JobRequestMapper.ensureInitialized().stringifyValue(
      this as JobRequest,
    );
  }

  @override
  bool operator ==(Object other) {
    return JobRequestMapper.ensureInitialized().equalsValue(
      this as JobRequest,
      other,
    );
  }

  @override
  int get hashCode {
    return JobRequestMapper.ensureInitialized().hashValue(this as JobRequest);
  }
}

extension JobRequestValueCopy<$R, $Out>
    on ObjectCopyWith<$R, JobRequest, $Out> {
  JobRequestCopyWith<$R, JobRequest, $Out> get $asJobRequest =>
      $base.as((v, t, t2) => _JobRequestCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class JobRequestCopyWith<$R, $In extends JobRequest, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get topicIds;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>
  get discordThreadIds;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>?
  get discordChannels;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>
  get takedownAuthors;
  ListCopyWith<
    $R,
    RequirementChange,
    RequirementChangeCopyWith<$R, RequirementChange, RequirementChange>
  >
  get requirementChanges;
  ListCopyWith<$R, List<String>, ObjectCopyWith<$R, List<String>, List<String>>>
  get authorAliasPeople;
  ListCopyWith<$R, List<String>, ObjectCopyWith<$R, List<String>, List<String>>>
  get authorAliasNotSame;
  ListCopyWith<$R, Correction, CorrectionCopyWith<$R, Correction, Correction>>
  get corrections;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get modIds;
  $R call({
    JobKind? kind,
    List<int>? topicIds,
    List<String>? discordThreadIds,
    ScopeType? scope,
    Set<ScrapeBoard>? boards,
    int? maxPagesMain,
    int? maxPagesLesser,
    int? maxPagesLibraries,
    bool? runLlm,
    bool? replayAllowed,
    int? testLimit,
    Set<ModSourceKind>? modSources,
    List<String>? discordChannels,
    int? modForumPages,
    int? moddingForumPages,
    bool? keepAllGameVersions,
    bool? collectMergeDebug,
    bool? oldRepoOnly,
    String? takedownModId,
    List<String>? takedownAuthors,
    String? takedownEntry,
    bool? publishAfter,
    List<RequirementChange>? requirementChanges,
    List<List<String>>? authorAliasPeople,
    List<List<String>>? authorAliasNotSame,
    bool? llmRereadAll,
    List<Correction>? corrections,
    ModFileScope? modFileScope,
    List<String>? modIds,
    bool? askAgain,
    bool? readModFiles,
  });
  JobRequestCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _JobRequestCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, JobRequest, $Out>
    implements JobRequestCopyWith<$R, JobRequest, $Out> {
  _JobRequestCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<JobRequest> $mapper =
      JobRequestMapper.ensureInitialized();
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get topicIds =>
      ListCopyWith(
        $value.topicIds,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(topicIds: v),
      );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>
  get discordThreadIds => ListCopyWith(
    $value.discordThreadIds,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(discordThreadIds: v),
  );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>?
  get discordChannels => $value.discordChannels != null
      ? ListCopyWith(
          $value.discordChannels!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(discordChannels: v),
        )
      : null;
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>
  get takedownAuthors => ListCopyWith(
    $value.takedownAuthors,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(takedownAuthors: v),
  );
  @override
  ListCopyWith<
    $R,
    RequirementChange,
    RequirementChangeCopyWith<$R, RequirementChange, RequirementChange>
  >
  get requirementChanges => ListCopyWith(
    $value.requirementChanges,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(requirementChanges: v),
  );
  @override
  ListCopyWith<$R, List<String>, ObjectCopyWith<$R, List<String>, List<String>>>
  get authorAliasPeople => ListCopyWith(
    $value.authorAliasPeople,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(authorAliasPeople: v),
  );
  @override
  ListCopyWith<$R, List<String>, ObjectCopyWith<$R, List<String>, List<String>>>
  get authorAliasNotSame => ListCopyWith(
    $value.authorAliasNotSame,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(authorAliasNotSame: v),
  );
  @override
  ListCopyWith<$R, Correction, CorrectionCopyWith<$R, Correction, Correction>>
  get corrections => ListCopyWith(
    $value.corrections,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(corrections: v),
  );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get modIds =>
      ListCopyWith(
        $value.modIds,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(modIds: v),
      );
  @override
  $R call({
    JobKind? kind,
    List<int>? topicIds,
    List<String>? discordThreadIds,
    ScopeType? scope,
    Set<ScrapeBoard>? boards,
    Object? maxPagesMain = $none,
    Object? maxPagesLesser = $none,
    Object? maxPagesLibraries = $none,
    bool? runLlm,
    bool? replayAllowed,
    int? testLimit,
    Set<ModSourceKind>? modSources,
    Object? discordChannels = $none,
    Object? modForumPages = $none,
    Object? moddingForumPages = $none,
    bool? keepAllGameVersions,
    bool? collectMergeDebug,
    bool? oldRepoOnly,
    Object? takedownModId = $none,
    List<String>? takedownAuthors,
    Object? takedownEntry = $none,
    bool? publishAfter,
    List<RequirementChange>? requirementChanges,
    List<List<String>>? authorAliasPeople,
    List<List<String>>? authorAliasNotSame,
    bool? llmRereadAll,
    List<Correction>? corrections,
    ModFileScope? modFileScope,
    List<String>? modIds,
    bool? askAgain,
    bool? readModFiles,
  }) => $apply(
    FieldCopyWithData({
      if (kind != null) #kind: kind,
      if (topicIds != null) #topicIds: topicIds,
      if (discordThreadIds != null) #discordThreadIds: discordThreadIds,
      if (scope != null) #scope: scope,
      if (boards != null) #boards: boards,
      if (maxPagesMain != $none) #maxPagesMain: maxPagesMain,
      if (maxPagesLesser != $none) #maxPagesLesser: maxPagesLesser,
      if (maxPagesLibraries != $none) #maxPagesLibraries: maxPagesLibraries,
      if (runLlm != null) #runLlm: runLlm,
      if (replayAllowed != null) #replayAllowed: replayAllowed,
      if (testLimit != null) #testLimit: testLimit,
      if (modSources != null) #modSources: modSources,
      if (discordChannels != $none) #discordChannels: discordChannels,
      if (modForumPages != $none) #modForumPages: modForumPages,
      if (moddingForumPages != $none) #moddingForumPages: moddingForumPages,
      if (keepAllGameVersions != null)
        #keepAllGameVersions: keepAllGameVersions,
      if (collectMergeDebug != null) #collectMergeDebug: collectMergeDebug,
      if (oldRepoOnly != null) #oldRepoOnly: oldRepoOnly,
      if (takedownModId != $none) #takedownModId: takedownModId,
      if (takedownAuthors != null) #takedownAuthors: takedownAuthors,
      if (takedownEntry != $none) #takedownEntry: takedownEntry,
      if (publishAfter != null) #publishAfter: publishAfter,
      if (requirementChanges != null) #requirementChanges: requirementChanges,
      if (authorAliasPeople != null) #authorAliasPeople: authorAliasPeople,
      if (authorAliasNotSame != null) #authorAliasNotSame: authorAliasNotSame,
      if (llmRereadAll != null) #llmRereadAll: llmRereadAll,
      if (corrections != null) #corrections: corrections,
      if (modFileScope != null) #modFileScope: modFileScope,
      if (modIds != null) #modIds: modIds,
      if (askAgain != null) #askAgain: askAgain,
      if (readModFiles != null) #readModFiles: readModFiles,
    }),
  );
  @override
  JobRequest $make(CopyWithData data) => JobRequest(
    kind: data.get(#kind, or: $value.kind),
    topicIds: data.get(#topicIds, or: $value.topicIds),
    discordThreadIds: data.get(#discordThreadIds, or: $value.discordThreadIds),
    scope: data.get(#scope, or: $value.scope),
    boards: data.get(#boards, or: $value.boards),
    maxPagesMain: data.get(#maxPagesMain, or: $value.maxPagesMain),
    maxPagesLesser: data.get(#maxPagesLesser, or: $value.maxPagesLesser),
    maxPagesLibraries: data.get(
      #maxPagesLibraries,
      or: $value.maxPagesLibraries,
    ),
    runLlm: data.get(#runLlm, or: $value.runLlm),
    replayAllowed: data.get(#replayAllowed, or: $value.replayAllowed),
    testLimit: data.get(#testLimit, or: $value.testLimit),
    modSources: data.get(#modSources, or: $value.modSources),
    discordChannels: data.get(#discordChannels, or: $value.discordChannels),
    modForumPages: data.get(#modForumPages, or: $value.modForumPages),
    moddingForumPages: data.get(
      #moddingForumPages,
      or: $value.moddingForumPages,
    ),
    keepAllGameVersions: data.get(
      #keepAllGameVersions,
      or: $value.keepAllGameVersions,
    ),
    collectMergeDebug: data.get(
      #collectMergeDebug,
      or: $value.collectMergeDebug,
    ),
    oldRepoOnly: data.get(#oldRepoOnly, or: $value.oldRepoOnly),
    takedownModId: data.get(#takedownModId, or: $value.takedownModId),
    takedownAuthors: data.get(#takedownAuthors, or: $value.takedownAuthors),
    takedownEntry: data.get(#takedownEntry, or: $value.takedownEntry),
    publishAfter: data.get(#publishAfter, or: $value.publishAfter),
    requirementChanges: data.get(
      #requirementChanges,
      or: $value.requirementChanges,
    ),
    authorAliasPeople: data.get(
      #authorAliasPeople,
      or: $value.authorAliasPeople,
    ),
    authorAliasNotSame: data.get(
      #authorAliasNotSame,
      or: $value.authorAliasNotSame,
    ),
    llmRereadAll: data.get(#llmRereadAll, or: $value.llmRereadAll),
    corrections: data.get(#corrections, or: $value.corrections),
    modFileScope: data.get(#modFileScope, or: $value.modFileScope),
    modIds: data.get(#modIds, or: $value.modIds),
    askAgain: data.get(#askAgain, or: $value.askAgain),
    readModFiles: data.get(#readModFiles, or: $value.readModFiles),
  );

  @override
  JobRequestCopyWith<$R2, JobRequest, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _JobRequestCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class RunCountersMapper extends ClassMapperBase<RunCounters> {
  RunCountersMapper._();

  static RunCountersMapper? _instance;
  static RunCountersMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = RunCountersMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'RunCounters';

  static int _$itemsDone(RunCounters v) => v.itemsDone;
  static const Field<RunCounters, int> _f$itemsDone = Field(
    'itemsDone',
    _$itemsDone,
    opt: true,
    def: 0,
  );
  static int _$itemsTotal(RunCounters v) => v.itemsTotal;
  static const Field<RunCounters, int> _f$itemsTotal = Field(
    'itemsTotal',
    _$itemsTotal,
    opt: true,
    def: 0,
  );
  static int _$errors(RunCounters v) => v.errors;
  static const Field<RunCounters, int> _f$errors = Field(
    'errors',
    _$errors,
    opt: true,
    def: 0,
  );
  static int _$llmCalls(RunCounters v) => v.llmCalls;
  static const Field<RunCounters, int> _f$llmCalls = Field(
    'llmCalls',
    _$llmCalls,
    opt: true,
    def: 0,
  );
  static int _$filesChecked(RunCounters v) => v.filesChecked;
  static const Field<RunCounters, int> _f$filesChecked = Field(
    'filesChecked',
    _$filesChecked,
    opt: true,
    def: 0,
  );
  static int _$partialReads(RunCounters v) => v.partialReads;
  static const Field<RunCounters, int> _f$partialReads = Field(
    'partialReads',
    _$partialReads,
    opt: true,
    def: 0,
  );
  static int _$wholeDownloads(RunCounters v) => v.wholeDownloads;
  static const Field<RunCounters, int> _f$wholeDownloads = Field(
    'wholeDownloads',
    _$wholeDownloads,
    opt: true,
    def: 0,
  );
  static int _$bytesDownloaded(RunCounters v) => v.bytesDownloaded;
  static const Field<RunCounters, int> _f$bytesDownloaded = Field(
    'bytesDownloaded',
    _$bytesDownloaded,
    opt: true,
    def: 0,
  );
  static int _$filesFailed(RunCounters v) => v.filesFailed;
  static const Field<RunCounters, int> _f$filesFailed = Field(
    'filesFailed',
    _$filesFailed,
    opt: true,
    def: 0,
  );

  @override
  final MappableFields<RunCounters> fields = const {
    #itemsDone: _f$itemsDone,
    #itemsTotal: _f$itemsTotal,
    #errors: _f$errors,
    #llmCalls: _f$llmCalls,
    #filesChecked: _f$filesChecked,
    #partialReads: _f$partialReads,
    #wholeDownloads: _f$wholeDownloads,
    #bytesDownloaded: _f$bytesDownloaded,
    #filesFailed: _f$filesFailed,
  };

  static RunCounters _instantiate(DecodingData data) {
    return RunCounters(
      itemsDone: data.dec(_f$itemsDone),
      itemsTotal: data.dec(_f$itemsTotal),
      errors: data.dec(_f$errors),
      llmCalls: data.dec(_f$llmCalls),
      filesChecked: data.dec(_f$filesChecked),
      partialReads: data.dec(_f$partialReads),
      wholeDownloads: data.dec(_f$wholeDownloads),
      bytesDownloaded: data.dec(_f$bytesDownloaded),
      filesFailed: data.dec(_f$filesFailed),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static RunCounters fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<RunCounters>(map);
  }

  static RunCounters fromJson(String json) {
    return ensureInitialized().decodeJson<RunCounters>(json);
  }
}

mixin RunCountersMappable {
  String toJson() {
    return RunCountersMapper.ensureInitialized().encodeJson<RunCounters>(
      this as RunCounters,
    );
  }

  Map<String, dynamic> toMap() {
    return RunCountersMapper.ensureInitialized().encodeMap<RunCounters>(
      this as RunCounters,
    );
  }

  RunCountersCopyWith<RunCounters, RunCounters, RunCounters> get copyWith =>
      _RunCountersCopyWithImpl<RunCounters, RunCounters>(
        this as RunCounters,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return RunCountersMapper.ensureInitialized().stringifyValue(
      this as RunCounters,
    );
  }

  @override
  bool operator ==(Object other) {
    return RunCountersMapper.ensureInitialized().equalsValue(
      this as RunCounters,
      other,
    );
  }

  @override
  int get hashCode {
    return RunCountersMapper.ensureInitialized().hashValue(this as RunCounters);
  }
}

extension RunCountersValueCopy<$R, $Out>
    on ObjectCopyWith<$R, RunCounters, $Out> {
  RunCountersCopyWith<$R, RunCounters, $Out> get $asRunCounters =>
      $base.as((v, t, t2) => _RunCountersCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class RunCountersCopyWith<$R, $In extends RunCounters, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    int? itemsDone,
    int? itemsTotal,
    int? errors,
    int? llmCalls,
    int? filesChecked,
    int? partialReads,
    int? wholeDownloads,
    int? bytesDownloaded,
    int? filesFailed,
  });
  RunCountersCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _RunCountersCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, RunCounters, $Out>
    implements RunCountersCopyWith<$R, RunCounters, $Out> {
  _RunCountersCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<RunCounters> $mapper =
      RunCountersMapper.ensureInitialized();
  @override
  $R call({
    int? itemsDone,
    int? itemsTotal,
    int? errors,
    int? llmCalls,
    int? filesChecked,
    int? partialReads,
    int? wholeDownloads,
    int? bytesDownloaded,
    int? filesFailed,
  }) => $apply(
    FieldCopyWithData({
      if (itemsDone != null) #itemsDone: itemsDone,
      if (itemsTotal != null) #itemsTotal: itemsTotal,
      if (errors != null) #errors: errors,
      if (llmCalls != null) #llmCalls: llmCalls,
      if (filesChecked != null) #filesChecked: filesChecked,
      if (partialReads != null) #partialReads: partialReads,
      if (wholeDownloads != null) #wholeDownloads: wholeDownloads,
      if (bytesDownloaded != null) #bytesDownloaded: bytesDownloaded,
      if (filesFailed != null) #filesFailed: filesFailed,
    }),
  );
  @override
  RunCounters $make(CopyWithData data) => RunCounters(
    itemsDone: data.get(#itemsDone, or: $value.itemsDone),
    itemsTotal: data.get(#itemsTotal, or: $value.itemsTotal),
    errors: data.get(#errors, or: $value.errors),
    llmCalls: data.get(#llmCalls, or: $value.llmCalls),
    filesChecked: data.get(#filesChecked, or: $value.filesChecked),
    partialReads: data.get(#partialReads, or: $value.partialReads),
    wholeDownloads: data.get(#wholeDownloads, or: $value.wholeDownloads),
    bytesDownloaded: data.get(#bytesDownloaded, or: $value.bytesDownloaded),
    filesFailed: data.get(#filesFailed, or: $value.filesFailed),
  );

  @override
  RunCountersCopyWith<$R2, RunCounters, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _RunCountersCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class RunRecordMapper extends ClassMapperBase<RunRecord> {
  RunRecordMapper._();

  static RunRecordMapper? _instance;
  static RunRecordMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = RunRecordMapper._());
      JobRequestMapper.ensureInitialized();
      RunStateMapper.ensureInitialized();
      RunCountersMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'RunRecord';

  static String _$id(RunRecord v) => v.id;
  static const Field<RunRecord, String> _f$id = Field('id', _$id);
  static JobRequest _$request(RunRecord v) => v.request;
  static const Field<RunRecord, JobRequest> _f$request = Field(
    'request',
    _$request,
  );
  static RunState _$state(RunRecord v) => v.state;
  static const Field<RunRecord, RunState> _f$state = Field('state', _$state);
  static DateTime? _$startedAt(RunRecord v) => v.startedAt;
  static const Field<RunRecord, DateTime> _f$startedAt = Field(
    'startedAt',
    _$startedAt,
    opt: true,
  );
  static DateTime? _$finishedAt(RunRecord v) => v.finishedAt;
  static const Field<RunRecord, DateTime> _f$finishedAt = Field(
    'finishedAt',
    _$finishedAt,
    opt: true,
  );
  static RunCounters _$counters(RunRecord v) => v.counters;
  static const Field<RunRecord, RunCounters> _f$counters = Field(
    'counters',
    _$counters,
    opt: true,
    def: const RunCounters(),
  );
  static String? _$guardrailStop(RunRecord v) => v.guardrailStop;
  static const Field<RunRecord, String> _f$guardrailStop = Field(
    'guardrailStop',
    _$guardrailStop,
    opt: true,
  );
  static String? _$errorMessage(RunRecord v) => v.errorMessage;
  static const Field<RunRecord, String> _f$errorMessage = Field(
    'errorMessage',
    _$errorMessage,
    opt: true,
  );
  static String _$logFileName(RunRecord v) => v.logFileName;
  static const Field<RunRecord, String> _f$logFileName = Field(
    'logFileName',
    _$logFileName,
  );

  @override
  final MappableFields<RunRecord> fields = const {
    #id: _f$id,
    #request: _f$request,
    #state: _f$state,
    #startedAt: _f$startedAt,
    #finishedAt: _f$finishedAt,
    #counters: _f$counters,
    #guardrailStop: _f$guardrailStop,
    #errorMessage: _f$errorMessage,
    #logFileName: _f$logFileName,
  };

  static RunRecord _instantiate(DecodingData data) {
    return RunRecord(
      id: data.dec(_f$id),
      request: data.dec(_f$request),
      state: data.dec(_f$state),
      startedAt: data.dec(_f$startedAt),
      finishedAt: data.dec(_f$finishedAt),
      counters: data.dec(_f$counters),
      guardrailStop: data.dec(_f$guardrailStop),
      errorMessage: data.dec(_f$errorMessage),
      logFileName: data.dec(_f$logFileName),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static RunRecord fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<RunRecord>(map);
  }

  static RunRecord fromJson(String json) {
    return ensureInitialized().decodeJson<RunRecord>(json);
  }
}

mixin RunRecordMappable {
  String toJson() {
    return RunRecordMapper.ensureInitialized().encodeJson<RunRecord>(
      this as RunRecord,
    );
  }

  Map<String, dynamic> toMap() {
    return RunRecordMapper.ensureInitialized().encodeMap<RunRecord>(
      this as RunRecord,
    );
  }

  RunRecordCopyWith<RunRecord, RunRecord, RunRecord> get copyWith =>
      _RunRecordCopyWithImpl<RunRecord, RunRecord>(
        this as RunRecord,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return RunRecordMapper.ensureInitialized().stringifyValue(
      this as RunRecord,
    );
  }

  @override
  bool operator ==(Object other) {
    return RunRecordMapper.ensureInitialized().equalsValue(
      this as RunRecord,
      other,
    );
  }

  @override
  int get hashCode {
    return RunRecordMapper.ensureInitialized().hashValue(this as RunRecord);
  }
}

extension RunRecordValueCopy<$R, $Out> on ObjectCopyWith<$R, RunRecord, $Out> {
  RunRecordCopyWith<$R, RunRecord, $Out> get $asRunRecord =>
      $base.as((v, t, t2) => _RunRecordCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class RunRecordCopyWith<$R, $In extends RunRecord, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  JobRequestCopyWith<$R, JobRequest, JobRequest> get request;
  RunCountersCopyWith<$R, RunCounters, RunCounters> get counters;
  $R call({
    String? id,
    JobRequest? request,
    RunState? state,
    DateTime? startedAt,
    DateTime? finishedAt,
    RunCounters? counters,
    String? guardrailStop,
    String? errorMessage,
    String? logFileName,
  });
  RunRecordCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _RunRecordCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, RunRecord, $Out>
    implements RunRecordCopyWith<$R, RunRecord, $Out> {
  _RunRecordCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<RunRecord> $mapper =
      RunRecordMapper.ensureInitialized();
  @override
  JobRequestCopyWith<$R, JobRequest, JobRequest> get request =>
      $value.request.copyWith.$chain((v) => call(request: v));
  @override
  RunCountersCopyWith<$R, RunCounters, RunCounters> get counters =>
      $value.counters.copyWith.$chain((v) => call(counters: v));
  @override
  $R call({
    String? id,
    JobRequest? request,
    RunState? state,
    Object? startedAt = $none,
    Object? finishedAt = $none,
    RunCounters? counters,
    Object? guardrailStop = $none,
    Object? errorMessage = $none,
    String? logFileName,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (request != null) #request: request,
      if (state != null) #state: state,
      if (startedAt != $none) #startedAt: startedAt,
      if (finishedAt != $none) #finishedAt: finishedAt,
      if (counters != null) #counters: counters,
      if (guardrailStop != $none) #guardrailStop: guardrailStop,
      if (errorMessage != $none) #errorMessage: errorMessage,
      if (logFileName != null) #logFileName: logFileName,
    }),
  );
  @override
  RunRecord $make(CopyWithData data) => RunRecord(
    id: data.get(#id, or: $value.id),
    request: data.get(#request, or: $value.request),
    state: data.get(#state, or: $value.state),
    startedAt: data.get(#startedAt, or: $value.startedAt),
    finishedAt: data.get(#finishedAt, or: $value.finishedAt),
    counters: data.get(#counters, or: $value.counters),
    guardrailStop: data.get(#guardrailStop, or: $value.guardrailStop),
    errorMessage: data.get(#errorMessage, or: $value.errorMessage),
    logFileName: data.get(#logFileName, or: $value.logFileName),
  );

  @override
  RunRecordCopyWith<$R2, RunRecord, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _RunRecordCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

