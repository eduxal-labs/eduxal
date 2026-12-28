// This is a generated file - do not edit.
//
// Generated from sync.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'sync.pbenum.dart';

/// Device to Durable Object, kind 1: where the device is. The last seq goes in the frame header.
class Resume extends $pb.GeneratedMessage {
  factory Resume({
    $core.String? token,
  }) {
    final result = Resume._();
    if (token != null) result.token = token;
    return result;
  }

  Resume._();

  factory Resume.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Resume()..mergeFromBuffer(data, registry);
  factory Resume.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Resume()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Resume',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Resume.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'token')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Resume clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Resume copyWith(void Function(Resume) updates) =>
      super.copyWith((message) => updates(message as Resume)) as Resume;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Resume() / Resume.new instead')
  static Resume create() => Resume._();
  static $pb.GeneratedMessage $_createMessage() => Resume._();
  @$core.override
  Resume createEmptyInstance() => Resume._();
  @$core.pragma('dart2js:noInline')
  static Resume getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Resume>(Resume.$_createMessage);
  static Resume? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get token => $_getSZ(0);
  @$pb.TagNumber(1)
  set token($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearToken() => $_clearField(1);
}

/// Durable Object to device, kind 0: rows that changed, in order.
class Batch extends $pb.GeneratedMessage {
  factory Batch({
    $core.Iterable<Row>? rows,
  }) {
    final result = Batch._();
    if (rows != null) result.rows.addAll(rows);
    return result;
  }

  Batch._();

  factory Batch.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Batch()..mergeFromBuffer(data, registry);
  factory Batch.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Batch()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Batch',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Batch.$_createMessage)
    ..pPM<Row>(1, _omitFieldNames ? '' : 'rows',
        subBuilder: Row.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Batch clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Batch copyWith(void Function(Batch) updates) =>
      super.copyWith((message) => updates(message as Batch)) as Batch;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Batch() / Batch.new instead')
  static Batch create() => Batch._();
  static $pb.GeneratedMessage $_createMessage() => Batch._();
  @$core.override
  Batch createEmptyInstance() => Batch._();
  @$core.pragma('dart2js:noInline')
  static Batch getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Batch>(Batch.$_createMessage);
  static Batch? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Row> get rows => $_getList(0);
}

class Row extends $pb.GeneratedMessage {
  factory Row({
    $core.int? resource,
    $core.bool? deleted,
    $core.Iterable<Field>? fields,
  }) {
    final result = Row._();
    if (resource != null) result.resource = resource;
    if (deleted != null) result.deleted = deleted;
    if (fields != null) result.fields.addAll(fields);
    return result;
  }

  Row._();

  factory Row.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Row()..mergeFromBuffer(data, registry);
  factory Row.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Row()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Row',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Row.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'resource', fieldType: $pb.PbFieldType.OU3)
    ..aOB(2, _omitFieldNames ? '' : 'deleted')
    ..pPM<Field>(3, _omitFieldNames ? '' : 'fields',
        subBuilder: Field.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Row clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Row copyWith(void Function(Row) updates) =>
      super.copyWith((message) => updates(message as Row)) as Row;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Row() / Row.new instead')
  static Row create() => Row._();
  static $pb.GeneratedMessage $_createMessage() => Row._();
  @$core.override
  Row createEmptyInstance() => Row._();
  @$core.pragma('dart2js:noInline')
  static Row getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Row>(Row.$_createMessage);
  static Row? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get resource => $_getIZ(0);
  @$pb.TagNumber(1)
  set resource($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasResource() => $_has(0);
  @$pb.TagNumber(1)
  void clearResource() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get deleted => $_getBF(1);
  @$pb.TagNumber(2)
  set deleted($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDeleted() => $_has(1);
  @$pb.TagNumber(2)
  void clearDeleted() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<Field> get fields => $_getList(2);
}

enum Field_Value { int_2, text, blob, notSet }

class Field extends $pb.GeneratedMessage {
  factory Field({
    $core.int? column,
    $fixnum.Int64? int_2,
    $core.String? text,
    $core.List<$core.int>? blob,
  }) {
    final result = Field._();
    if (column != null) result.column = column;
    if (int_2 != null) result.int_2 = int_2;
    if (text != null) result.text = text;
    if (blob != null) result.blob = blob;
    return result;
  }

  Field._();

  factory Field.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Field()..mergeFromBuffer(data, registry);
  factory Field.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Field()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, Field_Value> _Field_ValueByTag = {
    2: Field_Value.int_2,
    3: Field_Value.text,
    4: Field_Value.blob,
    0: Field_Value.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Field',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Field.$_createMessage)
    ..oo(0, [2, 3, 4])
    ..aI(1, _omitFieldNames ? '' : 'column', fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'int', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'text')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'blob', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Field clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Field copyWith(void Function(Field) updates) =>
      super.copyWith((message) => updates(message as Field)) as Field;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Field() / Field.new instead')
  static Field create() => Field._();
  static $pb.GeneratedMessage $_createMessage() => Field._();
  @$core.override
  Field createEmptyInstance() => Field._();
  @$core.pragma('dart2js:noInline')
  static Field getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Field>(Field.$_createMessage);
  static Field? _defaultInstance;

  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  Field_Value whichValue() => _Field_ValueByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  void clearValue() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.int get column => $_getIZ(0);
  @$pb.TagNumber(1)
  set column($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasColumn() => $_has(0);
  @$pb.TagNumber(1)
  void clearColumn() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get int_2 => $_getI64(1);
  @$pb.TagNumber(2)
  set int_2($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInt_2() => $_has(1);
  @$pb.TagNumber(2)
  void clearInt_2() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get text => $_getSZ(2);
  @$pb.TagNumber(3)
  set text($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasText() => $_has(2);
  @$pb.TagNumber(3)
  void clearText() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get blob => $_getN(3);
  @$pb.TagNumber(4)
  set blob($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBlob() => $_has(3);
  @$pb.TagNumber(4)
  void clearBlob() => $_clearField(4);
}

/// Durable Object to device, kinds 1 (ack) and 2 (reject): the answer to one action.
class Result extends $pb.GeneratedMessage {
  factory Result({
    $fixnum.Int64? change,
    $fixnum.Int64? code,
    $core.String? error,
    $core.String? message,
  }) {
    final result = Result._();
    if (change != null) result.change = change;
    if (code != null) result.code = code;
    if (error != null) result.error = error;
    if (message != null) result.message = message;
    return result;
  }

  Result._();

  factory Result.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Result()..mergeFromBuffer(data, registry);
  factory Result.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Result()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Result',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Result.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'change', $pb.PbFieldType.OF6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'code', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'error')
    ..aOS(4, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Result clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Result copyWith(void Function(Result) updates) =>
      super.copyWith((message) => updates(message as Result)) as Result;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Result() / Result.new instead')
  static Result create() => Result._();
  static $pb.GeneratedMessage $_createMessage() => Result._();
  @$core.override
  Result createEmptyInstance() => Result._();
  @$core.pragma('dart2js:noInline')
  static Result getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Result>(Result.$_createMessage);
  static Result? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get change => $_getI64(0);
  @$pb.TagNumber(1)
  set change($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasChange() => $_has(0);
  @$pb.TagNumber(1)
  void clearChange() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get code => $_getI64(1);
  @$pb.TagNumber(2)
  set code($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get error => $_getSZ(2);
  @$pb.TagNumber(3)
  set error($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasError() => $_has(2);
  @$pb.TagNumber(3)
  void clearError() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get message => $_getSZ(3);
  @$pb.TagNumber(4)
  set message($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMessage() => $_has(3);
  @$pb.TagNumber(4)
  void clearMessage() => $_clearField(4);
}

/// Durable Object to device, kind 4: the device is up to date as of the header's seq.
class Ready extends $pb.GeneratedMessage {
  factory Ready({
    $core.String? token,
    $fixnum.Int64? time,
    $core.List<$core.int>? user,
    $core.bool? owner,
    $core.Iterable<Grant>? can,
    $core.List<$core.int>? school,
    $fixnum.Int64? kind,
    $fixnum.Int64? test,
  }) {
    final result = Ready._();
    if (token != null) result.token = token;
    if (time != null) result.time = time;
    if (user != null) result.user = user;
    if (owner != null) result.owner = owner;
    if (can != null) result.can.addAll(can);
    if (school != null) result.school = school;
    if (kind != null) result.kind = kind;
    if (test != null) result.test = test;
    return result;
  }

  Ready._();

  factory Ready.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Ready()..mergeFromBuffer(data, registry);
  factory Ready.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Ready()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Ready',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Ready.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'token')
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'time', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..aOB(4, _omitFieldNames ? '' : 'owner')
    ..pPM<Grant>(5, _omitFieldNames ? '' : 'can',
        subBuilder: Grant.$_createMessage)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'school', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'test', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ready clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ready copyWith(void Function(Ready) updates) =>
      super.copyWith((message) => updates(message as Ready)) as Ready;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Ready() / Ready.new instead')
  static Ready create() => Ready._();
  static $pb.GeneratedMessage $_createMessage() => Ready._();
  @$core.override
  Ready createEmptyInstance() => Ready._();
  @$core.pragma('dart2js:noInline')
  static Ready getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Ready>(Ready.$_createMessage);
  static Ready? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get token => $_getSZ(0);
  @$pb.TagNumber(1)
  set token($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearToken() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get time => $_getI64(1);
  @$pb.TagNumber(2)
  set time($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTime() => $_has(1);
  @$pb.TagNumber(2)
  void clearTime() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get user => $_getN(2);
  @$pb.TagNumber(3)
  set user($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUser() => $_has(2);
  @$pb.TagNumber(3)
  void clearUser() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get owner => $_getBF(3);
  @$pb.TagNumber(4)
  set owner($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOwner() => $_has(3);
  @$pb.TagNumber(4)
  void clearOwner() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<Grant> get can => $_getList(4);

  @$pb.TagNumber(6)
  $core.List<$core.int> get school => $_getN(5);
  @$pb.TagNumber(6)
  set school($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSchool() => $_has(5);
  @$pb.TagNumber(6)
  void clearSchool() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get kind => $_getI64(6);
  @$pb.TagNumber(7)
  set kind($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasKind() => $_has(6);
  @$pb.TagNumber(7)
  void clearKind() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get test => $_getI64(7);
  @$pb.TagNumber(8)
  set test($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasTest() => $_has(7);
  @$pb.TagNumber(8)
  void clearTest() => $_clearField(8);
}

class Grant extends $pb.GeneratedMessage {
  factory Grant({
    $fixnum.Int64? resource,
    $fixnum.Int64? action,
    $fixnum.Int64? guard,
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
    $fixnum.Int64? rule,
    $core.String? path,
  }) {
    final result = Grant._();
    if (resource != null) result.resource = resource;
    if (action != null) result.action = action;
    if (guard != null) result.guard = guard;
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    if (rule != null) result.rule = rule;
    if (path != null) result.path = path;
    return result;
  }

  Grant._();

  factory Grant.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Grant()..mergeFromBuffer(data, registry);
  factory Grant.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Grant()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Grant',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: Grant.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'resource', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'action', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'guard', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'rule', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(7, _omitFieldNames ? '' : 'path')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Grant clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Grant copyWith(void Function(Grant) updates) =>
      super.copyWith((message) => updates(message as Grant)) as Grant;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Grant() / Grant.new instead')
  static Grant create() => Grant._();
  static $pb.GeneratedMessage $_createMessage() => Grant._();
  @$core.override
  Grant createEmptyInstance() => Grant._();
  @$core.pragma('dart2js:noInline')
  static Grant getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Grant>(Grant.$_createMessage);
  static Grant? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get resource => $_getI64(0);
  @$pb.TagNumber(1)
  set resource($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasResource() => $_has(0);
  @$pb.TagNumber(1)
  void clearResource() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get action => $_getI64(1);
  @$pb.TagNumber(2)
  set action($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAction() => $_has(1);
  @$pb.TagNumber(2)
  void clearAction() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get guard => $_getI64(2);
  @$pb.TagNumber(3)
  set guard($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGuard() => $_has(2);
  @$pb.TagNumber(3)
  void clearGuard() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get scope => $_getI64(3);
  @$pb.TagNumber(4)
  set scope($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasScope() => $_has(3);
  @$pb.TagNumber(4)
  void clearScope() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get object => $_getN(4);
  @$pb.TagNumber(5)
  set object($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasObject() => $_has(4);
  @$pb.TagNumber(5)
  void clearObject() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get rule => $_getI64(5);
  @$pb.TagNumber(6)
  set rule($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRule() => $_has(5);
  @$pb.TagNumber(6)
  void clearRule() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get path => $_getSZ(6);
  @$pb.TagNumber(7)
  set path($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPath() => $_has(6);
  @$pb.TagNumber(7)
  void clearPath() => $_clearField(7);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
