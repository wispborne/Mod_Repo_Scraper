// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_extraction.dart';

class SaveAnswerMapper extends EnumMapper<SaveAnswer> {
  SaveAnswerMapper._();

  static SaveAnswerMapper? _instance;
  static SaveAnswerMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = SaveAnswerMapper._());
    }
    return _instance!;
  }

  static SaveAnswer fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  SaveAnswer decode(dynamic value) {
    switch (value) {
      case r'yes':
        return SaveAnswer.yes;
      case r'no':
        return SaveAnswer.no;
      case r'depends':
        return SaveAnswer.depends;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(SaveAnswer self) {
    switch (self) {
      case SaveAnswer.yes:
        return r'yes';
      case SaveAnswer.no:
        return r'no';
      case SaveAnswer.depends:
        return r'depends';
    }
  }
}

extension SaveAnswerMapperExtension on SaveAnswer {
  String toValue() {
    SaveAnswerMapper.ensureInitialized();
    return MapperContainer.globals.toValue<SaveAnswer>(this) as String;
  }
}

class ConflictTypeMapper extends EnumMapper<ConflictType> {
  ConflictTypeMapper._();

  static ConflictTypeMapper? _instance;
  static ConflictTypeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ConflictTypeMapper._());
    }
    return _instance!;
  }

  static ConflictType fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ConflictType decode(dynamic value) {
    switch (value) {
      case r'technical':
        return ConflictType.technical;
      case r'gameplay':
        return ConflictType.gameplay;
      case r'withNotes':
        return ConflictType.withNotes;
      case r'other':
        return ConflictType.other;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ConflictType self) {
    switch (self) {
      case ConflictType.technical:
        return r'technical';
      case ConflictType.gameplay:
        return r'gameplay';
      case ConflictType.withNotes:
        return r'withNotes';
      case ConflictType.other:
        return r'other';
    }
  }
}

extension ConflictTypeMapperExtension on ConflictType {
  String toValue() {
    ConflictTypeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ConflictType>(this) as String;
  }
}

class AiUseAreaMapper extends EnumMapper<AiUseArea> {
  AiUseAreaMapper._();

  static AiUseAreaMapper? _instance;
  static AiUseAreaMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AiUseAreaMapper._());
    }
    return _instance!;
  }

  static AiUseArea fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  AiUseArea decode(dynamic value) {
    switch (value) {
      case r'portraits':
        return AiUseArea.portraits;
      case r'illustrations':
        return AiUseArea.illustrations;
      case r'sprites':
        return AiUseArea.sprites;
      case r'icons':
        return AiUseArea.icons;
      case r'music':
        return AiUseArea.music;
      case r'voice':
        return AiUseArea.voice;
      case r'writing':
        return AiUseArea.writing;
      case r'translation':
        return AiUseArea.translation;
      case r'code':
        return AiUseArea.code;
      case r'other':
        return AiUseArea.other;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(AiUseArea self) {
    switch (self) {
      case AiUseArea.portraits:
        return r'portraits';
      case AiUseArea.illustrations:
        return r'illustrations';
      case AiUseArea.sprites:
        return r'sprites';
      case AiUseArea.icons:
        return r'icons';
      case AiUseArea.music:
        return r'music';
      case AiUseArea.voice:
        return r'voice';
      case AiUseArea.writing:
        return r'writing';
      case AiUseArea.translation:
        return r'translation';
      case AiUseArea.code:
        return r'code';
      case AiUseArea.other:
        return r'other';
    }
  }
}

extension AiUseAreaMapperExtension on AiUseArea {
  String toValue() {
    AiUseAreaMapper.ensureInitialized();
    return MapperContainer.globals.toValue<AiUseArea>(this) as String;
  }
}

class AiUseHowMapper extends EnumMapper<AiUseHow> {
  AiUseHowMapper._();

  static AiUseHowMapper? _instance;
  static AiUseHowMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AiUseHowMapper._());
    }
    return _instance!;
  }

  static AiUseHow fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  AiUseHow decode(dynamic value) {
    switch (value) {
      case r'generated':
        return AiUseHow.generated;
      case r'edited':
        return AiUseHow.edited;
      case r'assisted':
        return AiUseHow.assisted;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(AiUseHow self) {
    switch (self) {
      case AiUseHow.generated:
        return r'generated';
      case AiUseHow.edited:
        return r'edited';
      case AiUseHow.assisted:
        return r'assisted';
    }
  }
}

extension AiUseHowMapperExtension on AiUseHow {
  String toValue() {
    AiUseHowMapper.ensureInitialized();
    return MapperContainer.globals.toValue<AiUseHow>(this) as String;
  }
}

class AiUseExtentMapper extends EnumMapper<AiUseExtent> {
  AiUseExtentMapper._();

  static AiUseExtentMapper? _instance;
  static AiUseExtentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AiUseExtentMapper._());
    }
    return _instance!;
  }

  static AiUseExtent fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  AiUseExtent decode(dynamic value) {
    switch (value) {
      case r'all':
        return AiUseExtent.all;
      case r'most':
        return AiUseExtent.most;
      case r'some':
        return AiUseExtent.some;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(AiUseExtent self) {
    switch (self) {
      case AiUseExtent.all:
        return r'all';
      case AiUseExtent.most:
        return r'most';
      case AiUseExtent.some:
        return r'some';
    }
  }
}

extension AiUseExtentMapperExtension on AiUseExtent {
  String toValue() {
    AiUseExtentMapper.ensureInitialized();
    return MapperContainer.globals.toValue<AiUseExtent>(this) as String;
  }
}

class LlmSaveAnswerMapper extends ClassMapperBase<LlmSaveAnswer> {
  LlmSaveAnswerMapper._();

  static LlmSaveAnswerMapper? _instance;
  static LlmSaveAnswerMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmSaveAnswerMapper._());
      SaveAnswerMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmSaveAnswer';

  static String _$quote(LlmSaveAnswer v) => v.quote;
  static const Field<LlmSaveAnswer, String> _f$quote = Field('quote', _$quote);
  static SaveAnswer? _$answer(LlmSaveAnswer v) => v.answer;
  static const Field<LlmSaveAnswer, SaveAnswer> _f$answer = Field(
    'answer',
    _$answer,
    opt: true,
  );

  @override
  final MappableFields<LlmSaveAnswer> fields = const {
    #quote: _f$quote,
    #answer: _f$answer,
  };
  @override
  final bool ignoreNull = true;

  static LlmSaveAnswer _instantiate(DecodingData data) {
    return LlmSaveAnswer(
      quote: data.dec(_f$quote),
      answer: data.dec(_f$answer),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmSaveAnswer fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmSaveAnswer>(map);
  }

  static LlmSaveAnswer fromJson(String json) {
    return ensureInitialized().decodeJson<LlmSaveAnswer>(json);
  }
}

mixin LlmSaveAnswerMappable {
  String toJson() {
    return LlmSaveAnswerMapper.ensureInitialized().encodeJson<LlmSaveAnswer>(
      this as LlmSaveAnswer,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmSaveAnswerMapper.ensureInitialized().encodeMap<LlmSaveAnswer>(
      this as LlmSaveAnswer,
    );
  }

  LlmSaveAnswerCopyWith<LlmSaveAnswer, LlmSaveAnswer, LlmSaveAnswer>
  get copyWith => _LlmSaveAnswerCopyWithImpl<LlmSaveAnswer, LlmSaveAnswer>(
    this as LlmSaveAnswer,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmSaveAnswerMapper.ensureInitialized().stringifyValue(
      this as LlmSaveAnswer,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmSaveAnswerMapper.ensureInitialized().equalsValue(
      this as LlmSaveAnswer,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmSaveAnswerMapper.ensureInitialized().hashValue(
      this as LlmSaveAnswer,
    );
  }
}

extension LlmSaveAnswerValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmSaveAnswer, $Out> {
  LlmSaveAnswerCopyWith<$R, LlmSaveAnswer, $Out> get $asLlmSaveAnswer =>
      $base.as((v, t, t2) => _LlmSaveAnswerCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmSaveAnswerCopyWith<$R, $In extends LlmSaveAnswer, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? quote, SaveAnswer? answer});
  LlmSaveAnswerCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmSaveAnswerCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmSaveAnswer, $Out>
    implements LlmSaveAnswerCopyWith<$R, LlmSaveAnswer, $Out> {
  _LlmSaveAnswerCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmSaveAnswer> $mapper =
      LlmSaveAnswerMapper.ensureInitialized();
  @override
  $R call({String? quote, Object? answer = $none}) => $apply(
    FieldCopyWithData({
      if (quote != null) #quote: quote,
      if (answer != $none) #answer: answer,
    }),
  );
  @override
  LlmSaveAnswer $make(CopyWithData data) => LlmSaveAnswer(
    quote: data.get(#quote, or: $value.quote),
    answer: data.get(#answer, or: $value.answer),
  );

  @override
  LlmSaveAnswerCopyWith<$R2, LlmSaveAnswer, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmSaveAnswerCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmUpdateNoteMapper extends ClassMapperBase<LlmUpdateNote> {
  LlmUpdateNoteMapper._();

  static LlmUpdateNoteMapper? _instance;
  static LlmUpdateNoteMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmUpdateNoteMapper._());
      SaveAnswerMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmUpdateNote';

  static String? _$version(LlmUpdateNote v) => v.version;
  static const Field<LlmUpdateNote, String> _f$version = Field(
    'version',
    _$version,
    opt: true,
  );
  static String _$quote(LlmUpdateNote v) => v.quote;
  static const Field<LlmUpdateNote, String> _f$quote = Field('quote', _$quote);
  static SaveAnswer? _$answer(LlmUpdateNote v) => v.answer;
  static const Field<LlmUpdateNote, SaveAnswer> _f$answer = Field(
    'answer',
    _$answer,
    opt: true,
  );

  @override
  final MappableFields<LlmUpdateNote> fields = const {
    #version: _f$version,
    #quote: _f$quote,
    #answer: _f$answer,
  };
  @override
  final bool ignoreNull = true;

  static LlmUpdateNote _instantiate(DecodingData data) {
    return LlmUpdateNote(
      version: data.dec(_f$version),
      quote: data.dec(_f$quote),
      answer: data.dec(_f$answer),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmUpdateNote fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmUpdateNote>(map);
  }

  static LlmUpdateNote fromJson(String json) {
    return ensureInitialized().decodeJson<LlmUpdateNote>(json);
  }
}

mixin LlmUpdateNoteMappable {
  String toJson() {
    return LlmUpdateNoteMapper.ensureInitialized().encodeJson<LlmUpdateNote>(
      this as LlmUpdateNote,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmUpdateNoteMapper.ensureInitialized().encodeMap<LlmUpdateNote>(
      this as LlmUpdateNote,
    );
  }

  LlmUpdateNoteCopyWith<LlmUpdateNote, LlmUpdateNote, LlmUpdateNote>
  get copyWith => _LlmUpdateNoteCopyWithImpl<LlmUpdateNote, LlmUpdateNote>(
    this as LlmUpdateNote,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmUpdateNoteMapper.ensureInitialized().stringifyValue(
      this as LlmUpdateNote,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmUpdateNoteMapper.ensureInitialized().equalsValue(
      this as LlmUpdateNote,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmUpdateNoteMapper.ensureInitialized().hashValue(
      this as LlmUpdateNote,
    );
  }
}

extension LlmUpdateNoteValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmUpdateNote, $Out> {
  LlmUpdateNoteCopyWith<$R, LlmUpdateNote, $Out> get $asLlmUpdateNote =>
      $base.as((v, t, t2) => _LlmUpdateNoteCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmUpdateNoteCopyWith<$R, $In extends LlmUpdateNote, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? version, String? quote, SaveAnswer? answer});
  LlmUpdateNoteCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmUpdateNoteCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmUpdateNote, $Out>
    implements LlmUpdateNoteCopyWith<$R, LlmUpdateNote, $Out> {
  _LlmUpdateNoteCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmUpdateNote> $mapper =
      LlmUpdateNoteMapper.ensureInitialized();
  @override
  $R call({Object? version = $none, String? quote, Object? answer = $none}) =>
      $apply(
        FieldCopyWithData({
          if (version != $none) #version: version,
          if (quote != null) #quote: quote,
          if (answer != $none) #answer: answer,
        }),
      );
  @override
  LlmUpdateNote $make(CopyWithData data) => LlmUpdateNote(
    version: data.get(#version, or: $value.version),
    quote: data.get(#quote, or: $value.quote),
    answer: data.get(#answer, or: $value.answer),
  );

  @override
  LlmUpdateNoteCopyWith<$R2, LlmUpdateNote, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmUpdateNoteCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmSaveCompatMapper extends ClassMapperBase<LlmSaveCompat> {
  LlmSaveCompatMapper._();

  static LlmSaveCompatMapper? _instance;
  static LlmSaveCompatMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmSaveCompatMapper._());
      LlmSaveAnswerMapper.ensureInitialized();
      LlmUpdateNoteMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmSaveCompat';

  static LlmSaveAnswer? _$adding(LlmSaveCompat v) => v.adding;
  static const Field<LlmSaveCompat, LlmSaveAnswer> _f$adding = Field(
    'adding',
    _$adding,
    opt: true,
  );
  static LlmSaveAnswer? _$removing(LlmSaveCompat v) => v.removing;
  static const Field<LlmSaveCompat, LlmSaveAnswer> _f$removing = Field(
    'removing',
    _$removing,
    opt: true,
  );
  static List<LlmUpdateNote>? _$updateNotes(LlmSaveCompat v) => v.updateNotes;
  static const Field<LlmSaveCompat, List<LlmUpdateNote>> _f$updateNotes = Field(
    'updateNotes',
    _$updateNotes,
    opt: true,
  );

  @override
  final MappableFields<LlmSaveCompat> fields = const {
    #adding: _f$adding,
    #removing: _f$removing,
    #updateNotes: _f$updateNotes,
  };
  @override
  final bool ignoreNull = true;

  static LlmSaveCompat _instantiate(DecodingData data) {
    return LlmSaveCompat(
      adding: data.dec(_f$adding),
      removing: data.dec(_f$removing),
      updateNotes: data.dec(_f$updateNotes),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmSaveCompat fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmSaveCompat>(map);
  }

  static LlmSaveCompat fromJson(String json) {
    return ensureInitialized().decodeJson<LlmSaveCompat>(json);
  }
}

mixin LlmSaveCompatMappable {
  String toJson() {
    return LlmSaveCompatMapper.ensureInitialized().encodeJson<LlmSaveCompat>(
      this as LlmSaveCompat,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmSaveCompatMapper.ensureInitialized().encodeMap<LlmSaveCompat>(
      this as LlmSaveCompat,
    );
  }

  LlmSaveCompatCopyWith<LlmSaveCompat, LlmSaveCompat, LlmSaveCompat>
  get copyWith => _LlmSaveCompatCopyWithImpl<LlmSaveCompat, LlmSaveCompat>(
    this as LlmSaveCompat,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmSaveCompatMapper.ensureInitialized().stringifyValue(
      this as LlmSaveCompat,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmSaveCompatMapper.ensureInitialized().equalsValue(
      this as LlmSaveCompat,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmSaveCompatMapper.ensureInitialized().hashValue(
      this as LlmSaveCompat,
    );
  }
}

extension LlmSaveCompatValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmSaveCompat, $Out> {
  LlmSaveCompatCopyWith<$R, LlmSaveCompat, $Out> get $asLlmSaveCompat =>
      $base.as((v, t, t2) => _LlmSaveCompatCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmSaveCompatCopyWith<$R, $In extends LlmSaveCompat, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  LlmSaveAnswerCopyWith<$R, LlmSaveAnswer, LlmSaveAnswer>? get adding;
  LlmSaveAnswerCopyWith<$R, LlmSaveAnswer, LlmSaveAnswer>? get removing;
  ListCopyWith<
    $R,
    LlmUpdateNote,
    LlmUpdateNoteCopyWith<$R, LlmUpdateNote, LlmUpdateNote>
  >?
  get updateNotes;
  $R call({
    LlmSaveAnswer? adding,
    LlmSaveAnswer? removing,
    List<LlmUpdateNote>? updateNotes,
  });
  LlmSaveCompatCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmSaveCompatCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmSaveCompat, $Out>
    implements LlmSaveCompatCopyWith<$R, LlmSaveCompat, $Out> {
  _LlmSaveCompatCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmSaveCompat> $mapper =
      LlmSaveCompatMapper.ensureInitialized();
  @override
  LlmSaveAnswerCopyWith<$R, LlmSaveAnswer, LlmSaveAnswer>? get adding =>
      $value.adding?.copyWith.$chain((v) => call(adding: v));
  @override
  LlmSaveAnswerCopyWith<$R, LlmSaveAnswer, LlmSaveAnswer>? get removing =>
      $value.removing?.copyWith.$chain((v) => call(removing: v));
  @override
  ListCopyWith<
    $R,
    LlmUpdateNote,
    LlmUpdateNoteCopyWith<$R, LlmUpdateNote, LlmUpdateNote>
  >?
  get updateNotes => $value.updateNotes != null
      ? ListCopyWith(
          $value.updateNotes!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(updateNotes: v),
        )
      : null;
  @override
  $R call({
    Object? adding = $none,
    Object? removing = $none,
    Object? updateNotes = $none,
  }) => $apply(
    FieldCopyWithData({
      if (adding != $none) #adding: adding,
      if (removing != $none) #removing: removing,
      if (updateNotes != $none) #updateNotes: updateNotes,
    }),
  );
  @override
  LlmSaveCompat $make(CopyWithData data) => LlmSaveCompat(
    adding: data.get(#adding, or: $value.adding),
    removing: data.get(#removing, or: $value.removing),
    updateNotes: data.get(#updateNotes, or: $value.updateNotes),
  );

  @override
  LlmSaveCompatCopyWith<$R2, LlmSaveCompat, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmSaveCompatCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmConflictMapper extends ClassMapperBase<LlmConflict> {
  LlmConflictMapper._();

  static LlmConflictMapper? _instance;
  static LlmConflictMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmConflictMapper._());
      ConflictTypeMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmConflict';

  static String _$name(LlmConflict v) => v.name;
  static const Field<LlmConflict, String> _f$name = Field('name', _$name);
  static String _$quote(LlmConflict v) => v.quote;
  static const Field<LlmConflict, String> _f$quote = Field('quote', _$quote);
  static ConflictType? _$type(LlmConflict v) => v.type;
  static const Field<LlmConflict, ConflictType> _f$type = Field(
    'type',
    _$type,
    opt: true,
  );

  @override
  final MappableFields<LlmConflict> fields = const {
    #name: _f$name,
    #quote: _f$quote,
    #type: _f$type,
  };
  @override
  final bool ignoreNull = true;

  static LlmConflict _instantiate(DecodingData data) {
    return LlmConflict(
      name: data.dec(_f$name),
      quote: data.dec(_f$quote),
      type: data.dec(_f$type),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmConflict fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmConflict>(map);
  }

  static LlmConflict fromJson(String json) {
    return ensureInitialized().decodeJson<LlmConflict>(json);
  }
}

mixin LlmConflictMappable {
  String toJson() {
    return LlmConflictMapper.ensureInitialized().encodeJson<LlmConflict>(
      this as LlmConflict,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmConflictMapper.ensureInitialized().encodeMap<LlmConflict>(
      this as LlmConflict,
    );
  }

  LlmConflictCopyWith<LlmConflict, LlmConflict, LlmConflict> get copyWith =>
      _LlmConflictCopyWithImpl<LlmConflict, LlmConflict>(
        this as LlmConflict,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LlmConflictMapper.ensureInitialized().stringifyValue(
      this as LlmConflict,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmConflictMapper.ensureInitialized().equalsValue(
      this as LlmConflict,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmConflictMapper.ensureInitialized().hashValue(this as LlmConflict);
  }
}

extension LlmConflictValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmConflict, $Out> {
  LlmConflictCopyWith<$R, LlmConflict, $Out> get $asLlmConflict =>
      $base.as((v, t, t2) => _LlmConflictCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmConflictCopyWith<$R, $In extends LlmConflict, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? name, String? quote, ConflictType? type});
  LlmConflictCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmConflictCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmConflict, $Out>
    implements LlmConflictCopyWith<$R, LlmConflict, $Out> {
  _LlmConflictCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmConflict> $mapper =
      LlmConflictMapper.ensureInitialized();
  @override
  $R call({String? name, String? quote, Object? type = $none}) => $apply(
    FieldCopyWithData({
      if (name != null) #name: name,
      if (quote != null) #quote: quote,
      if (type != $none) #type: type,
    }),
  );
  @override
  LlmConflict $make(CopyWithData data) => LlmConflict(
    name: data.get(#name, or: $value.name),
    quote: data.get(#quote, or: $value.quote),
    type: data.get(#type, or: $value.type),
  );

  @override
  LlmConflictCopyWith<$R2, LlmConflict, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmConflictCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmAiUseEntryMapper extends ClassMapperBase<LlmAiUseEntry> {
  LlmAiUseEntryMapper._();

  static LlmAiUseEntryMapper? _instance;
  static LlmAiUseEntryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmAiUseEntryMapper._());
      AiUseAreaMapper.ensureInitialized();
      AiUseHowMapper.ensureInitialized();
      AiUseExtentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmAiUseEntry';

  static AiUseArea _$area(LlmAiUseEntry v) => v.area;
  static const Field<LlmAiUseEntry, AiUseArea> _f$area = Field('area', _$area);
  static AiUseHow? _$how(LlmAiUseEntry v) => v.how;
  static const Field<LlmAiUseEntry, AiUseHow> _f$how = Field(
    'how',
    _$how,
    opt: true,
  );
  static AiUseExtent? _$extent(LlmAiUseEntry v) => v.extent;
  static const Field<LlmAiUseEntry, AiUseExtent> _f$extent = Field(
    'extent',
    _$extent,
    opt: true,
  );
  static bool? _$isOptional(LlmAiUseEntry v) => v.isOptional;
  static const Field<LlmAiUseEntry, bool> _f$isOptional = Field(
    'isOptional',
    _$isOptional,
    opt: true,
  );

  @override
  final MappableFields<LlmAiUseEntry> fields = const {
    #area: _f$area,
    #how: _f$how,
    #extent: _f$extent,
    #isOptional: _f$isOptional,
  };
  @override
  final bool ignoreNull = true;

  static LlmAiUseEntry _instantiate(DecodingData data) {
    return LlmAiUseEntry(
      area: data.dec(_f$area),
      how: data.dec(_f$how),
      extent: data.dec(_f$extent),
      isOptional: data.dec(_f$isOptional),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmAiUseEntry fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmAiUseEntry>(map);
  }

  static LlmAiUseEntry fromJson(String json) {
    return ensureInitialized().decodeJson<LlmAiUseEntry>(json);
  }
}

mixin LlmAiUseEntryMappable {
  String toJson() {
    return LlmAiUseEntryMapper.ensureInitialized().encodeJson<LlmAiUseEntry>(
      this as LlmAiUseEntry,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmAiUseEntryMapper.ensureInitialized().encodeMap<LlmAiUseEntry>(
      this as LlmAiUseEntry,
    );
  }

  LlmAiUseEntryCopyWith<LlmAiUseEntry, LlmAiUseEntry, LlmAiUseEntry>
  get copyWith => _LlmAiUseEntryCopyWithImpl<LlmAiUseEntry, LlmAiUseEntry>(
    this as LlmAiUseEntry,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmAiUseEntryMapper.ensureInitialized().stringifyValue(
      this as LlmAiUseEntry,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmAiUseEntryMapper.ensureInitialized().equalsValue(
      this as LlmAiUseEntry,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmAiUseEntryMapper.ensureInitialized().hashValue(
      this as LlmAiUseEntry,
    );
  }
}

extension LlmAiUseEntryValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmAiUseEntry, $Out> {
  LlmAiUseEntryCopyWith<$R, LlmAiUseEntry, $Out> get $asLlmAiUseEntry =>
      $base.as((v, t, t2) => _LlmAiUseEntryCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmAiUseEntryCopyWith<$R, $In extends LlmAiUseEntry, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    AiUseArea? area,
    AiUseHow? how,
    AiUseExtent? extent,
    bool? isOptional,
  });
  LlmAiUseEntryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmAiUseEntryCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmAiUseEntry, $Out>
    implements LlmAiUseEntryCopyWith<$R, LlmAiUseEntry, $Out> {
  _LlmAiUseEntryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmAiUseEntry> $mapper =
      LlmAiUseEntryMapper.ensureInitialized();
  @override
  $R call({
    AiUseArea? area,
    Object? how = $none,
    Object? extent = $none,
    Object? isOptional = $none,
  }) => $apply(
    FieldCopyWithData({
      if (area != null) #area: area,
      if (how != $none) #how: how,
      if (extent != $none) #extent: extent,
      if (isOptional != $none) #isOptional: isOptional,
    }),
  );
  @override
  LlmAiUseEntry $make(CopyWithData data) => LlmAiUseEntry(
    area: data.get(#area, or: $value.area),
    how: data.get(#how, or: $value.how),
    extent: data.get(#extent, or: $value.extent),
    isOptional: data.get(#isOptional, or: $value.isOptional),
  );

  @override
  LlmAiUseEntryCopyWith<$R2, LlmAiUseEntry, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmAiUseEntryCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmAiUseMapper extends ClassMapperBase<LlmAiUse> {
  LlmAiUseMapper._();

  static LlmAiUseMapper? _instance;
  static LlmAiUseMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmAiUseMapper._());
      LlmAiUseEntryMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmAiUse';

  static String? _$quote(LlmAiUse v) => v.quote;
  static const Field<LlmAiUse, String> _f$quote = Field(
    'quote',
    _$quote,
    opt: true,
  );
  static bool? _$usesAi(LlmAiUse v) => v.usesAi;
  static const Field<LlmAiUse, bool> _f$usesAi = Field(
    'usesAi',
    _$usesAi,
    opt: true,
  );
  static List<LlmAiUseEntry>? _$uses(LlmAiUse v) => v.uses;
  static const Field<LlmAiUse, List<LlmAiUseEntry>> _f$uses = Field(
    'uses',
    _$uses,
    opt: true,
  );
  static List<String>? _$tools(LlmAiUse v) => v.tools;
  static const Field<LlmAiUse, List<String>> _f$tools = Field(
    'tools',
    _$tools,
    opt: true,
  );

  @override
  final MappableFields<LlmAiUse> fields = const {
    #quote: _f$quote,
    #usesAi: _f$usesAi,
    #uses: _f$uses,
    #tools: _f$tools,
  };
  @override
  final bool ignoreNull = true;

  static LlmAiUse _instantiate(DecodingData data) {
    return LlmAiUse(
      quote: data.dec(_f$quote),
      usesAi: data.dec(_f$usesAi),
      uses: data.dec(_f$uses),
      tools: data.dec(_f$tools),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmAiUse fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmAiUse>(map);
  }

  static LlmAiUse fromJson(String json) {
    return ensureInitialized().decodeJson<LlmAiUse>(json);
  }
}

mixin LlmAiUseMappable {
  String toJson() {
    return LlmAiUseMapper.ensureInitialized().encodeJson<LlmAiUse>(
      this as LlmAiUse,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmAiUseMapper.ensureInitialized().encodeMap<LlmAiUse>(
      this as LlmAiUse,
    );
  }

  LlmAiUseCopyWith<LlmAiUse, LlmAiUse, LlmAiUse> get copyWith =>
      _LlmAiUseCopyWithImpl<LlmAiUse, LlmAiUse>(
        this as LlmAiUse,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LlmAiUseMapper.ensureInitialized().stringifyValue(this as LlmAiUse);
  }

  @override
  bool operator ==(Object other) {
    return LlmAiUseMapper.ensureInitialized().equalsValue(
      this as LlmAiUse,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmAiUseMapper.ensureInitialized().hashValue(this as LlmAiUse);
  }
}

extension LlmAiUseValueCopy<$R, $Out> on ObjectCopyWith<$R, LlmAiUse, $Out> {
  LlmAiUseCopyWith<$R, LlmAiUse, $Out> get $asLlmAiUse =>
      $base.as((v, t, t2) => _LlmAiUseCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmAiUseCopyWith<$R, $In extends LlmAiUse, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    LlmAiUseEntry,
    LlmAiUseEntryCopyWith<$R, LlmAiUseEntry, LlmAiUseEntry>
  >?
  get uses;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get tools;
  $R call({
    String? quote,
    bool? usesAi,
    List<LlmAiUseEntry>? uses,
    List<String>? tools,
  });
  LlmAiUseCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmAiUseCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmAiUse, $Out>
    implements LlmAiUseCopyWith<$R, LlmAiUse, $Out> {
  _LlmAiUseCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmAiUse> $mapper =
      LlmAiUseMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    LlmAiUseEntry,
    LlmAiUseEntryCopyWith<$R, LlmAiUseEntry, LlmAiUseEntry>
  >?
  get uses => $value.uses != null
      ? ListCopyWith(
          $value.uses!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(uses: v),
        )
      : null;
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get tools =>
      $value.tools != null
      ? ListCopyWith(
          $value.tools!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(tools: v),
        )
      : null;
  @override
  $R call({
    Object? quote = $none,
    Object? usesAi = $none,
    Object? uses = $none,
    Object? tools = $none,
  }) => $apply(
    FieldCopyWithData({
      if (quote != $none) #quote: quote,
      if (usesAi != $none) #usesAi: usesAi,
      if (uses != $none) #uses: uses,
      if (tools != $none) #tools: tools,
    }),
  );
  @override
  LlmAiUse $make(CopyWithData data) => LlmAiUse(
    quote: data.get(#quote, or: $value.quote),
    usesAi: data.get(#usesAi, or: $value.usesAi),
    uses: data.get(#uses, or: $value.uses),
    tools: data.get(#tools, or: $value.tools),
  );

  @override
  LlmAiUseCopyWith<$R2, LlmAiUse, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmAiUseCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmChangelogMapper extends ClassMapperBase<LlmChangelog> {
  LlmChangelogMapper._();

  static LlmChangelogMapper? _instance;
  static LlmChangelogMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmChangelogMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LlmChangelog';

  static String? _$url(LlmChangelog v) => v.url;
  static const Field<LlmChangelog, String> _f$url = Field(
    'url',
    _$url,
    opt: true,
  );
  static Map<String, String>? _$entries(LlmChangelog v) => v.entries;
  static const Field<LlmChangelog, Map<String, String>> _f$entries = Field(
    'entries',
    _$entries,
    opt: true,
  );

  @override
  final MappableFields<LlmChangelog> fields = const {
    #url: _f$url,
    #entries: _f$entries,
  };
  @override
  final bool ignoreNull = true;

  static LlmChangelog _instantiate(DecodingData data) {
    return LlmChangelog(url: data.dec(_f$url), entries: data.dec(_f$entries));
  }

  @override
  final Function instantiate = _instantiate;

  static LlmChangelog fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmChangelog>(map);
  }

  static LlmChangelog fromJson(String json) {
    return ensureInitialized().decodeJson<LlmChangelog>(json);
  }
}

mixin LlmChangelogMappable {
  String toJson() {
    return LlmChangelogMapper.ensureInitialized().encodeJson<LlmChangelog>(
      this as LlmChangelog,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmChangelogMapper.ensureInitialized().encodeMap<LlmChangelog>(
      this as LlmChangelog,
    );
  }

  LlmChangelogCopyWith<LlmChangelog, LlmChangelog, LlmChangelog> get copyWith =>
      _LlmChangelogCopyWithImpl<LlmChangelog, LlmChangelog>(
        this as LlmChangelog,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LlmChangelogMapper.ensureInitialized().stringifyValue(
      this as LlmChangelog,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmChangelogMapper.ensureInitialized().equalsValue(
      this as LlmChangelog,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmChangelogMapper.ensureInitialized().hashValue(
      this as LlmChangelog,
    );
  }
}

extension LlmChangelogValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmChangelog, $Out> {
  LlmChangelogCopyWith<$R, LlmChangelog, $Out> get $asLlmChangelog =>
      $base.as((v, t, t2) => _LlmChangelogCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmChangelogCopyWith<$R, $In extends LlmChangelog, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, String, ObjectCopyWith<$R, String, String>>?
  get entries;
  $R call({String? url, Map<String, String>? entries});
  LlmChangelogCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmChangelogCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmChangelog, $Out>
    implements LlmChangelogCopyWith<$R, LlmChangelog, $Out> {
  _LlmChangelogCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmChangelog> $mapper =
      LlmChangelogMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, String, ObjectCopyWith<$R, String, String>>?
  get entries => $value.entries != null
      ? MapCopyWith(
          $value.entries!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(entries: v),
        )
      : null;
  @override
  $R call({Object? url = $none, Object? entries = $none}) => $apply(
    FieldCopyWithData({
      if (url != $none) #url: url,
      if (entries != $none) #entries: entries,
    }),
  );
  @override
  LlmChangelog $make(CopyWithData data) => LlmChangelog(
    url: data.get(#url, or: $value.url),
    entries: data.get(#entries, or: $value.entries),
  );

  @override
  LlmChangelogCopyWith<$R2, LlmChangelog, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmChangelogCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmReleaseMapper extends ClassMapperBase<LlmRelease> {
  LlmReleaseMapper._();

  static LlmReleaseMapper? _instance;
  static LlmReleaseMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmReleaseMapper._());
      LlmChangelogMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmRelease';

  static String? _$version(LlmRelease v) => v.version;
  static const Field<LlmRelease, String> _f$version = Field(
    'version',
    _$version,
    opt: true,
  );
  static LlmChangelog? _$changelog(LlmRelease v) => v.changelog;
  static const Field<LlmRelease, LlmChangelog> _f$changelog = Field(
    'changelog',
    _$changelog,
    opt: true,
  );

  @override
  final MappableFields<LlmRelease> fields = const {
    #version: _f$version,
    #changelog: _f$changelog,
  };
  @override
  final bool ignoreNull = true;

  static LlmRelease _instantiate(DecodingData data) {
    return LlmRelease(
      version: data.dec(_f$version),
      changelog: data.dec(_f$changelog),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmRelease fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmRelease>(map);
  }

  static LlmRelease fromJson(String json) {
    return ensureInitialized().decodeJson<LlmRelease>(json);
  }
}

mixin LlmReleaseMappable {
  String toJson() {
    return LlmReleaseMapper.ensureInitialized().encodeJson<LlmRelease>(
      this as LlmRelease,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmReleaseMapper.ensureInitialized().encodeMap<LlmRelease>(
      this as LlmRelease,
    );
  }

  LlmReleaseCopyWith<LlmRelease, LlmRelease, LlmRelease> get copyWith =>
      _LlmReleaseCopyWithImpl<LlmRelease, LlmRelease>(
        this as LlmRelease,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LlmReleaseMapper.ensureInitialized().stringifyValue(
      this as LlmRelease,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmReleaseMapper.ensureInitialized().equalsValue(
      this as LlmRelease,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmReleaseMapper.ensureInitialized().hashValue(this as LlmRelease);
  }
}

extension LlmReleaseValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmRelease, $Out> {
  LlmReleaseCopyWith<$R, LlmRelease, $Out> get $asLlmRelease =>
      $base.as((v, t, t2) => _LlmReleaseCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmReleaseCopyWith<$R, $In extends LlmRelease, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  LlmChangelogCopyWith<$R, LlmChangelog, LlmChangelog>? get changelog;
  $R call({String? version, LlmChangelog? changelog});
  LlmReleaseCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmReleaseCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmRelease, $Out>
    implements LlmReleaseCopyWith<$R, LlmRelease, $Out> {
  _LlmReleaseCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmRelease> $mapper =
      LlmReleaseMapper.ensureInitialized();
  @override
  LlmChangelogCopyWith<$R, LlmChangelog, LlmChangelog>? get changelog =>
      $value.changelog?.copyWith.$chain((v) => call(changelog: v));
  @override
  $R call({Object? version = $none, Object? changelog = $none}) => $apply(
    FieldCopyWithData({
      if (version != $none) #version: version,
      if (changelog != $none) #changelog: changelog,
    }),
  );
  @override
  LlmRelease $make(CopyWithData data) => LlmRelease(
    version: data.get(#version, or: $value.version),
    changelog: data.get(#changelog, or: $value.changelog),
  );

  @override
  LlmReleaseCopyWith<$R2, LlmRelease, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmReleaseCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmSupportLinkMapper extends ClassMapperBase<LlmSupportLink> {
  LlmSupportLinkMapper._();

  static LlmSupportLinkMapper? _instance;
  static LlmSupportLinkMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmSupportLinkMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LlmSupportLink';

  static String _$url(LlmSupportLink v) => v.url;
  static const Field<LlmSupportLink, String> _f$url = Field('url', _$url);
  static String _$type(LlmSupportLink v) => v.type;
  static const Field<LlmSupportLink, String> _f$type = Field('type', _$type);
  static String? _$label(LlmSupportLink v) => v.label;
  static const Field<LlmSupportLink, String> _f$label = Field(
    'label',
    _$label,
    opt: true,
  );

  @override
  final MappableFields<LlmSupportLink> fields = const {
    #url: _f$url,
    #type: _f$type,
    #label: _f$label,
  };
  @override
  final bool ignoreNull = true;

  static LlmSupportLink _instantiate(DecodingData data) {
    return LlmSupportLink(
      url: data.dec(_f$url),
      type: data.dec(_f$type),
      label: data.dec(_f$label),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmSupportLink fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmSupportLink>(map);
  }

  static LlmSupportLink fromJson(String json) {
    return ensureInitialized().decodeJson<LlmSupportLink>(json);
  }
}

mixin LlmSupportLinkMappable {
  String toJson() {
    return LlmSupportLinkMapper.ensureInitialized().encodeJson<LlmSupportLink>(
      this as LlmSupportLink,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmSupportLinkMapper.ensureInitialized().encodeMap<LlmSupportLink>(
      this as LlmSupportLink,
    );
  }

  LlmSupportLinkCopyWith<LlmSupportLink, LlmSupportLink, LlmSupportLink>
  get copyWith => _LlmSupportLinkCopyWithImpl<LlmSupportLink, LlmSupportLink>(
    this as LlmSupportLink,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmSupportLinkMapper.ensureInitialized().stringifyValue(
      this as LlmSupportLink,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmSupportLinkMapper.ensureInitialized().equalsValue(
      this as LlmSupportLink,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmSupportLinkMapper.ensureInitialized().hashValue(
      this as LlmSupportLink,
    );
  }
}

extension LlmSupportLinkValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmSupportLink, $Out> {
  LlmSupportLinkCopyWith<$R, LlmSupportLink, $Out> get $asLlmSupportLink =>
      $base.as((v, t, t2) => _LlmSupportLinkCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmSupportLinkCopyWith<$R, $In extends LlmSupportLink, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? url, String? type, String? label});
  LlmSupportLinkCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _LlmSupportLinkCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmSupportLink, $Out>
    implements LlmSupportLinkCopyWith<$R, LlmSupportLink, $Out> {
  _LlmSupportLinkCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmSupportLink> $mapper =
      LlmSupportLinkMapper.ensureInitialized();
  @override
  $R call({String? url, String? type, Object? label = $none}) => $apply(
    FieldCopyWithData({
      if (url != null) #url: url,
      if (type != null) #type: type,
      if (label != $none) #label: label,
    }),
  );
  @override
  LlmSupportLink $make(CopyWithData data) => LlmSupportLink(
    url: data.get(#url, or: $value.url),
    type: data.get(#type, or: $value.type),
    label: data.get(#label, or: $value.label),
  );

  @override
  LlmSupportLinkCopyWith<$R2, LlmSupportLink, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmSupportLinkCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmModSummaryMapper extends ClassMapperBase<LlmModSummary> {
  LlmModSummaryMapper._();

  static LlmModSummaryMapper? _instance;
  static LlmModSummaryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmModSummaryMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LlmModSummary';

  static String? _$sentence(LlmModSummary v) => v.sentence;
  static const Field<LlmModSummary, String> _f$sentence = Field(
    'sentence',
    _$sentence,
    opt: true,
  );
  static String? _$paragraph(LlmModSummary v) => v.paragraph;
  static const Field<LlmModSummary, String> _f$paragraph = Field(
    'paragraph',
    _$paragraph,
    opt: true,
  );

  @override
  final MappableFields<LlmModSummary> fields = const {
    #sentence: _f$sentence,
    #paragraph: _f$paragraph,
  };
  @override
  final bool ignoreNull = true;

  static LlmModSummary _instantiate(DecodingData data) {
    return LlmModSummary(
      sentence: data.dec(_f$sentence),
      paragraph: data.dec(_f$paragraph),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmModSummary fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmModSummary>(map);
  }

  static LlmModSummary fromJson(String json) {
    return ensureInitialized().decodeJson<LlmModSummary>(json);
  }
}

mixin LlmModSummaryMappable {
  String toJson() {
    return LlmModSummaryMapper.ensureInitialized().encodeJson<LlmModSummary>(
      this as LlmModSummary,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmModSummaryMapper.ensureInitialized().encodeMap<LlmModSummary>(
      this as LlmModSummary,
    );
  }

  LlmModSummaryCopyWith<LlmModSummary, LlmModSummary, LlmModSummary>
  get copyWith => _LlmModSummaryCopyWithImpl<LlmModSummary, LlmModSummary>(
    this as LlmModSummary,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmModSummaryMapper.ensureInitialized().stringifyValue(
      this as LlmModSummary,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmModSummaryMapper.ensureInitialized().equalsValue(
      this as LlmModSummary,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmModSummaryMapper.ensureInitialized().hashValue(
      this as LlmModSummary,
    );
  }
}

extension LlmModSummaryValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmModSummary, $Out> {
  LlmModSummaryCopyWith<$R, LlmModSummary, $Out> get $asLlmModSummary =>
      $base.as((v, t, t2) => _LlmModSummaryCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmModSummaryCopyWith<$R, $In extends LlmModSummary, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? sentence, String? paragraph});
  LlmModSummaryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmModSummaryCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmModSummary, $Out>
    implements LlmModSummaryCopyWith<$R, LlmModSummary, $Out> {
  _LlmModSummaryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmModSummary> $mapper =
      LlmModSummaryMapper.ensureInitialized();
  @override
  $R call({Object? sentence = $none, Object? paragraph = $none}) => $apply(
    FieldCopyWithData({
      if (sentence != $none) #sentence: sentence,
      if (paragraph != $none) #paragraph: paragraph,
    }),
  );
  @override
  LlmModSummary $make(CopyWithData data) => LlmModSummary(
    sentence: data.get(#sentence, or: $value.sentence),
    paragraph: data.get(#paragraph, or: $value.paragraph),
  );

  @override
  LlmModSummaryCopyWith<$R2, LlmModSummary, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmModSummaryCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmRequirementsMapper extends ClassMapperBase<LlmRequirements> {
  LlmRequirementsMapper._();

  static LlmRequirementsMapper? _instance;
  static LlmRequirementsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmRequirementsMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LlmRequirements';

  static List<String>? _$required(LlmRequirements v) => v.required;
  static const Field<LlmRequirements, List<String>> _f$required = Field(
    'required',
    _$required,
    opt: true,
  );
  static List<String>? _$optional(LlmRequirements v) => v.optional;
  static const Field<LlmRequirements, List<String>> _f$optional = Field(
    'optional',
    _$optional,
    opt: true,
  );

  @override
  final MappableFields<LlmRequirements> fields = const {
    #required: _f$required,
    #optional: _f$optional,
  };
  @override
  final bool ignoreNull = true;

  static LlmRequirements _instantiate(DecodingData data) {
    return LlmRequirements(
      required: data.dec(_f$required),
      optional: data.dec(_f$optional),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmRequirements fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmRequirements>(map);
  }

  static LlmRequirements fromJson(String json) {
    return ensureInitialized().decodeJson<LlmRequirements>(json);
  }
}

mixin LlmRequirementsMappable {
  String toJson() {
    return LlmRequirementsMapper.ensureInitialized()
        .encodeJson<LlmRequirements>(this as LlmRequirements);
  }

  Map<String, dynamic> toMap() {
    return LlmRequirementsMapper.ensureInitialized().encodeMap<LlmRequirements>(
      this as LlmRequirements,
    );
  }

  LlmRequirementsCopyWith<LlmRequirements, LlmRequirements, LlmRequirements>
  get copyWith =>
      _LlmRequirementsCopyWithImpl<LlmRequirements, LlmRequirements>(
        this as LlmRequirements,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LlmRequirementsMapper.ensureInitialized().stringifyValue(
      this as LlmRequirements,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmRequirementsMapper.ensureInitialized().equalsValue(
      this as LlmRequirements,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmRequirementsMapper.ensureInitialized().hashValue(
      this as LlmRequirements,
    );
  }
}

extension LlmRequirementsValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmRequirements, $Out> {
  LlmRequirementsCopyWith<$R, LlmRequirements, $Out> get $asLlmRequirements =>
      $base.as((v, t, t2) => _LlmRequirementsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmRequirementsCopyWith<$R, $In extends LlmRequirements, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get required;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get optional;
  $R call({List<String>? required, List<String>? optional});
  LlmRequirementsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _LlmRequirementsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmRequirements, $Out>
    implements LlmRequirementsCopyWith<$R, LlmRequirements, $Out> {
  _LlmRequirementsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmRequirements> $mapper =
      LlmRequirementsMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get required =>
      $value.required != null
      ? ListCopyWith(
          $value.required!,
          (v, t) => ObjectCopyWith(v, $identity, t),
          (v) => call(required: v),
        )
      : null;
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get optional =>
      $value.optional != null
      ? ListCopyWith(
          $value.optional!,
          (v, t) => ObjectCopyWith(v, $identity, t),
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
  LlmRequirements $make(CopyWithData data) => LlmRequirements(
    required: data.get(#required, or: $value.required),
    optional: data.get(#optional, or: $value.optional),
  );

  @override
  LlmRequirementsCopyWith<$R2, LlmRequirements, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmRequirementsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmSourceCodeMapper extends ClassMapperBase<LlmSourceCode> {
  LlmSourceCodeMapper._();

  static LlmSourceCodeMapper? _instance;
  static LlmSourceCodeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmSourceCodeMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LlmSourceCode';

  static String? _$url(LlmSourceCode v) => v.url;
  static const Field<LlmSourceCode, String> _f$url = Field(
    'url',
    _$url,
    opt: true,
  );
  static String? _$license(LlmSourceCode v) => v.license;
  static const Field<LlmSourceCode, String> _f$license = Field(
    'license',
    _$license,
    opt: true,
  );

  @override
  final MappableFields<LlmSourceCode> fields = const {
    #url: _f$url,
    #license: _f$license,
  };
  @override
  final bool ignoreNull = true;

  static LlmSourceCode _instantiate(DecodingData data) {
    return LlmSourceCode(url: data.dec(_f$url), license: data.dec(_f$license));
  }

  @override
  final Function instantiate = _instantiate;

  static LlmSourceCode fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmSourceCode>(map);
  }

  static LlmSourceCode fromJson(String json) {
    return ensureInitialized().decodeJson<LlmSourceCode>(json);
  }
}

mixin LlmSourceCodeMappable {
  String toJson() {
    return LlmSourceCodeMapper.ensureInitialized().encodeJson<LlmSourceCode>(
      this as LlmSourceCode,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmSourceCodeMapper.ensureInitialized().encodeMap<LlmSourceCode>(
      this as LlmSourceCode,
    );
  }

  LlmSourceCodeCopyWith<LlmSourceCode, LlmSourceCode, LlmSourceCode>
  get copyWith => _LlmSourceCodeCopyWithImpl<LlmSourceCode, LlmSourceCode>(
    this as LlmSourceCode,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmSourceCodeMapper.ensureInitialized().stringifyValue(
      this as LlmSourceCode,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmSourceCodeMapper.ensureInitialized().equalsValue(
      this as LlmSourceCode,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmSourceCodeMapper.ensureInitialized().hashValue(
      this as LlmSourceCode,
    );
  }
}

extension LlmSourceCodeValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmSourceCode, $Out> {
  LlmSourceCodeCopyWith<$R, LlmSourceCode, $Out> get $asLlmSourceCode =>
      $base.as((v, t, t2) => _LlmSourceCodeCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmSourceCodeCopyWith<$R, $In extends LlmSourceCode, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? url, String? license});
  LlmSourceCodeCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmSourceCodeCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmSourceCode, $Out>
    implements LlmSourceCodeCopyWith<$R, LlmSourceCode, $Out> {
  _LlmSourceCodeCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmSourceCode> $mapper =
      LlmSourceCodeMapper.ensureInitialized();
  @override
  $R call({Object? url = $none, Object? license = $none}) => $apply(
    FieldCopyWithData({
      if (url != $none) #url: url,
      if (license != $none) #license: license,
    }),
  );
  @override
  LlmSourceCode $make(CopyWithData data) => LlmSourceCode(
    url: data.get(#url, or: $value.url),
    license: data.get(#license, or: $value.license),
  );

  @override
  LlmSourceCodeCopyWith<$R2, LlmSourceCode, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmSourceCodeCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmDescriptionMapper extends ClassMapperBase<LlmDescription> {
  LlmDescriptionMapper._();

  static LlmDescriptionMapper? _instance;
  static LlmDescriptionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmDescriptionMapper._());
      LlmModSummaryMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmDescription';

  static String? _$startsWith(LlmDescription v) => v.startsWith;
  static const Field<LlmDescription, String> _f$startsWith = Field(
    'startsWith',
    _$startsWith,
    opt: true,
  );
  static String? _$endsWith(LlmDescription v) => v.endsWith;
  static const Field<LlmDescription, String> _f$endsWith = Field(
    'endsWith',
    _$endsWith,
    opt: true,
  );
  static LlmModSummary? _$summary(LlmDescription v) => v.summary;
  static const Field<LlmDescription, LlmModSummary> _f$summary = Field(
    'summary',
    _$summary,
    opt: true,
  );

  @override
  final MappableFields<LlmDescription> fields = const {
    #startsWith: _f$startsWith,
    #endsWith: _f$endsWith,
    #summary: _f$summary,
  };
  @override
  final bool ignoreNull = true;

  static LlmDescription _instantiate(DecodingData data) {
    return LlmDescription(
      startsWith: data.dec(_f$startsWith),
      endsWith: data.dec(_f$endsWith),
      summary: data.dec(_f$summary),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmDescription fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmDescription>(map);
  }

  static LlmDescription fromJson(String json) {
    return ensureInitialized().decodeJson<LlmDescription>(json);
  }
}

mixin LlmDescriptionMappable {
  String toJson() {
    return LlmDescriptionMapper.ensureInitialized().encodeJson<LlmDescription>(
      this as LlmDescription,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmDescriptionMapper.ensureInitialized().encodeMap<LlmDescription>(
      this as LlmDescription,
    );
  }

  LlmDescriptionCopyWith<LlmDescription, LlmDescription, LlmDescription>
  get copyWith => _LlmDescriptionCopyWithImpl<LlmDescription, LlmDescription>(
    this as LlmDescription,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmDescriptionMapper.ensureInitialized().stringifyValue(
      this as LlmDescription,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmDescriptionMapper.ensureInitialized().equalsValue(
      this as LlmDescription,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmDescriptionMapper.ensureInitialized().hashValue(
      this as LlmDescription,
    );
  }
}

extension LlmDescriptionValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmDescription, $Out> {
  LlmDescriptionCopyWith<$R, LlmDescription, $Out> get $asLlmDescription =>
      $base.as((v, t, t2) => _LlmDescriptionCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmDescriptionCopyWith<$R, $In extends LlmDescription, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  LlmModSummaryCopyWith<$R, LlmModSummary, LlmModSummary>? get summary;
  $R call({String? startsWith, String? endsWith, LlmModSummary? summary});
  LlmDescriptionCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _LlmDescriptionCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmDescription, $Out>
    implements LlmDescriptionCopyWith<$R, LlmDescription, $Out> {
  _LlmDescriptionCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmDescription> $mapper =
      LlmDescriptionMapper.ensureInitialized();
  @override
  LlmModSummaryCopyWith<$R, LlmModSummary, LlmModSummary>? get summary =>
      $value.summary?.copyWith.$chain((v) => call(summary: v));
  @override
  $R call({
    Object? startsWith = $none,
    Object? endsWith = $none,
    Object? summary = $none,
  }) => $apply(
    FieldCopyWithData({
      if (startsWith != $none) #startsWith: startsWith,
      if (endsWith != $none) #endsWith: endsWith,
      if (summary != $none) #summary: summary,
    }),
  );
  @override
  LlmDescription $make(CopyWithData data) => LlmDescription(
    startsWith: data.get(#startsWith, or: $value.startsWith),
    endsWith: data.get(#endsWith, or: $value.endsWith),
    summary: data.get(#summary, or: $value.summary),
  );

  @override
  LlmDescriptionCopyWith<$R2, LlmDescription, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmDescriptionCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmDownloadMapper extends ClassMapperBase<LlmDownload> {
  LlmDownloadMapper._();

  static LlmDownloadMapper? _instance;
  static LlmDownloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmDownloadMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LlmDownload';

  static String _$url(LlmDownload v) => v.url;
  static const Field<LlmDownload, String> _f$url = Field(
    'url',
    _$url,
    opt: true,
    def: '',
  );
  static String _$label(LlmDownload v) => v.label;
  static const Field<LlmDownload, String> _f$label = Field(
    'label',
    _$label,
    opt: true,
    def: '',
  );
  static String _$type(LlmDownload v) => v.type;
  static const Field<LlmDownload, String> _f$type = Field(
    'type',
    _$type,
    opt: true,
    def: LlmDownloadType.direct,
  );
  static String? _$resolvedDirectUrl(LlmDownload v) => v.resolvedDirectUrl;
  static const Field<LlmDownload, String> _f$resolvedDirectUrl = Field(
    'resolvedDirectUrl',
    _$resolvedDirectUrl,
    opt: true,
  );
  static String _$sourceHost(LlmDownload v) => v.sourceHost;
  static const Field<LlmDownload, String> _f$sourceHost = Field(
    'sourceHost',
    _$sourceHost,
    opt: true,
    def: '',
  );
  static String? _$fileName(LlmDownload v) => v.fileName;
  static const Field<LlmDownload, String> _f$fileName = Field(
    'fileName',
    _$fileName,
    opt: true,
  );
  static String _$confidence(LlmDownload v) => v.confidence;
  static const Field<LlmDownload, String> _f$confidence = Field(
    'confidence',
    _$confidence,
    opt: true,
    def: 'medium',
  );
  static bool _$requiresManualStep(LlmDownload v) => v.requiresManualStep;
  static const Field<LlmDownload, bool> _f$requiresManualStep = Field(
    'requiresManualStep',
    _$requiresManualStep,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<LlmDownload> fields = const {
    #url: _f$url,
    #label: _f$label,
    #type: _f$type,
    #resolvedDirectUrl: _f$resolvedDirectUrl,
    #sourceHost: _f$sourceHost,
    #fileName: _f$fileName,
    #confidence: _f$confidence,
    #requiresManualStep: _f$requiresManualStep,
  };
  @override
  final bool ignoreNull = true;

  static LlmDownload _instantiate(DecodingData data) {
    return LlmDownload(
      url: data.dec(_f$url),
      label: data.dec(_f$label),
      type: data.dec(_f$type),
      resolvedDirectUrl: data.dec(_f$resolvedDirectUrl),
      sourceHost: data.dec(_f$sourceHost),
      fileName: data.dec(_f$fileName),
      confidence: data.dec(_f$confidence),
      requiresManualStep: data.dec(_f$requiresManualStep),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmDownload fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmDownload>(map);
  }

  static LlmDownload fromJson(String json) {
    return ensureInitialized().decodeJson<LlmDownload>(json);
  }
}

mixin LlmDownloadMappable {
  String toJson() {
    return LlmDownloadMapper.ensureInitialized().encodeJson<LlmDownload>(
      this as LlmDownload,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmDownloadMapper.ensureInitialized().encodeMap<LlmDownload>(
      this as LlmDownload,
    );
  }

  LlmDownloadCopyWith<LlmDownload, LlmDownload, LlmDownload> get copyWith =>
      _LlmDownloadCopyWithImpl<LlmDownload, LlmDownload>(
        this as LlmDownload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LlmDownloadMapper.ensureInitialized().stringifyValue(
      this as LlmDownload,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmDownloadMapper.ensureInitialized().equalsValue(
      this as LlmDownload,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmDownloadMapper.ensureInitialized().hashValue(this as LlmDownload);
  }
}

extension LlmDownloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmDownload, $Out> {
  LlmDownloadCopyWith<$R, LlmDownload, $Out> get $asLlmDownload =>
      $base.as((v, t, t2) => _LlmDownloadCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmDownloadCopyWith<$R, $In extends LlmDownload, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    String? url,
    String? label,
    String? type,
    String? resolvedDirectUrl,
    String? sourceHost,
    String? fileName,
    String? confidence,
    bool? requiresManualStep,
  });
  LlmDownloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmDownloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmDownload, $Out>
    implements LlmDownloadCopyWith<$R, LlmDownload, $Out> {
  _LlmDownloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmDownload> $mapper =
      LlmDownloadMapper.ensureInitialized();
  @override
  $R call({
    String? url,
    String? label,
    String? type,
    Object? resolvedDirectUrl = $none,
    String? sourceHost,
    Object? fileName = $none,
    String? confidence,
    bool? requiresManualStep,
  }) => $apply(
    FieldCopyWithData({
      if (url != null) #url: url,
      if (label != null) #label: label,
      if (type != null) #type: type,
      if (resolvedDirectUrl != $none) #resolvedDirectUrl: resolvedDirectUrl,
      if (sourceHost != null) #sourceHost: sourceHost,
      if (fileName != $none) #fileName: fileName,
      if (confidence != null) #confidence: confidence,
      if (requiresManualStep != null) #requiresManualStep: requiresManualStep,
    }),
  );
  @override
  LlmDownload $make(CopyWithData data) => LlmDownload(
    url: data.get(#url, or: $value.url),
    label: data.get(#label, or: $value.label),
    type: data.get(#type, or: $value.type),
    resolvedDirectUrl: data.get(
      #resolvedDirectUrl,
      or: $value.resolvedDirectUrl,
    ),
    sourceHost: data.get(#sourceHost, or: $value.sourceHost),
    fileName: data.get(#fileName, or: $value.fileName),
    confidence: data.get(#confidence, or: $value.confidence),
    requiresManualStep: data.get(
      #requiresManualStep,
      or: $value.requiresManualStep,
    ),
  );

  @override
  LlmDownloadCopyWith<$R2, LlmDownload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmDownloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmModMapper extends ClassMapperBase<LlmMod> {
  LlmModMapper._();

  static LlmModMapper? _instance;
  static LlmModMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmModMapper._());
      LlmDownloadMapper.ensureInitialized();
      LlmReleaseMapper.ensureInitialized();
      LlmSaveCompatMapper.ensureInitialized();
      LlmRequirementsMapper.ensureInitialized();
      LlmConflictMapper.ensureInitialized();
      LlmAiUseMapper.ensureInitialized();
      LlmSourceCodeMapper.ensureInitialized();
      LlmSupportLinkMapper.ensureInitialized();
      LlmDescriptionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmMod';

  static String _$name(LlmMod v) => v.name;
  static const Field<LlmMod, String> _f$name = Field(
    'name',
    _$name,
    opt: true,
    def: '',
  );
  static String _$role(LlmMod v) => v.role;
  static const Field<LlmMod, String> _f$role = Field(
    'role',
    _$role,
    opt: true,
    def: LlmModRole.main,
  );
  static String? _$parentMod(LlmMod v) => v.parentMod;
  static const Field<LlmMod, String> _f$parentMod = Field(
    'parentMod',
    _$parentMod,
    opt: true,
  );
  static List<String>? _$types(LlmMod v) => v.types;
  static const Field<LlmMod, List<String>> _f$types = Field(
    'types',
    _$types,
    opt: true,
  );
  static List<LlmDownload> _$downloads(LlmMod v) => v.downloads;
  static const Field<LlmMod, List<LlmDownload>> _f$downloads = Field(
    'downloads',
    _$downloads,
    opt: true,
    def: const [],
  );
  static List<String>? _$nicknames(LlmMod v) => v.nicknames;
  static const Field<LlmMod, List<String>> _f$nicknames = Field(
    'nicknames',
    _$nicknames,
    opt: true,
  );
  static String? _$imageUrl(LlmMod v) => v.imageUrl;
  static const Field<LlmMod, String> _f$imageUrl = Field(
    'imageUrl',
    _$imageUrl,
    opt: true,
  );
  static LlmRelease? _$release(LlmMod v) => v.release;
  static const Field<LlmMod, LlmRelease> _f$release = Field(
    'release',
    _$release,
    opt: true,
  );
  static LlmSaveCompat? _$saveCompat(LlmMod v) => v.saveCompat;
  static const Field<LlmMod, LlmSaveCompat> _f$saveCompat = Field(
    'saveCompat',
    _$saveCompat,
    opt: true,
  );
  static LlmRequirements? _$requirements(LlmMod v) => v.requirements;
  static const Field<LlmMod, LlmRequirements> _f$requirements = Field(
    'requirements',
    _$requirements,
    opt: true,
  );
  static List<LlmConflict>? _$conflicts(LlmMod v) => v.conflicts;
  static const Field<LlmMod, List<LlmConflict>> _f$conflicts = Field(
    'conflicts',
    _$conflicts,
    opt: true,
  );
  static LlmAiUse? _$aiUse(LlmMod v) => v.aiUse;
  static const Field<LlmMod, LlmAiUse> _f$aiUse = Field(
    'aiUse',
    _$aiUse,
    opt: true,
  );
  static LlmSourceCode? _$sourceCode(LlmMod v) => v.sourceCode;
  static const Field<LlmMod, LlmSourceCode> _f$sourceCode = Field(
    'sourceCode',
    _$sourceCode,
    opt: true,
  );
  static List<LlmSupportLink>? _$supportLinks(LlmMod v) => v.supportLinks;
  static const Field<LlmMod, List<LlmSupportLink>> _f$supportLinks = Field(
    'supportLinks',
    _$supportLinks,
    opt: true,
  );
  static LlmDescription? _$description(LlmMod v) => v.description;
  static const Field<LlmMod, LlmDescription> _f$description = Field(
    'description',
    _$description,
    opt: true,
  );

  @override
  final MappableFields<LlmMod> fields = const {
    #name: _f$name,
    #role: _f$role,
    #parentMod: _f$parentMod,
    #types: _f$types,
    #downloads: _f$downloads,
    #nicknames: _f$nicknames,
    #imageUrl: _f$imageUrl,
    #release: _f$release,
    #saveCompat: _f$saveCompat,
    #requirements: _f$requirements,
    #conflicts: _f$conflicts,
    #aiUse: _f$aiUse,
    #sourceCode: _f$sourceCode,
    #supportLinks: _f$supportLinks,
    #description: _f$description,
  };
  @override
  final bool ignoreNull = true;

  static LlmMod _instantiate(DecodingData data) {
    return LlmMod(
      name: data.dec(_f$name),
      role: data.dec(_f$role),
      parentMod: data.dec(_f$parentMod),
      types: data.dec(_f$types),
      downloads: data.dec(_f$downloads),
      nicknames: data.dec(_f$nicknames),
      imageUrl: data.dec(_f$imageUrl),
      release: data.dec(_f$release),
      saveCompat: data.dec(_f$saveCompat),
      requirements: data.dec(_f$requirements),
      conflicts: data.dec(_f$conflicts),
      aiUse: data.dec(_f$aiUse),
      sourceCode: data.dec(_f$sourceCode),
      supportLinks: data.dec(_f$supportLinks),
      description: data.dec(_f$description),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LlmMod fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmMod>(map);
  }

  static LlmMod fromJson(String json) {
    return ensureInitialized().decodeJson<LlmMod>(json);
  }
}

mixin LlmModMappable {
  String toJson() {
    return LlmModMapper.ensureInitialized().encodeJson<LlmMod>(this as LlmMod);
  }

  Map<String, dynamic> toMap() {
    return LlmModMapper.ensureInitialized().encodeMap<LlmMod>(this as LlmMod);
  }

  LlmModCopyWith<LlmMod, LlmMod, LlmMod> get copyWith =>
      _LlmModCopyWithImpl<LlmMod, LlmMod>(this as LlmMod, $identity, $identity);
  @override
  String toString() {
    return LlmModMapper.ensureInitialized().stringifyValue(this as LlmMod);
  }

  @override
  bool operator ==(Object other) {
    return LlmModMapper.ensureInitialized().equalsValue(this as LlmMod, other);
  }

  @override
  int get hashCode {
    return LlmModMapper.ensureInitialized().hashValue(this as LlmMod);
  }
}

extension LlmModValueCopy<$R, $Out> on ObjectCopyWith<$R, LlmMod, $Out> {
  LlmModCopyWith<$R, LlmMod, $Out> get $asLlmMod =>
      $base.as((v, t, t2) => _LlmModCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmModCopyWith<$R, $In extends LlmMod, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get types;
  ListCopyWith<
    $R,
    LlmDownload,
    LlmDownloadCopyWith<$R, LlmDownload, LlmDownload>
  >
  get downloads;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>>? get nicknames;
  LlmReleaseCopyWith<$R, LlmRelease, LlmRelease>? get release;
  LlmSaveCompatCopyWith<$R, LlmSaveCompat, LlmSaveCompat>? get saveCompat;
  LlmRequirementsCopyWith<$R, LlmRequirements, LlmRequirements>?
  get requirements;
  ListCopyWith<
    $R,
    LlmConflict,
    LlmConflictCopyWith<$R, LlmConflict, LlmConflict>
  >?
  get conflicts;
  LlmAiUseCopyWith<$R, LlmAiUse, LlmAiUse>? get aiUse;
  LlmSourceCodeCopyWith<$R, LlmSourceCode, LlmSourceCode>? get sourceCode;
  ListCopyWith<
    $R,
    LlmSupportLink,
    LlmSupportLinkCopyWith<$R, LlmSupportLink, LlmSupportLink>
  >?
  get supportLinks;
  LlmDescriptionCopyWith<$R, LlmDescription, LlmDescription>? get description;
  $R call({
    String? name,
    String? role,
    String? parentMod,
    List<String>? types,
    List<LlmDownload>? downloads,
    List<String>? nicknames,
    String? imageUrl,
    LlmRelease? release,
    LlmSaveCompat? saveCompat,
    LlmRequirements? requirements,
    List<LlmConflict>? conflicts,
    LlmAiUse? aiUse,
    LlmSourceCode? sourceCode,
    List<LlmSupportLink>? supportLinks,
    LlmDescription? description,
  });
  LlmModCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmModCopyWithImpl<$R, $Out> extends ClassCopyWithBase<$R, LlmMod, $Out>
    implements LlmModCopyWith<$R, LlmMod, $Out> {
  _LlmModCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmMod> $mapper = LlmModMapper.ensureInitialized();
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
  ListCopyWith<
    $R,
    LlmDownload,
    LlmDownloadCopyWith<$R, LlmDownload, LlmDownload>
  >
  get downloads => ListCopyWith(
    $value.downloads,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(downloads: v),
  );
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
  LlmReleaseCopyWith<$R, LlmRelease, LlmRelease>? get release =>
      $value.release?.copyWith.$chain((v) => call(release: v));
  @override
  LlmSaveCompatCopyWith<$R, LlmSaveCompat, LlmSaveCompat>? get saveCompat =>
      $value.saveCompat?.copyWith.$chain((v) => call(saveCompat: v));
  @override
  LlmRequirementsCopyWith<$R, LlmRequirements, LlmRequirements>?
  get requirements =>
      $value.requirements?.copyWith.$chain((v) => call(requirements: v));
  @override
  ListCopyWith<
    $R,
    LlmConflict,
    LlmConflictCopyWith<$R, LlmConflict, LlmConflict>
  >?
  get conflicts => $value.conflicts != null
      ? ListCopyWith(
          $value.conflicts!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(conflicts: v),
        )
      : null;
  @override
  LlmAiUseCopyWith<$R, LlmAiUse, LlmAiUse>? get aiUse =>
      $value.aiUse?.copyWith.$chain((v) => call(aiUse: v));
  @override
  LlmSourceCodeCopyWith<$R, LlmSourceCode, LlmSourceCode>? get sourceCode =>
      $value.sourceCode?.copyWith.$chain((v) => call(sourceCode: v));
  @override
  ListCopyWith<
    $R,
    LlmSupportLink,
    LlmSupportLinkCopyWith<$R, LlmSupportLink, LlmSupportLink>
  >?
  get supportLinks => $value.supportLinks != null
      ? ListCopyWith(
          $value.supportLinks!,
          (v, t) => v.copyWith.$chain(t),
          (v) => call(supportLinks: v),
        )
      : null;
  @override
  LlmDescriptionCopyWith<$R, LlmDescription, LlmDescription>? get description =>
      $value.description?.copyWith.$chain((v) => call(description: v));
  @override
  $R call({
    String? name,
    String? role,
    Object? parentMod = $none,
    Object? types = $none,
    List<LlmDownload>? downloads,
    Object? nicknames = $none,
    Object? imageUrl = $none,
    Object? release = $none,
    Object? saveCompat = $none,
    Object? requirements = $none,
    Object? conflicts = $none,
    Object? aiUse = $none,
    Object? sourceCode = $none,
    Object? supportLinks = $none,
    Object? description = $none,
  }) => $apply(
    FieldCopyWithData({
      if (name != null) #name: name,
      if (role != null) #role: role,
      if (parentMod != $none) #parentMod: parentMod,
      if (types != $none) #types: types,
      if (downloads != null) #downloads: downloads,
      if (nicknames != $none) #nicknames: nicknames,
      if (imageUrl != $none) #imageUrl: imageUrl,
      if (release != $none) #release: release,
      if (saveCompat != $none) #saveCompat: saveCompat,
      if (requirements != $none) #requirements: requirements,
      if (conflicts != $none) #conflicts: conflicts,
      if (aiUse != $none) #aiUse: aiUse,
      if (sourceCode != $none) #sourceCode: sourceCode,
      if (supportLinks != $none) #supportLinks: supportLinks,
      if (description != $none) #description: description,
    }),
  );
  @override
  LlmMod $make(CopyWithData data) => LlmMod(
    name: data.get(#name, or: $value.name),
    role: data.get(#role, or: $value.role),
    parentMod: data.get(#parentMod, or: $value.parentMod),
    types: data.get(#types, or: $value.types),
    downloads: data.get(#downloads, or: $value.downloads),
    nicknames: data.get(#nicknames, or: $value.nicknames),
    imageUrl: data.get(#imageUrl, or: $value.imageUrl),
    release: data.get(#release, or: $value.release),
    saveCompat: data.get(#saveCompat, or: $value.saveCompat),
    requirements: data.get(#requirements, or: $value.requirements),
    conflicts: data.get(#conflicts, or: $value.conflicts),
    aiUse: data.get(#aiUse, or: $value.aiUse),
    sourceCode: data.get(#sourceCode, or: $value.sourceCode),
    supportLinks: data.get(#supportLinks, or: $value.supportLinks),
    description: data.get(#description, or: $value.description),
  );

  @override
  LlmModCopyWith<$R2, LlmMod, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _LlmModCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class LlmThreadDataMapper extends ClassMapperBase<LlmThreadData> {
  LlmThreadDataMapper._();

  static LlmThreadDataMapper? _instance;
  static LlmThreadDataMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LlmThreadDataMapper._());
      LlmModMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LlmThreadData';

  static List<LlmMod> _$mods(LlmThreadData v) => v.mods;
  static const Field<LlmThreadData, List<LlmMod>> _f$mods = Field(
    'mods',
    _$mods,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<LlmThreadData> fields = const {#mods: _f$mods};
  @override
  final bool ignoreNull = true;

  static LlmThreadData _instantiate(DecodingData data) {
    return LlmThreadData(mods: data.dec(_f$mods));
  }

  @override
  final Function instantiate = _instantiate;

  static LlmThreadData fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LlmThreadData>(map);
  }

  static LlmThreadData fromJson(String json) {
    return ensureInitialized().decodeJson<LlmThreadData>(json);
  }
}

mixin LlmThreadDataMappable {
  String toJson() {
    return LlmThreadDataMapper.ensureInitialized().encodeJson<LlmThreadData>(
      this as LlmThreadData,
    );
  }

  Map<String, dynamic> toMap() {
    return LlmThreadDataMapper.ensureInitialized().encodeMap<LlmThreadData>(
      this as LlmThreadData,
    );
  }

  LlmThreadDataCopyWith<LlmThreadData, LlmThreadData, LlmThreadData>
  get copyWith => _LlmThreadDataCopyWithImpl<LlmThreadData, LlmThreadData>(
    this as LlmThreadData,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return LlmThreadDataMapper.ensureInitialized().stringifyValue(
      this as LlmThreadData,
    );
  }

  @override
  bool operator ==(Object other) {
    return LlmThreadDataMapper.ensureInitialized().equalsValue(
      this as LlmThreadData,
      other,
    );
  }

  @override
  int get hashCode {
    return LlmThreadDataMapper.ensureInitialized().hashValue(
      this as LlmThreadData,
    );
  }
}

extension LlmThreadDataValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LlmThreadData, $Out> {
  LlmThreadDataCopyWith<$R, LlmThreadData, $Out> get $asLlmThreadData =>
      $base.as((v, t, t2) => _LlmThreadDataCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LlmThreadDataCopyWith<$R, $In extends LlmThreadData, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, LlmMod, LlmModCopyWith<$R, LlmMod, LlmMod>> get mods;
  $R call({List<LlmMod>? mods});
  LlmThreadDataCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LlmThreadDataCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LlmThreadData, $Out>
    implements LlmThreadDataCopyWith<$R, LlmThreadData, $Out> {
  _LlmThreadDataCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LlmThreadData> $mapper =
      LlmThreadDataMapper.ensureInitialized();
  @override
  ListCopyWith<$R, LlmMod, LlmModCopyWith<$R, LlmMod, LlmMod>> get mods =>
      ListCopyWith(
        $value.mods,
        (v, t) => v.copyWith.$chain(t),
        (v) => call(mods: v),
      );
  @override
  $R call({List<LlmMod>? mods}) =>
      $apply(FieldCopyWithData({if (mods != null) #mods: mods}));
  @override
  LlmThreadData $make(CopyWithData data) =>
      LlmThreadData(mods: data.get(#mods, or: $value.mods));

  @override
  LlmThreadDataCopyWith<$R2, LlmThreadData, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LlmThreadDataCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

