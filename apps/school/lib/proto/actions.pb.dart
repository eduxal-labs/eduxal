// This is a generated file - do not edit.
//
// Generated from actions.proto.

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

export 'actions.pbenum.dart';

class MembershipsInvite extends $pb.GeneratedMessage {
  factory MembershipsInvite({
    $core.String? phone,
    $core.String? name,
    $core.String? email,
  }) {
    final result = MembershipsInvite._();
    if (phone != null) result.phone = phone;
    if (name != null) result.name = name;
    if (email != null) result.email = email;
    return result;
  }

  MembershipsInvite._();

  factory MembershipsInvite.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsInvite()..mergeFromBuffer(data, registry);
  factory MembershipsInvite.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsInvite()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsInvite',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsInvite.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'phone')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'email')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsInvite clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsInvite copyWith(void Function(MembershipsInvite) updates) =>
      super.copyWith((message) => updates(message as MembershipsInvite))
          as MembershipsInvite;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsInvite() / MembershipsInvite.new instead')
  static MembershipsInvite create() => MembershipsInvite._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsInvite._();
  @$core.override
  MembershipsInvite createEmptyInstance() => MembershipsInvite._();
  @$core.pragma('dart2js:noInline')
  static MembershipsInvite getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsInvite>(
          MembershipsInvite.$_createMessage);
  static MembershipsInvite? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get phone => $_getSZ(0);
  @$pb.TagNumber(1)
  set phone($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPhone() => $_has(0);
  @$pb.TagNumber(1)
  void clearPhone() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get email => $_getSZ(2);
  @$pb.TagNumber(3)
  set email($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEmail() => $_has(2);
  @$pb.TagNumber(3)
  void clearEmail() => $_clearField(3);
}

class MembershipsResend extends $pb.GeneratedMessage {
  factory MembershipsResend({
    $core.List<$core.int>? user,
  }) {
    final result = MembershipsResend._();
    if (user != null) result.user = user;
    return result;
  }

  MembershipsResend._();

  factory MembershipsResend.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsResend()..mergeFromBuffer(data, registry);
  factory MembershipsResend.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsResend()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsResend',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsResend.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsResend clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsResend copyWith(void Function(MembershipsResend) updates) =>
      super.copyWith((message) => updates(message as MembershipsResend))
          as MembershipsResend;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsResend() / MembershipsResend.new instead')
  static MembershipsResend create() => MembershipsResend._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsResend._();
  @$core.override
  MembershipsResend createEmptyInstance() => MembershipsResend._();
  @$core.pragma('dart2js:noInline')
  static MembershipsResend getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsResend>(
          MembershipsResend.$_createMessage);
  static MembershipsResend? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);
}

class MembershipsCancel extends $pb.GeneratedMessage {
  factory MembershipsCancel({
    $core.List<$core.int>? user,
  }) {
    final result = MembershipsCancel._();
    if (user != null) result.user = user;
    return result;
  }

  MembershipsCancel._();

  factory MembershipsCancel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsCancel()..mergeFromBuffer(data, registry);
  factory MembershipsCancel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsCancel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsCancel',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsCancel.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsCancel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsCancel copyWith(void Function(MembershipsCancel) updates) =>
      super.copyWith((message) => updates(message as MembershipsCancel))
          as MembershipsCancel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsCancel() / MembershipsCancel.new instead')
  static MembershipsCancel create() => MembershipsCancel._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsCancel._();
  @$core.override
  MembershipsCancel createEmptyInstance() => MembershipsCancel._();
  @$core.pragma('dart2js:noInline')
  static MembershipsCancel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsCancel>(
          MembershipsCancel.$_createMessage);
  static MembershipsCancel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);
}

class MembershipsRevoke extends $pb.GeneratedMessage {
  factory MembershipsRevoke({
    $core.List<$core.int>? user,
  }) {
    final result = MembershipsRevoke._();
    if (user != null) result.user = user;
    return result;
  }

  MembershipsRevoke._();

  factory MembershipsRevoke.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsRevoke()..mergeFromBuffer(data, registry);
  factory MembershipsRevoke.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsRevoke()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsRevoke',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsRevoke.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsRevoke clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsRevoke copyWith(void Function(MembershipsRevoke) updates) =>
      super.copyWith((message) => updates(message as MembershipsRevoke))
          as MembershipsRevoke;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsRevoke() / MembershipsRevoke.new instead')
  static MembershipsRevoke create() => MembershipsRevoke._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsRevoke._();
  @$core.override
  MembershipsRevoke createEmptyInstance() => MembershipsRevoke._();
  @$core.pragma('dart2js:noInline')
  static MembershipsRevoke getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsRevoke>(
          MembershipsRevoke.$_createMessage);
  static MembershipsRevoke? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);
}

class MembershipsOwn extends $pb.GeneratedMessage {
  factory MembershipsOwn({
    $core.List<$core.int>? user,
  }) {
    final result = MembershipsOwn._();
    if (user != null) result.user = user;
    return result;
  }

  MembershipsOwn._();

  factory MembershipsOwn.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsOwn()..mergeFromBuffer(data, registry);
  factory MembershipsOwn.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsOwn()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsOwn',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsOwn.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsOwn clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsOwn copyWith(void Function(MembershipsOwn) updates) =>
      super.copyWith((message) => updates(message as MembershipsOwn))
          as MembershipsOwn;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsOwn() / MembershipsOwn.new instead')
  static MembershipsOwn create() => MembershipsOwn._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsOwn._();
  @$core.override
  MembershipsOwn createEmptyInstance() => MembershipsOwn._();
  @$core.pragma('dart2js:noInline')
  static MembershipsOwn getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsOwn>(
          MembershipsOwn.$_createMessage);
  static MembershipsOwn? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);
}

class MembershipsDisown extends $pb.GeneratedMessage {
  factory MembershipsDisown({
    $core.List<$core.int>? user,
  }) {
    final result = MembershipsDisown._();
    if (user != null) result.user = user;
    return result;
  }

  MembershipsDisown._();

  factory MembershipsDisown.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsDisown()..mergeFromBuffer(data, registry);
  factory MembershipsDisown.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsDisown()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsDisown',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsDisown.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsDisown clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsDisown copyWith(void Function(MembershipsDisown) updates) =>
      super.copyWith((message) => updates(message as MembershipsDisown))
          as MembershipsDisown;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsDisown() / MembershipsDisown.new instead')
  static MembershipsDisown create() => MembershipsDisown._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsDisown._();
  @$core.override
  MembershipsDisown createEmptyInstance() => MembershipsDisown._();
  @$core.pragma('dart2js:noInline')
  static MembershipsDisown getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsDisown>(
          MembershipsDisown.$_createMessage);
  static MembershipsDisown? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);
}

class MembershipsAccept extends $pb.GeneratedMessage {
  factory MembershipsAccept() => MembershipsAccept._();

  MembershipsAccept._();

  factory MembershipsAccept.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsAccept()..mergeFromBuffer(data, registry);
  factory MembershipsAccept.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsAccept()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsAccept',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsAccept.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsAccept clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsAccept copyWith(void Function(MembershipsAccept) updates) =>
      super.copyWith((message) => updates(message as MembershipsAccept))
          as MembershipsAccept;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsAccept() / MembershipsAccept.new instead')
  static MembershipsAccept create() => MembershipsAccept._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsAccept._();
  @$core.override
  MembershipsAccept createEmptyInstance() => MembershipsAccept._();
  @$core.pragma('dart2js:noInline')
  static MembershipsAccept getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsAccept>(
          MembershipsAccept.$_createMessage);
  static MembershipsAccept? _defaultInstance;
}

class MembershipsDecline extends $pb.GeneratedMessage {
  factory MembershipsDecline() => MembershipsDecline._();

  MembershipsDecline._();

  factory MembershipsDecline.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsDecline()..mergeFromBuffer(data, registry);
  factory MembershipsDecline.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsDecline()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsDecline',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsDecline.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsDecline clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsDecline copyWith(void Function(MembershipsDecline) updates) =>
      super.copyWith((message) => updates(message as MembershipsDecline))
          as MembershipsDecline;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsDecline() / MembershipsDecline.new instead')
  static MembershipsDecline create() => MembershipsDecline._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsDecline._();
  @$core.override
  MembershipsDecline createEmptyInstance() => MembershipsDecline._();
  @$core.pragma('dart2js:noInline')
  static MembershipsDecline getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MembershipsDecline>(
          MembershipsDecline.$_createMessage);
  static MembershipsDecline? _defaultInstance;
}

class MembershipsLeave extends $pb.GeneratedMessage {
  factory MembershipsLeave() => MembershipsLeave._();

  MembershipsLeave._();

  factory MembershipsLeave.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsLeave()..mergeFromBuffer(data, registry);
  factory MembershipsLeave.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MembershipsLeave()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MembershipsLeave',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MembershipsLeave.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsLeave clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MembershipsLeave copyWith(void Function(MembershipsLeave) updates) =>
      super.copyWith((message) => updates(message as MembershipsLeave))
          as MembershipsLeave;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MembershipsLeave() / MembershipsLeave.new instead')
  static MembershipsLeave create() => MembershipsLeave._();
  static $pb.GeneratedMessage $_createMessage() => MembershipsLeave._();
  @$core.override
  MembershipsLeave createEmptyInstance() => MembershipsLeave._();
  @$core.pragma('dart2js:noInline')
  static MembershipsLeave getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MembershipsLeave>(
          MembershipsLeave.$_createMessage);
  static MembershipsLeave? _defaultInstance;
}

class StaffAdd extends $pb.GeneratedMessage {
  factory StaffAdd({
    $core.String? phone,
    $core.String? name,
    $core.String? email,
    $core.String? title,
    $core.bool? teacher,
    $core.String? license,
    $core.String? issuer,
  }) {
    final result = StaffAdd._();
    if (phone != null) result.phone = phone;
    if (name != null) result.name = name;
    if (email != null) result.email = email;
    if (title != null) result.title = title;
    if (teacher != null) result.teacher = teacher;
    if (license != null) result.license = license;
    if (issuer != null) result.issuer = issuer;
    return result;
  }

  StaffAdd._();

  factory StaffAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffAdd()..mergeFromBuffer(data, registry);
  factory StaffAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StaffAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StaffAdd.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'phone')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'email')
    ..aOS(4, _omitFieldNames ? '' : 'title')
    ..aOB(5, _omitFieldNames ? '' : 'teacher')
    ..aOS(6, _omitFieldNames ? '' : 'license')
    ..aOS(7, _omitFieldNames ? '' : 'issuer')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffAdd copyWith(void Function(StaffAdd) updates) =>
      super.copyWith((message) => updates(message as StaffAdd)) as StaffAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StaffAdd() / StaffAdd.new instead')
  static StaffAdd create() => StaffAdd._();
  static $pb.GeneratedMessage $_createMessage() => StaffAdd._();
  @$core.override
  StaffAdd createEmptyInstance() => StaffAdd._();
  @$core.pragma('dart2js:noInline')
  static StaffAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StaffAdd>(StaffAdd.$_createMessage);
  static StaffAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get phone => $_getSZ(0);
  @$pb.TagNumber(1)
  set phone($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPhone() => $_has(0);
  @$pb.TagNumber(1)
  void clearPhone() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get email => $_getSZ(2);
  @$pb.TagNumber(3)
  set email($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEmail() => $_has(2);
  @$pb.TagNumber(3)
  void clearEmail() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get title => $_getSZ(3);
  @$pb.TagNumber(4)
  set title($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTitle() => $_has(3);
  @$pb.TagNumber(4)
  void clearTitle() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get teacher => $_getBF(4);
  @$pb.TagNumber(5)
  set teacher($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTeacher() => $_has(4);
  @$pb.TagNumber(5)
  void clearTeacher() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get license => $_getSZ(5);
  @$pb.TagNumber(6)
  set license($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLicense() => $_has(5);
  @$pb.TagNumber(6)
  void clearLicense() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get issuer => $_getSZ(6);
  @$pb.TagNumber(7)
  set issuer($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIssuer() => $_has(6);
  @$pb.TagNumber(7)
  void clearIssuer() => $_clearField(7);
}

class StaffTitle extends $pb.GeneratedMessage {
  factory StaffTitle({
    $core.List<$core.int>? user,
    $core.String? title,
  }) {
    final result = StaffTitle._();
    if (user != null) result.user = user;
    if (title != null) result.title = title;
    return result;
  }

  StaffTitle._();

  factory StaffTitle.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffTitle()..mergeFromBuffer(data, registry);
  factory StaffTitle.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffTitle()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StaffTitle',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StaffTitle.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffTitle clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffTitle copyWith(void Function(StaffTitle) updates) =>
      super.copyWith((message) => updates(message as StaffTitle)) as StaffTitle;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StaffTitle() / StaffTitle.new instead')
  static StaffTitle create() => StaffTitle._();
  static $pb.GeneratedMessage $_createMessage() => StaffTitle._();
  @$core.override
  StaffTitle createEmptyInstance() => StaffTitle._();
  @$core.pragma('dart2js:noInline')
  static StaffTitle getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StaffTitle>(StaffTitle.$_createMessage);
  static StaffTitle? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);
}

class StaffStatus extends $pb.GeneratedMessage {
  factory StaffStatus({
    $core.List<$core.int>? user,
    $fixnum.Int64? status,
  }) {
    final result = StaffStatus._();
    if (user != null) result.user = user;
    if (status != null) result.status = status;
    return result;
  }

  StaffStatus._();

  factory StaffStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffStatus()..mergeFromBuffer(data, registry);
  factory StaffStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffStatus()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StaffStatus',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StaffStatus.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffStatus copyWith(void Function(StaffStatus) updates) =>
      super.copyWith((message) => updates(message as StaffStatus))
          as StaffStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StaffStatus() / StaffStatus.new instead')
  static StaffStatus create() => StaffStatus._();
  static $pb.GeneratedMessage $_createMessage() => StaffStatus._();
  @$core.override
  StaffStatus createEmptyInstance() => StaffStatus._();
  @$core.pragma('dart2js:noInline')
  static StaffStatus getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StaffStatus>(
          StaffStatus.$_createMessage);
  static StaffStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get status => $_getI64(1);
  @$pb.TagNumber(2)
  set status($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);
}

class StaffImport_RowsItem extends $pb.GeneratedMessage {
  factory StaffImport_RowsItem({
    $core.String? phone,
    $core.String? name,
    $core.String? email,
    $core.String? title,
    $core.bool? teacher,
    $core.String? license,
    $core.String? issuer,
  }) {
    final result = StaffImport_RowsItem._();
    if (phone != null) result.phone = phone;
    if (name != null) result.name = name;
    if (email != null) result.email = email;
    if (title != null) result.title = title;
    if (teacher != null) result.teacher = teacher;
    if (license != null) result.license = license;
    if (issuer != null) result.issuer = issuer;
    return result;
  }

  StaffImport_RowsItem._();

  factory StaffImport_RowsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffImport_RowsItem()..mergeFromBuffer(data, registry);
  factory StaffImport_RowsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffImport_RowsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StaffImport.RowsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StaffImport_RowsItem.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'phone')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'email')
    ..aOS(4, _omitFieldNames ? '' : 'title')
    ..aOB(5, _omitFieldNames ? '' : 'teacher')
    ..aOS(6, _omitFieldNames ? '' : 'license')
    ..aOS(7, _omitFieldNames ? '' : 'issuer')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffImport_RowsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffImport_RowsItem copyWith(void Function(StaffImport_RowsItem) updates) =>
      super.copyWith((message) => updates(message as StaffImport_RowsItem))
          as StaffImport_RowsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use StaffImport_RowsItem() / StaffImport_RowsItem.new instead')
  static StaffImport_RowsItem create() => StaffImport_RowsItem._();
  static $pb.GeneratedMessage $_createMessage() => StaffImport_RowsItem._();
  @$core.override
  StaffImport_RowsItem createEmptyInstance() => StaffImport_RowsItem._();
  @$core.pragma('dart2js:noInline')
  static StaffImport_RowsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StaffImport_RowsItem>(
          StaffImport_RowsItem.$_createMessage);
  static StaffImport_RowsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get phone => $_getSZ(0);
  @$pb.TagNumber(1)
  set phone($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPhone() => $_has(0);
  @$pb.TagNumber(1)
  void clearPhone() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get email => $_getSZ(2);
  @$pb.TagNumber(3)
  set email($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEmail() => $_has(2);
  @$pb.TagNumber(3)
  void clearEmail() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get title => $_getSZ(3);
  @$pb.TagNumber(4)
  set title($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTitle() => $_has(3);
  @$pb.TagNumber(4)
  void clearTitle() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get teacher => $_getBF(4);
  @$pb.TagNumber(5)
  set teacher($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTeacher() => $_has(4);
  @$pb.TagNumber(5)
  void clearTeacher() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get license => $_getSZ(5);
  @$pb.TagNumber(6)
  set license($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLicense() => $_has(5);
  @$pb.TagNumber(6)
  void clearLicense() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get issuer => $_getSZ(6);
  @$pb.TagNumber(7)
  set issuer($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIssuer() => $_has(6);
  @$pb.TagNumber(7)
  void clearIssuer() => $_clearField(7);
}

class StaffImport extends $pb.GeneratedMessage {
  factory StaffImport({
    $core.Iterable<StaffImport_RowsItem>? rows,
  }) {
    final result = StaffImport._();
    if (rows != null) result.rows.addAll(rows);
    return result;
  }

  StaffImport._();

  factory StaffImport.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffImport()..mergeFromBuffer(data, registry);
  factory StaffImport.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StaffImport()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StaffImport',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StaffImport.$_createMessage)
    ..pPM<StaffImport_RowsItem>(1, _omitFieldNames ? '' : 'rows',
        subBuilder: StaffImport_RowsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffImport clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StaffImport copyWith(void Function(StaffImport) updates) =>
      super.copyWith((message) => updates(message as StaffImport))
          as StaffImport;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StaffImport() / StaffImport.new instead')
  static StaffImport create() => StaffImport._();
  static $pb.GeneratedMessage $_createMessage() => StaffImport._();
  @$core.override
  StaffImport createEmptyInstance() => StaffImport._();
  @$core.pragma('dart2js:noInline')
  static StaffImport getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StaffImport>(
          StaffImport.$_createMessage);
  static StaffImport? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<StaffImport_RowsItem> get rows => $_getList(0);
}

class TeachersRegister extends $pb.GeneratedMessage {
  factory TeachersRegister({
    $core.List<$core.int>? user,
    $core.String? license,
    $core.String? issuer,
    $core.String? title,
  }) {
    final result = TeachersRegister._();
    if (user != null) result.user = user;
    if (license != null) result.license = license;
    if (issuer != null) result.issuer = issuer;
    if (title != null) result.title = title;
    return result;
  }

  TeachersRegister._();

  factory TeachersRegister.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TeachersRegister()..mergeFromBuffer(data, registry);
  factory TeachersRegister.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TeachersRegister()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TeachersRegister',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TeachersRegister.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'license')
    ..aOS(3, _omitFieldNames ? '' : 'issuer')
    ..aOS(4, _omitFieldNames ? '' : 'title')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TeachersRegister clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TeachersRegister copyWith(void Function(TeachersRegister) updates) =>
      super.copyWith((message) => updates(message as TeachersRegister))
          as TeachersRegister;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TeachersRegister() / TeachersRegister.new instead')
  static TeachersRegister create() => TeachersRegister._();
  static $pb.GeneratedMessage $_createMessage() => TeachersRegister._();
  @$core.override
  TeachersRegister createEmptyInstance() => TeachersRegister._();
  @$core.pragma('dart2js:noInline')
  static TeachersRegister getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TeachersRegister>(
          TeachersRegister.$_createMessage);
  static TeachersRegister? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get license => $_getSZ(1);
  @$pb.TagNumber(2)
  set license($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLicense() => $_has(1);
  @$pb.TagNumber(2)
  void clearLicense() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get issuer => $_getSZ(2);
  @$pb.TagNumber(3)
  set issuer($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIssuer() => $_has(2);
  @$pb.TagNumber(3)
  void clearIssuer() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get title => $_getSZ(3);
  @$pb.TagNumber(4)
  set title($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTitle() => $_has(3);
  @$pb.TagNumber(4)
  void clearTitle() => $_clearField(4);
}

class TeachersLicense extends $pb.GeneratedMessage {
  factory TeachersLicense({
    $core.List<$core.int>? user,
    $core.String? license,
    $core.String? issuer,
    $core.Iterable<$fixnum.Int64>? clear_4,
  }) {
    final result = TeachersLicense._();
    if (user != null) result.user = user;
    if (license != null) result.license = license;
    if (issuer != null) result.issuer = issuer;
    if (clear_4 != null) result.clear_4.addAll(clear_4);
    return result;
  }

  TeachersLicense._();

  factory TeachersLicense.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TeachersLicense()..mergeFromBuffer(data, registry);
  factory TeachersLicense.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TeachersLicense()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TeachersLicense',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TeachersLicense.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'license')
    ..aOS(3, _omitFieldNames ? '' : 'issuer')
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TeachersLicense clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TeachersLicense copyWith(void Function(TeachersLicense) updates) =>
      super.copyWith((message) => updates(message as TeachersLicense))
          as TeachersLicense;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TeachersLicense() / TeachersLicense.new instead')
  static TeachersLicense create() => TeachersLicense._();
  static $pb.GeneratedMessage $_createMessage() => TeachersLicense._();
  @$core.override
  TeachersLicense createEmptyInstance() => TeachersLicense._();
  @$core.pragma('dart2js:noInline')
  static TeachersLicense getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TeachersLicense>(
          TeachersLicense.$_createMessage);
  static TeachersLicense? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get license => $_getSZ(1);
  @$pb.TagNumber(2)
  set license($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLicense() => $_has(1);
  @$pb.TagNumber(2)
  void clearLicense() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get issuer => $_getSZ(2);
  @$pb.TagNumber(3)
  set issuer($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIssuer() => $_has(2);
  @$pb.TagNumber(3)
  void clearIssuer() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get clear_4 => $_getList(3);
}

class TeachersRemove extends $pb.GeneratedMessage {
  factory TeachersRemove({
    $core.List<$core.int>? user,
  }) {
    final result = TeachersRemove._();
    if (user != null) result.user = user;
    return result;
  }

  TeachersRemove._();

  factory TeachersRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TeachersRemove()..mergeFromBuffer(data, registry);
  factory TeachersRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TeachersRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TeachersRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TeachersRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TeachersRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TeachersRemove copyWith(void Function(TeachersRemove) updates) =>
      super.copyWith((message) => updates(message as TeachersRemove))
          as TeachersRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TeachersRemove() / TeachersRemove.new instead')
  static TeachersRemove create() => TeachersRemove._();
  static $pb.GeneratedMessage $_createMessage() => TeachersRemove._();
  @$core.override
  TeachersRemove createEmptyInstance() => TeachersRemove._();
  @$core.pragma('dart2js:noInline')
  static TeachersRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TeachersRemove>(
          TeachersRemove.$_createMessage);
  static TeachersRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);
}

class DepartmentsCreate extends $pb.GeneratedMessage {
  factory DepartmentsCreate({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? description,
    $core.List<$core.int>? parent,
  }) {
    final result = DepartmentsCreate._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (parent != null) result.parent = parent;
    return result;
  }

  DepartmentsCreate._();

  factory DepartmentsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsCreate()..mergeFromBuffer(data, registry);
  factory DepartmentsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DepartmentsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: DepartmentsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'parent', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsCreate copyWith(void Function(DepartmentsCreate) updates) =>
      super.copyWith((message) => updates(message as DepartmentsCreate))
          as DepartmentsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DepartmentsCreate() / DepartmentsCreate.new instead')
  static DepartmentsCreate create() => DepartmentsCreate._();
  static $pb.GeneratedMessage $_createMessage() => DepartmentsCreate._();
  @$core.override
  DepartmentsCreate createEmptyInstance() => DepartmentsCreate._();
  @$core.pragma('dart2js:noInline')
  static DepartmentsCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DepartmentsCreate>(
          DepartmentsCreate.$_createMessage);
  static DepartmentsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get parent => $_getN(3);
  @$pb.TagNumber(4)
  set parent($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasParent() => $_has(3);
  @$pb.TagNumber(4)
  void clearParent() => $_clearField(4);
}

class DepartmentsEdit extends $pb.GeneratedMessage {
  factory DepartmentsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? description,
    $core.Iterable<$fixnum.Int64>? clear_4,
  }) {
    final result = DepartmentsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (clear_4 != null) result.clear_4.addAll(clear_4);
    return result;
  }

  DepartmentsEdit._();

  factory DepartmentsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsEdit()..mergeFromBuffer(data, registry);
  factory DepartmentsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DepartmentsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: DepartmentsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsEdit copyWith(void Function(DepartmentsEdit) updates) =>
      super.copyWith((message) => updates(message as DepartmentsEdit))
          as DepartmentsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DepartmentsEdit() / DepartmentsEdit.new instead')
  static DepartmentsEdit create() => DepartmentsEdit._();
  static $pb.GeneratedMessage $_createMessage() => DepartmentsEdit._();
  @$core.override
  DepartmentsEdit createEmptyInstance() => DepartmentsEdit._();
  @$core.pragma('dart2js:noInline')
  static DepartmentsEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DepartmentsEdit>(
          DepartmentsEdit.$_createMessage);
  static DepartmentsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get clear_4 => $_getList(3);
}

class DepartmentsMove extends $pb.GeneratedMessage {
  factory DepartmentsMove({
    $core.List<$core.int>? id,
    $core.List<$core.int>? parent,
  }) {
    final result = DepartmentsMove._();
    if (id != null) result.id = id;
    if (parent != null) result.parent = parent;
    return result;
  }

  DepartmentsMove._();

  factory DepartmentsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsMove()..mergeFromBuffer(data, registry);
  factory DepartmentsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DepartmentsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: DepartmentsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'parent', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsMove copyWith(void Function(DepartmentsMove) updates) =>
      super.copyWith((message) => updates(message as DepartmentsMove))
          as DepartmentsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DepartmentsMove() / DepartmentsMove.new instead')
  static DepartmentsMove create() => DepartmentsMove._();
  static $pb.GeneratedMessage $_createMessage() => DepartmentsMove._();
  @$core.override
  DepartmentsMove createEmptyInstance() => DepartmentsMove._();
  @$core.pragma('dart2js:noInline')
  static DepartmentsMove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DepartmentsMove>(
          DepartmentsMove.$_createMessage);
  static DepartmentsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get parent => $_getN(1);
  @$pb.TagNumber(2)
  set parent($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasParent() => $_has(1);
  @$pb.TagNumber(2)
  void clearParent() => $_clearField(2);
}

class DepartmentsDelete extends $pb.GeneratedMessage {
  factory DepartmentsDelete({
    $core.List<$core.int>? id,
  }) {
    final result = DepartmentsDelete._();
    if (id != null) result.id = id;
    return result;
  }

  DepartmentsDelete._();

  factory DepartmentsDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsDelete()..mergeFromBuffer(data, registry);
  factory DepartmentsDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DepartmentsDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DepartmentsDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: DepartmentsDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DepartmentsDelete copyWith(void Function(DepartmentsDelete) updates) =>
      super.copyWith((message) => updates(message as DepartmentsDelete))
          as DepartmentsDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DepartmentsDelete() / DepartmentsDelete.new instead')
  static DepartmentsDelete create() => DepartmentsDelete._();
  static $pb.GeneratedMessage $_createMessage() => DepartmentsDelete._();
  @$core.override
  DepartmentsDelete createEmptyInstance() => DepartmentsDelete._();
  @$core.pragma('dart2js:noInline')
  static DepartmentsDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DepartmentsDelete>(
          DepartmentsDelete.$_createMessage);
  static DepartmentsDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class AssignmentsAdd extends $pb.GeneratedMessage {
  factory AssignmentsAdd({
    $core.List<$core.int>? staff,
    $core.List<$core.int>? department,
  }) {
    final result = AssignmentsAdd._();
    if (staff != null) result.staff = staff;
    if (department != null) result.department = department;
    return result;
  }

  AssignmentsAdd._();

  factory AssignmentsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssignmentsAdd()..mergeFromBuffer(data, registry);
  factory AssignmentsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssignmentsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssignmentsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssignmentsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'staff', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'department', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssignmentsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssignmentsAdd copyWith(void Function(AssignmentsAdd) updates) =>
      super.copyWith((message) => updates(message as AssignmentsAdd))
          as AssignmentsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssignmentsAdd() / AssignmentsAdd.new instead')
  static AssignmentsAdd create() => AssignmentsAdd._();
  static $pb.GeneratedMessage $_createMessage() => AssignmentsAdd._();
  @$core.override
  AssignmentsAdd createEmptyInstance() => AssignmentsAdd._();
  @$core.pragma('dart2js:noInline')
  static AssignmentsAdd getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssignmentsAdd>(
          AssignmentsAdd.$_createMessage);
  static AssignmentsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get staff => $_getN(0);
  @$pb.TagNumber(1)
  set staff($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStaff() => $_has(0);
  @$pb.TagNumber(1)
  void clearStaff() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get department => $_getN(1);
  @$pb.TagNumber(2)
  set department($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDepartment() => $_has(1);
  @$pb.TagNumber(2)
  void clearDepartment() => $_clearField(2);
}

class AssignmentsRemove extends $pb.GeneratedMessage {
  factory AssignmentsRemove({
    $core.List<$core.int>? staff,
    $core.List<$core.int>? department,
  }) {
    final result = AssignmentsRemove._();
    if (staff != null) result.staff = staff;
    if (department != null) result.department = department;
    return result;
  }

  AssignmentsRemove._();

  factory AssignmentsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssignmentsRemove()..mergeFromBuffer(data, registry);
  factory AssignmentsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssignmentsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssignmentsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssignmentsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'staff', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'department', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssignmentsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssignmentsRemove copyWith(void Function(AssignmentsRemove) updates) =>
      super.copyWith((message) => updates(message as AssignmentsRemove))
          as AssignmentsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssignmentsRemove() / AssignmentsRemove.new instead')
  static AssignmentsRemove create() => AssignmentsRemove._();
  static $pb.GeneratedMessage $_createMessage() => AssignmentsRemove._();
  @$core.override
  AssignmentsRemove createEmptyInstance() => AssignmentsRemove._();
  @$core.pragma('dart2js:noInline')
  static AssignmentsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssignmentsRemove>(
          AssignmentsRemove.$_createMessage);
  static AssignmentsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get staff => $_getN(0);
  @$pb.TagNumber(1)
  set staff($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStaff() => $_has(0);
  @$pb.TagNumber(1)
  void clearStaff() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get department => $_getN(1);
  @$pb.TagNumber(2)
  set department($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDepartment() => $_has(1);
  @$pb.TagNumber(2)
  void clearDepartment() => $_clearField(2);
}

class AssignmentsHead extends $pb.GeneratedMessage {
  factory AssignmentsHead({
    $core.List<$core.int>? staff,
    $core.List<$core.int>? department,
    $core.bool? head,
  }) {
    final result = AssignmentsHead._();
    if (staff != null) result.staff = staff;
    if (department != null) result.department = department;
    if (head != null) result.head = head;
    return result;
  }

  AssignmentsHead._();

  factory AssignmentsHead.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssignmentsHead()..mergeFromBuffer(data, registry);
  factory AssignmentsHead.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssignmentsHead()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssignmentsHead',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssignmentsHead.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'staff', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'department', $pb.PbFieldType.OY)
    ..aOB(3, _omitFieldNames ? '' : 'head')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssignmentsHead clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssignmentsHead copyWith(void Function(AssignmentsHead) updates) =>
      super.copyWith((message) => updates(message as AssignmentsHead))
          as AssignmentsHead;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssignmentsHead() / AssignmentsHead.new instead')
  static AssignmentsHead create() => AssignmentsHead._();
  static $pb.GeneratedMessage $_createMessage() => AssignmentsHead._();
  @$core.override
  AssignmentsHead createEmptyInstance() => AssignmentsHead._();
  @$core.pragma('dart2js:noInline')
  static AssignmentsHead getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssignmentsHead>(
          AssignmentsHead.$_createMessage);
  static AssignmentsHead? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get staff => $_getN(0);
  @$pb.TagNumber(1)
  set staff($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStaff() => $_has(0);
  @$pb.TagNumber(1)
  void clearStaff() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get department => $_getN(1);
  @$pb.TagNumber(2)
  set department($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDepartment() => $_has(1);
  @$pb.TagNumber(2)
  void clearDepartment() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get head => $_getBF(2);
  @$pb.TagNumber(3)
  set head($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHead() => $_has(2);
  @$pb.TagNumber(3)
  void clearHead() => $_clearField(3);
}

class RolesCreate extends $pb.GeneratedMessage {
  factory RolesCreate({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? description,
  }) {
    final result = RolesCreate._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    return result;
  }

  RolesCreate._();

  factory RolesCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesCreate()..mergeFromBuffer(data, registry);
  factory RolesCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RolesCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RolesCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesCreate copyWith(void Function(RolesCreate) updates) =>
      super.copyWith((message) => updates(message as RolesCreate))
          as RolesCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RolesCreate() / RolesCreate.new instead')
  static RolesCreate create() => RolesCreate._();
  static $pb.GeneratedMessage $_createMessage() => RolesCreate._();
  @$core.override
  RolesCreate createEmptyInstance() => RolesCreate._();
  @$core.pragma('dart2js:noInline')
  static RolesCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RolesCreate>(
          RolesCreate.$_createMessage);
  static RolesCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);
}

class RolesEdit extends $pb.GeneratedMessage {
  factory RolesEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? description,
    $core.Iterable<$fixnum.Int64>? clear_4,
  }) {
    final result = RolesEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (clear_4 != null) result.clear_4.addAll(clear_4);
    return result;
  }

  RolesEdit._();

  factory RolesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesEdit()..mergeFromBuffer(data, registry);
  factory RolesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RolesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RolesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesEdit copyWith(void Function(RolesEdit) updates) =>
      super.copyWith((message) => updates(message as RolesEdit)) as RolesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RolesEdit() / RolesEdit.new instead')
  static RolesEdit create() => RolesEdit._();
  static $pb.GeneratedMessage $_createMessage() => RolesEdit._();
  @$core.override
  RolesEdit createEmptyInstance() => RolesEdit._();
  @$core.pragma('dart2js:noInline')
  static RolesEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RolesEdit>(RolesEdit.$_createMessage);
  static RolesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get clear_4 => $_getList(3);
}

class RolesClone extends $pb.GeneratedMessage {
  factory RolesClone({
    $core.List<$core.int>? id,
    $core.List<$core.int>? source,
    $core.String? name,
  }) {
    final result = RolesClone._();
    if (id != null) result.id = id;
    if (source != null) result.source = source;
    if (name != null) result.name = name;
    return result;
  }

  RolesClone._();

  factory RolesClone.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesClone()..mergeFromBuffer(data, registry);
  factory RolesClone.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesClone()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RolesClone',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RolesClone.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'source', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesClone clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesClone copyWith(void Function(RolesClone) updates) =>
      super.copyWith((message) => updates(message as RolesClone)) as RolesClone;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RolesClone() / RolesClone.new instead')
  static RolesClone create() => RolesClone._();
  static $pb.GeneratedMessage $_createMessage() => RolesClone._();
  @$core.override
  RolesClone createEmptyInstance() => RolesClone._();
  @$core.pragma('dart2js:noInline')
  static RolesClone getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RolesClone>(RolesClone.$_createMessage);
  static RolesClone? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get source => $_getN(1);
  @$pb.TagNumber(2)
  set source($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSource() => $_has(1);
  @$pb.TagNumber(2)
  void clearSource() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);
}

class RolesEnable extends $pb.GeneratedMessage {
  factory RolesEnable({
    $core.List<$core.int>? id,
    $core.bool? enabled,
  }) {
    final result = RolesEnable._();
    if (id != null) result.id = id;
    if (enabled != null) result.enabled = enabled;
    return result;
  }

  RolesEnable._();

  factory RolesEnable.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesEnable()..mergeFromBuffer(data, registry);
  factory RolesEnable.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesEnable()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RolesEnable',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RolesEnable.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'enabled')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesEnable clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesEnable copyWith(void Function(RolesEnable) updates) =>
      super.copyWith((message) => updates(message as RolesEnable))
          as RolesEnable;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RolesEnable() / RolesEnable.new instead')
  static RolesEnable create() => RolesEnable._();
  static $pb.GeneratedMessage $_createMessage() => RolesEnable._();
  @$core.override
  RolesEnable createEmptyInstance() => RolesEnable._();
  @$core.pragma('dart2js:noInline')
  static RolesEnable getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RolesEnable>(
          RolesEnable.$_createMessage);
  static RolesEnable? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get enabled => $_getBF(1);
  @$pb.TagNumber(2)
  set enabled($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEnabled() => $_has(1);
  @$pb.TagNumber(2)
  void clearEnabled() => $_clearField(2);
}

class RolesDelete extends $pb.GeneratedMessage {
  factory RolesDelete({
    $core.List<$core.int>? id,
  }) {
    final result = RolesDelete._();
    if (id != null) result.id = id;
    return result;
  }

  RolesDelete._();

  factory RolesDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesDelete()..mergeFromBuffer(data, registry);
  factory RolesDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RolesDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RolesDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RolesDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RolesDelete copyWith(void Function(RolesDelete) updates) =>
      super.copyWith((message) => updates(message as RolesDelete))
          as RolesDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RolesDelete() / RolesDelete.new instead')
  static RolesDelete create() => RolesDelete._();
  static $pb.GeneratedMessage $_createMessage() => RolesDelete._();
  @$core.override
  RolesDelete createEmptyInstance() => RolesDelete._();
  @$core.pragma('dart2js:noInline')
  static RolesDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RolesDelete>(
          RolesDelete.$_createMessage);
  static RolesDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PermissionsAdd extends $pb.GeneratedMessage {
  factory PermissionsAdd({
    $core.List<$core.int>? role,
    $fixnum.Int64? resource,
    $fixnum.Int64? action,
    $fixnum.Int64? guard,
    $fixnum.Int64? relation,
    $core.String? path,
  }) {
    final result = PermissionsAdd._();
    if (role != null) result.role = role;
    if (resource != null) result.resource = resource;
    if (action != null) result.action = action;
    if (guard != null) result.guard = guard;
    if (relation != null) result.relation = relation;
    if (path != null) result.path = path;
    return result;
  }

  PermissionsAdd._();

  factory PermissionsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionsAdd()..mergeFromBuffer(data, registry);
  factory PermissionsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PermissionsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PermissionsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'role', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        2, _omitFieldNames ? '' : 'resource', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'action', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'guard', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'relation', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'path')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionsAdd copyWith(void Function(PermissionsAdd) updates) =>
      super.copyWith((message) => updates(message as PermissionsAdd))
          as PermissionsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PermissionsAdd() / PermissionsAdd.new instead')
  static PermissionsAdd create() => PermissionsAdd._();
  static $pb.GeneratedMessage $_createMessage() => PermissionsAdd._();
  @$core.override
  PermissionsAdd createEmptyInstance() => PermissionsAdd._();
  @$core.pragma('dart2js:noInline')
  static PermissionsAdd getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PermissionsAdd>(
          PermissionsAdd.$_createMessage);
  static PermissionsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get role => $_getN(0);
  @$pb.TagNumber(1)
  set role($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRole() => $_has(0);
  @$pb.TagNumber(1)
  void clearRole() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get resource => $_getI64(1);
  @$pb.TagNumber(2)
  set resource($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResource() => $_has(1);
  @$pb.TagNumber(2)
  void clearResource() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get action => $_getI64(2);
  @$pb.TagNumber(3)
  set action($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAction() => $_has(2);
  @$pb.TagNumber(3)
  void clearAction() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get guard => $_getI64(3);
  @$pb.TagNumber(4)
  set guard($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGuard() => $_has(3);
  @$pb.TagNumber(4)
  void clearGuard() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get relation => $_getI64(4);
  @$pb.TagNumber(5)
  set relation($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRelation() => $_has(4);
  @$pb.TagNumber(5)
  void clearRelation() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get path => $_getSZ(5);
  @$pb.TagNumber(6)
  set path($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPath() => $_has(5);
  @$pb.TagNumber(6)
  void clearPath() => $_clearField(6);
}

class PermissionsRemove extends $pb.GeneratedMessage {
  factory PermissionsRemove({
    $core.List<$core.int>? role,
    $fixnum.Int64? resource,
    $fixnum.Int64? action,
  }) {
    final result = PermissionsRemove._();
    if (role != null) result.role = role;
    if (resource != null) result.resource = resource;
    if (action != null) result.action = action;
    return result;
  }

  PermissionsRemove._();

  factory PermissionsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionsRemove()..mergeFromBuffer(data, registry);
  factory PermissionsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PermissionsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PermissionsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'role', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        2, _omitFieldNames ? '' : 'resource', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'action', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionsRemove copyWith(void Function(PermissionsRemove) updates) =>
      super.copyWith((message) => updates(message as PermissionsRemove))
          as PermissionsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PermissionsRemove() / PermissionsRemove.new instead')
  static PermissionsRemove create() => PermissionsRemove._();
  static $pb.GeneratedMessage $_createMessage() => PermissionsRemove._();
  @$core.override
  PermissionsRemove createEmptyInstance() => PermissionsRemove._();
  @$core.pragma('dart2js:noInline')
  static PermissionsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PermissionsRemove>(
          PermissionsRemove.$_createMessage);
  static PermissionsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get role => $_getN(0);
  @$pb.TagNumber(1)
  set role($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRole() => $_has(0);
  @$pb.TagNumber(1)
  void clearRole() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get resource => $_getI64(1);
  @$pb.TagNumber(2)
  set resource($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResource() => $_has(1);
  @$pb.TagNumber(2)
  void clearResource() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get action => $_getI64(2);
  @$pb.TagNumber(3)
  set action($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAction() => $_has(2);
  @$pb.TagNumber(3)
  void clearAction() => $_clearField(3);
}

class RelationsAssign extends $pb.GeneratedMessage {
  factory RelationsAssign({
    $core.List<$core.int>? role,
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
    $fixnum.Int64? kind,
    $core.List<$core.int>? holder,
    $fixnum.Int64? relation,
    $fixnum.Int64? expires,
  }) {
    final result = RelationsAssign._();
    if (role != null) result.role = role;
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    if (kind != null) result.kind = kind;
    if (holder != null) result.holder = holder;
    if (relation != null) result.relation = relation;
    if (expires != null) result.expires = expires;
    return result;
  }

  RelationsAssign._();

  factory RelationsAssign.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationsAssign()..mergeFromBuffer(data, registry);
  factory RelationsAssign.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationsAssign()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RelationsAssign',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RelationsAssign.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'role', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'holder', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'relation', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'expires', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationsAssign clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationsAssign copyWith(void Function(RelationsAssign) updates) =>
      super.copyWith((message) => updates(message as RelationsAssign))
          as RelationsAssign;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RelationsAssign() / RelationsAssign.new instead')
  static RelationsAssign create() => RelationsAssign._();
  static $pb.GeneratedMessage $_createMessage() => RelationsAssign._();
  @$core.override
  RelationsAssign createEmptyInstance() => RelationsAssign._();
  @$core.pragma('dart2js:noInline')
  static RelationsAssign getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RelationsAssign>(
          RelationsAssign.$_createMessage);
  static RelationsAssign? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get role => $_getN(0);
  @$pb.TagNumber(1)
  set role($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRole() => $_has(0);
  @$pb.TagNumber(1)
  void clearRole() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get scope => $_getI64(1);
  @$pb.TagNumber(2)
  set scope($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScope() => $_has(1);
  @$pb.TagNumber(2)
  void clearScope() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get object => $_getN(2);
  @$pb.TagNumber(3)
  set object($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasObject() => $_has(2);
  @$pb.TagNumber(3)
  void clearObject() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get kind => $_getI64(3);
  @$pb.TagNumber(4)
  set kind($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get holder => $_getN(4);
  @$pb.TagNumber(5)
  set holder($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHolder() => $_has(4);
  @$pb.TagNumber(5)
  void clearHolder() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get relation => $_getI64(5);
  @$pb.TagNumber(6)
  set relation($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRelation() => $_has(5);
  @$pb.TagNumber(6)
  void clearRelation() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get expires => $_getI64(6);
  @$pb.TagNumber(7)
  set expires($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasExpires() => $_has(6);
  @$pb.TagNumber(7)
  void clearExpires() => $_clearField(7);
}

class RelationsRevoke extends $pb.GeneratedMessage {
  factory RelationsRevoke({
    $core.List<$core.int>? role,
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
    $fixnum.Int64? kind,
    $core.List<$core.int>? holder,
    $fixnum.Int64? relation,
  }) {
    final result = RelationsRevoke._();
    if (role != null) result.role = role;
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    if (kind != null) result.kind = kind;
    if (holder != null) result.holder = holder;
    if (relation != null) result.relation = relation;
    return result;
  }

  RelationsRevoke._();

  factory RelationsRevoke.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationsRevoke()..mergeFromBuffer(data, registry);
  factory RelationsRevoke.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RelationsRevoke()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RelationsRevoke',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RelationsRevoke.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'role', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'holder', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'relation', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationsRevoke clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RelationsRevoke copyWith(void Function(RelationsRevoke) updates) =>
      super.copyWith((message) => updates(message as RelationsRevoke))
          as RelationsRevoke;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RelationsRevoke() / RelationsRevoke.new instead')
  static RelationsRevoke create() => RelationsRevoke._();
  static $pb.GeneratedMessage $_createMessage() => RelationsRevoke._();
  @$core.override
  RelationsRevoke createEmptyInstance() => RelationsRevoke._();
  @$core.pragma('dart2js:noInline')
  static RelationsRevoke getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RelationsRevoke>(
          RelationsRevoke.$_createMessage);
  static RelationsRevoke? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get role => $_getN(0);
  @$pb.TagNumber(1)
  set role($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRole() => $_has(0);
  @$pb.TagNumber(1)
  void clearRole() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get scope => $_getI64(1);
  @$pb.TagNumber(2)
  set scope($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScope() => $_has(1);
  @$pb.TagNumber(2)
  void clearScope() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get object => $_getN(2);
  @$pb.TagNumber(3)
  set object($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasObject() => $_has(2);
  @$pb.TagNumber(3)
  void clearObject() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get kind => $_getI64(3);
  @$pb.TagNumber(4)
  set kind($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get holder => $_getN(4);
  @$pb.TagNumber(5)
  set holder($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHolder() => $_has(4);
  @$pb.TagNumber(5)
  void clearHolder() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get relation => $_getI64(5);
  @$pb.TagNumber(6)
  set relation($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRelation() => $_has(5);
  @$pb.TagNumber(6)
  void clearRelation() => $_clearField(6);
}

class StudentsAdmit extends $pb.GeneratedMessage {
  factory StudentsAdmit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? number,
    $fixnum.Int64? gender,
    $fixnum.Int64? born,
    $core.List<$core.int>? stream,
    $core.String? phone,
    $core.String? identifier,
  }) {
    final result = StudentsAdmit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (number != null) result.number = number;
    if (gender != null) result.gender = gender;
    if (born != null) result.born = born;
    if (stream != null) result.stream = stream;
    if (phone != null) result.phone = phone;
    if (identifier != null) result.identifier = identifier;
    return result;
  }

  StudentsAdmit._();

  factory StudentsAdmit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsAdmit()..mergeFromBuffer(data, registry);
  factory StudentsAdmit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsAdmit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsAdmit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsAdmit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'number', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'gender', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'born', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..aOS(7, _omitFieldNames ? '' : 'phone')
    ..aOS(8, _omitFieldNames ? '' : 'identifier')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsAdmit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsAdmit copyWith(void Function(StudentsAdmit) updates) =>
      super.copyWith((message) => updates(message as StudentsAdmit))
          as StudentsAdmit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsAdmit() / StudentsAdmit.new instead')
  static StudentsAdmit create() => StudentsAdmit._();
  static $pb.GeneratedMessage $_createMessage() => StudentsAdmit._();
  @$core.override
  StudentsAdmit createEmptyInstance() => StudentsAdmit._();
  @$core.pragma('dart2js:noInline')
  static StudentsAdmit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsAdmit>(
          StudentsAdmit.$_createMessage);
  static StudentsAdmit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get number => $_getI64(2);
  @$pb.TagNumber(3)
  set number($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNumber() => $_has(2);
  @$pb.TagNumber(3)
  void clearNumber() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get gender => $_getI64(3);
  @$pb.TagNumber(4)
  set gender($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGender() => $_has(3);
  @$pb.TagNumber(4)
  void clearGender() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get born => $_getI64(4);
  @$pb.TagNumber(5)
  set born($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBorn() => $_has(4);
  @$pb.TagNumber(5)
  void clearBorn() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get stream => $_getN(5);
  @$pb.TagNumber(6)
  set stream($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasStream() => $_has(5);
  @$pb.TagNumber(6)
  void clearStream() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get phone => $_getSZ(6);
  @$pb.TagNumber(7)
  set phone($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPhone() => $_has(6);
  @$pb.TagNumber(7)
  void clearPhone() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get identifier => $_getSZ(7);
  @$pb.TagNumber(8)
  set identifier($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasIdentifier() => $_has(7);
  @$pb.TagNumber(8)
  void clearIdentifier() => $_clearField(8);
}

class StudentsEdit extends $pb.GeneratedMessage {
  factory StudentsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? number,
    $fixnum.Int64? gender,
    $fixnum.Int64? born,
    $core.Iterable<$fixnum.Int64>? clear_6,
  }) {
    final result = StudentsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (number != null) result.number = number;
    if (gender != null) result.gender = gender;
    if (born != null) result.born = born;
    if (clear_6 != null) result.clear_6.addAll(clear_6);
    return result;
  }

  StudentsEdit._();

  factory StudentsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsEdit()..mergeFromBuffer(data, registry);
  factory StudentsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'number', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'gender', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'born', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(6, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsEdit copyWith(void Function(StudentsEdit) updates) =>
      super.copyWith((message) => updates(message as StudentsEdit))
          as StudentsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsEdit() / StudentsEdit.new instead')
  static StudentsEdit create() => StudentsEdit._();
  static $pb.GeneratedMessage $_createMessage() => StudentsEdit._();
  @$core.override
  StudentsEdit createEmptyInstance() => StudentsEdit._();
  @$core.pragma('dart2js:noInline')
  static StudentsEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsEdit>(
          StudentsEdit.$_createMessage);
  static StudentsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get number => $_getI64(2);
  @$pb.TagNumber(3)
  set number($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNumber() => $_has(2);
  @$pb.TagNumber(3)
  void clearNumber() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get gender => $_getI64(3);
  @$pb.TagNumber(4)
  set gender($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGender() => $_has(3);
  @$pb.TagNumber(4)
  void clearGender() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get born => $_getI64(4);
  @$pb.TagNumber(5)
  set born($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBorn() => $_has(4);
  @$pb.TagNumber(5)
  void clearBorn() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<$fixnum.Int64> get clear_6 => $_getList(5);
}

class StudentsStatus extends $pb.GeneratedMessage {
  factory StudentsStatus({
    $core.List<$core.int>? id,
    $fixnum.Int64? status,
  }) {
    final result = StudentsStatus._();
    if (id != null) result.id = id;
    if (status != null) result.status = status;
    return result;
  }

  StudentsStatus._();

  factory StudentsStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsStatus()..mergeFromBuffer(data, registry);
  factory StudentsStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsStatus()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsStatus',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsStatus.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsStatus copyWith(void Function(StudentsStatus) updates) =>
      super.copyWith((message) => updates(message as StudentsStatus))
          as StudentsStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsStatus() / StudentsStatus.new instead')
  static StudentsStatus create() => StudentsStatus._();
  static $pb.GeneratedMessage $_createMessage() => StudentsStatus._();
  @$core.override
  StudentsStatus createEmptyInstance() => StudentsStatus._();
  @$core.pragma('dart2js:noInline')
  static StudentsStatus getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsStatus>(
          StudentsStatus.$_createMessage);
  static StudentsStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get status => $_getI64(1);
  @$pb.TagNumber(2)
  set status($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);
}

class StudentsPhoto extends $pb.GeneratedMessage {
  factory StudentsPhoto({
    $core.List<$core.int>? id,
    $fixnum.Int64? photo,
  }) {
    final result = StudentsPhoto._();
    if (id != null) result.id = id;
    if (photo != null) result.photo = photo;
    return result;
  }

  StudentsPhoto._();

  factory StudentsPhoto.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsPhoto()..mergeFromBuffer(data, registry);
  factory StudentsPhoto.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsPhoto()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsPhoto',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsPhoto.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'photo', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsPhoto clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsPhoto copyWith(void Function(StudentsPhoto) updates) =>
      super.copyWith((message) => updates(message as StudentsPhoto))
          as StudentsPhoto;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsPhoto() / StudentsPhoto.new instead')
  static StudentsPhoto create() => StudentsPhoto._();
  static $pb.GeneratedMessage $_createMessage() => StudentsPhoto._();
  @$core.override
  StudentsPhoto createEmptyInstance() => StudentsPhoto._();
  @$core.pragma('dart2js:noInline')
  static StudentsPhoto getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsPhoto>(
          StudentsPhoto.$_createMessage);
  static StudentsPhoto? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get photo => $_getI64(1);
  @$pb.TagNumber(2)
  set photo($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPhoto() => $_has(1);
  @$pb.TagNumber(2)
  void clearPhoto() => $_clearField(2);
}

class StudentsDelete extends $pb.GeneratedMessage {
  factory StudentsDelete({
    $core.List<$core.int>? id,
  }) {
    final result = StudentsDelete._();
    if (id != null) result.id = id;
    return result;
  }

  StudentsDelete._();

  factory StudentsDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsDelete()..mergeFromBuffer(data, registry);
  factory StudentsDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsDelete copyWith(void Function(StudentsDelete) updates) =>
      super.copyWith((message) => updates(message as StudentsDelete))
          as StudentsDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsDelete() / StudentsDelete.new instead')
  static StudentsDelete create() => StudentsDelete._();
  static $pb.GeneratedMessage $_createMessage() => StudentsDelete._();
  @$core.override
  StudentsDelete createEmptyInstance() => StudentsDelete._();
  @$core.pragma('dart2js:noInline')
  static StudentsDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsDelete>(
          StudentsDelete.$_createMessage);
  static StudentsDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class StudentsImport_RowsItem extends $pb.GeneratedMessage {
  factory StudentsImport_RowsItem({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? number,
    $fixnum.Int64? gender,
    $fixnum.Int64? born,
    $core.List<$core.int>? stream,
    $core.String? phone,
    $core.String? identifier,
  }) {
    final result = StudentsImport_RowsItem._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (number != null) result.number = number;
    if (gender != null) result.gender = gender;
    if (born != null) result.born = born;
    if (stream != null) result.stream = stream;
    if (phone != null) result.phone = phone;
    if (identifier != null) result.identifier = identifier;
    return result;
  }

  StudentsImport_RowsItem._();

  factory StudentsImport_RowsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsImport_RowsItem()..mergeFromBuffer(data, registry);
  factory StudentsImport_RowsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsImport_RowsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsImport.RowsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsImport_RowsItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'number', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'gender', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'born', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..aOS(7, _omitFieldNames ? '' : 'phone')
    ..aOS(8, _omitFieldNames ? '' : 'identifier')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsImport_RowsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsImport_RowsItem copyWith(
          void Function(StudentsImport_RowsItem) updates) =>
      super.copyWith((message) => updates(message as StudentsImport_RowsItem))
          as StudentsImport_RowsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use StudentsImport_RowsItem() / StudentsImport_RowsItem.new instead')
  static StudentsImport_RowsItem create() => StudentsImport_RowsItem._();
  static $pb.GeneratedMessage $_createMessage() => StudentsImport_RowsItem._();
  @$core.override
  StudentsImport_RowsItem createEmptyInstance() => StudentsImport_RowsItem._();
  @$core.pragma('dart2js:noInline')
  static StudentsImport_RowsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StudentsImport_RowsItem>(
          StudentsImport_RowsItem.$_createMessage);
  static StudentsImport_RowsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get number => $_getI64(2);
  @$pb.TagNumber(3)
  set number($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNumber() => $_has(2);
  @$pb.TagNumber(3)
  void clearNumber() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get gender => $_getI64(3);
  @$pb.TagNumber(4)
  set gender($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGender() => $_has(3);
  @$pb.TagNumber(4)
  void clearGender() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get born => $_getI64(4);
  @$pb.TagNumber(5)
  set born($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBorn() => $_has(4);
  @$pb.TagNumber(5)
  void clearBorn() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get stream => $_getN(5);
  @$pb.TagNumber(6)
  set stream($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasStream() => $_has(5);
  @$pb.TagNumber(6)
  void clearStream() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get phone => $_getSZ(6);
  @$pb.TagNumber(7)
  set phone($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPhone() => $_has(6);
  @$pb.TagNumber(7)
  void clearPhone() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get identifier => $_getSZ(7);
  @$pb.TagNumber(8)
  set identifier($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasIdentifier() => $_has(7);
  @$pb.TagNumber(8)
  void clearIdentifier() => $_clearField(8);
}

class StudentsImport extends $pb.GeneratedMessage {
  factory StudentsImport({
    $core.Iterable<StudentsImport_RowsItem>? rows,
  }) {
    final result = StudentsImport._();
    if (rows != null) result.rows.addAll(rows);
    return result;
  }

  StudentsImport._();

  factory StudentsImport.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsImport()..mergeFromBuffer(data, registry);
  factory StudentsImport.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsImport()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsImport',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsImport.$_createMessage)
    ..pPM<StudentsImport_RowsItem>(1, _omitFieldNames ? '' : 'rows',
        subBuilder: StudentsImport_RowsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsImport clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsImport copyWith(void Function(StudentsImport) updates) =>
      super.copyWith((message) => updates(message as StudentsImport))
          as StudentsImport;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsImport() / StudentsImport.new instead')
  static StudentsImport create() => StudentsImport._();
  static $pb.GeneratedMessage $_createMessage() => StudentsImport._();
  @$core.override
  StudentsImport createEmptyInstance() => StudentsImport._();
  @$core.pragma('dart2js:noInline')
  static StudentsImport getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsImport>(
          StudentsImport.$_createMessage);
  static StudentsImport? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<StudentsImport_RowsItem> get rows => $_getList(0);
}

class StudentsAccount extends $pb.GeneratedMessage {
  factory StudentsAccount({
    $core.List<$core.int>? id,
    $core.String? phone,
    $core.String? name,
  }) {
    final result = StudentsAccount._();
    if (id != null) result.id = id;
    if (phone != null) result.phone = phone;
    if (name != null) result.name = name;
    return result;
  }

  StudentsAccount._();

  factory StudentsAccount.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsAccount()..mergeFromBuffer(data, registry);
  factory StudentsAccount.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsAccount()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsAccount',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsAccount.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'phone')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsAccount clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsAccount copyWith(void Function(StudentsAccount) updates) =>
      super.copyWith((message) => updates(message as StudentsAccount))
          as StudentsAccount;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsAccount() / StudentsAccount.new instead')
  static StudentsAccount create() => StudentsAccount._();
  static $pb.GeneratedMessage $_createMessage() => StudentsAccount._();
  @$core.override
  StudentsAccount createEmptyInstance() => StudentsAccount._();
  @$core.pragma('dart2js:noInline')
  static StudentsAccount getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsAccount>(
          StudentsAccount.$_createMessage);
  static StudentsAccount? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get phone => $_getSZ(1);
  @$pb.TagNumber(2)
  set phone($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPhone() => $_has(1);
  @$pb.TagNumber(2)
  void clearPhone() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);
}

class StudentsRelease extends $pb.GeneratedMessage {
  factory StudentsRelease({
    $core.List<$core.int>? id,
  }) {
    final result = StudentsRelease._();
    if (id != null) result.id = id;
    return result;
  }

  StudentsRelease._();

  factory StudentsRelease.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsRelease()..mergeFromBuffer(data, registry);
  factory StudentsRelease.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StudentsRelease()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StudentsRelease',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StudentsRelease.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsRelease clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StudentsRelease copyWith(void Function(StudentsRelease) updates) =>
      super.copyWith((message) => updates(message as StudentsRelease))
          as StudentsRelease;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StudentsRelease() / StudentsRelease.new instead')
  static StudentsRelease create() => StudentsRelease._();
  static $pb.GeneratedMessage $_createMessage() => StudentsRelease._();
  @$core.override
  StudentsRelease createEmptyInstance() => StudentsRelease._();
  @$core.pragma('dart2js:noInline')
  static StudentsRelease getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StudentsRelease>(
          StudentsRelease.$_createMessage);
  static StudentsRelease? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class IdentifiersAdd extends $pb.GeneratedMessage {
  factory IdentifiersAdd({
    $core.List<$core.int>? student,
    $core.String? scheme,
    $core.String? value,
  }) {
    final result = IdentifiersAdd._();
    if (student != null) result.student = student;
    if (scheme != null) result.scheme = scheme;
    if (value != null) result.value = value;
    return result;
  }

  IdentifiersAdd._();

  factory IdentifiersAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IdentifiersAdd()..mergeFromBuffer(data, registry);
  factory IdentifiersAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IdentifiersAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IdentifiersAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IdentifiersAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'scheme')
    ..aOS(3, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IdentifiersAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IdentifiersAdd copyWith(void Function(IdentifiersAdd) updates) =>
      super.copyWith((message) => updates(message as IdentifiersAdd))
          as IdentifiersAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IdentifiersAdd() / IdentifiersAdd.new instead')
  static IdentifiersAdd create() => IdentifiersAdd._();
  static $pb.GeneratedMessage $_createMessage() => IdentifiersAdd._();
  @$core.override
  IdentifiersAdd createEmptyInstance() => IdentifiersAdd._();
  @$core.pragma('dart2js:noInline')
  static IdentifiersAdd getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IdentifiersAdd>(
          IdentifiersAdd.$_createMessage);
  static IdentifiersAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get scheme => $_getSZ(1);
  @$pb.TagNumber(2)
  set scheme($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScheme() => $_has(1);
  @$pb.TagNumber(2)
  void clearScheme() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get value => $_getSZ(2);
  @$pb.TagNumber(3)
  set value($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasValue() => $_has(2);
  @$pb.TagNumber(3)
  void clearValue() => $_clearField(3);
}

class IdentifiersEdit extends $pb.GeneratedMessage {
  factory IdentifiersEdit({
    $core.List<$core.int>? student,
    $core.String? scheme,
    $core.String? value,
  }) {
    final result = IdentifiersEdit._();
    if (student != null) result.student = student;
    if (scheme != null) result.scheme = scheme;
    if (value != null) result.value = value;
    return result;
  }

  IdentifiersEdit._();

  factory IdentifiersEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IdentifiersEdit()..mergeFromBuffer(data, registry);
  factory IdentifiersEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IdentifiersEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IdentifiersEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IdentifiersEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'scheme')
    ..aOS(3, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IdentifiersEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IdentifiersEdit copyWith(void Function(IdentifiersEdit) updates) =>
      super.copyWith((message) => updates(message as IdentifiersEdit))
          as IdentifiersEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IdentifiersEdit() / IdentifiersEdit.new instead')
  static IdentifiersEdit create() => IdentifiersEdit._();
  static $pb.GeneratedMessage $_createMessage() => IdentifiersEdit._();
  @$core.override
  IdentifiersEdit createEmptyInstance() => IdentifiersEdit._();
  @$core.pragma('dart2js:noInline')
  static IdentifiersEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IdentifiersEdit>(
          IdentifiersEdit.$_createMessage);
  static IdentifiersEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get scheme => $_getSZ(1);
  @$pb.TagNumber(2)
  set scheme($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScheme() => $_has(1);
  @$pb.TagNumber(2)
  void clearScheme() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get value => $_getSZ(2);
  @$pb.TagNumber(3)
  set value($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasValue() => $_has(2);
  @$pb.TagNumber(3)
  void clearValue() => $_clearField(3);
}

class IdentifiersRemove extends $pb.GeneratedMessage {
  factory IdentifiersRemove({
    $core.List<$core.int>? student,
    $core.String? scheme,
  }) {
    final result = IdentifiersRemove._();
    if (student != null) result.student = student;
    if (scheme != null) result.scheme = scheme;
    return result;
  }

  IdentifiersRemove._();

  factory IdentifiersRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IdentifiersRemove()..mergeFromBuffer(data, registry);
  factory IdentifiersRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IdentifiersRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IdentifiersRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IdentifiersRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'scheme')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IdentifiersRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IdentifiersRemove copyWith(void Function(IdentifiersRemove) updates) =>
      super.copyWith((message) => updates(message as IdentifiersRemove))
          as IdentifiersRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IdentifiersRemove() / IdentifiersRemove.new instead')
  static IdentifiersRemove create() => IdentifiersRemove._();
  static $pb.GeneratedMessage $_createMessage() => IdentifiersRemove._();
  @$core.override
  IdentifiersRemove createEmptyInstance() => IdentifiersRemove._();
  @$core.pragma('dart2js:noInline')
  static IdentifiersRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IdentifiersRemove>(
          IdentifiersRemove.$_createMessage);
  static IdentifiersRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get scheme => $_getSZ(1);
  @$pb.TagNumber(2)
  set scheme($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasScheme() => $_has(1);
  @$pb.TagNumber(2)
  void clearScheme() => $_clearField(2);
}

class GuardiansLink extends $pb.GeneratedMessage {
  factory GuardiansLink({
    $core.List<$core.int>? student,
    $core.String? phone,
    $core.String? name,
    $core.String? email,
    $fixnum.Int64? kind,
    $core.bool? primary,
    $core.bool? fees,
    $core.bool? pickup,
  }) {
    final result = GuardiansLink._();
    if (student != null) result.student = student;
    if (phone != null) result.phone = phone;
    if (name != null) result.name = name;
    if (email != null) result.email = email;
    if (kind != null) result.kind = kind;
    if (primary != null) result.primary = primary;
    if (fees != null) result.fees = fees;
    if (pickup != null) result.pickup = pickup;
    return result;
  }

  GuardiansLink._();

  factory GuardiansLink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GuardiansLink()..mergeFromBuffer(data, registry);
  factory GuardiansLink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GuardiansLink()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GuardiansLink',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: GuardiansLink.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'phone')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'email')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(6, _omitFieldNames ? '' : 'primary')
    ..aOB(7, _omitFieldNames ? '' : 'fees')
    ..aOB(8, _omitFieldNames ? '' : 'pickup')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GuardiansLink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GuardiansLink copyWith(void Function(GuardiansLink) updates) =>
      super.copyWith((message) => updates(message as GuardiansLink))
          as GuardiansLink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GuardiansLink() / GuardiansLink.new instead')
  static GuardiansLink create() => GuardiansLink._();
  static $pb.GeneratedMessage $_createMessage() => GuardiansLink._();
  @$core.override
  GuardiansLink createEmptyInstance() => GuardiansLink._();
  @$core.pragma('dart2js:noInline')
  static GuardiansLink getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GuardiansLink>(
          GuardiansLink.$_createMessage);
  static GuardiansLink? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get phone => $_getSZ(1);
  @$pb.TagNumber(2)
  set phone($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPhone() => $_has(1);
  @$pb.TagNumber(2)
  void clearPhone() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get email => $_getSZ(3);
  @$pb.TagNumber(4)
  set email($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEmail() => $_has(3);
  @$pb.TagNumber(4)
  void clearEmail() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get kind => $_getI64(4);
  @$pb.TagNumber(5)
  set kind($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasKind() => $_has(4);
  @$pb.TagNumber(5)
  void clearKind() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get primary => $_getBF(5);
  @$pb.TagNumber(6)
  set primary($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPrimary() => $_has(5);
  @$pb.TagNumber(6)
  void clearPrimary() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get fees => $_getBF(6);
  @$pb.TagNumber(7)
  set fees($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasFees() => $_has(6);
  @$pb.TagNumber(7)
  void clearFees() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get pickup => $_getBF(7);
  @$pb.TagNumber(8)
  set pickup($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPickup() => $_has(7);
  @$pb.TagNumber(8)
  void clearPickup() => $_clearField(8);
}

class GuardiansFlags extends $pb.GeneratedMessage {
  factory GuardiansFlags({
    $core.List<$core.int>? student,
    $core.List<$core.int>? user,
    $fixnum.Int64? kind,
    $core.bool? primary,
    $core.bool? fees,
    $core.bool? pickup,
  }) {
    final result = GuardiansFlags._();
    if (student != null) result.student = student;
    if (user != null) result.user = user;
    if (kind != null) result.kind = kind;
    if (primary != null) result.primary = primary;
    if (fees != null) result.fees = fees;
    if (pickup != null) result.pickup = pickup;
    return result;
  }

  GuardiansFlags._();

  factory GuardiansFlags.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GuardiansFlags()..mergeFromBuffer(data, registry);
  factory GuardiansFlags.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GuardiansFlags()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GuardiansFlags',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: GuardiansFlags.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(4, _omitFieldNames ? '' : 'primary')
    ..aOB(5, _omitFieldNames ? '' : 'fees')
    ..aOB(6, _omitFieldNames ? '' : 'pickup')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GuardiansFlags clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GuardiansFlags copyWith(void Function(GuardiansFlags) updates) =>
      super.copyWith((message) => updates(message as GuardiansFlags))
          as GuardiansFlags;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GuardiansFlags() / GuardiansFlags.new instead')
  static GuardiansFlags create() => GuardiansFlags._();
  static $pb.GeneratedMessage $_createMessage() => GuardiansFlags._();
  @$core.override
  GuardiansFlags createEmptyInstance() => GuardiansFlags._();
  @$core.pragma('dart2js:noInline')
  static GuardiansFlags getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GuardiansFlags>(
          GuardiansFlags.$_createMessage);
  static GuardiansFlags? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get user => $_getN(1);
  @$pb.TagNumber(2)
  set user($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUser() => $_has(1);
  @$pb.TagNumber(2)
  void clearUser() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get primary => $_getBF(3);
  @$pb.TagNumber(4)
  set primary($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPrimary() => $_has(3);
  @$pb.TagNumber(4)
  void clearPrimary() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get fees => $_getBF(4);
  @$pb.TagNumber(5)
  set fees($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasFees() => $_has(4);
  @$pb.TagNumber(5)
  void clearFees() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get pickup => $_getBF(5);
  @$pb.TagNumber(6)
  set pickup($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPickup() => $_has(5);
  @$pb.TagNumber(6)
  void clearPickup() => $_clearField(6);
}

class GuardiansUnlink extends $pb.GeneratedMessage {
  factory GuardiansUnlink({
    $core.List<$core.int>? student,
    $core.List<$core.int>? user,
  }) {
    final result = GuardiansUnlink._();
    if (student != null) result.student = student;
    if (user != null) result.user = user;
    return result;
  }

  GuardiansUnlink._();

  factory GuardiansUnlink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GuardiansUnlink()..mergeFromBuffer(data, registry);
  factory GuardiansUnlink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GuardiansUnlink()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GuardiansUnlink',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: GuardiansUnlink.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GuardiansUnlink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GuardiansUnlink copyWith(void Function(GuardiansUnlink) updates) =>
      super.copyWith((message) => updates(message as GuardiansUnlink))
          as GuardiansUnlink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GuardiansUnlink() / GuardiansUnlink.new instead')
  static GuardiansUnlink create() => GuardiansUnlink._();
  static $pb.GeneratedMessage $_createMessage() => GuardiansUnlink._();
  @$core.override
  GuardiansUnlink createEmptyInstance() => GuardiansUnlink._();
  @$core.pragma('dart2js:noInline')
  static GuardiansUnlink getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GuardiansUnlink>(
          GuardiansUnlink.$_createMessage);
  static GuardiansUnlink? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get user => $_getN(1);
  @$pb.TagNumber(2)
  set user($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUser() => $_has(1);
  @$pb.TagNumber(2)
  void clearUser() => $_clearField(2);
}

class PlacementsPlace extends $pb.GeneratedMessage {
  factory PlacementsPlace({
    $core.List<$core.int>? stream,
    $core.List<$core.int>? student,
  }) {
    final result = PlacementsPlace._();
    if (stream != null) result.stream = stream;
    if (student != null) result.student = student;
    return result;
  }

  PlacementsPlace._();

  factory PlacementsPlace.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsPlace()..mergeFromBuffer(data, registry);
  factory PlacementsPlace.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsPlace()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PlacementsPlace',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PlacementsPlace.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsPlace clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsPlace copyWith(void Function(PlacementsPlace) updates) =>
      super.copyWith((message) => updates(message as PlacementsPlace))
          as PlacementsPlace;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PlacementsPlace() / PlacementsPlace.new instead')
  static PlacementsPlace create() => PlacementsPlace._();
  static $pb.GeneratedMessage $_createMessage() => PlacementsPlace._();
  @$core.override
  PlacementsPlace createEmptyInstance() => PlacementsPlace._();
  @$core.pragma('dart2js:noInline')
  static PlacementsPlace getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PlacementsPlace>(
          PlacementsPlace.$_createMessage);
  static PlacementsPlace? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get stream => $_getN(0);
  @$pb.TagNumber(1)
  set stream($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStream() => $_has(0);
  @$pb.TagNumber(1)
  void clearStream() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);
}

class PlacementsMove extends $pb.GeneratedMessage {
  factory PlacementsMove({
    $core.List<$core.int>? student,
    $core.List<$core.int>? from,
    $core.List<$core.int>? to,
  }) {
    final result = PlacementsMove._();
    if (student != null) result.student = student;
    if (from != null) result.from = from;
    if (to != null) result.to = to;
    return result;
  }

  PlacementsMove._();

  factory PlacementsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsMove()..mergeFromBuffer(data, registry);
  factory PlacementsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PlacementsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PlacementsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'from', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'to', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsMove copyWith(void Function(PlacementsMove) updates) =>
      super.copyWith((message) => updates(message as PlacementsMove))
          as PlacementsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PlacementsMove() / PlacementsMove.new instead')
  static PlacementsMove create() => PlacementsMove._();
  static $pb.GeneratedMessage $_createMessage() => PlacementsMove._();
  @$core.override
  PlacementsMove createEmptyInstance() => PlacementsMove._();
  @$core.pragma('dart2js:noInline')
  static PlacementsMove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PlacementsMove>(
          PlacementsMove.$_createMessage);
  static PlacementsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get from => $_getN(1);
  @$pb.TagNumber(2)
  set from($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFrom() => $_has(1);
  @$pb.TagNumber(2)
  void clearFrom() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get to => $_getN(2);
  @$pb.TagNumber(3)
  set to($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTo() => $_has(2);
  @$pb.TagNumber(3)
  void clearTo() => $_clearField(3);
}

class PlacementsEnd extends $pb.GeneratedMessage {
  factory PlacementsEnd({
    $core.List<$core.int>? stream,
    $core.List<$core.int>? student,
  }) {
    final result = PlacementsEnd._();
    if (stream != null) result.stream = stream;
    if (student != null) result.student = student;
    return result;
  }

  PlacementsEnd._();

  factory PlacementsEnd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsEnd()..mergeFromBuffer(data, registry);
  factory PlacementsEnd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsEnd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PlacementsEnd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PlacementsEnd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsEnd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsEnd copyWith(void Function(PlacementsEnd) updates) =>
      super.copyWith((message) => updates(message as PlacementsEnd))
          as PlacementsEnd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PlacementsEnd() / PlacementsEnd.new instead')
  static PlacementsEnd create() => PlacementsEnd._();
  static $pb.GeneratedMessage $_createMessage() => PlacementsEnd._();
  @$core.override
  PlacementsEnd createEmptyInstance() => PlacementsEnd._();
  @$core.pragma('dart2js:noInline')
  static PlacementsEnd getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PlacementsEnd>(
          PlacementsEnd.$_createMessage);
  static PlacementsEnd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get stream => $_getN(0);
  @$pb.TagNumber(1)
  set stream($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStream() => $_has(0);
  @$pb.TagNumber(1)
  void clearStream() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);
}

class PlacementsPromote extends $pb.GeneratedMessage {
  factory PlacementsPromote({
    $core.List<$core.int>? from,
    $core.List<$core.int>? to,
    $core.Iterable<$core.List<$core.int>>? students,
  }) {
    final result = PlacementsPromote._();
    if (from != null) result.from = from;
    if (to != null) result.to = to;
    if (students != null) result.students.addAll(students);
    return result;
  }

  PlacementsPromote._();

  factory PlacementsPromote.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsPromote()..mergeFromBuffer(data, registry);
  factory PlacementsPromote.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlacementsPromote()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PlacementsPromote',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PlacementsPromote.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'from', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'to', $pb.PbFieldType.OY)
    ..p<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'students', $pb.PbFieldType.PY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsPromote clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PlacementsPromote copyWith(void Function(PlacementsPromote) updates) =>
      super.copyWith((message) => updates(message as PlacementsPromote))
          as PlacementsPromote;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PlacementsPromote() / PlacementsPromote.new instead')
  static PlacementsPromote create() => PlacementsPromote._();
  static $pb.GeneratedMessage $_createMessage() => PlacementsPromote._();
  @$core.override
  PlacementsPromote createEmptyInstance() => PlacementsPromote._();
  @$core.pragma('dart2js:noInline')
  static PlacementsPromote getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PlacementsPromote>(
          PlacementsPromote.$_createMessage);
  static PlacementsPromote? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get from => $_getN(0);
  @$pb.TagNumber(1)
  set from($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasFrom() => $_has(0);
  @$pb.TagNumber(1)
  void clearFrom() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get to => $_getN(1);
  @$pb.TagNumber(2)
  set to($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTo() => $_has(1);
  @$pb.TagNumber(2)
  void clearTo() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.List<$core.int>> get students => $_getList(2);
}

class TransfersRelease extends $pb.GeneratedMessage {
  factory TransfersRelease({
    $core.List<$core.int>? student,
    $core.bool? health,
    $core.bool? incidents,
    $core.List<$core.int>? id,
  }) {
    final result = TransfersRelease._();
    if (student != null) result.student = student;
    if (health != null) result.health = health;
    if (incidents != null) result.incidents = incidents;
    if (id != null) result.id = id;
    return result;
  }

  TransfersRelease._();

  factory TransfersRelease.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersRelease()..mergeFromBuffer(data, registry);
  factory TransfersRelease.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersRelease()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TransfersRelease',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TransfersRelease.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'health')
    ..aOB(3, _omitFieldNames ? '' : 'incidents')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersRelease clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersRelease copyWith(void Function(TransfersRelease) updates) =>
      super.copyWith((message) => updates(message as TransfersRelease))
          as TransfersRelease;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TransfersRelease() / TransfersRelease.new instead')
  static TransfersRelease create() => TransfersRelease._();
  static $pb.GeneratedMessage $_createMessage() => TransfersRelease._();
  @$core.override
  TransfersRelease createEmptyInstance() => TransfersRelease._();
  @$core.pragma('dart2js:noInline')
  static TransfersRelease getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TransfersRelease>(
          TransfersRelease.$_createMessage);
  static TransfersRelease? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get health => $_getBF(1);
  @$pb.TagNumber(2)
  set health($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHealth() => $_has(1);
  @$pb.TagNumber(2)
  void clearHealth() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get incidents => $_getBF(2);
  @$pb.TagNumber(3)
  set incidents($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIncidents() => $_has(2);
  @$pb.TagNumber(3)
  void clearIncidents() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get id => $_getN(3);
  @$pb.TagNumber(4)
  set id($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasId() => $_has(3);
  @$pb.TagNumber(4)
  void clearId() => $_clearField(4);
}

class TransfersApprove extends $pb.GeneratedMessage {
  factory TransfersApprove({
    $core.List<$core.int>? transfer,
    $core.bool? health,
    $core.bool? incidents,
  }) {
    final result = TransfersApprove._();
    if (transfer != null) result.transfer = transfer;
    if (health != null) result.health = health;
    if (incidents != null) result.incidents = incidents;
    return result;
  }

  TransfersApprove._();

  factory TransfersApprove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersApprove()..mergeFromBuffer(data, registry);
  factory TransfersApprove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersApprove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TransfersApprove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TransfersApprove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'transfer', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'health')
    ..aOB(3, _omitFieldNames ? '' : 'incidents')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersApprove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersApprove copyWith(void Function(TransfersApprove) updates) =>
      super.copyWith((message) => updates(message as TransfersApprove))
          as TransfersApprove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TransfersApprove() / TransfersApprove.new instead')
  static TransfersApprove create() => TransfersApprove._();
  static $pb.GeneratedMessage $_createMessage() => TransfersApprove._();
  @$core.override
  TransfersApprove createEmptyInstance() => TransfersApprove._();
  @$core.pragma('dart2js:noInline')
  static TransfersApprove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TransfersApprove>(
          TransfersApprove.$_createMessage);
  static TransfersApprove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get transfer => $_getN(0);
  @$pb.TagNumber(1)
  set transfer($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTransfer() => $_has(0);
  @$pb.TagNumber(1)
  void clearTransfer() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get health => $_getBF(1);
  @$pb.TagNumber(2)
  set health($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHealth() => $_has(1);
  @$pb.TagNumber(2)
  void clearHealth() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get incidents => $_getBF(2);
  @$pb.TagNumber(3)
  set incidents($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIncidents() => $_has(2);
  @$pb.TagNumber(3)
  void clearIncidents() => $_clearField(3);
}

class TransfersOverride extends $pb.GeneratedMessage {
  factory TransfersOverride({
    $core.List<$core.int>? transfer,
  }) {
    final result = TransfersOverride._();
    if (transfer != null) result.transfer = transfer;
    return result;
  }

  TransfersOverride._();

  factory TransfersOverride.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersOverride()..mergeFromBuffer(data, registry);
  factory TransfersOverride.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersOverride()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TransfersOverride',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TransfersOverride.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'transfer', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersOverride clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersOverride copyWith(void Function(TransfersOverride) updates) =>
      super.copyWith((message) => updates(message as TransfersOverride))
          as TransfersOverride;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TransfersOverride() / TransfersOverride.new instead')
  static TransfersOverride create() => TransfersOverride._();
  static $pb.GeneratedMessage $_createMessage() => TransfersOverride._();
  @$core.override
  TransfersOverride createEmptyInstance() => TransfersOverride._();
  @$core.pragma('dart2js:noInline')
  static TransfersOverride getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TransfersOverride>(
          TransfersOverride.$_createMessage);
  static TransfersOverride? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get transfer => $_getN(0);
  @$pb.TagNumber(1)
  set transfer($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTransfer() => $_has(0);
  @$pb.TagNumber(1)
  void clearTransfer() => $_clearField(1);
}

class TransfersCancel extends $pb.GeneratedMessage {
  factory TransfersCancel({
    $core.List<$core.int>? transfer,
  }) {
    final result = TransfersCancel._();
    if (transfer != null) result.transfer = transfer;
    return result;
  }

  TransfersCancel._();

  factory TransfersCancel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersCancel()..mergeFromBuffer(data, registry);
  factory TransfersCancel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersCancel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TransfersCancel',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TransfersCancel.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'transfer', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersCancel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersCancel copyWith(void Function(TransfersCancel) updates) =>
      super.copyWith((message) => updates(message as TransfersCancel))
          as TransfersCancel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TransfersCancel() / TransfersCancel.new instead')
  static TransfersCancel create() => TransfersCancel._();
  static $pb.GeneratedMessage $_createMessage() => TransfersCancel._();
  @$core.override
  TransfersCancel createEmptyInstance() => TransfersCancel._();
  @$core.pragma('dart2js:noInline')
  static TransfersCancel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TransfersCancel>(
          TransfersCancel.$_createMessage);
  static TransfersCancel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get transfer => $_getN(0);
  @$pb.TagNumber(1)
  set transfer($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTransfer() => $_has(0);
  @$pb.TagNumber(1)
  void clearTransfer() => $_clearField(1);
}

class TransfersClaim extends $pb.GeneratedMessage {
  factory TransfersClaim({
    $core.String? code,
    $core.List<$core.int>? stream,
  }) {
    final result = TransfersClaim._();
    if (code != null) result.code = code;
    if (stream != null) result.stream = stream;
    return result;
  }

  TransfersClaim._();

  factory TransfersClaim.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersClaim()..mergeFromBuffer(data, registry);
  factory TransfersClaim.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TransfersClaim()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TransfersClaim',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TransfersClaim.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'code')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersClaim clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransfersClaim copyWith(void Function(TransfersClaim) updates) =>
      super.copyWith((message) => updates(message as TransfersClaim))
          as TransfersClaim;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TransfersClaim() / TransfersClaim.new instead')
  static TransfersClaim create() => TransfersClaim._();
  static $pb.GeneratedMessage $_createMessage() => TransfersClaim._();
  @$core.override
  TransfersClaim createEmptyInstance() => TransfersClaim._();
  @$core.pragma('dart2js:noInline')
  static TransfersClaim getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TransfersClaim>(
          TransfersClaim.$_createMessage);
  static TransfersClaim? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get code => $_getSZ(0);
  @$pb.TagNumber(1)
  set code($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get stream => $_getN(1);
  @$pb.TagNumber(2)
  set stream($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStream() => $_has(1);
  @$pb.TagNumber(2)
  void clearStream() => $_clearField(2);
}

class CurriculumsRanking extends $pb.GeneratedMessage {
  factory CurriculumsRanking({
    $core.List<$core.int>? id,
    $core.bool? ranking,
  }) {
    final result = CurriculumsRanking._();
    if (id != null) result.id = id;
    if (ranking != null) result.ranking = ranking;
    return result;
  }

  CurriculumsRanking._();

  factory CurriculumsRanking.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CurriculumsRanking()..mergeFromBuffer(data, registry);
  factory CurriculumsRanking.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CurriculumsRanking()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CurriculumsRanking',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CurriculumsRanking.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'ranking')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CurriculumsRanking clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CurriculumsRanking copyWith(void Function(CurriculumsRanking) updates) =>
      super.copyWith((message) => updates(message as CurriculumsRanking))
          as CurriculumsRanking;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CurriculumsRanking() / CurriculumsRanking.new instead')
  static CurriculumsRanking create() => CurriculumsRanking._();
  static $pb.GeneratedMessage $_createMessage() => CurriculumsRanking._();
  @$core.override
  CurriculumsRanking createEmptyInstance() => CurriculumsRanking._();
  @$core.pragma('dart2js:noInline')
  static CurriculumsRanking getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CurriculumsRanking>(
          CurriculumsRanking.$_createMessage);
  static CurriculumsRanking? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get ranking => $_getBF(1);
  @$pb.TagNumber(2)
  set ranking($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRanking() => $_has(1);
  @$pb.TagNumber(2)
  void clearRanking() => $_clearField(2);
}

class TermsCreate extends $pb.GeneratedMessage {
  factory TermsCreate({
    $core.List<$core.int>? id,
    $fixnum.Int64? year,
    $fixnum.Int64? number,
    $core.String? name,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
  }) {
    final result = TermsCreate._();
    if (id != null) result.id = id;
    if (year != null) result.year = year;
    if (number != null) result.number = number;
    if (name != null) result.name = name;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    return result;
  }

  TermsCreate._();

  factory TermsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TermsCreate()..mergeFromBuffer(data, registry);
  factory TermsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TermsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TermsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TermsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'year', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'number', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TermsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TermsCreate copyWith(void Function(TermsCreate) updates) =>
      super.copyWith((message) => updates(message as TermsCreate))
          as TermsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TermsCreate() / TermsCreate.new instead')
  static TermsCreate create() => TermsCreate._();
  static $pb.GeneratedMessage $_createMessage() => TermsCreate._();
  @$core.override
  TermsCreate createEmptyInstance() => TermsCreate._();
  @$core.pragma('dart2js:noInline')
  static TermsCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TermsCreate>(
          TermsCreate.$_createMessage);
  static TermsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get year => $_getI64(1);
  @$pb.TagNumber(2)
  set year($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasYear() => $_has(1);
  @$pb.TagNumber(2)
  void clearYear() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get number => $_getI64(2);
  @$pb.TagNumber(3)
  set number($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNumber() => $_has(2);
  @$pb.TagNumber(3)
  void clearNumber() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get name => $_getSZ(3);
  @$pb.TagNumber(4)
  set name($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasName() => $_has(3);
  @$pb.TagNumber(4)
  void clearName() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get starts => $_getI64(4);
  @$pb.TagNumber(5)
  set starts($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasStarts() => $_has(4);
  @$pb.TagNumber(5)
  void clearStarts() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get ends => $_getI64(5);
  @$pb.TagNumber(6)
  set ends($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasEnds() => $_has(5);
  @$pb.TagNumber(6)
  void clearEnds() => $_clearField(6);
}

class TermsEdit extends $pb.GeneratedMessage {
  factory TermsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
    $core.Iterable<$fixnum.Int64>? clear_5,
  }) {
    final result = TermsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    if (clear_5 != null) result.clear_5.addAll(clear_5);
    return result;
  }

  TermsEdit._();

  factory TermsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TermsEdit()..mergeFromBuffer(data, registry);
  factory TermsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TermsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TermsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TermsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(5, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TermsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TermsEdit copyWith(void Function(TermsEdit) updates) =>
      super.copyWith((message) => updates(message as TermsEdit)) as TermsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TermsEdit() / TermsEdit.new instead')
  static TermsEdit create() => TermsEdit._();
  static $pb.GeneratedMessage $_createMessage() => TermsEdit._();
  @$core.override
  TermsEdit createEmptyInstance() => TermsEdit._();
  @$core.pragma('dart2js:noInline')
  static TermsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TermsEdit>(TermsEdit.$_createMessage);
  static TermsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get starts => $_getI64(2);
  @$pb.TagNumber(3)
  set starts($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStarts() => $_has(2);
  @$pb.TagNumber(3)
  void clearStarts() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ends => $_getI64(3);
  @$pb.TagNumber(4)
  set ends($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnds() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnds() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$fixnum.Int64> get clear_5 => $_getList(4);
}

class TermsDelete extends $pb.GeneratedMessage {
  factory TermsDelete({
    $core.List<$core.int>? id,
  }) {
    final result = TermsDelete._();
    if (id != null) result.id = id;
    return result;
  }

  TermsDelete._();

  factory TermsDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TermsDelete()..mergeFromBuffer(data, registry);
  factory TermsDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TermsDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TermsDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TermsDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TermsDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TermsDelete copyWith(void Function(TermsDelete) updates) =>
      super.copyWith((message) => updates(message as TermsDelete))
          as TermsDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TermsDelete() / TermsDelete.new instead')
  static TermsDelete create() => TermsDelete._();
  static $pb.GeneratedMessage $_createMessage() => TermsDelete._();
  @$core.override
  TermsDelete createEmptyInstance() => TermsDelete._();
  @$core.pragma('dart2js:noInline')
  static TermsDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TermsDelete>(
          TermsDelete.$_createMessage);
  static TermsDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class StreamsCreate extends $pb.GeneratedMessage {
  factory StreamsCreate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? grade,
    $core.String? name,
    $fixnum.Int64? year,
    $core.List<$core.int>? schedule,
  }) {
    final result = StreamsCreate._();
    if (id != null) result.id = id;
    if (grade != null) result.grade = grade;
    if (name != null) result.name = name;
    if (year != null) result.year = year;
    if (schedule != null) result.schedule = schedule;
    return result;
  }

  StreamsCreate._();

  factory StreamsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsCreate()..mergeFromBuffer(data, registry);
  factory StreamsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StreamsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'grade', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'year', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'schedule', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsCreate copyWith(void Function(StreamsCreate) updates) =>
      super.copyWith((message) => updates(message as StreamsCreate))
          as StreamsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StreamsCreate() / StreamsCreate.new instead')
  static StreamsCreate create() => StreamsCreate._();
  static $pb.GeneratedMessage $_createMessage() => StreamsCreate._();
  @$core.override
  StreamsCreate createEmptyInstance() => StreamsCreate._();
  @$core.pragma('dart2js:noInline')
  static StreamsCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StreamsCreate>(
          StreamsCreate.$_createMessage);
  static StreamsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get grade => $_getN(1);
  @$pb.TagNumber(2)
  set grade($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGrade() => $_has(1);
  @$pb.TagNumber(2)
  void clearGrade() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get year => $_getI64(3);
  @$pb.TagNumber(4)
  set year($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasYear() => $_has(3);
  @$pb.TagNumber(4)
  void clearYear() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get schedule => $_getN(4);
  @$pb.TagNumber(5)
  set schedule($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSchedule() => $_has(4);
  @$pb.TagNumber(5)
  void clearSchedule() => $_clearField(5);
}

class StreamsRename extends $pb.GeneratedMessage {
  factory StreamsRename({
    $core.List<$core.int>? id,
    $core.String? name,
  }) {
    final result = StreamsRename._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    return result;
  }

  StreamsRename._();

  factory StreamsRename.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsRename()..mergeFromBuffer(data, registry);
  factory StreamsRename.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsRename()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamsRename',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StreamsRename.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsRename clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsRename copyWith(void Function(StreamsRename) updates) =>
      super.copyWith((message) => updates(message as StreamsRename))
          as StreamsRename;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StreamsRename() / StreamsRename.new instead')
  static StreamsRename create() => StreamsRename._();
  static $pb.GeneratedMessage $_createMessage() => StreamsRename._();
  @$core.override
  StreamsRename createEmptyInstance() => StreamsRename._();
  @$core.pragma('dart2js:noInline')
  static StreamsRename getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StreamsRename>(
          StreamsRename.$_createMessage);
  static StreamsRename? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class StreamsSchedule extends $pb.GeneratedMessage {
  factory StreamsSchedule({
    $core.List<$core.int>? id,
    $core.List<$core.int>? schedule,
  }) {
    final result = StreamsSchedule._();
    if (id != null) result.id = id;
    if (schedule != null) result.schedule = schedule;
    return result;
  }

  StreamsSchedule._();

  factory StreamsSchedule.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsSchedule()..mergeFromBuffer(data, registry);
  factory StreamsSchedule.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsSchedule()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamsSchedule',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StreamsSchedule.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'schedule', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsSchedule clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsSchedule copyWith(void Function(StreamsSchedule) updates) =>
      super.copyWith((message) => updates(message as StreamsSchedule))
          as StreamsSchedule;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StreamsSchedule() / StreamsSchedule.new instead')
  static StreamsSchedule create() => StreamsSchedule._();
  static $pb.GeneratedMessage $_createMessage() => StreamsSchedule._();
  @$core.override
  StreamsSchedule createEmptyInstance() => StreamsSchedule._();
  @$core.pragma('dart2js:noInline')
  static StreamsSchedule getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StreamsSchedule>(
          StreamsSchedule.$_createMessage);
  static StreamsSchedule? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get schedule => $_getN(1);
  @$pb.TagNumber(2)
  set schedule($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSchedule() => $_has(1);
  @$pb.TagNumber(2)
  void clearSchedule() => $_clearField(2);
}

class StreamsClose extends $pb.GeneratedMessage {
  factory StreamsClose({
    $core.List<$core.int>? id,
  }) {
    final result = StreamsClose._();
    if (id != null) result.id = id;
    return result;
  }

  StreamsClose._();

  factory StreamsClose.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsClose()..mergeFromBuffer(data, registry);
  factory StreamsClose.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StreamsClose()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamsClose',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StreamsClose.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsClose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamsClose copyWith(void Function(StreamsClose) updates) =>
      super.copyWith((message) => updates(message as StreamsClose))
          as StreamsClose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StreamsClose() / StreamsClose.new instead')
  static StreamsClose create() => StreamsClose._();
  static $pb.GeneratedMessage $_createMessage() => StreamsClose._();
  @$core.override
  StreamsClose createEmptyInstance() => StreamsClose._();
  @$core.pragma('dart2js:noInline')
  static StreamsClose getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StreamsClose>(
          StreamsClose.$_createMessage);
  static StreamsClose? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class AllocationsAllocate extends $pb.GeneratedMessage {
  factory AllocationsAllocate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? stream,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? teacher,
    $fixnum.Int64? weekly,
    $fixnum.Int64? doubles,
  }) {
    final result = AllocationsAllocate._();
    if (id != null) result.id = id;
    if (stream != null) result.stream = stream;
    if (subject != null) result.subject = subject;
    if (teacher != null) result.teacher = teacher;
    if (weekly != null) result.weekly = weekly;
    if (doubles != null) result.doubles = doubles;
    return result;
  }

  AllocationsAllocate._();

  factory AllocationsAllocate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsAllocate()..mergeFromBuffer(data, registry);
  factory AllocationsAllocate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsAllocate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AllocationsAllocate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AllocationsAllocate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'weekly', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'doubles', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsAllocate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsAllocate copyWith(void Function(AllocationsAllocate) updates) =>
      super.copyWith((message) => updates(message as AllocationsAllocate))
          as AllocationsAllocate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use AllocationsAllocate() / AllocationsAllocate.new instead')
  static AllocationsAllocate create() => AllocationsAllocate._();
  static $pb.GeneratedMessage $_createMessage() => AllocationsAllocate._();
  @$core.override
  AllocationsAllocate createEmptyInstance() => AllocationsAllocate._();
  @$core.pragma('dart2js:noInline')
  static AllocationsAllocate getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AllocationsAllocate>(
          AllocationsAllocate.$_createMessage);
  static AllocationsAllocate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get stream => $_getN(1);
  @$pb.TagNumber(2)
  set stream($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStream() => $_has(1);
  @$pb.TagNumber(2)
  void clearStream() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get subject => $_getN(2);
  @$pb.TagNumber(3)
  set subject($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSubject() => $_has(2);
  @$pb.TagNumber(3)
  void clearSubject() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get teacher => $_getN(3);
  @$pb.TagNumber(4)
  set teacher($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTeacher() => $_has(3);
  @$pb.TagNumber(4)
  void clearTeacher() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get weekly => $_getI64(4);
  @$pb.TagNumber(5)
  set weekly($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWeekly() => $_has(4);
  @$pb.TagNumber(5)
  void clearWeekly() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get doubles => $_getI64(5);
  @$pb.TagNumber(6)
  set doubles($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDoubles() => $_has(5);
  @$pb.TagNumber(6)
  void clearDoubles() => $_clearField(6);
}

class AllocationsTeacher extends $pb.GeneratedMessage {
  factory AllocationsTeacher({
    $core.List<$core.int>? id,
    $core.List<$core.int>? teacher,
  }) {
    final result = AllocationsTeacher._();
    if (id != null) result.id = id;
    if (teacher != null) result.teacher = teacher;
    return result;
  }

  AllocationsTeacher._();

  factory AllocationsTeacher.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsTeacher()..mergeFromBuffer(data, registry);
  factory AllocationsTeacher.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsTeacher()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AllocationsTeacher',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AllocationsTeacher.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsTeacher clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsTeacher copyWith(void Function(AllocationsTeacher) updates) =>
      super.copyWith((message) => updates(message as AllocationsTeacher))
          as AllocationsTeacher;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AllocationsTeacher() / AllocationsTeacher.new instead')
  static AllocationsTeacher create() => AllocationsTeacher._();
  static $pb.GeneratedMessage $_createMessage() => AllocationsTeacher._();
  @$core.override
  AllocationsTeacher createEmptyInstance() => AllocationsTeacher._();
  @$core.pragma('dart2js:noInline')
  static AllocationsTeacher getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AllocationsTeacher>(
          AllocationsTeacher.$_createMessage);
  static AllocationsTeacher? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get teacher => $_getN(1);
  @$pb.TagNumber(2)
  set teacher($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTeacher() => $_has(1);
  @$pb.TagNumber(2)
  void clearTeacher() => $_clearField(2);
}

class AllocationsLoad extends $pb.GeneratedMessage {
  factory AllocationsLoad({
    $core.List<$core.int>? id,
    $fixnum.Int64? weekly,
    $fixnum.Int64? doubles,
  }) {
    final result = AllocationsLoad._();
    if (id != null) result.id = id;
    if (weekly != null) result.weekly = weekly;
    if (doubles != null) result.doubles = doubles;
    return result;
  }

  AllocationsLoad._();

  factory AllocationsLoad.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsLoad()..mergeFromBuffer(data, registry);
  factory AllocationsLoad.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsLoad()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AllocationsLoad',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AllocationsLoad.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'weekly', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'doubles', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsLoad clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsLoad copyWith(void Function(AllocationsLoad) updates) =>
      super.copyWith((message) => updates(message as AllocationsLoad))
          as AllocationsLoad;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AllocationsLoad() / AllocationsLoad.new instead')
  static AllocationsLoad create() => AllocationsLoad._();
  static $pb.GeneratedMessage $_createMessage() => AllocationsLoad._();
  @$core.override
  AllocationsLoad createEmptyInstance() => AllocationsLoad._();
  @$core.pragma('dart2js:noInline')
  static AllocationsLoad getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AllocationsLoad>(
          AllocationsLoad.$_createMessage);
  static AllocationsLoad? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get weekly => $_getI64(1);
  @$pb.TagNumber(2)
  set weekly($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasWeekly() => $_has(1);
  @$pb.TagNumber(2)
  void clearWeekly() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get doubles => $_getI64(2);
  @$pb.TagNumber(3)
  set doubles($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDoubles() => $_has(2);
  @$pb.TagNumber(3)
  void clearDoubles() => $_clearField(3);
}

class AllocationsRemove extends $pb.GeneratedMessage {
  factory AllocationsRemove({
    $core.List<$core.int>? id,
  }) {
    final result = AllocationsRemove._();
    if (id != null) result.id = id;
    return result;
  }

  AllocationsRemove._();

  factory AllocationsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsRemove()..mergeFromBuffer(data, registry);
  factory AllocationsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AllocationsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AllocationsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AllocationsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AllocationsRemove copyWith(void Function(AllocationsRemove) updates) =>
      super.copyWith((message) => updates(message as AllocationsRemove))
          as AllocationsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AllocationsRemove() / AllocationsRemove.new instead')
  static AllocationsRemove create() => AllocationsRemove._();
  static $pb.GeneratedMessage $_createMessage() => AllocationsRemove._();
  @$core.override
  AllocationsRemove createEmptyInstance() => AllocationsRemove._();
  @$core.pragma('dart2js:noInline')
  static AllocationsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AllocationsRemove>(
          AllocationsRemove.$_createMessage);
  static AllocationsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class SchedulesCreate extends $pb.GeneratedMessage {
  factory SchedulesCreate({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.List<$core.int>? base,
    $fixnum.Int64? days,
  }) {
    final result = SchedulesCreate._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (base != null) result.base = base;
    if (days != null) result.days = days;
    return result;
  }

  SchedulesCreate._();

  factory SchedulesCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesCreate()..mergeFromBuffer(data, registry);
  factory SchedulesCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SchedulesCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SchedulesCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'base', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'days', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesCreate copyWith(void Function(SchedulesCreate) updates) =>
      super.copyWith((message) => updates(message as SchedulesCreate))
          as SchedulesCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SchedulesCreate() / SchedulesCreate.new instead')
  static SchedulesCreate create() => SchedulesCreate._();
  static $pb.GeneratedMessage $_createMessage() => SchedulesCreate._();
  @$core.override
  SchedulesCreate createEmptyInstance() => SchedulesCreate._();
  @$core.pragma('dart2js:noInline')
  static SchedulesCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SchedulesCreate>(
          SchedulesCreate.$_createMessage);
  static SchedulesCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get base => $_getN(2);
  @$pb.TagNumber(3)
  set base($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBase() => $_has(2);
  @$pb.TagNumber(3)
  void clearBase() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get days => $_getI64(3);
  @$pb.TagNumber(4)
  set days($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDays() => $_has(3);
  @$pb.TagNumber(4)
  void clearDays() => $_clearField(4);
}

class SchedulesEdit extends $pb.GeneratedMessage {
  factory SchedulesEdit({
    $core.List<$core.int>? id,
    $core.String? name,
  }) {
    final result = SchedulesEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    return result;
  }

  SchedulesEdit._();

  factory SchedulesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesEdit()..mergeFromBuffer(data, registry);
  factory SchedulesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SchedulesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SchedulesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesEdit copyWith(void Function(SchedulesEdit) updates) =>
      super.copyWith((message) => updates(message as SchedulesEdit))
          as SchedulesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SchedulesEdit() / SchedulesEdit.new instead')
  static SchedulesEdit create() => SchedulesEdit._();
  static $pb.GeneratedMessage $_createMessage() => SchedulesEdit._();
  @$core.override
  SchedulesEdit createEmptyInstance() => SchedulesEdit._();
  @$core.pragma('dart2js:noInline')
  static SchedulesEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SchedulesEdit>(
          SchedulesEdit.$_createMessage);
  static SchedulesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class SchedulesDelete extends $pb.GeneratedMessage {
  factory SchedulesDelete({
    $core.List<$core.int>? id,
  }) {
    final result = SchedulesDelete._();
    if (id != null) result.id = id;
    return result;
  }

  SchedulesDelete._();

  factory SchedulesDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesDelete()..mergeFromBuffer(data, registry);
  factory SchedulesDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SchedulesDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SchedulesDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesDelete copyWith(void Function(SchedulesDelete) updates) =>
      super.copyWith((message) => updates(message as SchedulesDelete))
          as SchedulesDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SchedulesDelete() / SchedulesDelete.new instead')
  static SchedulesDelete create() => SchedulesDelete._();
  static $pb.GeneratedMessage $_createMessage() => SchedulesDelete._();
  @$core.override
  SchedulesDelete createEmptyInstance() => SchedulesDelete._();
  @$core.pragma('dart2js:noInline')
  static SchedulesDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SchedulesDelete>(
          SchedulesDelete.$_createMessage);
  static SchedulesDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class SchedulesDays extends $pb.GeneratedMessage {
  factory SchedulesDays({
    $core.List<$core.int>? id,
    $fixnum.Int64? days,
  }) {
    final result = SchedulesDays._();
    if (id != null) result.id = id;
    if (days != null) result.days = days;
    return result;
  }

  SchedulesDays._();

  factory SchedulesDays.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesDays()..mergeFromBuffer(data, registry);
  factory SchedulesDays.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SchedulesDays()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SchedulesDays',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SchedulesDays.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'days', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesDays clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SchedulesDays copyWith(void Function(SchedulesDays) updates) =>
      super.copyWith((message) => updates(message as SchedulesDays))
          as SchedulesDays;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SchedulesDays() / SchedulesDays.new instead')
  static SchedulesDays create() => SchedulesDays._();
  static $pb.GeneratedMessage $_createMessage() => SchedulesDays._();
  @$core.override
  SchedulesDays createEmptyInstance() => SchedulesDays._();
  @$core.pragma('dart2js:noInline')
  static SchedulesDays getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SchedulesDays>(
          SchedulesDays.$_createMessage);
  static SchedulesDays? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get days => $_getI64(1);
  @$pb.TagNumber(2)
  set days($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDays() => $_has(1);
  @$pb.TagNumber(2)
  void clearDays() => $_clearField(2);
}

class PeriodsCreate extends $pb.GeneratedMessage {
  factory PeriodsCreate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? schedule,
    $core.String? name,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
    $fixnum.Int64? kind,
    $fixnum.Int64? position,
  }) {
    final result = PeriodsCreate._();
    if (id != null) result.id = id;
    if (schedule != null) result.schedule = schedule;
    if (name != null) result.name = name;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    if (kind != null) result.kind = kind;
    if (position != null) result.position = position;
    return result;
  }

  PeriodsCreate._();

  factory PeriodsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeriodsCreate()..mergeFromBuffer(data, registry);
  factory PeriodsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeriodsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PeriodsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PeriodsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'schedule', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        7, _omitFieldNames ? '' : 'position', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeriodsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeriodsCreate copyWith(void Function(PeriodsCreate) updates) =>
      super.copyWith((message) => updates(message as PeriodsCreate))
          as PeriodsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PeriodsCreate() / PeriodsCreate.new instead')
  static PeriodsCreate create() => PeriodsCreate._();
  static $pb.GeneratedMessage $_createMessage() => PeriodsCreate._();
  @$core.override
  PeriodsCreate createEmptyInstance() => PeriodsCreate._();
  @$core.pragma('dart2js:noInline')
  static PeriodsCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PeriodsCreate>(
          PeriodsCreate.$_createMessage);
  static PeriodsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get schedule => $_getN(1);
  @$pb.TagNumber(2)
  set schedule($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSchedule() => $_has(1);
  @$pb.TagNumber(2)
  void clearSchedule() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get starts => $_getI64(3);
  @$pb.TagNumber(4)
  set starts($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStarts() => $_has(3);
  @$pb.TagNumber(4)
  void clearStarts() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get ends => $_getI64(4);
  @$pb.TagNumber(5)
  set ends($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEnds() => $_has(4);
  @$pb.TagNumber(5)
  void clearEnds() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get kind => $_getI64(5);
  @$pb.TagNumber(6)
  set kind($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasKind() => $_has(5);
  @$pb.TagNumber(6)
  void clearKind() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get position => $_getI64(6);
  @$pb.TagNumber(7)
  set position($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPosition() => $_has(6);
  @$pb.TagNumber(7)
  void clearPosition() => $_clearField(7);
}

class PeriodsEdit extends $pb.GeneratedMessage {
  factory PeriodsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
    $fixnum.Int64? kind,
    $fixnum.Int64? position,
    $core.Iterable<$fixnum.Int64>? clear_7,
  }) {
    final result = PeriodsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    if (kind != null) result.kind = kind;
    if (position != null) result.position = position;
    if (clear_7 != null) result.clear_7.addAll(clear_7);
    return result;
  }

  PeriodsEdit._();

  factory PeriodsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeriodsEdit()..mergeFromBuffer(data, registry);
  factory PeriodsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeriodsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PeriodsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PeriodsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'position', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(7, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeriodsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeriodsEdit copyWith(void Function(PeriodsEdit) updates) =>
      super.copyWith((message) => updates(message as PeriodsEdit))
          as PeriodsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PeriodsEdit() / PeriodsEdit.new instead')
  static PeriodsEdit create() => PeriodsEdit._();
  static $pb.GeneratedMessage $_createMessage() => PeriodsEdit._();
  @$core.override
  PeriodsEdit createEmptyInstance() => PeriodsEdit._();
  @$core.pragma('dart2js:noInline')
  static PeriodsEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PeriodsEdit>(
          PeriodsEdit.$_createMessage);
  static PeriodsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get starts => $_getI64(2);
  @$pb.TagNumber(3)
  set starts($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStarts() => $_has(2);
  @$pb.TagNumber(3)
  void clearStarts() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ends => $_getI64(3);
  @$pb.TagNumber(4)
  set ends($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnds() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnds() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get kind => $_getI64(4);
  @$pb.TagNumber(5)
  set kind($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasKind() => $_has(4);
  @$pb.TagNumber(5)
  void clearKind() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get position => $_getI64(5);
  @$pb.TagNumber(6)
  set position($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPosition() => $_has(5);
  @$pb.TagNumber(6)
  void clearPosition() => $_clearField(6);

  @$pb.TagNumber(7)
  $pb.PbList<$fixnum.Int64> get clear_7 => $_getList(6);
}

class PeriodsDelete extends $pb.GeneratedMessage {
  factory PeriodsDelete({
    $core.List<$core.int>? id,
  }) {
    final result = PeriodsDelete._();
    if (id != null) result.id = id;
    return result;
  }

  PeriodsDelete._();

  factory PeriodsDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeriodsDelete()..mergeFromBuffer(data, registry);
  factory PeriodsDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PeriodsDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PeriodsDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PeriodsDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeriodsDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PeriodsDelete copyWith(void Function(PeriodsDelete) updates) =>
      super.copyWith((message) => updates(message as PeriodsDelete))
          as PeriodsDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PeriodsDelete() / PeriodsDelete.new instead')
  static PeriodsDelete create() => PeriodsDelete._();
  static $pb.GeneratedMessage $_createMessage() => PeriodsDelete._();
  @$core.override
  PeriodsDelete createEmptyInstance() => PeriodsDelete._();
  @$core.pragma('dart2js:noInline')
  static PeriodsDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PeriodsDelete>(
          PeriodsDelete.$_createMessage);
  static PeriodsDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TimetablesGenerate_SlotsItem extends $pb.GeneratedMessage {
  factory TimetablesGenerate_SlotsItem({
    $fixnum.Int64? day,
    $core.List<$core.int>? period,
    $fixnum.Int64? span,
    $fixnum.Int64? week,
    $core.List<$core.int>? allocation,
    $core.String? room,
    $core.List<$core.int>? id,
  }) {
    final result = TimetablesGenerate_SlotsItem._();
    if (day != null) result.day = day;
    if (period != null) result.period = period;
    if (span != null) result.span = span;
    if (week != null) result.week = week;
    if (allocation != null) result.allocation = allocation;
    if (room != null) result.room = room;
    if (id != null) result.id = id;
    return result;
  }

  TimetablesGenerate_SlotsItem._();

  factory TimetablesGenerate_SlotsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesGenerate_SlotsItem()..mergeFromBuffer(data, registry);
  factory TimetablesGenerate_SlotsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesGenerate_SlotsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesGenerate.SlotsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesGenerate_SlotsItem.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'period', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'span', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'week', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'allocation', $pb.PbFieldType.OY)
    ..aOS(6, _omitFieldNames ? '' : 'room')
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesGenerate_SlotsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesGenerate_SlotsItem copyWith(
          void Function(TimetablesGenerate_SlotsItem) updates) =>
      super.copyWith(
              (message) => updates(message as TimetablesGenerate_SlotsItem))
          as TimetablesGenerate_SlotsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TimetablesGenerate_SlotsItem() / TimetablesGenerate_SlotsItem.new instead')
  static TimetablesGenerate_SlotsItem create() =>
      TimetablesGenerate_SlotsItem._();
  static $pb.GeneratedMessage $_createMessage() =>
      TimetablesGenerate_SlotsItem._();
  @$core.override
  TimetablesGenerate_SlotsItem createEmptyInstance() =>
      TimetablesGenerate_SlotsItem._();
  @$core.pragma('dart2js:noInline')
  static TimetablesGenerate_SlotsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TimetablesGenerate_SlotsItem>(
          TimetablesGenerate_SlotsItem.$_createMessage);
  static TimetablesGenerate_SlotsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get day => $_getI64(0);
  @$pb.TagNumber(1)
  set day($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDay() => $_has(0);
  @$pb.TagNumber(1)
  void clearDay() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get period => $_getN(1);
  @$pb.TagNumber(2)
  set period($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeriod() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeriod() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get span => $_getI64(2);
  @$pb.TagNumber(3)
  set span($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSpan() => $_has(2);
  @$pb.TagNumber(3)
  void clearSpan() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get week => $_getI64(3);
  @$pb.TagNumber(4)
  set week($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasWeek() => $_has(3);
  @$pb.TagNumber(4)
  void clearWeek() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get allocation => $_getN(4);
  @$pb.TagNumber(5)
  set allocation($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAllocation() => $_has(4);
  @$pb.TagNumber(5)
  void clearAllocation() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get room => $_getSZ(5);
  @$pb.TagNumber(6)
  set room($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRoom() => $_has(5);
  @$pb.TagNumber(6)
  void clearRoom() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get id => $_getN(6);
  @$pb.TagNumber(7)
  set id($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasId() => $_has(6);
  @$pb.TagNumber(7)
  void clearId() => $_clearField(7);
}

class TimetablesGenerate extends $pb.GeneratedMessage {
  factory TimetablesGenerate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? term,
    $core.String? name,
    $core.Iterable<TimetablesGenerate_SlotsItem>? slots,
  }) {
    final result = TimetablesGenerate._();
    if (id != null) result.id = id;
    if (term != null) result.term = term;
    if (name != null) result.name = name;
    if (slots != null) result.slots.addAll(slots);
    return result;
  }

  TimetablesGenerate._();

  factory TimetablesGenerate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesGenerate()..mergeFromBuffer(data, registry);
  factory TimetablesGenerate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesGenerate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesGenerate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesGenerate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..pPM<TimetablesGenerate_SlotsItem>(4, _omitFieldNames ? '' : 'slots',
        subBuilder: TimetablesGenerate_SlotsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesGenerate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesGenerate copyWith(void Function(TimetablesGenerate) updates) =>
      super.copyWith((message) => updates(message as TimetablesGenerate))
          as TimetablesGenerate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimetablesGenerate() / TimetablesGenerate.new instead')
  static TimetablesGenerate create() => TimetablesGenerate._();
  static $pb.GeneratedMessage $_createMessage() => TimetablesGenerate._();
  @$core.override
  TimetablesGenerate createEmptyInstance() => TimetablesGenerate._();
  @$core.pragma('dart2js:noInline')
  static TimetablesGenerate getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TimetablesGenerate>(
          TimetablesGenerate.$_createMessage);
  static TimetablesGenerate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get term => $_getN(1);
  @$pb.TagNumber(2)
  set term($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTerm() => $_has(1);
  @$pb.TagNumber(2)
  void clearTerm() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<TimetablesGenerate_SlotsItem> get slots => $_getList(3);
}

class TimetablesEdit extends $pb.GeneratedMessage {
  factory TimetablesEdit({
    $core.List<$core.int>? id,
    $core.String? name,
  }) {
    final result = TimetablesEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    return result;
  }

  TimetablesEdit._();

  factory TimetablesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesEdit()..mergeFromBuffer(data, registry);
  factory TimetablesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesEdit copyWith(void Function(TimetablesEdit) updates) =>
      super.copyWith((message) => updates(message as TimetablesEdit))
          as TimetablesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimetablesEdit() / TimetablesEdit.new instead')
  static TimetablesEdit create() => TimetablesEdit._();
  static $pb.GeneratedMessage $_createMessage() => TimetablesEdit._();
  @$core.override
  TimetablesEdit createEmptyInstance() => TimetablesEdit._();
  @$core.pragma('dart2js:noInline')
  static TimetablesEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TimetablesEdit>(
          TimetablesEdit.$_createMessage);
  static TimetablesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class TimetablesPublish extends $pb.GeneratedMessage {
  factory TimetablesPublish({
    $core.List<$core.int>? id,
  }) {
    final result = TimetablesPublish._();
    if (id != null) result.id = id;
    return result;
  }

  TimetablesPublish._();

  factory TimetablesPublish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesPublish()..mergeFromBuffer(data, registry);
  factory TimetablesPublish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesPublish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesPublish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesPublish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesPublish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesPublish copyWith(void Function(TimetablesPublish) updates) =>
      super.copyWith((message) => updates(message as TimetablesPublish))
          as TimetablesPublish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimetablesPublish() / TimetablesPublish.new instead')
  static TimetablesPublish create() => TimetablesPublish._();
  static $pb.GeneratedMessage $_createMessage() => TimetablesPublish._();
  @$core.override
  TimetablesPublish createEmptyInstance() => TimetablesPublish._();
  @$core.pragma('dart2js:noInline')
  static TimetablesPublish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TimetablesPublish>(
          TimetablesPublish.$_createMessage);
  static TimetablesPublish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TimetablesArchive extends $pb.GeneratedMessage {
  factory TimetablesArchive({
    $core.List<$core.int>? id,
  }) {
    final result = TimetablesArchive._();
    if (id != null) result.id = id;
    return result;
  }

  TimetablesArchive._();

  factory TimetablesArchive.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesArchive()..mergeFromBuffer(data, registry);
  factory TimetablesArchive.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesArchive()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesArchive',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesArchive.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesArchive clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesArchive copyWith(void Function(TimetablesArchive) updates) =>
      super.copyWith((message) => updates(message as TimetablesArchive))
          as TimetablesArchive;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimetablesArchive() / TimetablesArchive.new instead')
  static TimetablesArchive create() => TimetablesArchive._();
  static $pb.GeneratedMessage $_createMessage() => TimetablesArchive._();
  @$core.override
  TimetablesArchive createEmptyInstance() => TimetablesArchive._();
  @$core.pragma('dart2js:noInline')
  static TimetablesArchive getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TimetablesArchive>(
          TimetablesArchive.$_createMessage);
  static TimetablesArchive? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TimetablesCreate extends $pb.GeneratedMessage {
  factory TimetablesCreate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? term,
    $core.String? name,
  }) {
    final result = TimetablesCreate._();
    if (id != null) result.id = id;
    if (term != null) result.term = term;
    if (name != null) result.name = name;
    return result;
  }

  TimetablesCreate._();

  factory TimetablesCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesCreate()..mergeFromBuffer(data, registry);
  factory TimetablesCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesCreate copyWith(void Function(TimetablesCreate) updates) =>
      super.copyWith((message) => updates(message as TimetablesCreate))
          as TimetablesCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimetablesCreate() / TimetablesCreate.new instead')
  static TimetablesCreate create() => TimetablesCreate._();
  static $pb.GeneratedMessage $_createMessage() => TimetablesCreate._();
  @$core.override
  TimetablesCreate createEmptyInstance() => TimetablesCreate._();
  @$core.pragma('dart2js:noInline')
  static TimetablesCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TimetablesCreate>(
          TimetablesCreate.$_createMessage);
  static TimetablesCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get term => $_getN(1);
  @$pb.TagNumber(2)
  set term($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTerm() => $_has(1);
  @$pb.TagNumber(2)
  void clearTerm() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);
}

class TimetablesDelete extends $pb.GeneratedMessage {
  factory TimetablesDelete({
    $core.List<$core.int>? id,
  }) {
    final result = TimetablesDelete._();
    if (id != null) result.id = id;
    return result;
  }

  TimetablesDelete._();

  factory TimetablesDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesDelete()..mergeFromBuffer(data, registry);
  factory TimetablesDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TimetablesDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TimetablesDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TimetablesDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TimetablesDelete copyWith(void Function(TimetablesDelete) updates) =>
      super.copyWith((message) => updates(message as TimetablesDelete))
          as TimetablesDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TimetablesDelete() / TimetablesDelete.new instead')
  static TimetablesDelete create() => TimetablesDelete._();
  static $pb.GeneratedMessage $_createMessage() => TimetablesDelete._();
  @$core.override
  TimetablesDelete createEmptyInstance() => TimetablesDelete._();
  @$core.pragma('dart2js:noInline')
  static TimetablesDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TimetablesDelete>(
          TimetablesDelete.$_createMessage);
  static TimetablesDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class SlotsAdd extends $pb.GeneratedMessage {
  factory SlotsAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? timetable,
    $fixnum.Int64? day,
    $core.List<$core.int>? period,
    $fixnum.Int64? span,
    $fixnum.Int64? week,
    $core.List<$core.int>? allocation,
    $core.String? room,
  }) {
    final result = SlotsAdd._();
    if (id != null) result.id = id;
    if (timetable != null) result.timetable = timetable;
    if (day != null) result.day = day;
    if (period != null) result.period = period;
    if (span != null) result.span = span;
    if (week != null) result.week = week;
    if (allocation != null) result.allocation = allocation;
    if (room != null) result.room = room;
    return result;
  }

  SlotsAdd._();

  factory SlotsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SlotsAdd()..mergeFromBuffer(data, registry);
  factory SlotsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SlotsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SlotsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SlotsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'timetable', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'period', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'span', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'week', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'allocation', $pb.PbFieldType.OY)
    ..aOS(8, _omitFieldNames ? '' : 'room')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SlotsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SlotsAdd copyWith(void Function(SlotsAdd) updates) =>
      super.copyWith((message) => updates(message as SlotsAdd)) as SlotsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SlotsAdd() / SlotsAdd.new instead')
  static SlotsAdd create() => SlotsAdd._();
  static $pb.GeneratedMessage $_createMessage() => SlotsAdd._();
  @$core.override
  SlotsAdd createEmptyInstance() => SlotsAdd._();
  @$core.pragma('dart2js:noInline')
  static SlotsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SlotsAdd>(SlotsAdd.$_createMessage);
  static SlotsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get timetable => $_getN(1);
  @$pb.TagNumber(2)
  set timetable($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTimetable() => $_has(1);
  @$pb.TagNumber(2)
  void clearTimetable() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get day => $_getI64(2);
  @$pb.TagNumber(3)
  set day($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDay() => $_has(2);
  @$pb.TagNumber(3)
  void clearDay() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get period => $_getN(3);
  @$pb.TagNumber(4)
  set period($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPeriod() => $_has(3);
  @$pb.TagNumber(4)
  void clearPeriod() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get span => $_getI64(4);
  @$pb.TagNumber(5)
  set span($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSpan() => $_has(4);
  @$pb.TagNumber(5)
  void clearSpan() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get week => $_getI64(5);
  @$pb.TagNumber(6)
  set week($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasWeek() => $_has(5);
  @$pb.TagNumber(6)
  void clearWeek() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get allocation => $_getN(6);
  @$pb.TagNumber(7)
  set allocation($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAllocation() => $_has(6);
  @$pb.TagNumber(7)
  void clearAllocation() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get room => $_getSZ(7);
  @$pb.TagNumber(8)
  set room($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRoom() => $_has(7);
  @$pb.TagNumber(8)
  void clearRoom() => $_clearField(8);
}

class SlotsMove extends $pb.GeneratedMessage {
  factory SlotsMove({
    $core.List<$core.int>? id,
    $fixnum.Int64? day,
    $core.List<$core.int>? period,
    $fixnum.Int64? span,
    $fixnum.Int64? week,
    $core.String? room,
  }) {
    final result = SlotsMove._();
    if (id != null) result.id = id;
    if (day != null) result.day = day;
    if (period != null) result.period = period;
    if (span != null) result.span = span;
    if (week != null) result.week = week;
    if (room != null) result.room = room;
    return result;
  }

  SlotsMove._();

  factory SlotsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SlotsMove()..mergeFromBuffer(data, registry);
  factory SlotsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SlotsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SlotsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SlotsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'period', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'span', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'week', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'room')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SlotsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SlotsMove copyWith(void Function(SlotsMove) updates) =>
      super.copyWith((message) => updates(message as SlotsMove)) as SlotsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SlotsMove() / SlotsMove.new instead')
  static SlotsMove create() => SlotsMove._();
  static $pb.GeneratedMessage $_createMessage() => SlotsMove._();
  @$core.override
  SlotsMove createEmptyInstance() => SlotsMove._();
  @$core.pragma('dart2js:noInline')
  static SlotsMove getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SlotsMove>(SlotsMove.$_createMessage);
  static SlotsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get period => $_getN(2);
  @$pb.TagNumber(3)
  set period($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPeriod() => $_has(2);
  @$pb.TagNumber(3)
  void clearPeriod() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get span => $_getI64(3);
  @$pb.TagNumber(4)
  set span($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSpan() => $_has(3);
  @$pb.TagNumber(4)
  void clearSpan() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get week => $_getI64(4);
  @$pb.TagNumber(5)
  set week($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWeek() => $_has(4);
  @$pb.TagNumber(5)
  void clearWeek() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get room => $_getSZ(5);
  @$pb.TagNumber(6)
  set room($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRoom() => $_has(5);
  @$pb.TagNumber(6)
  void clearRoom() => $_clearField(6);
}

class SlotsRemove extends $pb.GeneratedMessage {
  factory SlotsRemove({
    $core.List<$core.int>? id,
  }) {
    final result = SlotsRemove._();
    if (id != null) result.id = id;
    return result;
  }

  SlotsRemove._();

  factory SlotsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SlotsRemove()..mergeFromBuffer(data, registry);
  factory SlotsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SlotsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SlotsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SlotsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SlotsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SlotsRemove copyWith(void Function(SlotsRemove) updates) =>
      super.copyWith((message) => updates(message as SlotsRemove))
          as SlotsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SlotsRemove() / SlotsRemove.new instead')
  static SlotsRemove create() => SlotsRemove._();
  static $pb.GeneratedMessage $_createMessage() => SlotsRemove._();
  @$core.override
  SlotsRemove createEmptyInstance() => SlotsRemove._();
  @$core.pragma('dart2js:noInline')
  static SlotsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SlotsRemove>(
          SlotsRemove.$_createMessage);
  static SlotsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class RegistersTake_AbsentItem extends $pb.GeneratedMessage {
  factory RegistersTake_AbsentItem({
    $core.List<$core.int>? student,
    $fixnum.Int64? status,
    $core.String? reason,
  }) {
    final result = RegistersTake_AbsentItem._();
    if (student != null) result.student = student;
    if (status != null) result.status = status;
    if (reason != null) result.reason = reason;
    return result;
  }

  RegistersTake_AbsentItem._();

  factory RegistersTake_AbsentItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegistersTake_AbsentItem()..mergeFromBuffer(data, registry);
  factory RegistersTake_AbsentItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegistersTake_AbsentItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegistersTake.AbsentItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RegistersTake_AbsentItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegistersTake_AbsentItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegistersTake_AbsentItem copyWith(
          void Function(RegistersTake_AbsentItem) updates) =>
      super.copyWith((message) => updates(message as RegistersTake_AbsentItem))
          as RegistersTake_AbsentItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RegistersTake_AbsentItem() / RegistersTake_AbsentItem.new instead')
  static RegistersTake_AbsentItem create() => RegistersTake_AbsentItem._();
  static $pb.GeneratedMessage $_createMessage() => RegistersTake_AbsentItem._();
  @$core.override
  RegistersTake_AbsentItem createEmptyInstance() =>
      RegistersTake_AbsentItem._();
  @$core.pragma('dart2js:noInline')
  static RegistersTake_AbsentItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RegistersTake_AbsentItem>(
          RegistersTake_AbsentItem.$_createMessage);
  static RegistersTake_AbsentItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get status => $_getI64(1);
  @$pb.TagNumber(2)
  set status($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get reason => $_getSZ(2);
  @$pb.TagNumber(3)
  set reason($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasReason() => $_has(2);
  @$pb.TagNumber(3)
  void clearReason() => $_clearField(3);
}

class RegistersTake extends $pb.GeneratedMessage {
  factory RegistersTake({
    $core.List<$core.int>? stream,
    $fixnum.Int64? day,
    $core.Iterable<RegistersTake_AbsentItem>? absent,
  }) {
    final result = RegistersTake._();
    if (stream != null) result.stream = stream;
    if (day != null) result.day = day;
    if (absent != null) result.absent.addAll(absent);
    return result;
  }

  RegistersTake._();

  factory RegistersTake.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegistersTake()..mergeFromBuffer(data, registry);
  factory RegistersTake.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegistersTake()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegistersTake',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RegistersTake.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..pPM<RegistersTake_AbsentItem>(3, _omitFieldNames ? '' : 'absent',
        subBuilder: RegistersTake_AbsentItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegistersTake clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegistersTake copyWith(void Function(RegistersTake) updates) =>
      super.copyWith((message) => updates(message as RegistersTake))
          as RegistersTake;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RegistersTake() / RegistersTake.new instead')
  static RegistersTake create() => RegistersTake._();
  static $pb.GeneratedMessage $_createMessage() => RegistersTake._();
  @$core.override
  RegistersTake createEmptyInstance() => RegistersTake._();
  @$core.pragma('dart2js:noInline')
  static RegistersTake getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RegistersTake>(
          RegistersTake.$_createMessage);
  static RegistersTake? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get stream => $_getN(0);
  @$pb.TagNumber(1)
  set stream($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStream() => $_has(0);
  @$pb.TagNumber(1)
  void clearStream() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<RegistersTake_AbsentItem> get absent => $_getList(2);
}

class RegistersReopen extends $pb.GeneratedMessage {
  factory RegistersReopen({
    $core.List<$core.int>? stream,
    $fixnum.Int64? day,
  }) {
    final result = RegistersReopen._();
    if (stream != null) result.stream = stream;
    if (day != null) result.day = day;
    return result;
  }

  RegistersReopen._();

  factory RegistersReopen.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegistersReopen()..mergeFromBuffer(data, registry);
  factory RegistersReopen.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RegistersReopen()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RegistersReopen',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RegistersReopen.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegistersReopen clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RegistersReopen copyWith(void Function(RegistersReopen) updates) =>
      super.copyWith((message) => updates(message as RegistersReopen))
          as RegistersReopen;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RegistersReopen() / RegistersReopen.new instead')
  static RegistersReopen create() => RegistersReopen._();
  static $pb.GeneratedMessage $_createMessage() => RegistersReopen._();
  @$core.override
  RegistersReopen createEmptyInstance() => RegistersReopen._();
  @$core.pragma('dart2js:noInline')
  static RegistersReopen getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RegistersReopen>(
          RegistersReopen.$_createMessage);
  static RegistersReopen? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get stream => $_getN(0);
  @$pb.TagNumber(1)
  set stream($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStream() => $_has(0);
  @$pb.TagNumber(1)
  void clearStream() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);
}

class AttendanceMark extends $pb.GeneratedMessage {
  factory AttendanceMark({
    $core.List<$core.int>? student,
    $fixnum.Int64? day,
    $fixnum.Int64? status,
    $core.String? reason,
  }) {
    final result = AttendanceMark._();
    if (student != null) result.student = student;
    if (day != null) result.day = day;
    if (status != null) result.status = status;
    if (reason != null) result.reason = reason;
    return result;
  }

  AttendanceMark._();

  factory AttendanceMark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceMark()..mergeFromBuffer(data, registry);
  factory AttendanceMark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceMark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AttendanceMark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AttendanceMark.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceMark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceMark copyWith(void Function(AttendanceMark) updates) =>
      super.copyWith((message) => updates(message as AttendanceMark))
          as AttendanceMark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AttendanceMark() / AttendanceMark.new instead')
  static AttendanceMark create() => AttendanceMark._();
  static $pb.GeneratedMessage $_createMessage() => AttendanceMark._();
  @$core.override
  AttendanceMark createEmptyInstance() => AttendanceMark._();
  @$core.pragma('dart2js:noInline')
  static AttendanceMark getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AttendanceMark>(
          AttendanceMark.$_createMessage);
  static AttendanceMark? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get status => $_getI64(2);
  @$pb.TagNumber(3)
  set status($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get reason => $_getSZ(3);
  @$pb.TagNumber(4)
  set reason($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReason() => $_has(3);
  @$pb.TagNumber(4)
  void clearReason() => $_clearField(4);
}

class AttendanceExcuse extends $pb.GeneratedMessage {
  factory AttendanceExcuse({
    $core.List<$core.int>? student,
    $fixnum.Int64? day,
    $fixnum.Int64? status,
    $core.String? reason,
  }) {
    final result = AttendanceExcuse._();
    if (student != null) result.student = student;
    if (day != null) result.day = day;
    if (status != null) result.status = status;
    if (reason != null) result.reason = reason;
    return result;
  }

  AttendanceExcuse._();

  factory AttendanceExcuse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceExcuse()..mergeFromBuffer(data, registry);
  factory AttendanceExcuse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceExcuse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AttendanceExcuse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AttendanceExcuse.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceExcuse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceExcuse copyWith(void Function(AttendanceExcuse) updates) =>
      super.copyWith((message) => updates(message as AttendanceExcuse))
          as AttendanceExcuse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AttendanceExcuse() / AttendanceExcuse.new instead')
  static AttendanceExcuse create() => AttendanceExcuse._();
  static $pb.GeneratedMessage $_createMessage() => AttendanceExcuse._();
  @$core.override
  AttendanceExcuse createEmptyInstance() => AttendanceExcuse._();
  @$core.pragma('dart2js:noInline')
  static AttendanceExcuse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AttendanceExcuse>(
          AttendanceExcuse.$_createMessage);
  static AttendanceExcuse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get status => $_getI64(2);
  @$pb.TagNumber(3)
  set status($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get reason => $_getSZ(3);
  @$pb.TagNumber(4)
  set reason($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReason() => $_has(3);
  @$pb.TagNumber(4)
  void clearReason() => $_clearField(4);
}

class AttendanceReason extends $pb.GeneratedMessage {
  factory AttendanceReason({
    $core.List<$core.int>? student,
    $fixnum.Int64? day,
    $core.String? reason,
  }) {
    final result = AttendanceReason._();
    if (student != null) result.student = student;
    if (day != null) result.day = day;
    if (reason != null) result.reason = reason;
    return result;
  }

  AttendanceReason._();

  factory AttendanceReason.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceReason()..mergeFromBuffer(data, registry);
  factory AttendanceReason.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceReason()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AttendanceReason',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AttendanceReason.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceReason clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceReason copyWith(void Function(AttendanceReason) updates) =>
      super.copyWith((message) => updates(message as AttendanceReason))
          as AttendanceReason;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AttendanceReason() / AttendanceReason.new instead')
  static AttendanceReason create() => AttendanceReason._();
  static $pb.GeneratedMessage $_createMessage() => AttendanceReason._();
  @$core.override
  AttendanceReason createEmptyInstance() => AttendanceReason._();
  @$core.pragma('dart2js:noInline')
  static AttendanceReason getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AttendanceReason>(
          AttendanceReason.$_createMessage);
  static AttendanceReason? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get reason => $_getSZ(2);
  @$pb.TagNumber(3)
  set reason($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasReason() => $_has(2);
  @$pb.TagNumber(3)
  void clearReason() => $_clearField(3);
}

class AttendanceClear extends $pb.GeneratedMessage {
  factory AttendanceClear({
    $core.List<$core.int>? student,
    $fixnum.Int64? day,
  }) {
    final result = AttendanceClear._();
    if (student != null) result.student = student;
    if (day != null) result.day = day;
    return result;
  }

  AttendanceClear._();

  factory AttendanceClear.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceClear()..mergeFromBuffer(data, registry);
  factory AttendanceClear.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttendanceClear()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AttendanceClear',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AttendanceClear.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceClear clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttendanceClear copyWith(void Function(AttendanceClear) updates) =>
      super.copyWith((message) => updates(message as AttendanceClear))
          as AttendanceClear;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AttendanceClear() / AttendanceClear.new instead')
  static AttendanceClear create() => AttendanceClear._();
  static $pb.GeneratedMessage $_createMessage() => AttendanceClear._();
  @$core.override
  AttendanceClear createEmptyInstance() => AttendanceClear._();
  @$core.pragma('dart2js:noInline')
  static AttendanceClear getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AttendanceClear>(
          AttendanceClear.$_createMessage);
  static AttendanceClear? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);
}

class AssessmentsCreate extends $pb.GeneratedMessage {
  factory AssessmentsCreate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? allocation,
    $core.List<$core.int>? item,
    $fixnum.Int64? kind,
    $core.String? title,
    $fixnum.Int64? marks,
    $fixnum.Int64? due,
  }) {
    final result = AssessmentsCreate._();
    if (id != null) result.id = id;
    if (allocation != null) result.allocation = allocation;
    if (item != null) result.item = item;
    if (kind != null) result.kind = kind;
    if (title != null) result.title = title;
    if (marks != null) result.marks = marks;
    if (due != null) result.due = due;
    return result;
  }

  AssessmentsCreate._();

  factory AssessmentsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsCreate()..mergeFromBuffer(data, registry);
  factory AssessmentsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssessmentsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssessmentsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'allocation', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(5, _omitFieldNames ? '' : 'title')
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsCreate copyWith(void Function(AssessmentsCreate) updates) =>
      super.copyWith((message) => updates(message as AssessmentsCreate))
          as AssessmentsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssessmentsCreate() / AssessmentsCreate.new instead')
  static AssessmentsCreate create() => AssessmentsCreate._();
  static $pb.GeneratedMessage $_createMessage() => AssessmentsCreate._();
  @$core.override
  AssessmentsCreate createEmptyInstance() => AssessmentsCreate._();
  @$core.pragma('dart2js:noInline')
  static AssessmentsCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssessmentsCreate>(
          AssessmentsCreate.$_createMessage);
  static AssessmentsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get allocation => $_getN(1);
  @$pb.TagNumber(2)
  set allocation($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAllocation() => $_has(1);
  @$pb.TagNumber(2)
  void clearAllocation() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get item => $_getN(2);
  @$pb.TagNumber(3)
  set item($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasItem() => $_has(2);
  @$pb.TagNumber(3)
  void clearItem() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get kind => $_getI64(3);
  @$pb.TagNumber(4)
  set kind($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get title => $_getSZ(4);
  @$pb.TagNumber(5)
  set title($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTitle() => $_has(4);
  @$pb.TagNumber(5)
  void clearTitle() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get marks => $_getI64(5);
  @$pb.TagNumber(6)
  set marks($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMarks() => $_has(5);
  @$pb.TagNumber(6)
  void clearMarks() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get due => $_getI64(6);
  @$pb.TagNumber(7)
  set due($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDue() => $_has(6);
  @$pb.TagNumber(7)
  void clearDue() => $_clearField(7);
}

class AssessmentsEdit extends $pb.GeneratedMessage {
  factory AssessmentsEdit({
    $core.List<$core.int>? id,
    $core.String? title,
    $fixnum.Int64? marks,
    $fixnum.Int64? due,
    $core.Iterable<$fixnum.Int64>? clear_5,
  }) {
    final result = AssessmentsEdit._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (marks != null) result.marks = marks;
    if (due != null) result.due = due;
    if (clear_5 != null) result.clear_5.addAll(clear_5);
    return result;
  }

  AssessmentsEdit._();

  factory AssessmentsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsEdit()..mergeFromBuffer(data, registry);
  factory AssessmentsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssessmentsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssessmentsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(5, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsEdit copyWith(void Function(AssessmentsEdit) updates) =>
      super.copyWith((message) => updates(message as AssessmentsEdit))
          as AssessmentsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssessmentsEdit() / AssessmentsEdit.new instead')
  static AssessmentsEdit create() => AssessmentsEdit._();
  static $pb.GeneratedMessage $_createMessage() => AssessmentsEdit._();
  @$core.override
  AssessmentsEdit createEmptyInstance() => AssessmentsEdit._();
  @$core.pragma('dart2js:noInline')
  static AssessmentsEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssessmentsEdit>(
          AssessmentsEdit.$_createMessage);
  static AssessmentsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get marks => $_getI64(2);
  @$pb.TagNumber(3)
  set marks($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMarks() => $_has(2);
  @$pb.TagNumber(3)
  void clearMarks() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get due => $_getI64(3);
  @$pb.TagNumber(4)
  set due($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDue() => $_has(3);
  @$pb.TagNumber(4)
  void clearDue() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$fixnum.Int64> get clear_5 => $_getList(4);
}

class AssessmentsQuestions extends $pb.GeneratedMessage {
  factory AssessmentsQuestions({
    $core.List<$core.int>? id,
    $core.List<$core.int>? content,
  }) {
    final result = AssessmentsQuestions._();
    if (id != null) result.id = id;
    if (content != null) result.content = content;
    return result;
  }

  AssessmentsQuestions._();

  factory AssessmentsQuestions.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsQuestions()..mergeFromBuffer(data, registry);
  factory AssessmentsQuestions.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsQuestions()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssessmentsQuestions',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssessmentsQuestions.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsQuestions clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsQuestions copyWith(void Function(AssessmentsQuestions) updates) =>
      super.copyWith((message) => updates(message as AssessmentsQuestions))
          as AssessmentsQuestions;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AssessmentsQuestions() / AssessmentsQuestions.new instead')
  static AssessmentsQuestions create() => AssessmentsQuestions._();
  static $pb.GeneratedMessage $_createMessage() => AssessmentsQuestions._();
  @$core.override
  AssessmentsQuestions createEmptyInstance() => AssessmentsQuestions._();
  @$core.pragma('dart2js:noInline')
  static AssessmentsQuestions getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AssessmentsQuestions>(
          AssessmentsQuestions.$_createMessage);
  static AssessmentsQuestions? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get content => $_getN(1);
  @$pb.TagNumber(2)
  set content($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => $_clearField(2);
}

class AssessmentsDelete extends $pb.GeneratedMessage {
  factory AssessmentsDelete({
    $core.List<$core.int>? id,
  }) {
    final result = AssessmentsDelete._();
    if (id != null) result.id = id;
    return result;
  }

  AssessmentsDelete._();

  factory AssessmentsDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsDelete()..mergeFromBuffer(data, registry);
  factory AssessmentsDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssessmentsDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssessmentsDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssessmentsDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssessmentsDelete copyWith(void Function(AssessmentsDelete) updates) =>
      super.copyWith((message) => updates(message as AssessmentsDelete))
          as AssessmentsDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssessmentsDelete() / AssessmentsDelete.new instead')
  static AssessmentsDelete create() => AssessmentsDelete._();
  static $pb.GeneratedMessage $_createMessage() => AssessmentsDelete._();
  @$core.override
  AssessmentsDelete createEmptyInstance() => AssessmentsDelete._();
  @$core.pragma('dart2js:noInline')
  static AssessmentsDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssessmentsDelete>(
          AssessmentsDelete.$_createMessage);
  static AssessmentsDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class HomeworksSet_ItemsItem extends $pb.GeneratedMessage {
  factory HomeworksSet_ItemsItem({
    $core.List<$core.int>? item,
    $fixnum.Int64? kind,
  }) {
    final result = HomeworksSet_ItemsItem._();
    if (item != null) result.item = item;
    if (kind != null) result.kind = kind;
    return result;
  }

  HomeworksSet_ItemsItem._();

  factory HomeworksSet_ItemsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksSet_ItemsItem()..mergeFromBuffer(data, registry);
  factory HomeworksSet_ItemsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksSet_ItemsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeworksSet.ItemsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HomeworksSet_ItemsItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksSet_ItemsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksSet_ItemsItem copyWith(
          void Function(HomeworksSet_ItemsItem) updates) =>
      super.copyWith((message) => updates(message as HomeworksSet_ItemsItem))
          as HomeworksSet_ItemsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use HomeworksSet_ItemsItem() / HomeworksSet_ItemsItem.new instead')
  static HomeworksSet_ItemsItem create() => HomeworksSet_ItemsItem._();
  static $pb.GeneratedMessage $_createMessage() => HomeworksSet_ItemsItem._();
  @$core.override
  HomeworksSet_ItemsItem createEmptyInstance() => HomeworksSet_ItemsItem._();
  @$core.pragma('dart2js:noInline')
  static HomeworksSet_ItemsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<HomeworksSet_ItemsItem>(
          HomeworksSet_ItemsItem.$_createMessage);
  static HomeworksSet_ItemsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get item => $_getN(0);
  @$pb.TagNumber(1)
  set item($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasItem() => $_has(0);
  @$pb.TagNumber(1)
  void clearItem() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);
}

class HomeworksSet extends $pb.GeneratedMessage {
  factory HomeworksSet({
    $core.List<$core.int>? id,
    $core.List<$core.int>? allocation,
    $core.String? title,
    $fixnum.Int64? marks,
    $fixnum.Int64? due,
    $core.Iterable<HomeworksSet_ItemsItem>? items,
  }) {
    final result = HomeworksSet._();
    if (id != null) result.id = id;
    if (allocation != null) result.allocation = allocation;
    if (title != null) result.title = title;
    if (marks != null) result.marks = marks;
    if (due != null) result.due = due;
    if (items != null) result.items.addAll(items);
    return result;
  }

  HomeworksSet._();

  factory HomeworksSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksSet()..mergeFromBuffer(data, registry);
  factory HomeworksSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeworksSet',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HomeworksSet.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'allocation', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'title')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..pPM<HomeworksSet_ItemsItem>(6, _omitFieldNames ? '' : 'items',
        subBuilder: HomeworksSet_ItemsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksSet copyWith(void Function(HomeworksSet) updates) =>
      super.copyWith((message) => updates(message as HomeworksSet))
          as HomeworksSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeworksSet() / HomeworksSet.new instead')
  static HomeworksSet create() => HomeworksSet._();
  static $pb.GeneratedMessage $_createMessage() => HomeworksSet._();
  @$core.override
  HomeworksSet createEmptyInstance() => HomeworksSet._();
  @$core.pragma('dart2js:noInline')
  static HomeworksSet getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeworksSet>(
          HomeworksSet.$_createMessage);
  static HomeworksSet? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get allocation => $_getN(1);
  @$pb.TagNumber(2)
  set allocation($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAllocation() => $_has(1);
  @$pb.TagNumber(2)
  void clearAllocation() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get title => $_getSZ(2);
  @$pb.TagNumber(3)
  set title($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTitle() => $_has(2);
  @$pb.TagNumber(3)
  void clearTitle() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get marks => $_getI64(3);
  @$pb.TagNumber(4)
  set marks($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMarks() => $_has(3);
  @$pb.TagNumber(4)
  void clearMarks() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get due => $_getI64(4);
  @$pb.TagNumber(5)
  set due($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDue() => $_has(4);
  @$pb.TagNumber(5)
  void clearDue() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<HomeworksSet_ItemsItem> get items => $_getList(5);
}

class HomeworksEdit extends $pb.GeneratedMessage {
  factory HomeworksEdit({
    $core.List<$core.int>? id,
    $core.String? title,
    $fixnum.Int64? marks,
    $fixnum.Int64? due,
    $core.List<$core.int>? content,
    $core.Iterable<$fixnum.Int64>? clear_6,
  }) {
    final result = HomeworksEdit._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (marks != null) result.marks = marks;
    if (due != null) result.due = due;
    if (content != null) result.content = content;
    if (clear_6 != null) result.clear_6.addAll(clear_6);
    return result;
  }

  HomeworksEdit._();

  factory HomeworksEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksEdit()..mergeFromBuffer(data, registry);
  factory HomeworksEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeworksEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HomeworksEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..p<$fixnum.Int64>(6, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksEdit copyWith(void Function(HomeworksEdit) updates) =>
      super.copyWith((message) => updates(message as HomeworksEdit))
          as HomeworksEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeworksEdit() / HomeworksEdit.new instead')
  static HomeworksEdit create() => HomeworksEdit._();
  static $pb.GeneratedMessage $_createMessage() => HomeworksEdit._();
  @$core.override
  HomeworksEdit createEmptyInstance() => HomeworksEdit._();
  @$core.pragma('dart2js:noInline')
  static HomeworksEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeworksEdit>(
          HomeworksEdit.$_createMessage);
  static HomeworksEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get marks => $_getI64(2);
  @$pb.TagNumber(3)
  set marks($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMarks() => $_has(2);
  @$pb.TagNumber(3)
  void clearMarks() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get due => $_getI64(3);
  @$pb.TagNumber(4)
  set due($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDue() => $_has(3);
  @$pb.TagNumber(4)
  void clearDue() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get content => $_getN(4);
  @$pb.TagNumber(5)
  set content($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasContent() => $_has(4);
  @$pb.TagNumber(5)
  void clearContent() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<$fixnum.Int64> get clear_6 => $_getList(5);
}

class HomeworksDelete extends $pb.GeneratedMessage {
  factory HomeworksDelete({
    $core.List<$core.int>? id,
  }) {
    final result = HomeworksDelete._();
    if (id != null) result.id = id;
    return result;
  }

  HomeworksDelete._();

  factory HomeworksDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksDelete()..mergeFromBuffer(data, registry);
  factory HomeworksDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeworksDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeworksDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HomeworksDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeworksDelete copyWith(void Function(HomeworksDelete) updates) =>
      super.copyWith((message) => updates(message as HomeworksDelete))
          as HomeworksDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeworksDelete() / HomeworksDelete.new instead')
  static HomeworksDelete create() => HomeworksDelete._();
  static $pb.GeneratedMessage $_createMessage() => HomeworksDelete._();
  @$core.override
  HomeworksDelete createEmptyInstance() => HomeworksDelete._();
  @$core.pragma('dart2js:noInline')
  static HomeworksDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeworksDelete>(
          HomeworksDelete.$_createMessage);
  static HomeworksDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ExamsCreate extends $pb.GeneratedMessage {
  factory ExamsCreate({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.List<$core.int>? term,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
  }) {
    final result = ExamsCreate._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (term != null) result.term = term;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    return result;
  }

  ExamsCreate._();

  factory ExamsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsCreate()..mergeFromBuffer(data, registry);
  factory ExamsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExamsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExamsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsCreate copyWith(void Function(ExamsCreate) updates) =>
      super.copyWith((message) => updates(message as ExamsCreate))
          as ExamsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExamsCreate() / ExamsCreate.new instead')
  static ExamsCreate create() => ExamsCreate._();
  static $pb.GeneratedMessage $_createMessage() => ExamsCreate._();
  @$core.override
  ExamsCreate createEmptyInstance() => ExamsCreate._();
  @$core.pragma('dart2js:noInline')
  static ExamsCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExamsCreate>(
          ExamsCreate.$_createMessage);
  static ExamsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get term => $_getN(2);
  @$pb.TagNumber(3)
  set term($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTerm() => $_has(2);
  @$pb.TagNumber(3)
  void clearTerm() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get starts => $_getI64(3);
  @$pb.TagNumber(4)
  set starts($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStarts() => $_has(3);
  @$pb.TagNumber(4)
  void clearStarts() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get ends => $_getI64(4);
  @$pb.TagNumber(5)
  set ends($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEnds() => $_has(4);
  @$pb.TagNumber(5)
  void clearEnds() => $_clearField(5);
}

class ExamsEdit extends $pb.GeneratedMessage {
  factory ExamsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
    $core.Iterable<$fixnum.Int64>? clear_5,
  }) {
    final result = ExamsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    if (clear_5 != null) result.clear_5.addAll(clear_5);
    return result;
  }

  ExamsEdit._();

  factory ExamsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsEdit()..mergeFromBuffer(data, registry);
  factory ExamsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExamsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExamsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(5, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsEdit copyWith(void Function(ExamsEdit) updates) =>
      super.copyWith((message) => updates(message as ExamsEdit)) as ExamsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExamsEdit() / ExamsEdit.new instead')
  static ExamsEdit create() => ExamsEdit._();
  static $pb.GeneratedMessage $_createMessage() => ExamsEdit._();
  @$core.override
  ExamsEdit createEmptyInstance() => ExamsEdit._();
  @$core.pragma('dart2js:noInline')
  static ExamsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExamsEdit>(ExamsEdit.$_createMessage);
  static ExamsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get starts => $_getI64(2);
  @$pb.TagNumber(3)
  set starts($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStarts() => $_has(2);
  @$pb.TagNumber(3)
  void clearStarts() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ends => $_getI64(3);
  @$pb.TagNumber(4)
  set ends($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnds() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnds() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$fixnum.Int64> get clear_5 => $_getList(4);
}

class ExamsSchedule extends $pb.GeneratedMessage {
  factory ExamsSchedule({
    $core.List<$core.int>? id,
  }) {
    final result = ExamsSchedule._();
    if (id != null) result.id = id;
    return result;
  }

  ExamsSchedule._();

  factory ExamsSchedule.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsSchedule()..mergeFromBuffer(data, registry);
  factory ExamsSchedule.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsSchedule()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExamsSchedule',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExamsSchedule.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsSchedule clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsSchedule copyWith(void Function(ExamsSchedule) updates) =>
      super.copyWith((message) => updates(message as ExamsSchedule))
          as ExamsSchedule;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExamsSchedule() / ExamsSchedule.new instead')
  static ExamsSchedule create() => ExamsSchedule._();
  static $pb.GeneratedMessage $_createMessage() => ExamsSchedule._();
  @$core.override
  ExamsSchedule createEmptyInstance() => ExamsSchedule._();
  @$core.pragma('dart2js:noInline')
  static ExamsSchedule getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExamsSchedule>(
          ExamsSchedule.$_createMessage);
  static ExamsSchedule? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ExamsMark extends $pb.GeneratedMessage {
  factory ExamsMark({
    $core.List<$core.int>? id,
  }) {
    final result = ExamsMark._();
    if (id != null) result.id = id;
    return result;
  }

  ExamsMark._();

  factory ExamsMark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsMark()..mergeFromBuffer(data, registry);
  factory ExamsMark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsMark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExamsMark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExamsMark.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsMark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsMark copyWith(void Function(ExamsMark) updates) =>
      super.copyWith((message) => updates(message as ExamsMark)) as ExamsMark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExamsMark() / ExamsMark.new instead')
  static ExamsMark create() => ExamsMark._();
  static $pb.GeneratedMessage $_createMessage() => ExamsMark._();
  @$core.override
  ExamsMark createEmptyInstance() => ExamsMark._();
  @$core.pragma('dart2js:noInline')
  static ExamsMark getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExamsMark>(ExamsMark.$_createMessage);
  static ExamsMark? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ExamsPublish extends $pb.GeneratedMessage {
  factory ExamsPublish({
    $core.List<$core.int>? id,
  }) {
    final result = ExamsPublish._();
    if (id != null) result.id = id;
    return result;
  }

  ExamsPublish._();

  factory ExamsPublish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsPublish()..mergeFromBuffer(data, registry);
  factory ExamsPublish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsPublish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExamsPublish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExamsPublish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsPublish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsPublish copyWith(void Function(ExamsPublish) updates) =>
      super.copyWith((message) => updates(message as ExamsPublish))
          as ExamsPublish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExamsPublish() / ExamsPublish.new instead')
  static ExamsPublish create() => ExamsPublish._();
  static $pb.GeneratedMessage $_createMessage() => ExamsPublish._();
  @$core.override
  ExamsPublish createEmptyInstance() => ExamsPublish._();
  @$core.pragma('dart2js:noInline')
  static ExamsPublish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExamsPublish>(
          ExamsPublish.$_createMessage);
  static ExamsPublish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ExamsDelete extends $pb.GeneratedMessage {
  factory ExamsDelete({
    $core.List<$core.int>? id,
  }) {
    final result = ExamsDelete._();
    if (id != null) result.id = id;
    return result;
  }

  ExamsDelete._();

  factory ExamsDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsDelete()..mergeFromBuffer(data, registry);
  factory ExamsDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExamsDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExamsDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExamsDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExamsDelete copyWith(void Function(ExamsDelete) updates) =>
      super.copyWith((message) => updates(message as ExamsDelete))
          as ExamsDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExamsDelete() / ExamsDelete.new instead')
  static ExamsDelete create() => ExamsDelete._();
  static $pb.GeneratedMessage $_createMessage() => ExamsDelete._();
  @$core.override
  ExamsDelete createEmptyInstance() => ExamsDelete._();
  @$core.pragma('dart2js:noInline')
  static ExamsDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExamsDelete>(
          ExamsDelete.$_createMessage);
  static ExamsDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PapersAdd extends $pb.GeneratedMessage {
  factory PapersAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? exam,
    $core.List<$core.int>? grade,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? format,
    $fixnum.Int64? marks,
    $fixnum.Int64? date,
  }) {
    final result = PapersAdd._();
    if (id != null) result.id = id;
    if (exam != null) result.exam = exam;
    if (grade != null) result.grade = grade;
    if (subject != null) result.subject = subject;
    if (format != null) result.format = format;
    if (marks != null) result.marks = marks;
    if (date != null) result.date = date;
    return result;
  }

  PapersAdd._();

  factory PapersAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersAdd()..mergeFromBuffer(data, registry);
  factory PapersAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PapersAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PapersAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'exam', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'grade', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'format', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'date', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersAdd copyWith(void Function(PapersAdd) updates) =>
      super.copyWith((message) => updates(message as PapersAdd)) as PapersAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PapersAdd() / PapersAdd.new instead')
  static PapersAdd create() => PapersAdd._();
  static $pb.GeneratedMessage $_createMessage() => PapersAdd._();
  @$core.override
  PapersAdd createEmptyInstance() => PapersAdd._();
  @$core.pragma('dart2js:noInline')
  static PapersAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PapersAdd>(PapersAdd.$_createMessage);
  static PapersAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get exam => $_getN(1);
  @$pb.TagNumber(2)
  set exam($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExam() => $_has(1);
  @$pb.TagNumber(2)
  void clearExam() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get grade => $_getN(2);
  @$pb.TagNumber(3)
  set grade($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGrade() => $_has(2);
  @$pb.TagNumber(3)
  void clearGrade() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get subject => $_getN(3);
  @$pb.TagNumber(4)
  set subject($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSubject() => $_has(3);
  @$pb.TagNumber(4)
  void clearSubject() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get format => $_getN(4);
  @$pb.TagNumber(5)
  set format($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasFormat() => $_has(4);
  @$pb.TagNumber(5)
  void clearFormat() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get marks => $_getI64(5);
  @$pb.TagNumber(6)
  set marks($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMarks() => $_has(5);
  @$pb.TagNumber(6)
  void clearMarks() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get date => $_getI64(6);
  @$pb.TagNumber(7)
  set date($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDate() => $_has(6);
  @$pb.TagNumber(7)
  void clearDate() => $_clearField(7);
}

class PapersEdit extends $pb.GeneratedMessage {
  factory PapersEdit({
    $core.List<$core.int>? id,
    $fixnum.Int64? marks,
    $fixnum.Int64? date,
    $core.Iterable<$fixnum.Int64>? clear_4,
  }) {
    final result = PapersEdit._();
    if (id != null) result.id = id;
    if (marks != null) result.marks = marks;
    if (date != null) result.date = date;
    if (clear_4 != null) result.clear_4.addAll(clear_4);
    return result;
  }

  PapersEdit._();

  factory PapersEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersEdit()..mergeFromBuffer(data, registry);
  factory PapersEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PapersEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PapersEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'date', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersEdit copyWith(void Function(PapersEdit) updates) =>
      super.copyWith((message) => updates(message as PapersEdit)) as PapersEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PapersEdit() / PapersEdit.new instead')
  static PapersEdit create() => PapersEdit._();
  static $pb.GeneratedMessage $_createMessage() => PapersEdit._();
  @$core.override
  PapersEdit createEmptyInstance() => PapersEdit._();
  @$core.pragma('dart2js:noInline')
  static PapersEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PapersEdit>(PapersEdit.$_createMessage);
  static PapersEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get marks => $_getI64(1);
  @$pb.TagNumber(2)
  set marks($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMarks() => $_has(1);
  @$pb.TagNumber(2)
  void clearMarks() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get date => $_getI64(2);
  @$pb.TagNumber(3)
  set date($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDate() => $_has(2);
  @$pb.TagNumber(3)
  void clearDate() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get clear_4 => $_getList(3);
}

class PapersContent extends $pb.GeneratedMessage {
  factory PapersContent({
    $core.List<$core.int>? id,
    $core.List<$core.int>? content,
  }) {
    final result = PapersContent._();
    if (id != null) result.id = id;
    if (content != null) result.content = content;
    return result;
  }

  PapersContent._();

  factory PapersContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersContent()..mergeFromBuffer(data, registry);
  factory PapersContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersContent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PapersContent',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PapersContent.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersContent copyWith(void Function(PapersContent) updates) =>
      super.copyWith((message) => updates(message as PapersContent))
          as PapersContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PapersContent() / PapersContent.new instead')
  static PapersContent create() => PapersContent._();
  static $pb.GeneratedMessage $_createMessage() => PapersContent._();
  @$core.override
  PapersContent createEmptyInstance() => PapersContent._();
  @$core.pragma('dart2js:noInline')
  static PapersContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PapersContent>(
          PapersContent.$_createMessage);
  static PapersContent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get content => $_getN(1);
  @$pb.TagNumber(2)
  set content($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => $_clearField(2);
}

class PapersRemove extends $pb.GeneratedMessage {
  factory PapersRemove({
    $core.List<$core.int>? id,
  }) {
    final result = PapersRemove._();
    if (id != null) result.id = id;
    return result;
  }

  PapersRemove._();

  factory PapersRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersRemove()..mergeFromBuffer(data, registry);
  factory PapersRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PapersRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PapersRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PapersRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PapersRemove copyWith(void Function(PapersRemove) updates) =>
      super.copyWith((message) => updates(message as PapersRemove))
          as PapersRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PapersRemove() / PapersRemove.new instead')
  static PapersRemove create() => PapersRemove._();
  static $pb.GeneratedMessage $_createMessage() => PapersRemove._();
  @$core.override
  PapersRemove createEmptyInstance() => PapersRemove._();
  @$core.pragma('dart2js:noInline')
  static PapersRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PapersRemove>(
          PapersRemove.$_createMessage);
  static PapersRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ResultsScan extends $pb.GeneratedMessage {
  factory ResultsScan({
    $core.List<$core.int>? student,
    $core.List<$core.int>? item,
    $core.List<$core.int>? scan,
  }) {
    final result = ResultsScan._();
    if (student != null) result.student = student;
    if (item != null) result.item = item;
    if (scan != null) result.scan = scan;
    return result;
  }

  ResultsScan._();

  factory ResultsScan.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsScan()..mergeFromBuffer(data, registry);
  factory ResultsScan.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsScan()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsScan',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsScan.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'scan', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsScan clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsScan copyWith(void Function(ResultsScan) updates) =>
      super.copyWith((message) => updates(message as ResultsScan))
          as ResultsScan;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsScan() / ResultsScan.new instead')
  static ResultsScan create() => ResultsScan._();
  static $pb.GeneratedMessage $_createMessage() => ResultsScan._();
  @$core.override
  ResultsScan createEmptyInstance() => ResultsScan._();
  @$core.pragma('dart2js:noInline')
  static ResultsScan getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsScan>(
          ResultsScan.$_createMessage);
  static ResultsScan? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get scan => $_getN(2);
  @$pb.TagNumber(3)
  set scan($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasScan() => $_has(2);
  @$pb.TagNumber(3)
  void clearScan() => $_clearField(3);
}

class ResultsScore extends $pb.GeneratedMessage {
  factory ResultsScore({
    $core.List<$core.int>? student,
    $core.List<$core.int>? item,
    $fixnum.Int64? score,
  }) {
    final result = ResultsScore._();
    if (student != null) result.student = student;
    if (item != null) result.item = item;
    if (score != null) result.score = score;
    return result;
  }

  ResultsScore._();

  factory ResultsScore.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsScore()..mergeFromBuffer(data, registry);
  factory ResultsScore.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsScore()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsScore',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsScore.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'score', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsScore clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsScore copyWith(void Function(ResultsScore) updates) =>
      super.copyWith((message) => updates(message as ResultsScore))
          as ResultsScore;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsScore() / ResultsScore.new instead')
  static ResultsScore create() => ResultsScore._();
  static $pb.GeneratedMessage $_createMessage() => ResultsScore._();
  @$core.override
  ResultsScore createEmptyInstance() => ResultsScore._();
  @$core.pragma('dart2js:noInline')
  static ResultsScore getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsScore>(
          ResultsScore.$_createMessage);
  static ResultsScore? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get score => $_getI64(2);
  @$pb.TagNumber(3)
  set score($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasScore() => $_has(2);
  @$pb.TagNumber(3)
  void clearScore() => $_clearField(3);
}

class ResultsOverride extends $pb.GeneratedMessage {
  factory ResultsOverride({
    $core.List<$core.int>? student,
    $core.List<$core.int>? item,
    $fixnum.Int64? score,
  }) {
    final result = ResultsOverride._();
    if (student != null) result.student = student;
    if (item != null) result.item = item;
    if (score != null) result.score = score;
    return result;
  }

  ResultsOverride._();

  factory ResultsOverride.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsOverride()..mergeFromBuffer(data, registry);
  factory ResultsOverride.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsOverride()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsOverride',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsOverride.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'score', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsOverride clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsOverride copyWith(void Function(ResultsOverride) updates) =>
      super.copyWith((message) => updates(message as ResultsOverride))
          as ResultsOverride;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsOverride() / ResultsOverride.new instead')
  static ResultsOverride create() => ResultsOverride._();
  static $pb.GeneratedMessage $_createMessage() => ResultsOverride._();
  @$core.override
  ResultsOverride createEmptyInstance() => ResultsOverride._();
  @$core.pragma('dart2js:noInline')
  static ResultsOverride getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsOverride>(
          ResultsOverride.$_createMessage);
  static ResultsOverride? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get score => $_getI64(2);
  @$pb.TagNumber(3)
  set score($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasScore() => $_has(2);
  @$pb.TagNumber(3)
  void clearScore() => $_clearField(3);
}

class ResultsReview extends $pb.GeneratedMessage {
  factory ResultsReview({
    $core.List<$core.int>? student,
    $core.List<$core.int>? item,
  }) {
    final result = ResultsReview._();
    if (student != null) result.student = student;
    if (item != null) result.item = item;
    return result;
  }

  ResultsReview._();

  factory ResultsReview.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsReview()..mergeFromBuffer(data, registry);
  factory ResultsReview.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsReview()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsReview',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsReview.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsReview clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsReview copyWith(void Function(ResultsReview) updates) =>
      super.copyWith((message) => updates(message as ResultsReview))
          as ResultsReview;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsReview() / ResultsReview.new instead')
  static ResultsReview create() => ResultsReview._();
  static $pb.GeneratedMessage $_createMessage() => ResultsReview._();
  @$core.override
  ResultsReview createEmptyInstance() => ResultsReview._();
  @$core.pragma('dart2js:noInline')
  static ResultsReview getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsReview>(
          ResultsReview.$_createMessage);
  static ResultsReview? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);
}

class ResultsRelease extends $pb.GeneratedMessage {
  factory ResultsRelease({
    $core.List<$core.int>? item,
    $core.Iterable<$core.List<$core.int>>? students,
  }) {
    final result = ResultsRelease._();
    if (item != null) result.item = item;
    if (students != null) result.students.addAll(students);
    return result;
  }

  ResultsRelease._();

  factory ResultsRelease.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsRelease()..mergeFromBuffer(data, registry);
  factory ResultsRelease.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsRelease()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsRelease',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsRelease.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..p<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'students', $pb.PbFieldType.PY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsRelease clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsRelease copyWith(void Function(ResultsRelease) updates) =>
      super.copyWith((message) => updates(message as ResultsRelease))
          as ResultsRelease;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsRelease() / ResultsRelease.new instead')
  static ResultsRelease create() => ResultsRelease._();
  static $pb.GeneratedMessage $_createMessage() => ResultsRelease._();
  @$core.override
  ResultsRelease createEmptyInstance() => ResultsRelease._();
  @$core.pragma('dart2js:noInline')
  static ResultsRelease getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsRelease>(
          ResultsRelease.$_createMessage);
  static ResultsRelease? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get item => $_getN(0);
  @$pb.TagNumber(1)
  set item($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasItem() => $_has(0);
  @$pb.TagNumber(1)
  void clearItem() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.List<$core.int>> get students => $_getList(1);
}

class ResultsPlace extends $pb.GeneratedMessage {
  factory ResultsPlace({
    $core.List<$core.int>? sheet,
    $core.List<$core.int>? student,
    $fixnum.Int64? page,
  }) {
    final result = ResultsPlace._();
    if (sheet != null) result.sheet = sheet;
    if (student != null) result.student = student;
    if (page != null) result.page = page;
    return result;
  }

  ResultsPlace._();

  factory ResultsPlace.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsPlace()..mergeFromBuffer(data, registry);
  factory ResultsPlace.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsPlace()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsPlace',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsPlace.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'sheet', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'page', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsPlace clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsPlace copyWith(void Function(ResultsPlace) updates) =>
      super.copyWith((message) => updates(message as ResultsPlace))
          as ResultsPlace;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsPlace() / ResultsPlace.new instead')
  static ResultsPlace create() => ResultsPlace._();
  static $pb.GeneratedMessage $_createMessage() => ResultsPlace._();
  @$core.override
  ResultsPlace createEmptyInstance() => ResultsPlace._();
  @$core.pragma('dart2js:noInline')
  static ResultsPlace getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsPlace>(
          ResultsPlace.$_createMessage);
  static ResultsPlace? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get sheet => $_getN(0);
  @$pb.TagNumber(1)
  set sheet($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSheet() => $_has(0);
  @$pb.TagNumber(1)
  void clearSheet() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get page => $_getI64(2);
  @$pb.TagNumber(3)
  set page($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPage() => $_has(2);
  @$pb.TagNumber(3)
  void clearPage() => $_clearField(3);
}

class ResultsDiscard extends $pb.GeneratedMessage {
  factory ResultsDiscard({
    $core.List<$core.int>? sheet,
  }) {
    final result = ResultsDiscard._();
    if (sheet != null) result.sheet = sheet;
    return result;
  }

  ResultsDiscard._();

  factory ResultsDiscard.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsDiscard()..mergeFromBuffer(data, registry);
  factory ResultsDiscard.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsDiscard()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsDiscard',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsDiscard.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'sheet', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsDiscard clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsDiscard copyWith(void Function(ResultsDiscard) updates) =>
      super.copyWith((message) => updates(message as ResultsDiscard))
          as ResultsDiscard;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsDiscard() / ResultsDiscard.new instead')
  static ResultsDiscard create() => ResultsDiscard._();
  static $pb.GeneratedMessage $_createMessage() => ResultsDiscard._();
  @$core.override
  ResultsDiscard createEmptyInstance() => ResultsDiscard._();
  @$core.pragma('dart2js:noInline')
  static ResultsDiscard getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsDiscard>(
          ResultsDiscard.$_createMessage);
  static ResultsDiscard? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get sheet => $_getN(0);
  @$pb.TagNumber(1)
  set sheet($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSheet() => $_has(0);
  @$pb.TagNumber(1)
  void clearSheet() => $_clearField(1);
}

class ResultsRemark extends $pb.GeneratedMessage {
  factory ResultsRemark({
    $core.List<$core.int>? sheet,
  }) {
    final result = ResultsRemark._();
    if (sheet != null) result.sheet = sheet;
    return result;
  }

  ResultsRemark._();

  factory ResultsRemark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsRemark()..mergeFromBuffer(data, registry);
  factory ResultsRemark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ResultsRemark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ResultsRemark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ResultsRemark.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'sheet', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsRemark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ResultsRemark copyWith(void Function(ResultsRemark) updates) =>
      super.copyWith((message) => updates(message as ResultsRemark))
          as ResultsRemark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ResultsRemark() / ResultsRemark.new instead')
  static ResultsRemark create() => ResultsRemark._();
  static $pb.GeneratedMessage $_createMessage() => ResultsRemark._();
  @$core.override
  ResultsRemark createEmptyInstance() => ResultsRemark._();
  @$core.pragma('dart2js:noInline')
  static ResultsRemark getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ResultsRemark>(
          ResultsRemark.$_createMessage);
  static ResultsRemark? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get sheet => $_getN(0);
  @$pb.TagNumber(1)
  set sheet($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSheet() => $_has(0);
  @$pb.TagNumber(1)
  void clearSheet() => $_clearField(1);
}

class AnswersMark extends $pb.GeneratedMessage {
  factory AnswersMark({
    $core.List<$core.int>? student,
    $core.List<$core.int>? item,
    $core.List<$core.int>? question,
    $fixnum.Int64? score,
    $fixnum.Int64? marks,
  }) {
    final result = AnswersMark._();
    if (student != null) result.student = student;
    if (item != null) result.item = item;
    if (question != null) result.question = question;
    if (score != null) result.score = score;
    if (marks != null) result.marks = marks;
    return result;
  }

  AnswersMark._();

  factory AnswersMark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswersMark()..mergeFromBuffer(data, registry);
  factory AnswersMark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswersMark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AnswersMark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AnswersMark.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'question', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'score', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'marks', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswersMark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswersMark copyWith(void Function(AnswersMark) updates) =>
      super.copyWith((message) => updates(message as AnswersMark))
          as AnswersMark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AnswersMark() / AnswersMark.new instead')
  static AnswersMark create() => AnswersMark._();
  static $pb.GeneratedMessage $_createMessage() => AnswersMark._();
  @$core.override
  AnswersMark createEmptyInstance() => AnswersMark._();
  @$core.pragma('dart2js:noInline')
  static AnswersMark getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AnswersMark>(
          AnswersMark.$_createMessage);
  static AnswersMark? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get question => $_getN(2);
  @$pb.TagNumber(3)
  set question($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQuestion() => $_has(2);
  @$pb.TagNumber(3)
  void clearQuestion() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get score => $_getI64(3);
  @$pb.TagNumber(4)
  set score($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasScore() => $_has(3);
  @$pb.TagNumber(4)
  void clearScore() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get marks => $_getI64(4);
  @$pb.TagNumber(5)
  set marks($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMarks() => $_has(4);
  @$pb.TagNumber(5)
  void clearMarks() => $_clearField(5);
}

class AnswersFeedback extends $pb.GeneratedMessage {
  factory AnswersFeedback({
    $core.List<$core.int>? student,
    $core.List<$core.int>? item,
    $core.List<$core.int>? question,
    $core.String? feedback,
  }) {
    final result = AnswersFeedback._();
    if (student != null) result.student = student;
    if (item != null) result.item = item;
    if (question != null) result.question = question;
    if (feedback != null) result.feedback = feedback;
    return result;
  }

  AnswersFeedback._();

  factory AnswersFeedback.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswersFeedback()..mergeFromBuffer(data, registry);
  factory AnswersFeedback.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswersFeedback()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AnswersFeedback',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AnswersFeedback.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'question', $pb.PbFieldType.OY)
    ..aOS(4, _omitFieldNames ? '' : 'feedback')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswersFeedback clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswersFeedback copyWith(void Function(AnswersFeedback) updates) =>
      super.copyWith((message) => updates(message as AnswersFeedback))
          as AnswersFeedback;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AnswersFeedback() / AnswersFeedback.new instead')
  static AnswersFeedback create() => AnswersFeedback._();
  static $pb.GeneratedMessage $_createMessage() => AnswersFeedback._();
  @$core.override
  AnswersFeedback createEmptyInstance() => AnswersFeedback._();
  @$core.pragma('dart2js:noInline')
  static AnswersFeedback getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AnswersFeedback>(
          AnswersFeedback.$_createMessage);
  static AnswersFeedback? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get question => $_getN(2);
  @$pb.TagNumber(3)
  set question($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQuestion() => $_has(2);
  @$pb.TagNumber(3)
  void clearQuestion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get feedback => $_getSZ(3);
  @$pb.TagNumber(4)
  set feedback($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFeedback() => $_has(3);
  @$pb.TagNumber(4)
  void clearFeedback() => $_clearField(4);
}

class ReportsComment extends $pb.GeneratedMessage {
  factory ReportsComment({
    $core.List<$core.int>? id,
    $core.String? comment,
  }) {
    final result = ReportsComment._();
    if (id != null) result.id = id;
    if (comment != null) result.comment = comment;
    return result;
  }

  ReportsComment._();

  factory ReportsComment.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsComment()..mergeFromBuffer(data, registry);
  factory ReportsComment.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsComment()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportsComment',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ReportsComment.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'comment')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsComment clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsComment copyWith(void Function(ReportsComment) updates) =>
      super.copyWith((message) => updates(message as ReportsComment))
          as ReportsComment;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportsComment() / ReportsComment.new instead')
  static ReportsComment create() => ReportsComment._();
  static $pb.GeneratedMessage $_createMessage() => ReportsComment._();
  @$core.override
  ReportsComment createEmptyInstance() => ReportsComment._();
  @$core.pragma('dart2js:noInline')
  static ReportsComment getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportsComment>(
          ReportsComment.$_createMessage);
  static ReportsComment? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get comment => $_getSZ(1);
  @$pb.TagNumber(2)
  set comment($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasComment() => $_has(1);
  @$pb.TagNumber(2)
  void clearComment() => $_clearField(2);
}

class ReportsRemark extends $pb.GeneratedMessage {
  factory ReportsRemark({
    $core.List<$core.int>? id,
    $core.String? remark,
  }) {
    final result = ReportsRemark._();
    if (id != null) result.id = id;
    if (remark != null) result.remark = remark;
    return result;
  }

  ReportsRemark._();

  factory ReportsRemark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsRemark()..mergeFromBuffer(data, registry);
  factory ReportsRemark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsRemark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportsRemark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ReportsRemark.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'remark')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsRemark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsRemark copyWith(void Function(ReportsRemark) updates) =>
      super.copyWith((message) => updates(message as ReportsRemark))
          as ReportsRemark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportsRemark() / ReportsRemark.new instead')
  static ReportsRemark create() => ReportsRemark._();
  static $pb.GeneratedMessage $_createMessage() => ReportsRemark._();
  @$core.override
  ReportsRemark createEmptyInstance() => ReportsRemark._();
  @$core.pragma('dart2js:noInline')
  static ReportsRemark getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportsRemark>(
          ReportsRemark.$_createMessage);
  static ReportsRemark? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get remark => $_getSZ(1);
  @$pb.TagNumber(2)
  set remark($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRemark() => $_has(1);
  @$pb.TagNumber(2)
  void clearRemark() => $_clearField(2);
}

class ReportsPublish extends $pb.GeneratedMessage {
  factory ReportsPublish({
    $core.List<$core.int>? id,
  }) {
    final result = ReportsPublish._();
    if (id != null) result.id = id;
    return result;
  }

  ReportsPublish._();

  factory ReportsPublish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsPublish()..mergeFromBuffer(data, registry);
  factory ReportsPublish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsPublish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportsPublish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ReportsPublish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsPublish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsPublish copyWith(void Function(ReportsPublish) updates) =>
      super.copyWith((message) => updates(message as ReportsPublish))
          as ReportsPublish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportsPublish() / ReportsPublish.new instead')
  static ReportsPublish create() => ReportsPublish._();
  static $pb.GeneratedMessage $_createMessage() => ReportsPublish._();
  @$core.override
  ReportsPublish createEmptyInstance() => ReportsPublish._();
  @$core.pragma('dart2js:noInline')
  static ReportsPublish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportsPublish>(
          ReportsPublish.$_createMessage);
  static ReportsPublish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ReportsUnpublish extends $pb.GeneratedMessage {
  factory ReportsUnpublish({
    $core.List<$core.int>? id,
  }) {
    final result = ReportsUnpublish._();
    if (id != null) result.id = id;
    return result;
  }

  ReportsUnpublish._();

  factory ReportsUnpublish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsUnpublish()..mergeFromBuffer(data, registry);
  factory ReportsUnpublish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsUnpublish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportsUnpublish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ReportsUnpublish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsUnpublish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsUnpublish copyWith(void Function(ReportsUnpublish) updates) =>
      super.copyWith((message) => updates(message as ReportsUnpublish))
          as ReportsUnpublish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportsUnpublish() / ReportsUnpublish.new instead')
  static ReportsUnpublish create() => ReportsUnpublish._();
  static $pb.GeneratedMessage $_createMessage() => ReportsUnpublish._();
  @$core.override
  ReportsUnpublish createEmptyInstance() => ReportsUnpublish._();
  @$core.pragma('dart2js:noInline')
  static ReportsUnpublish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportsUnpublish>(
          ReportsUnpublish.$_createMessage);
  static ReportsUnpublish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ReportsPublishAll extends $pb.GeneratedMessage {
  factory ReportsPublishAll({
    $core.List<$core.int>? term,
    $core.List<$core.int>? exam,
    $core.List<$core.int>? stream,
  }) {
    final result = ReportsPublishAll._();
    if (term != null) result.term = term;
    if (exam != null) result.exam = exam;
    if (stream != null) result.stream = stream;
    return result;
  }

  ReportsPublishAll._();

  factory ReportsPublishAll.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsPublishAll()..mergeFromBuffer(data, registry);
  factory ReportsPublishAll.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportsPublishAll()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportsPublishAll',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ReportsPublishAll.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'exam', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsPublishAll clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportsPublishAll copyWith(void Function(ReportsPublishAll) updates) =>
      super.copyWith((message) => updates(message as ReportsPublishAll))
          as ReportsPublishAll;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportsPublishAll() / ReportsPublishAll.new instead')
  static ReportsPublishAll create() => ReportsPublishAll._();
  static $pb.GeneratedMessage $_createMessage() => ReportsPublishAll._();
  @$core.override
  ReportsPublishAll createEmptyInstance() => ReportsPublishAll._();
  @$core.pragma('dart2js:noInline')
  static ReportsPublishAll getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportsPublishAll>(
          ReportsPublishAll.$_createMessage);
  static ReportsPublishAll? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get term => $_getN(0);
  @$pb.TagNumber(1)
  set term($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTerm() => $_has(0);
  @$pb.TagNumber(1)
  void clearTerm() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get exam => $_getN(1);
  @$pb.TagNumber(2)
  set exam($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExam() => $_has(1);
  @$pb.TagNumber(2)
  void clearExam() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get stream => $_getN(2);
  @$pb.TagNumber(3)
  set stream($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStream() => $_has(2);
  @$pb.TagNumber(3)
  void clearStream() => $_clearField(3);
}

class LinesComment extends $pb.GeneratedMessage {
  factory LinesComment({
    $core.List<$core.int>? report,
    $core.List<$core.int>? subject,
    $core.String? comment,
  }) {
    final result = LinesComment._();
    if (report != null) result.report = report;
    if (subject != null) result.subject = subject;
    if (comment != null) result.comment = comment;
    return result;
  }

  LinesComment._();

  factory LinesComment.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinesComment()..mergeFromBuffer(data, registry);
  factory LinesComment.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LinesComment()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LinesComment',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LinesComment.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'report', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'comment')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinesComment clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LinesComment copyWith(void Function(LinesComment) updates) =>
      super.copyWith((message) => updates(message as LinesComment))
          as LinesComment;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LinesComment() / LinesComment.new instead')
  static LinesComment create() => LinesComment._();
  static $pb.GeneratedMessage $_createMessage() => LinesComment._();
  @$core.override
  LinesComment createEmptyInstance() => LinesComment._();
  @$core.pragma('dart2js:noInline')
  static LinesComment getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LinesComment>(
          LinesComment.$_createMessage);
  static LinesComment? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get report => $_getN(0);
  @$pb.TagNumber(1)
  set report($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasReport() => $_has(0);
  @$pb.TagNumber(1)
  void clearReport() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get comment => $_getSZ(2);
  @$pb.TagNumber(3)
  set comment($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasComment() => $_has(2);
  @$pb.TagNumber(3)
  void clearComment() => $_clearField(3);
}

class StructuresCreate extends $pb.GeneratedMessage {
  factory StructuresCreate({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.List<$core.int>? term,
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
    $fixnum.Int64? due,
  }) {
    final result = StructuresCreate._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (term != null) result.term = term;
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    if (due != null) result.due = due;
    return result;
  }

  StructuresCreate._();

  factory StructuresCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresCreate()..mergeFromBuffer(data, registry);
  factory StructuresCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresCreate copyWith(void Function(StructuresCreate) updates) =>
      super.copyWith((message) => updates(message as StructuresCreate))
          as StructuresCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresCreate() / StructuresCreate.new instead')
  static StructuresCreate create() => StructuresCreate._();
  static $pb.GeneratedMessage $_createMessage() => StructuresCreate._();
  @$core.override
  StructuresCreate createEmptyInstance() => StructuresCreate._();
  @$core.pragma('dart2js:noInline')
  static StructuresCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresCreate>(
          StructuresCreate.$_createMessage);
  static StructuresCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get term => $_getN(2);
  @$pb.TagNumber(3)
  set term($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTerm() => $_has(2);
  @$pb.TagNumber(3)
  void clearTerm() => $_clearField(3);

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
  $fixnum.Int64 get due => $_getI64(5);
  @$pb.TagNumber(6)
  set due($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDue() => $_has(5);
  @$pb.TagNumber(6)
  void clearDue() => $_clearField(6);
}

class StructuresEdit extends $pb.GeneratedMessage {
  factory StructuresEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? due,
    $core.Iterable<$fixnum.Int64>? clear_4,
  }) {
    final result = StructuresEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (due != null) result.due = due;
    if (clear_4 != null) result.clear_4.addAll(clear_4);
    return result;
  }

  StructuresEdit._();

  factory StructuresEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresEdit()..mergeFromBuffer(data, registry);
  factory StructuresEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresEdit copyWith(void Function(StructuresEdit) updates) =>
      super.copyWith((message) => updates(message as StructuresEdit))
          as StructuresEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresEdit() / StructuresEdit.new instead')
  static StructuresEdit create() => StructuresEdit._();
  static $pb.GeneratedMessage $_createMessage() => StructuresEdit._();
  @$core.override
  StructuresEdit createEmptyInstance() => StructuresEdit._();
  @$core.pragma('dart2js:noInline')
  static StructuresEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresEdit>(
          StructuresEdit.$_createMessage);
  static StructuresEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get due => $_getI64(2);
  @$pb.TagNumber(3)
  set due($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDue() => $_has(2);
  @$pb.TagNumber(3)
  void clearDue() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get clear_4 => $_getList(3);
}

class StructuresPublish extends $pb.GeneratedMessage {
  factory StructuresPublish({
    $core.List<$core.int>? id,
  }) {
    final result = StructuresPublish._();
    if (id != null) result.id = id;
    return result;
  }

  StructuresPublish._();

  factory StructuresPublish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresPublish()..mergeFromBuffer(data, registry);
  factory StructuresPublish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresPublish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresPublish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresPublish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresPublish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresPublish copyWith(void Function(StructuresPublish) updates) =>
      super.copyWith((message) => updates(message as StructuresPublish))
          as StructuresPublish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresPublish() / StructuresPublish.new instead')
  static StructuresPublish create() => StructuresPublish._();
  static $pb.GeneratedMessage $_createMessage() => StructuresPublish._();
  @$core.override
  StructuresPublish createEmptyInstance() => StructuresPublish._();
  @$core.pragma('dart2js:noInline')
  static StructuresPublish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresPublish>(
          StructuresPublish.$_createMessage);
  static StructuresPublish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class StructuresClose extends $pb.GeneratedMessage {
  factory StructuresClose({
    $core.List<$core.int>? id,
  }) {
    final result = StructuresClose._();
    if (id != null) result.id = id;
    return result;
  }

  StructuresClose._();

  factory StructuresClose.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresClose()..mergeFromBuffer(data, registry);
  factory StructuresClose.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresClose()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresClose',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresClose.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresClose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresClose copyWith(void Function(StructuresClose) updates) =>
      super.copyWith((message) => updates(message as StructuresClose))
          as StructuresClose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresClose() / StructuresClose.new instead')
  static StructuresClose create() => StructuresClose._();
  static $pb.GeneratedMessage $_createMessage() => StructuresClose._();
  @$core.override
  StructuresClose createEmptyInstance() => StructuresClose._();
  @$core.pragma('dart2js:noInline')
  static StructuresClose getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresClose>(
          StructuresClose.$_createMessage);
  static StructuresClose? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class StructuresCopy extends $pb.GeneratedMessage {
  factory StructuresCopy({
    $core.List<$core.int>? id,
    $core.List<$core.int>? source,
    $core.List<$core.int>? term,
    $fixnum.Int64? due,
    $core.Iterable<$core.List<$core.int>>? fees,
  }) {
    final result = StructuresCopy._();
    if (id != null) result.id = id;
    if (source != null) result.source = source;
    if (term != null) result.term = term;
    if (due != null) result.due = due;
    if (fees != null) result.fees.addAll(fees);
    return result;
  }

  StructuresCopy._();

  factory StructuresCopy.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresCopy()..mergeFromBuffer(data, registry);
  factory StructuresCopy.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresCopy()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresCopy',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresCopy.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'source', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'fees', $pb.PbFieldType.PY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresCopy clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresCopy copyWith(void Function(StructuresCopy) updates) =>
      super.copyWith((message) => updates(message as StructuresCopy))
          as StructuresCopy;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresCopy() / StructuresCopy.new instead')
  static StructuresCopy create() => StructuresCopy._();
  static $pb.GeneratedMessage $_createMessage() => StructuresCopy._();
  @$core.override
  StructuresCopy createEmptyInstance() => StructuresCopy._();
  @$core.pragma('dart2js:noInline')
  static StructuresCopy getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresCopy>(
          StructuresCopy.$_createMessage);
  static StructuresCopy? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get source => $_getN(1);
  @$pb.TagNumber(2)
  set source($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSource() => $_has(1);
  @$pb.TagNumber(2)
  void clearSource() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get term => $_getN(2);
  @$pb.TagNumber(3)
  set term($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTerm() => $_has(2);
  @$pb.TagNumber(3)
  void clearTerm() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get due => $_getI64(3);
  @$pb.TagNumber(4)
  set due($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDue() => $_has(3);
  @$pb.TagNumber(4)
  void clearDue() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$core.List<$core.int>> get fees => $_getList(4);
}

class StructuresRefresh extends $pb.GeneratedMessage {
  factory StructuresRefresh({
    $core.List<$core.int>? id,
  }) {
    final result = StructuresRefresh._();
    if (id != null) result.id = id;
    return result;
  }

  StructuresRefresh._();

  factory StructuresRefresh.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresRefresh()..mergeFromBuffer(data, registry);
  factory StructuresRefresh.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresRefresh()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresRefresh',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresRefresh.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresRefresh clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresRefresh copyWith(void Function(StructuresRefresh) updates) =>
      super.copyWith((message) => updates(message as StructuresRefresh))
          as StructuresRefresh;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresRefresh() / StructuresRefresh.new instead')
  static StructuresRefresh create() => StructuresRefresh._();
  static $pb.GeneratedMessage $_createMessage() => StructuresRefresh._();
  @$core.override
  StructuresRefresh createEmptyInstance() => StructuresRefresh._();
  @$core.pragma('dart2js:noInline')
  static StructuresRefresh getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresRefresh>(
          StructuresRefresh.$_createMessage);
  static StructuresRefresh? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class StructuresPlan extends $pb.GeneratedMessage {
  factory StructuresPlan({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? kind,
    $core.List<$core.int>? term,
    $fixnum.Int64? year,
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
    $fixnum.Int64? due,
  }) {
    final result = StructuresPlan._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (kind != null) result.kind = kind;
    if (term != null) result.term = term;
    if (year != null) result.year = year;
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    if (due != null) result.due = due;
    return result;
  }

  StructuresPlan._();

  factory StructuresPlan.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresPlan()..mergeFromBuffer(data, registry);
  factory StructuresPlan.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresPlan()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresPlan',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresPlan.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'year', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresPlan clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresPlan copyWith(void Function(StructuresPlan) updates) =>
      super.copyWith((message) => updates(message as StructuresPlan))
          as StructuresPlan;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresPlan() / StructuresPlan.new instead')
  static StructuresPlan create() => StructuresPlan._();
  static $pb.GeneratedMessage $_createMessage() => StructuresPlan._();
  @$core.override
  StructuresPlan createEmptyInstance() => StructuresPlan._();
  @$core.pragma('dart2js:noInline')
  static StructuresPlan getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresPlan>(
          StructuresPlan.$_createMessage);
  static StructuresPlan? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get term => $_getN(3);
  @$pb.TagNumber(4)
  set term($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTerm() => $_has(3);
  @$pb.TagNumber(4)
  void clearTerm() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get year => $_getI64(4);
  @$pb.TagNumber(5)
  set year($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasYear() => $_has(4);
  @$pb.TagNumber(5)
  void clearYear() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get scope => $_getI64(5);
  @$pb.TagNumber(6)
  set scope($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasScope() => $_has(5);
  @$pb.TagNumber(6)
  void clearScope() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get object => $_getN(6);
  @$pb.TagNumber(7)
  set object($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasObject() => $_has(6);
  @$pb.TagNumber(7)
  void clearObject() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get due => $_getI64(7);
  @$pb.TagNumber(8)
  set due($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDue() => $_has(7);
  @$pb.TagNumber(8)
  void clearDue() => $_clearField(8);
}

class StructuresAssign extends $pb.GeneratedMessage {
  factory StructuresAssign({
    $core.List<$core.int>? id,
    $core.List<$core.int>? term,
  }) {
    final result = StructuresAssign._();
    if (id != null) result.id = id;
    if (term != null) result.term = term;
    return result;
  }

  StructuresAssign._();

  factory StructuresAssign.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresAssign()..mergeFromBuffer(data, registry);
  factory StructuresAssign.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StructuresAssign()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StructuresAssign',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StructuresAssign.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresAssign clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StructuresAssign copyWith(void Function(StructuresAssign) updates) =>
      super.copyWith((message) => updates(message as StructuresAssign))
          as StructuresAssign;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StructuresAssign() / StructuresAssign.new instead')
  static StructuresAssign create() => StructuresAssign._();
  static $pb.GeneratedMessage $_createMessage() => StructuresAssign._();
  @$core.override
  StructuresAssign createEmptyInstance() => StructuresAssign._();
  @$core.pragma('dart2js:noInline')
  static StructuresAssign getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StructuresAssign>(
          StructuresAssign.$_createMessage);
  static StructuresAssign? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get term => $_getN(1);
  @$pb.TagNumber(2)
  set term($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTerm() => $_has(1);
  @$pb.TagNumber(2)
  void clearTerm() => $_clearField(2);
}

class FeesAdd extends $pb.GeneratedMessage {
  factory FeesAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? structure,
    $core.String? name,
    $fixnum.Int64? amount,
    $core.bool? optional,
    $fixnum.Int64? position,
  }) {
    final result = FeesAdd._();
    if (id != null) result.id = id;
    if (structure != null) result.structure = structure;
    if (name != null) result.name = name;
    if (amount != null) result.amount = amount;
    if (optional != null) result.optional = optional;
    if (position != null) result.position = position;
    return result;
  }

  FeesAdd._();

  factory FeesAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeesAdd()..mergeFromBuffer(data, registry);
  factory FeesAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeesAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FeesAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: FeesAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'structure', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(5, _omitFieldNames ? '' : 'optional')
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'position', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeesAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeesAdd copyWith(void Function(FeesAdd) updates) =>
      super.copyWith((message) => updates(message as FeesAdd)) as FeesAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FeesAdd() / FeesAdd.new instead')
  static FeesAdd create() => FeesAdd._();
  static $pb.GeneratedMessage $_createMessage() => FeesAdd._();
  @$core.override
  FeesAdd createEmptyInstance() => FeesAdd._();
  @$core.pragma('dart2js:noInline')
  static FeesAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FeesAdd>(FeesAdd.$_createMessage);
  static FeesAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get structure => $_getN(1);
  @$pb.TagNumber(2)
  set structure($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStructure() => $_has(1);
  @$pb.TagNumber(2)
  void clearStructure() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get amount => $_getI64(3);
  @$pb.TagNumber(4)
  set amount($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAmount() => $_has(3);
  @$pb.TagNumber(4)
  void clearAmount() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get optional => $_getBF(4);
  @$pb.TagNumber(5)
  set optional($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOptional() => $_has(4);
  @$pb.TagNumber(5)
  void clearOptional() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get position => $_getI64(5);
  @$pb.TagNumber(6)
  set position($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPosition() => $_has(5);
  @$pb.TagNumber(6)
  void clearPosition() => $_clearField(6);
}

class FeesEdit extends $pb.GeneratedMessage {
  factory FeesEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? amount,
    $core.bool? optional,
    $fixnum.Int64? position,
    $core.Iterable<$fixnum.Int64>? clear_6,
  }) {
    final result = FeesEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (amount != null) result.amount = amount;
    if (optional != null) result.optional = optional;
    if (position != null) result.position = position;
    if (clear_6 != null) result.clear_6.addAll(clear_6);
    return result;
  }

  FeesEdit._();

  factory FeesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeesEdit()..mergeFromBuffer(data, registry);
  factory FeesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FeesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: FeesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(4, _omitFieldNames ? '' : 'optional')
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'position', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(6, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeesEdit copyWith(void Function(FeesEdit) updates) =>
      super.copyWith((message) => updates(message as FeesEdit)) as FeesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FeesEdit() / FeesEdit.new instead')
  static FeesEdit create() => FeesEdit._();
  static $pb.GeneratedMessage $_createMessage() => FeesEdit._();
  @$core.override
  FeesEdit createEmptyInstance() => FeesEdit._();
  @$core.pragma('dart2js:noInline')
  static FeesEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FeesEdit>(FeesEdit.$_createMessage);
  static FeesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get amount => $_getI64(2);
  @$pb.TagNumber(3)
  set amount($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAmount() => $_has(2);
  @$pb.TagNumber(3)
  void clearAmount() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get optional => $_getBF(3);
  @$pb.TagNumber(4)
  set optional($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOptional() => $_has(3);
  @$pb.TagNumber(4)
  void clearOptional() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get position => $_getI64(4);
  @$pb.TagNumber(5)
  set position($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPosition() => $_has(4);
  @$pb.TagNumber(5)
  void clearPosition() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<$fixnum.Int64> get clear_6 => $_getList(5);
}

class FeesRemove extends $pb.GeneratedMessage {
  factory FeesRemove({
    $core.List<$core.int>? id,
  }) {
    final result = FeesRemove._();
    if (id != null) result.id = id;
    return result;
  }

  FeesRemove._();

  factory FeesRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeesRemove()..mergeFromBuffer(data, registry);
  factory FeesRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FeesRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FeesRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: FeesRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeesRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FeesRemove copyWith(void Function(FeesRemove) updates) =>
      super.copyWith((message) => updates(message as FeesRemove)) as FeesRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FeesRemove() / FeesRemove.new instead')
  static FeesRemove create() => FeesRemove._();
  static $pb.GeneratedMessage $_createMessage() => FeesRemove._();
  @$core.override
  FeesRemove createEmptyInstance() => FeesRemove._();
  @$core.pragma('dart2js:noInline')
  static FeesRemove getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FeesRemove>(FeesRemove.$_createMessage);
  static FeesRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ChoicesIn extends $pb.GeneratedMessage {
  factory ChoicesIn({
    $core.List<$core.int>? student,
    $core.List<$core.int>? fee,
  }) {
    final result = ChoicesIn._();
    if (student != null) result.student = student;
    if (fee != null) result.fee = fee;
    return result;
  }

  ChoicesIn._();

  factory ChoicesIn.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChoicesIn()..mergeFromBuffer(data, registry);
  factory ChoicesIn.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChoicesIn()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChoicesIn',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ChoicesIn.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'fee', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChoicesIn clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChoicesIn copyWith(void Function(ChoicesIn) updates) =>
      super.copyWith((message) => updates(message as ChoicesIn)) as ChoicesIn;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChoicesIn() / ChoicesIn.new instead')
  static ChoicesIn create() => ChoicesIn._();
  static $pb.GeneratedMessage $_createMessage() => ChoicesIn._();
  @$core.override
  ChoicesIn createEmptyInstance() => ChoicesIn._();
  @$core.pragma('dart2js:noInline')
  static ChoicesIn getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ChoicesIn>(ChoicesIn.$_createMessage);
  static ChoicesIn? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get fee => $_getN(1);
  @$pb.TagNumber(2)
  set fee($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFee() => $_has(1);
  @$pb.TagNumber(2)
  void clearFee() => $_clearField(2);
}

class ChoicesOut extends $pb.GeneratedMessage {
  factory ChoicesOut({
    $core.List<$core.int>? student,
    $core.List<$core.int>? fee,
  }) {
    final result = ChoicesOut._();
    if (student != null) result.student = student;
    if (fee != null) result.fee = fee;
    return result;
  }

  ChoicesOut._();

  factory ChoicesOut.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChoicesOut()..mergeFromBuffer(data, registry);
  factory ChoicesOut.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChoicesOut()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChoicesOut',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ChoicesOut.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'fee', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChoicesOut clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChoicesOut copyWith(void Function(ChoicesOut) updates) =>
      super.copyWith((message) => updates(message as ChoicesOut)) as ChoicesOut;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChoicesOut() / ChoicesOut.new instead')
  static ChoicesOut create() => ChoicesOut._();
  static $pb.GeneratedMessage $_createMessage() => ChoicesOut._();
  @$core.override
  ChoicesOut createEmptyInstance() => ChoicesOut._();
  @$core.pragma('dart2js:noInline')
  static ChoicesOut getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ChoicesOut>(ChoicesOut.$_createMessage);
  static ChoicesOut? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get fee => $_getN(1);
  @$pb.TagNumber(2)
  set fee($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFee() => $_has(1);
  @$pb.TagNumber(2)
  void clearFee() => $_clearField(2);
}

class InvoicesCharge extends $pb.GeneratedMessage {
  factory InvoicesCharge({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $core.String? name,
    $fixnum.Int64? amount,
    $fixnum.Int64? due,
  }) {
    final result = InvoicesCharge._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (name != null) result.name = name;
    if (amount != null) result.amount = amount;
    if (due != null) result.due = due;
    return result;
  }

  InvoicesCharge._();

  factory InvoicesCharge.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvoicesCharge()..mergeFromBuffer(data, registry);
  factory InvoicesCharge.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvoicesCharge()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvoicesCharge',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: InvoicesCharge.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'due', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvoicesCharge clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvoicesCharge copyWith(void Function(InvoicesCharge) updates) =>
      super.copyWith((message) => updates(message as InvoicesCharge))
          as InvoicesCharge;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvoicesCharge() / InvoicesCharge.new instead')
  static InvoicesCharge create() => InvoicesCharge._();
  static $pb.GeneratedMessage $_createMessage() => InvoicesCharge._();
  @$core.override
  InvoicesCharge createEmptyInstance() => InvoicesCharge._();
  @$core.pragma('dart2js:noInline')
  static InvoicesCharge getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InvoicesCharge>(
          InvoicesCharge.$_createMessage);
  static InvoicesCharge? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get amount => $_getI64(3);
  @$pb.TagNumber(4)
  set amount($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAmount() => $_has(3);
  @$pb.TagNumber(4)
  void clearAmount() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get due => $_getI64(4);
  @$pb.TagNumber(5)
  set due($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDue() => $_has(4);
  @$pb.TagNumber(5)
  void clearDue() => $_clearField(5);
}

class InvoicesCancel extends $pb.GeneratedMessage {
  factory InvoicesCancel({
    $core.List<$core.int>? id,
  }) {
    final result = InvoicesCancel._();
    if (id != null) result.id = id;
    return result;
  }

  InvoicesCancel._();

  factory InvoicesCancel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvoicesCancel()..mergeFromBuffer(data, registry);
  factory InvoicesCancel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvoicesCancel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvoicesCancel',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: InvoicesCancel.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvoicesCancel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvoicesCancel copyWith(void Function(InvoicesCancel) updates) =>
      super.copyWith((message) => updates(message as InvoicesCancel))
          as InvoicesCancel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvoicesCancel() / InvoicesCancel.new instead')
  static InvoicesCancel create() => InvoicesCancel._();
  static $pb.GeneratedMessage $_createMessage() => InvoicesCancel._();
  @$core.override
  InvoicesCancel createEmptyInstance() => InvoicesCancel._();
  @$core.pragma('dart2js:noInline')
  static InvoicesCancel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InvoicesCancel>(
          InvoicesCancel.$_createMessage);
  static InvoicesCancel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class InvoicesSend extends $pb.GeneratedMessage {
  factory InvoicesSend({
    $core.List<$core.int>? id,
  }) {
    final result = InvoicesSend._();
    if (id != null) result.id = id;
    return result;
  }

  InvoicesSend._();

  factory InvoicesSend.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvoicesSend()..mergeFromBuffer(data, registry);
  factory InvoicesSend.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      InvoicesSend()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'InvoicesSend',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: InvoicesSend.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvoicesSend clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  InvoicesSend copyWith(void Function(InvoicesSend) updates) =>
      super.copyWith((message) => updates(message as InvoicesSend))
          as InvoicesSend;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use InvoicesSend() / InvoicesSend.new instead')
  static InvoicesSend create() => InvoicesSend._();
  static $pb.GeneratedMessage $_createMessage() => InvoicesSend._();
  @$core.override
  InvoicesSend createEmptyInstance() => InvoicesSend._();
  @$core.pragma('dart2js:noInline')
  static InvoicesSend getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<InvoicesSend>(
          InvoicesSend.$_createMessage);
  static InvoicesSend? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class WaiversCreate extends $pb.GeneratedMessage {
  factory WaiversCreate({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $fixnum.Int64? kind,
    $fixnum.Int64? percent,
    $fixnum.Int64? amount,
    $core.String? line,
    $core.String? sponsor,
    $core.List<$core.int>? starts,
    $core.List<$core.int>? ends,
    $core.String? reason,
  }) {
    final result = WaiversCreate._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (kind != null) result.kind = kind;
    if (percent != null) result.percent = percent;
    if (amount != null) result.amount = amount;
    if (line != null) result.line = line;
    if (sponsor != null) result.sponsor = sponsor;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    if (reason != null) result.reason = reason;
    return result;
  }

  WaiversCreate._();

  factory WaiversCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversCreate()..mergeFromBuffer(data, registry);
  factory WaiversCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WaiversCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: WaiversCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'percent', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'line')
    ..aOS(7, _omitFieldNames ? '' : 'sponsor')
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OY)
    ..aOS(10, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversCreate copyWith(void Function(WaiversCreate) updates) =>
      super.copyWith((message) => updates(message as WaiversCreate))
          as WaiversCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WaiversCreate() / WaiversCreate.new instead')
  static WaiversCreate create() => WaiversCreate._();
  static $pb.GeneratedMessage $_createMessage() => WaiversCreate._();
  @$core.override
  WaiversCreate createEmptyInstance() => WaiversCreate._();
  @$core.pragma('dart2js:noInline')
  static WaiversCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WaiversCreate>(
          WaiversCreate.$_createMessage);
  static WaiversCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get percent => $_getI64(3);
  @$pb.TagNumber(4)
  set percent($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPercent() => $_has(3);
  @$pb.TagNumber(4)
  void clearPercent() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get amount => $_getI64(4);
  @$pb.TagNumber(5)
  set amount($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAmount() => $_has(4);
  @$pb.TagNumber(5)
  void clearAmount() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get line => $_getSZ(5);
  @$pb.TagNumber(6)
  set line($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLine() => $_has(5);
  @$pb.TagNumber(6)
  void clearLine() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get sponsor => $_getSZ(6);
  @$pb.TagNumber(7)
  set sponsor($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasSponsor() => $_has(6);
  @$pb.TagNumber(7)
  void clearSponsor() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get starts => $_getN(7);
  @$pb.TagNumber(8)
  set starts($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasStarts() => $_has(7);
  @$pb.TagNumber(8)
  void clearStarts() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.List<$core.int> get ends => $_getN(8);
  @$pb.TagNumber(9)
  set ends($core.List<$core.int> value) => $_setBytes(8, value);
  @$pb.TagNumber(9)
  $core.bool hasEnds() => $_has(8);
  @$pb.TagNumber(9)
  void clearEnds() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get reason => $_getSZ(9);
  @$pb.TagNumber(10)
  set reason($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasReason() => $_has(9);
  @$pb.TagNumber(10)
  void clearReason() => $_clearField(10);
}

class WaiversApprove extends $pb.GeneratedMessage {
  factory WaiversApprove({
    $core.List<$core.int>? id,
  }) {
    final result = WaiversApprove._();
    if (id != null) result.id = id;
    return result;
  }

  WaiversApprove._();

  factory WaiversApprove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversApprove()..mergeFromBuffer(data, registry);
  factory WaiversApprove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversApprove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WaiversApprove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: WaiversApprove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversApprove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversApprove copyWith(void Function(WaiversApprove) updates) =>
      super.copyWith((message) => updates(message as WaiversApprove))
          as WaiversApprove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WaiversApprove() / WaiversApprove.new instead')
  static WaiversApprove create() => WaiversApprove._();
  static $pb.GeneratedMessage $_createMessage() => WaiversApprove._();
  @$core.override
  WaiversApprove createEmptyInstance() => WaiversApprove._();
  @$core.pragma('dart2js:noInline')
  static WaiversApprove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WaiversApprove>(
          WaiversApprove.$_createMessage);
  static WaiversApprove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class WaiversEnd extends $pb.GeneratedMessage {
  factory WaiversEnd({
    $core.List<$core.int>? id,
  }) {
    final result = WaiversEnd._();
    if (id != null) result.id = id;
    return result;
  }

  WaiversEnd._();

  factory WaiversEnd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversEnd()..mergeFromBuffer(data, registry);
  factory WaiversEnd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversEnd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WaiversEnd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: WaiversEnd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversEnd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversEnd copyWith(void Function(WaiversEnd) updates) =>
      super.copyWith((message) => updates(message as WaiversEnd)) as WaiversEnd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WaiversEnd() / WaiversEnd.new instead')
  static WaiversEnd create() => WaiversEnd._();
  static $pb.GeneratedMessage $_createMessage() => WaiversEnd._();
  @$core.override
  WaiversEnd createEmptyInstance() => WaiversEnd._();
  @$core.pragma('dart2js:noInline')
  static WaiversEnd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<WaiversEnd>(WaiversEnd.$_createMessage);
  static WaiversEnd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class WaiversDelete extends $pb.GeneratedMessage {
  factory WaiversDelete({
    $core.List<$core.int>? id,
  }) {
    final result = WaiversDelete._();
    if (id != null) result.id = id;
    return result;
  }

  WaiversDelete._();

  factory WaiversDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversDelete()..mergeFromBuffer(data, registry);
  factory WaiversDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WaiversDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WaiversDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: WaiversDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WaiversDelete copyWith(void Function(WaiversDelete) updates) =>
      super.copyWith((message) => updates(message as WaiversDelete))
          as WaiversDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WaiversDelete() / WaiversDelete.new instead')
  static WaiversDelete create() => WaiversDelete._();
  static $pb.GeneratedMessage $_createMessage() => WaiversDelete._();
  @$core.override
  WaiversDelete createEmptyInstance() => WaiversDelete._();
  @$core.pragma('dart2js:noInline')
  static WaiversDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WaiversDelete>(
          WaiversDelete.$_createMessage);
  static WaiversDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PaymentsCash extends $pb.GeneratedMessage {
  factory PaymentsCash({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $fixnum.Int64? amount,
    $core.String? payer,
    $fixnum.Int64? paid,
    $core.List<$core.int>? invoice,
  }) {
    final result = PaymentsCash._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (amount != null) result.amount = amount;
    if (payer != null) result.payer = payer;
    if (paid != null) result.paid = paid;
    if (invoice != null) result.invoice = invoice;
    return result;
  }

  PaymentsCash._();

  factory PaymentsCash.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsCash()..mergeFromBuffer(data, registry);
  factory PaymentsCash.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsCash()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PaymentsCash',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PaymentsCash.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'payer')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'paid', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'invoice', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsCash clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsCash copyWith(void Function(PaymentsCash) updates) =>
      super.copyWith((message) => updates(message as PaymentsCash))
          as PaymentsCash;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PaymentsCash() / PaymentsCash.new instead')
  static PaymentsCash create() => PaymentsCash._();
  static $pb.GeneratedMessage $_createMessage() => PaymentsCash._();
  @$core.override
  PaymentsCash createEmptyInstance() => PaymentsCash._();
  @$core.pragma('dart2js:noInline')
  static PaymentsCash getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PaymentsCash>(
          PaymentsCash.$_createMessage);
  static PaymentsCash? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get amount => $_getI64(2);
  @$pb.TagNumber(3)
  set amount($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAmount() => $_has(2);
  @$pb.TagNumber(3)
  void clearAmount() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get payer => $_getSZ(3);
  @$pb.TagNumber(4)
  set payer($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPayer() => $_has(3);
  @$pb.TagNumber(4)
  void clearPayer() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get paid => $_getI64(4);
  @$pb.TagNumber(5)
  set paid($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPaid() => $_has(4);
  @$pb.TagNumber(5)
  void clearPaid() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get invoice => $_getN(5);
  @$pb.TagNumber(6)
  set invoice($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasInvoice() => $_has(5);
  @$pb.TagNumber(6)
  void clearInvoice() => $_clearField(6);
}

class PaymentsBank extends $pb.GeneratedMessage {
  factory PaymentsBank({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $fixnum.Int64? amount,
    $core.String? payer,
    $fixnum.Int64? paid,
    $core.List<$core.int>? invoice,
    $fixnum.Int64? method,
    $core.String? reference,
  }) {
    final result = PaymentsBank._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (amount != null) result.amount = amount;
    if (payer != null) result.payer = payer;
    if (paid != null) result.paid = paid;
    if (invoice != null) result.invoice = invoice;
    if (method != null) result.method = method;
    if (reference != null) result.reference = reference;
    return result;
  }

  PaymentsBank._();

  factory PaymentsBank.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsBank()..mergeFromBuffer(data, registry);
  factory PaymentsBank.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsBank()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PaymentsBank',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PaymentsBank.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'payer')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'paid', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'invoice', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'method', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(8, _omitFieldNames ? '' : 'reference')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsBank clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsBank copyWith(void Function(PaymentsBank) updates) =>
      super.copyWith((message) => updates(message as PaymentsBank))
          as PaymentsBank;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PaymentsBank() / PaymentsBank.new instead')
  static PaymentsBank create() => PaymentsBank._();
  static $pb.GeneratedMessage $_createMessage() => PaymentsBank._();
  @$core.override
  PaymentsBank createEmptyInstance() => PaymentsBank._();
  @$core.pragma('dart2js:noInline')
  static PaymentsBank getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PaymentsBank>(
          PaymentsBank.$_createMessage);
  static PaymentsBank? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get amount => $_getI64(2);
  @$pb.TagNumber(3)
  set amount($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAmount() => $_has(2);
  @$pb.TagNumber(3)
  void clearAmount() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get payer => $_getSZ(3);
  @$pb.TagNumber(4)
  set payer($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPayer() => $_has(3);
  @$pb.TagNumber(4)
  void clearPayer() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get paid => $_getI64(4);
  @$pb.TagNumber(5)
  set paid($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPaid() => $_has(4);
  @$pb.TagNumber(5)
  void clearPaid() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get invoice => $_getN(5);
  @$pb.TagNumber(6)
  set invoice($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasInvoice() => $_has(5);
  @$pb.TagNumber(6)
  void clearInvoice() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get method => $_getI64(6);
  @$pb.TagNumber(7)
  set method($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMethod() => $_has(6);
  @$pb.TagNumber(7)
  void clearMethod() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get reference => $_getSZ(7);
  @$pb.TagNumber(8)
  set reference($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasReference() => $_has(7);
  @$pb.TagNumber(8)
  void clearReference() => $_clearField(8);
}

class PaymentsApply extends $pb.GeneratedMessage {
  factory PaymentsApply({
    $core.List<$core.int>? id,
    $core.List<$core.int>? invoice,
  }) {
    final result = PaymentsApply._();
    if (id != null) result.id = id;
    if (invoice != null) result.invoice = invoice;
    return result;
  }

  PaymentsApply._();

  factory PaymentsApply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsApply()..mergeFromBuffer(data, registry);
  factory PaymentsApply.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsApply()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PaymentsApply',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PaymentsApply.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'invoice', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsApply clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsApply copyWith(void Function(PaymentsApply) updates) =>
      super.copyWith((message) => updates(message as PaymentsApply))
          as PaymentsApply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PaymentsApply() / PaymentsApply.new instead')
  static PaymentsApply create() => PaymentsApply._();
  static $pb.GeneratedMessage $_createMessage() => PaymentsApply._();
  @$core.override
  PaymentsApply createEmptyInstance() => PaymentsApply._();
  @$core.pragma('dart2js:noInline')
  static PaymentsApply getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PaymentsApply>(
          PaymentsApply.$_createMessage);
  static PaymentsApply? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get invoice => $_getN(1);
  @$pb.TagNumber(2)
  set invoice($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInvoice() => $_has(1);
  @$pb.TagNumber(2)
  void clearInvoice() => $_clearField(2);
}

class PaymentsReverse extends $pb.GeneratedMessage {
  factory PaymentsReverse({
    $core.List<$core.int>? id,
  }) {
    final result = PaymentsReverse._();
    if (id != null) result.id = id;
    return result;
  }

  PaymentsReverse._();

  factory PaymentsReverse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsReverse()..mergeFromBuffer(data, registry);
  factory PaymentsReverse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaymentsReverse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PaymentsReverse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PaymentsReverse.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsReverse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaymentsReverse copyWith(void Function(PaymentsReverse) updates) =>
      super.copyWith((message) => updates(message as PaymentsReverse))
          as PaymentsReverse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PaymentsReverse() / PaymentsReverse.new instead')
  static PaymentsReverse create() => PaymentsReverse._();
  static $pb.GeneratedMessage $_createMessage() => PaymentsReverse._();
  @$core.override
  PaymentsReverse createEmptyInstance() => PaymentsReverse._();
  @$core.pragma('dart2js:noInline')
  static PaymentsReverse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PaymentsReverse>(
          PaymentsReverse.$_createMessage);
  static PaymentsReverse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class RequestsPush extends $pb.GeneratedMessage {
  factory RequestsPush({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $core.List<$core.int>? invoice,
    $core.String? phone,
    $fixnum.Int64? amount,
  }) {
    final result = RequestsPush._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (invoice != null) result.invoice = invoice;
    if (phone != null) result.phone = phone;
    if (amount != null) result.amount = amount;
    return result;
  }

  RequestsPush._();

  factory RequestsPush.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RequestsPush()..mergeFromBuffer(data, registry);
  factory RequestsPush.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RequestsPush()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RequestsPush',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RequestsPush.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'invoice', $pb.PbFieldType.OY)
    ..aOS(4, _omitFieldNames ? '' : 'phone')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RequestsPush clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RequestsPush copyWith(void Function(RequestsPush) updates) =>
      super.copyWith((message) => updates(message as RequestsPush))
          as RequestsPush;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RequestsPush() / RequestsPush.new instead')
  static RequestsPush create() => RequestsPush._();
  static $pb.GeneratedMessage $_createMessage() => RequestsPush._();
  @$core.override
  RequestsPush createEmptyInstance() => RequestsPush._();
  @$core.pragma('dart2js:noInline')
  static RequestsPush getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RequestsPush>(
          RequestsPush.$_createMessage);
  static RequestsPush? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get invoice => $_getN(2);
  @$pb.TagNumber(3)
  set invoice($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInvoice() => $_has(2);
  @$pb.TagNumber(3)
  void clearInvoice() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get phone => $_getSZ(3);
  @$pb.TagNumber(4)
  set phone($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPhone() => $_has(3);
  @$pb.TagNumber(4)
  void clearPhone() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get amount => $_getI64(4);
  @$pb.TagNumber(5)
  set amount($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAmount() => $_has(4);
  @$pb.TagNumber(5)
  void clearAmount() => $_clearField(5);
}

class RequestsCancel extends $pb.GeneratedMessage {
  factory RequestsCancel({
    $core.List<$core.int>? id,
  }) {
    final result = RequestsCancel._();
    if (id != null) result.id = id;
    return result;
  }

  RequestsCancel._();

  factory RequestsCancel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RequestsCancel()..mergeFromBuffer(data, registry);
  factory RequestsCancel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RequestsCancel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RequestsCancel',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RequestsCancel.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RequestsCancel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RequestsCancel copyWith(void Function(RequestsCancel) updates) =>
      super.copyWith((message) => updates(message as RequestsCancel))
          as RequestsCancel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RequestsCancel() / RequestsCancel.new instead')
  static RequestsCancel create() => RequestsCancel._();
  static $pb.GeneratedMessage $_createMessage() => RequestsCancel._();
  @$core.override
  RequestsCancel createEmptyInstance() => RequestsCancel._();
  @$core.pragma('dart2js:noInline')
  static RequestsCancel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RequestsCancel>(
          RequestsCancel.$_createMessage);
  static RequestsCancel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class IncidentsReport extends $pb.GeneratedMessage {
  factory IncidentsReport({
    $core.List<$core.int>? event,
    $fixnum.Int64? kind,
    $core.String? description,
    $core.Iterable<$core.List<$core.int>>? ids,
    $core.Iterable<$core.List<$core.int>>? students,
  }) {
    final result = IncidentsReport._();
    if (event != null) result.event = event;
    if (kind != null) result.kind = kind;
    if (description != null) result.description = description;
    if (ids != null) result.ids.addAll(ids);
    if (students != null) result.students.addAll(students);
    return result;
  }

  IncidentsReport._();

  factory IncidentsReport.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsReport()..mergeFromBuffer(data, registry);
  factory IncidentsReport.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsReport()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IncidentsReport',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IncidentsReport.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'event', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..p<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.PY)
    ..p<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'students', $pb.PbFieldType.PY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsReport clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsReport copyWith(void Function(IncidentsReport) updates) =>
      super.copyWith((message) => updates(message as IncidentsReport))
          as IncidentsReport;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IncidentsReport() / IncidentsReport.new instead')
  static IncidentsReport create() => IncidentsReport._();
  static $pb.GeneratedMessage $_createMessage() => IncidentsReport._();
  @$core.override
  IncidentsReport createEmptyInstance() => IncidentsReport._();
  @$core.pragma('dart2js:noInline')
  static IncidentsReport getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IncidentsReport>(
          IncidentsReport.$_createMessage);
  static IncidentsReport? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get event => $_getN(0);
  @$pb.TagNumber(1)
  set event($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEvent() => $_has(0);
  @$pb.TagNumber(1)
  void clearEvent() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.List<$core.int>> get ids => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbList<$core.List<$core.int>> get students => $_getList(4);
}

class IncidentsEdit extends $pb.GeneratedMessage {
  factory IncidentsEdit({
    $core.List<$core.int>? id,
    $fixnum.Int64? kind,
    $core.String? description,
    $core.Iterable<$fixnum.Int64>? clear_4,
  }) {
    final result = IncidentsEdit._();
    if (id != null) result.id = id;
    if (kind != null) result.kind = kind;
    if (description != null) result.description = description;
    if (clear_4 != null) result.clear_4.addAll(clear_4);
    return result;
  }

  IncidentsEdit._();

  factory IncidentsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsEdit()..mergeFromBuffer(data, registry);
  factory IncidentsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IncidentsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IncidentsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsEdit copyWith(void Function(IncidentsEdit) updates) =>
      super.copyWith((message) => updates(message as IncidentsEdit))
          as IncidentsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IncidentsEdit() / IncidentsEdit.new instead')
  static IncidentsEdit create() => IncidentsEdit._();
  static $pb.GeneratedMessage $_createMessage() => IncidentsEdit._();
  @$core.override
  IncidentsEdit createEmptyInstance() => IncidentsEdit._();
  @$core.pragma('dart2js:noInline')
  static IncidentsEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IncidentsEdit>(
          IncidentsEdit.$_createMessage);
  static IncidentsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get clear_4 => $_getList(3);
}

class IncidentsDecide extends $pb.GeneratedMessage {
  factory IncidentsDecide({
    $core.List<$core.int>? id,
    $fixnum.Int64? action,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
  }) {
    final result = IncidentsDecide._();
    if (id != null) result.id = id;
    if (action != null) result.action = action;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    return result;
  }

  IncidentsDecide._();

  factory IncidentsDecide.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsDecide()..mergeFromBuffer(data, registry);
  factory IncidentsDecide.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsDecide()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IncidentsDecide',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IncidentsDecide.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'action', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsDecide clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsDecide copyWith(void Function(IncidentsDecide) updates) =>
      super.copyWith((message) => updates(message as IncidentsDecide))
          as IncidentsDecide;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IncidentsDecide() / IncidentsDecide.new instead')
  static IncidentsDecide create() => IncidentsDecide._();
  static $pb.GeneratedMessage $_createMessage() => IncidentsDecide._();
  @$core.override
  IncidentsDecide createEmptyInstance() => IncidentsDecide._();
  @$core.pragma('dart2js:noInline')
  static IncidentsDecide getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IncidentsDecide>(
          IncidentsDecide.$_createMessage);
  static IncidentsDecide? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get action => $_getI64(1);
  @$pb.TagNumber(2)
  set action($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAction() => $_has(1);
  @$pb.TagNumber(2)
  void clearAction() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get starts => $_getI64(2);
  @$pb.TagNumber(3)
  set starts($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStarts() => $_has(2);
  @$pb.TagNumber(3)
  void clearStarts() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ends => $_getI64(3);
  @$pb.TagNumber(4)
  set ends($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnds() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnds() => $_clearField(4);
}

class IncidentsNotify extends $pb.GeneratedMessage {
  factory IncidentsNotify({
    $core.List<$core.int>? id,
  }) {
    final result = IncidentsNotify._();
    if (id != null) result.id = id;
    return result;
  }

  IncidentsNotify._();

  factory IncidentsNotify.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsNotify()..mergeFromBuffer(data, registry);
  factory IncidentsNotify.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsNotify()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IncidentsNotify',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IncidentsNotify.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsNotify clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsNotify copyWith(void Function(IncidentsNotify) updates) =>
      super.copyWith((message) => updates(message as IncidentsNotify))
          as IncidentsNotify;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IncidentsNotify() / IncidentsNotify.new instead')
  static IncidentsNotify create() => IncidentsNotify._();
  static $pb.GeneratedMessage $_createMessage() => IncidentsNotify._();
  @$core.override
  IncidentsNotify createEmptyInstance() => IncidentsNotify._();
  @$core.pragma('dart2js:noInline')
  static IncidentsNotify getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IncidentsNotify>(
          IncidentsNotify.$_createMessage);
  static IncidentsNotify? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class IncidentsClose extends $pb.GeneratedMessage {
  factory IncidentsClose({
    $core.List<$core.int>? id,
  }) {
    final result = IncidentsClose._();
    if (id != null) result.id = id;
    return result;
  }

  IncidentsClose._();

  factory IncidentsClose.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsClose()..mergeFromBuffer(data, registry);
  factory IncidentsClose.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IncidentsClose()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IncidentsClose',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: IncidentsClose.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsClose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IncidentsClose copyWith(void Function(IncidentsClose) updates) =>
      super.copyWith((message) => updates(message as IncidentsClose))
          as IncidentsClose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IncidentsClose() / IncidentsClose.new instead')
  static IncidentsClose create() => IncidentsClose._();
  static $pb.GeneratedMessage $_createMessage() => IncidentsClose._();
  @$core.override
  IncidentsClose createEmptyInstance() => IncidentsClose._();
  @$core.pragma('dart2js:noInline')
  static IncidentsClose getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IncidentsClose>(
          IncidentsClose.$_createMessage);
  static IncidentsClose? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ConditionsAdd extends $pb.GeneratedMessage {
  factory ConditionsAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $fixnum.Int64? kind,
    $core.String? name,
    $fixnum.Int64? severity,
    $core.String? notes,
  }) {
    final result = ConditionsAdd._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (kind != null) result.kind = kind;
    if (name != null) result.name = name;
    if (severity != null) result.severity = severity;
    if (notes != null) result.notes = notes;
    return result;
  }

  ConditionsAdd._();

  factory ConditionsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConditionsAdd()..mergeFromBuffer(data, registry);
  factory ConditionsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConditionsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConditionsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ConditionsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'severity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'notes')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConditionsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConditionsAdd copyWith(void Function(ConditionsAdd) updates) =>
      super.copyWith((message) => updates(message as ConditionsAdd))
          as ConditionsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConditionsAdd() / ConditionsAdd.new instead')
  static ConditionsAdd create() => ConditionsAdd._();
  static $pb.GeneratedMessage $_createMessage() => ConditionsAdd._();
  @$core.override
  ConditionsAdd createEmptyInstance() => ConditionsAdd._();
  @$core.pragma('dart2js:noInline')
  static ConditionsAdd getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConditionsAdd>(
          ConditionsAdd.$_createMessage);
  static ConditionsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get name => $_getSZ(3);
  @$pb.TagNumber(4)
  set name($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasName() => $_has(3);
  @$pb.TagNumber(4)
  void clearName() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get severity => $_getI64(4);
  @$pb.TagNumber(5)
  set severity($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSeverity() => $_has(4);
  @$pb.TagNumber(5)
  void clearSeverity() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get notes => $_getSZ(5);
  @$pb.TagNumber(6)
  set notes($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNotes() => $_has(5);
  @$pb.TagNumber(6)
  void clearNotes() => $_clearField(6);
}

class ConditionsEdit extends $pb.GeneratedMessage {
  factory ConditionsEdit({
    $core.List<$core.int>? id,
    $fixnum.Int64? kind,
    $core.String? name,
    $fixnum.Int64? severity,
    $core.String? notes,
    $core.Iterable<$fixnum.Int64>? clear_6,
  }) {
    final result = ConditionsEdit._();
    if (id != null) result.id = id;
    if (kind != null) result.kind = kind;
    if (name != null) result.name = name;
    if (severity != null) result.severity = severity;
    if (notes != null) result.notes = notes;
    if (clear_6 != null) result.clear_6.addAll(clear_6);
    return result;
  }

  ConditionsEdit._();

  factory ConditionsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConditionsEdit()..mergeFromBuffer(data, registry);
  factory ConditionsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConditionsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConditionsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ConditionsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'severity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(5, _omitFieldNames ? '' : 'notes')
    ..p<$fixnum.Int64>(6, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConditionsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConditionsEdit copyWith(void Function(ConditionsEdit) updates) =>
      super.copyWith((message) => updates(message as ConditionsEdit))
          as ConditionsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConditionsEdit() / ConditionsEdit.new instead')
  static ConditionsEdit create() => ConditionsEdit._();
  static $pb.GeneratedMessage $_createMessage() => ConditionsEdit._();
  @$core.override
  ConditionsEdit createEmptyInstance() => ConditionsEdit._();
  @$core.pragma('dart2js:noInline')
  static ConditionsEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConditionsEdit>(
          ConditionsEdit.$_createMessage);
  static ConditionsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get severity => $_getI64(3);
  @$pb.TagNumber(4)
  set severity($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSeverity() => $_has(3);
  @$pb.TagNumber(4)
  void clearSeverity() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get notes => $_getSZ(4);
  @$pb.TagNumber(5)
  set notes($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNotes() => $_has(4);
  @$pb.TagNumber(5)
  void clearNotes() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<$fixnum.Int64> get clear_6 => $_getList(5);
}

class ConditionsRemove extends $pb.GeneratedMessage {
  factory ConditionsRemove({
    $core.List<$core.int>? id,
  }) {
    final result = ConditionsRemove._();
    if (id != null) result.id = id;
    return result;
  }

  ConditionsRemove._();

  factory ConditionsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConditionsRemove()..mergeFromBuffer(data, registry);
  factory ConditionsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConditionsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConditionsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ConditionsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConditionsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConditionsRemove copyWith(void Function(ConditionsRemove) updates) =>
      super.copyWith((message) => updates(message as ConditionsRemove))
          as ConditionsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConditionsRemove() / ConditionsRemove.new instead')
  static ConditionsRemove create() => ConditionsRemove._();
  static $pb.GeneratedMessage $_createMessage() => ConditionsRemove._();
  @$core.override
  ConditionsRemove createEmptyInstance() => ConditionsRemove._();
  @$core.pragma('dart2js:noInline')
  static ConditionsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConditionsRemove>(
          ConditionsRemove.$_createMessage);
  static ConditionsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class VisitsLog extends $pb.GeneratedMessage {
  factory VisitsLog({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $core.String? complaint,
    $core.String? treatment,
    $fixnum.Int64? outcome,
    $fixnum.Int64? time,
  }) {
    final result = VisitsLog._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (complaint != null) result.complaint = complaint;
    if (treatment != null) result.treatment = treatment;
    if (outcome != null) result.outcome = outcome;
    if (time != null) result.time = time;
    return result;
  }

  VisitsLog._();

  factory VisitsLog.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisitsLog()..mergeFromBuffer(data, registry);
  factory VisitsLog.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisitsLog()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VisitsLog',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: VisitsLog.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'complaint')
    ..aOS(4, _omitFieldNames ? '' : 'treatment')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'outcome', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'time', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisitsLog clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisitsLog copyWith(void Function(VisitsLog) updates) =>
      super.copyWith((message) => updates(message as VisitsLog)) as VisitsLog;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use VisitsLog() / VisitsLog.new instead')
  static VisitsLog create() => VisitsLog._();
  static $pb.GeneratedMessage $_createMessage() => VisitsLog._();
  @$core.override
  VisitsLog createEmptyInstance() => VisitsLog._();
  @$core.pragma('dart2js:noInline')
  static VisitsLog getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VisitsLog>(VisitsLog.$_createMessage);
  static VisitsLog? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get complaint => $_getSZ(2);
  @$pb.TagNumber(3)
  set complaint($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasComplaint() => $_has(2);
  @$pb.TagNumber(3)
  void clearComplaint() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get treatment => $_getSZ(3);
  @$pb.TagNumber(4)
  set treatment($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTreatment() => $_has(3);
  @$pb.TagNumber(4)
  void clearTreatment() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get outcome => $_getI64(4);
  @$pb.TagNumber(5)
  set outcome($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOutcome() => $_has(4);
  @$pb.TagNumber(5)
  void clearOutcome() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get time => $_getI64(5);
  @$pb.TagNumber(6)
  set time($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTime() => $_has(5);
  @$pb.TagNumber(6)
  void clearTime() => $_clearField(6);
}

class VisitsEdit extends $pb.GeneratedMessage {
  factory VisitsEdit({
    $core.List<$core.int>? id,
    $core.String? complaint,
    $core.String? treatment,
    $fixnum.Int64? outcome,
    $core.Iterable<$fixnum.Int64>? clear_5,
  }) {
    final result = VisitsEdit._();
    if (id != null) result.id = id;
    if (complaint != null) result.complaint = complaint;
    if (treatment != null) result.treatment = treatment;
    if (outcome != null) result.outcome = outcome;
    if (clear_5 != null) result.clear_5.addAll(clear_5);
    return result;
  }

  VisitsEdit._();

  factory VisitsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisitsEdit()..mergeFromBuffer(data, registry);
  factory VisitsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisitsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VisitsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: VisitsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'complaint')
    ..aOS(3, _omitFieldNames ? '' : 'treatment')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'outcome', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..p<$fixnum.Int64>(5, _omitFieldNames ? '' : 'clear', $pb.PbFieldType.KS6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisitsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisitsEdit copyWith(void Function(VisitsEdit) updates) =>
      super.copyWith((message) => updates(message as VisitsEdit)) as VisitsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use VisitsEdit() / VisitsEdit.new instead')
  static VisitsEdit create() => VisitsEdit._();
  static $pb.GeneratedMessage $_createMessage() => VisitsEdit._();
  @$core.override
  VisitsEdit createEmptyInstance() => VisitsEdit._();
  @$core.pragma('dart2js:noInline')
  static VisitsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VisitsEdit>(VisitsEdit.$_createMessage);
  static VisitsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get complaint => $_getSZ(1);
  @$pb.TagNumber(2)
  set complaint($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasComplaint() => $_has(1);
  @$pb.TagNumber(2)
  void clearComplaint() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get treatment => $_getSZ(2);
  @$pb.TagNumber(3)
  set treatment($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTreatment() => $_has(2);
  @$pb.TagNumber(3)
  void clearTreatment() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get outcome => $_getI64(3);
  @$pb.TagNumber(4)
  set outcome($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOutcome() => $_has(3);
  @$pb.TagNumber(4)
  void clearOutcome() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbList<$fixnum.Int64> get clear_5 => $_getList(4);
}

class VisitsHome extends $pb.GeneratedMessage {
  factory VisitsHome({
    $core.List<$core.int>? id,
  }) {
    final result = VisitsHome._();
    if (id != null) result.id = id;
    return result;
  }

  VisitsHome._();

  factory VisitsHome.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisitsHome()..mergeFromBuffer(data, registry);
  factory VisitsHome.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      VisitsHome()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VisitsHome',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: VisitsHome.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisitsHome clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VisitsHome copyWith(void Function(VisitsHome) updates) =>
      super.copyWith((message) => updates(message as VisitsHome)) as VisitsHome;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use VisitsHome() / VisitsHome.new instead')
  static VisitsHome create() => VisitsHome._();
  static $pb.GeneratedMessage $_createMessage() => VisitsHome._();
  @$core.override
  VisitsHome createEmptyInstance() => VisitsHome._();
  @$core.pragma('dart2js:noInline')
  static VisitsHome getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VisitsHome>(VisitsHome.$_createMessage);
  static VisitsHome? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NoticesDraft_TargetsItem extends $pb.GeneratedMessage {
  factory NoticesDraft_TargetsItem({
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
  }) {
    final result = NoticesDraft_TargetsItem._();
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    return result;
  }

  NoticesDraft_TargetsItem._();

  factory NoticesDraft_TargetsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesDraft_TargetsItem()..mergeFromBuffer(data, registry);
  factory NoticesDraft_TargetsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesDraft_TargetsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesDraft.TargetsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesDraft_TargetsItem.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesDraft_TargetsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesDraft_TargetsItem copyWith(
          void Function(NoticesDraft_TargetsItem) updates) =>
      super.copyWith((message) => updates(message as NoticesDraft_TargetsItem))
          as NoticesDraft_TargetsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use NoticesDraft_TargetsItem() / NoticesDraft_TargetsItem.new instead')
  static NoticesDraft_TargetsItem create() => NoticesDraft_TargetsItem._();
  static $pb.GeneratedMessage $_createMessage() => NoticesDraft_TargetsItem._();
  @$core.override
  NoticesDraft_TargetsItem createEmptyInstance() =>
      NoticesDraft_TargetsItem._();
  @$core.pragma('dart2js:noInline')
  static NoticesDraft_TargetsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NoticesDraft_TargetsItem>(
          NoticesDraft_TargetsItem.$_createMessage);
  static NoticesDraft_TargetsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get scope => $_getI64(0);
  @$pb.TagNumber(1)
  set scope($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasScope() => $_has(0);
  @$pb.TagNumber(1)
  void clearScope() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get object => $_getN(1);
  @$pb.TagNumber(2)
  set object($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasObject() => $_has(1);
  @$pb.TagNumber(2)
  void clearObject() => $_clearField(2);
}

class NoticesDraft extends $pb.GeneratedMessage {
  factory NoticesDraft({
    $core.List<$core.int>? id,
    $core.String? title,
    $core.String? body,
    $fixnum.Int64? audience,
    $fixnum.Int64? expires,
    $core.Iterable<NoticesDraft_TargetsItem>? targets,
  }) {
    final result = NoticesDraft._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (body != null) result.body = body;
    if (audience != null) result.audience = audience;
    if (expires != null) result.expires = expires;
    if (targets != null) result.targets.addAll(targets);
    return result;
  }

  NoticesDraft._();

  factory NoticesDraft.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesDraft()..mergeFromBuffer(data, registry);
  factory NoticesDraft.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesDraft()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesDraft',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesDraft.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'body')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'audience', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'expires', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..pPM<NoticesDraft_TargetsItem>(6, _omitFieldNames ? '' : 'targets',
        subBuilder: NoticesDraft_TargetsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesDraft clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesDraft copyWith(void Function(NoticesDraft) updates) =>
      super.copyWith((message) => updates(message as NoticesDraft))
          as NoticesDraft;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesDraft() / NoticesDraft.new instead')
  static NoticesDraft create() => NoticesDraft._();
  static $pb.GeneratedMessage $_createMessage() => NoticesDraft._();
  @$core.override
  NoticesDraft createEmptyInstance() => NoticesDraft._();
  @$core.pragma('dart2js:noInline')
  static NoticesDraft getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NoticesDraft>(
          NoticesDraft.$_createMessage);
  static NoticesDraft? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get body => $_getSZ(2);
  @$pb.TagNumber(3)
  set body($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBody() => $_has(2);
  @$pb.TagNumber(3)
  void clearBody() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get audience => $_getI64(3);
  @$pb.TagNumber(4)
  set audience($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAudience() => $_has(3);
  @$pb.TagNumber(4)
  void clearAudience() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get expires => $_getI64(4);
  @$pb.TagNumber(5)
  set expires($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpires() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpires() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<NoticesDraft_TargetsItem> get targets => $_getList(5);
}

class NoticesEdit_TargetsItem extends $pb.GeneratedMessage {
  factory NoticesEdit_TargetsItem({
    $fixnum.Int64? scope,
    $core.List<$core.int>? object,
  }) {
    final result = NoticesEdit_TargetsItem._();
    if (scope != null) result.scope = scope;
    if (object != null) result.object = object;
    return result;
  }

  NoticesEdit_TargetsItem._();

  factory NoticesEdit_TargetsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesEdit_TargetsItem()..mergeFromBuffer(data, registry);
  factory NoticesEdit_TargetsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesEdit_TargetsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesEdit.TargetsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesEdit_TargetsItem.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'scope', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'object', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesEdit_TargetsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesEdit_TargetsItem copyWith(
          void Function(NoticesEdit_TargetsItem) updates) =>
      super.copyWith((message) => updates(message as NoticesEdit_TargetsItem))
          as NoticesEdit_TargetsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use NoticesEdit_TargetsItem() / NoticesEdit_TargetsItem.new instead')
  static NoticesEdit_TargetsItem create() => NoticesEdit_TargetsItem._();
  static $pb.GeneratedMessage $_createMessage() => NoticesEdit_TargetsItem._();
  @$core.override
  NoticesEdit_TargetsItem createEmptyInstance() => NoticesEdit_TargetsItem._();
  @$core.pragma('dart2js:noInline')
  static NoticesEdit_TargetsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NoticesEdit_TargetsItem>(
          NoticesEdit_TargetsItem.$_createMessage);
  static NoticesEdit_TargetsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get scope => $_getI64(0);
  @$pb.TagNumber(1)
  set scope($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasScope() => $_has(0);
  @$pb.TagNumber(1)
  void clearScope() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get object => $_getN(1);
  @$pb.TagNumber(2)
  set object($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasObject() => $_has(1);
  @$pb.TagNumber(2)
  void clearObject() => $_clearField(2);
}

class NoticesEdit extends $pb.GeneratedMessage {
  factory NoticesEdit({
    $core.List<$core.int>? id,
    $core.String? title,
    $core.String? body,
    $fixnum.Int64? audience,
    $fixnum.Int64? expires,
    $core.bool? retarget,
    $core.Iterable<NoticesEdit_TargetsItem>? targets,
  }) {
    final result = NoticesEdit._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (body != null) result.body = body;
    if (audience != null) result.audience = audience;
    if (expires != null) result.expires = expires;
    if (retarget != null) result.retarget = retarget;
    if (targets != null) result.targets.addAll(targets);
    return result;
  }

  NoticesEdit._();

  factory NoticesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesEdit()..mergeFromBuffer(data, registry);
  factory NoticesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'body')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'audience', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'expires', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(6, _omitFieldNames ? '' : 'retarget')
    ..pPM<NoticesEdit_TargetsItem>(7, _omitFieldNames ? '' : 'targets',
        subBuilder: NoticesEdit_TargetsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesEdit copyWith(void Function(NoticesEdit) updates) =>
      super.copyWith((message) => updates(message as NoticesEdit))
          as NoticesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesEdit() / NoticesEdit.new instead')
  static NoticesEdit create() => NoticesEdit._();
  static $pb.GeneratedMessage $_createMessage() => NoticesEdit._();
  @$core.override
  NoticesEdit createEmptyInstance() => NoticesEdit._();
  @$core.pragma('dart2js:noInline')
  static NoticesEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NoticesEdit>(
          NoticesEdit.$_createMessage);
  static NoticesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get body => $_getSZ(2);
  @$pb.TagNumber(3)
  set body($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBody() => $_has(2);
  @$pb.TagNumber(3)
  void clearBody() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get audience => $_getI64(3);
  @$pb.TagNumber(4)
  set audience($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAudience() => $_has(3);
  @$pb.TagNumber(4)
  void clearAudience() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get expires => $_getI64(4);
  @$pb.TagNumber(5)
  set expires($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpires() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpires() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get retarget => $_getBF(5);
  @$pb.TagNumber(6)
  set retarget($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRetarget() => $_has(5);
  @$pb.TagNumber(6)
  void clearRetarget() => $_clearField(6);

  @$pb.TagNumber(7)
  $pb.PbList<NoticesEdit_TargetsItem> get targets => $_getList(6);
}

class NoticesPublish extends $pb.GeneratedMessage {
  factory NoticesPublish({
    $core.List<$core.int>? id,
  }) {
    final result = NoticesPublish._();
    if (id != null) result.id = id;
    return result;
  }

  NoticesPublish._();

  factory NoticesPublish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesPublish()..mergeFromBuffer(data, registry);
  factory NoticesPublish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesPublish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesPublish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesPublish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesPublish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesPublish copyWith(void Function(NoticesPublish) updates) =>
      super.copyWith((message) => updates(message as NoticesPublish))
          as NoticesPublish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesPublish() / NoticesPublish.new instead')
  static NoticesPublish create() => NoticesPublish._();
  static $pb.GeneratedMessage $_createMessage() => NoticesPublish._();
  @$core.override
  NoticesPublish createEmptyInstance() => NoticesPublish._();
  @$core.pragma('dart2js:noInline')
  static NoticesPublish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NoticesPublish>(
          NoticesPublish.$_createMessage);
  static NoticesPublish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NoticesPin extends $pb.GeneratedMessage {
  factory NoticesPin({
    $core.List<$core.int>? id,
    $core.bool? pinned,
  }) {
    final result = NoticesPin._();
    if (id != null) result.id = id;
    if (pinned != null) result.pinned = pinned;
    return result;
  }

  NoticesPin._();

  factory NoticesPin.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesPin()..mergeFromBuffer(data, registry);
  factory NoticesPin.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesPin()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesPin',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesPin.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'pinned')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesPin clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesPin copyWith(void Function(NoticesPin) updates) =>
      super.copyWith((message) => updates(message as NoticesPin)) as NoticesPin;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesPin() / NoticesPin.new instead')
  static NoticesPin create() => NoticesPin._();
  static $pb.GeneratedMessage $_createMessage() => NoticesPin._();
  @$core.override
  NoticesPin createEmptyInstance() => NoticesPin._();
  @$core.pragma('dart2js:noInline')
  static NoticesPin getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NoticesPin>(NoticesPin.$_createMessage);
  static NoticesPin? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get pinned => $_getBF(1);
  @$pb.TagNumber(2)
  set pinned($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPinned() => $_has(1);
  @$pb.TagNumber(2)
  void clearPinned() => $_clearField(2);
}

class NoticesWithdraw extends $pb.GeneratedMessage {
  factory NoticesWithdraw({
    $core.List<$core.int>? id,
  }) {
    final result = NoticesWithdraw._();
    if (id != null) result.id = id;
    return result;
  }

  NoticesWithdraw._();

  factory NoticesWithdraw.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesWithdraw()..mergeFromBuffer(data, registry);
  factory NoticesWithdraw.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesWithdraw()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesWithdraw',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesWithdraw.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesWithdraw clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesWithdraw copyWith(void Function(NoticesWithdraw) updates) =>
      super.copyWith((message) => updates(message as NoticesWithdraw))
          as NoticesWithdraw;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesWithdraw() / NoticesWithdraw.new instead')
  static NoticesWithdraw create() => NoticesWithdraw._();
  static $pb.GeneratedMessage $_createMessage() => NoticesWithdraw._();
  @$core.override
  NoticesWithdraw createEmptyInstance() => NoticesWithdraw._();
  @$core.pragma('dart2js:noInline')
  static NoticesWithdraw getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NoticesWithdraw>(
          NoticesWithdraw.$_createMessage);
  static NoticesWithdraw? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NoticesDelete extends $pb.GeneratedMessage {
  factory NoticesDelete({
    $core.List<$core.int>? id,
  }) {
    final result = NoticesDelete._();
    if (id != null) result.id = id;
    return result;
  }

  NoticesDelete._();

  factory NoticesDelete.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesDelete()..mergeFromBuffer(data, registry);
  factory NoticesDelete.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesDelete()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesDelete',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesDelete.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesDelete clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesDelete copyWith(void Function(NoticesDelete) updates) =>
      super.copyWith((message) => updates(message as NoticesDelete))
          as NoticesDelete;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesDelete() / NoticesDelete.new instead')
  static NoticesDelete create() => NoticesDelete._();
  static $pb.GeneratedMessage $_createMessage() => NoticesDelete._();
  @$core.override
  NoticesDelete createEmptyInstance() => NoticesDelete._();
  @$core.pragma('dart2js:noInline')
  static NoticesDelete getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NoticesDelete>(
          NoticesDelete.$_createMessage);
  static NoticesDelete? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NoticesRemind extends $pb.GeneratedMessage {
  factory NoticesRemind({
    $core.List<$core.int>? notice,
  }) {
    final result = NoticesRemind._();
    if (notice != null) result.notice = notice;
    return result;
  }

  NoticesRemind._();

  factory NoticesRemind.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesRemind()..mergeFromBuffer(data, registry);
  factory NoticesRemind.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NoticesRemind()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NoticesRemind',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NoticesRemind.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'notice', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesRemind clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NoticesRemind copyWith(void Function(NoticesRemind) updates) =>
      super.copyWith((message) => updates(message as NoticesRemind))
          as NoticesRemind;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NoticesRemind() / NoticesRemind.new instead')
  static NoticesRemind create() => NoticesRemind._();
  static $pb.GeneratedMessage $_createMessage() => NoticesRemind._();
  @$core.override
  NoticesRemind createEmptyInstance() => NoticesRemind._();
  @$core.pragma('dart2js:noInline')
  static NoticesRemind getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NoticesRemind>(
          NoticesRemind.$_createMessage);
  static NoticesRemind? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get notice => $_getN(0);
  @$pb.TagNumber(1)
  set notice($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNotice() => $_has(0);
  @$pb.TagNumber(1)
  void clearNotice() => $_clearField(1);
}

class ReadsMark extends $pb.GeneratedMessage {
  factory ReadsMark({
    $core.List<$core.int>? notice,
  }) {
    final result = ReadsMark._();
    if (notice != null) result.notice = notice;
    return result;
  }

  ReadsMark._();

  factory ReadsMark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadsMark()..mergeFromBuffer(data, registry);
  factory ReadsMark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReadsMark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReadsMark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ReadsMark.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'notice', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadsMark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReadsMark copyWith(void Function(ReadsMark) updates) =>
      super.copyWith((message) => updates(message as ReadsMark)) as ReadsMark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReadsMark() / ReadsMark.new instead')
  static ReadsMark create() => ReadsMark._();
  static $pb.GeneratedMessage $_createMessage() => ReadsMark._();
  @$core.override
  ReadsMark createEmptyInstance() => ReadsMark._();
  @$core.pragma('dart2js:noInline')
  static ReadsMark getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ReadsMark>(ReadsMark.$_createMessage);
  static ReadsMark? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get notice => $_getN(0);
  @$pb.TagNumber(1)
  set notice($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNotice() => $_has(0);
  @$pb.TagNumber(1)
  void clearNotice() => $_clearField(1);
}

class SettingsDays extends $pb.GeneratedMessage {
  factory SettingsDays({
    $fixnum.Int64? days,
  }) {
    final result = SettingsDays._();
    if (days != null) result.days = days;
    return result;
  }

  SettingsDays._();

  factory SettingsDays.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsDays()..mergeFromBuffer(data, registry);
  factory SettingsDays.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsDays()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsDays',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SettingsDays.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'days', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsDays clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsDays copyWith(void Function(SettingsDays) updates) =>
      super.copyWith((message) => updates(message as SettingsDays))
          as SettingsDays;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsDays() / SettingsDays.new instead')
  static SettingsDays create() => SettingsDays._();
  static $pb.GeneratedMessage $_createMessage() => SettingsDays._();
  @$core.override
  SettingsDays createEmptyInstance() => SettingsDays._();
  @$core.pragma('dart2js:noInline')
  static SettingsDays getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsDays>(
          SettingsDays.$_createMessage);
  static SettingsDays? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get days => $_getI64(0);
  @$pb.TagNumber(1)
  set days($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDays() => $_has(0);
  @$pb.TagNumber(1)
  void clearDays() => $_clearField(1);
}

class SettingsOnline extends $pb.GeneratedMessage {
  factory SettingsOnline({
    $fixnum.Int64? low,
    $fixnum.Int64? high,
    $fixnum.Int64? minutes,
    $core.bool? daily,
    $fixnum.Int64? weekly,
    $core.bool? record,
  }) {
    final result = SettingsOnline._();
    if (low != null) result.low = low;
    if (high != null) result.high = high;
    if (minutes != null) result.minutes = minutes;
    if (daily != null) result.daily = daily;
    if (weekly != null) result.weekly = weekly;
    if (record != null) result.record = record;
    return result;
  }

  SettingsOnline._();

  factory SettingsOnline.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsOnline()..mergeFromBuffer(data, registry);
  factory SettingsOnline.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsOnline()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsOnline',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SettingsOnline.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'low', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'high', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'minutes', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(4, _omitFieldNames ? '' : 'daily')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'weekly', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(6, _omitFieldNames ? '' : 'record')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsOnline clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsOnline copyWith(void Function(SettingsOnline) updates) =>
      super.copyWith((message) => updates(message as SettingsOnline))
          as SettingsOnline;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsOnline() / SettingsOnline.new instead')
  static SettingsOnline create() => SettingsOnline._();
  static $pb.GeneratedMessage $_createMessage() => SettingsOnline._();
  @$core.override
  SettingsOnline createEmptyInstance() => SettingsOnline._();
  @$core.pragma('dart2js:noInline')
  static SettingsOnline getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsOnline>(
          SettingsOnline.$_createMessage);
  static SettingsOnline? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get low => $_getI64(0);
  @$pb.TagNumber(1)
  set low($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLow() => $_has(0);
  @$pb.TagNumber(1)
  void clearLow() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get high => $_getI64(1);
  @$pb.TagNumber(2)
  set high($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHigh() => $_has(1);
  @$pb.TagNumber(2)
  void clearHigh() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get minutes => $_getI64(2);
  @$pb.TagNumber(3)
  set minutes($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMinutes() => $_has(2);
  @$pb.TagNumber(3)
  void clearMinutes() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get daily => $_getBF(3);
  @$pb.TagNumber(4)
  set daily($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDaily() => $_has(3);
  @$pb.TagNumber(4)
  void clearDaily() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get weekly => $_getI64(4);
  @$pb.TagNumber(5)
  set weekly($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWeekly() => $_has(4);
  @$pb.TagNumber(5)
  void clearWeekly() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get record => $_getBF(5);
  @$pb.TagNumber(6)
  set record($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRecord() => $_has(5);
  @$pb.TagNumber(6)
  void clearRecord() => $_clearField(6);
}

class SettingsCaps extends $pb.GeneratedMessage {
  factory SettingsCaps({
    $fixnum.Int64? load,
    $fixnum.Int64? lessons,
  }) {
    final result = SettingsCaps._();
    if (load != null) result.load = load;
    if (lessons != null) result.lessons = lessons;
    return result;
  }

  SettingsCaps._();

  factory SettingsCaps.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsCaps()..mergeFromBuffer(data, registry);
  factory SettingsCaps.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsCaps()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsCaps',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SettingsCaps.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'load', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'lessons', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsCaps clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsCaps copyWith(void Function(SettingsCaps) updates) =>
      super.copyWith((message) => updates(message as SettingsCaps))
          as SettingsCaps;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsCaps() / SettingsCaps.new instead')
  static SettingsCaps create() => SettingsCaps._();
  static $pb.GeneratedMessage $_createMessage() => SettingsCaps._();
  @$core.override
  SettingsCaps createEmptyInstance() => SettingsCaps._();
  @$core.pragma('dart2js:noInline')
  static SettingsCaps getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsCaps>(
          SettingsCaps.$_createMessage);
  static SettingsCaps? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get load => $_getI64(0);
  @$pb.TagNumber(1)
  set load($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLoad() => $_has(0);
  @$pb.TagNumber(1)
  void clearLoad() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get lessons => $_getI64(1);
  @$pb.TagNumber(2)
  set lessons($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLessons() => $_has(1);
  @$pb.TagNumber(2)
  void clearLessons() => $_clearField(2);
}

class SettingsCurrency extends $pb.GeneratedMessage {
  factory SettingsCurrency({
    $core.String? currency,
  }) {
    final result = SettingsCurrency._();
    if (currency != null) result.currency = currency;
    return result;
  }

  SettingsCurrency._();

  factory SettingsCurrency.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsCurrency()..mergeFromBuffer(data, registry);
  factory SettingsCurrency.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsCurrency()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsCurrency',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SettingsCurrency.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'currency')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsCurrency clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsCurrency copyWith(void Function(SettingsCurrency) updates) =>
      super.copyWith((message) => updates(message as SettingsCurrency))
          as SettingsCurrency;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsCurrency() / SettingsCurrency.new instead')
  static SettingsCurrency create() => SettingsCurrency._();
  static $pb.GeneratedMessage $_createMessage() => SettingsCurrency._();
  @$core.override
  SettingsCurrency createEmptyInstance() => SettingsCurrency._();
  @$core.pragma('dart2js:noInline')
  static SettingsCurrency getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsCurrency>(
          SettingsCurrency.$_createMessage);
  static SettingsCurrency? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get currency => $_getSZ(0);
  @$pb.TagNumber(1)
  set currency($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCurrency() => $_has(0);
  @$pb.TagNumber(1)
  void clearCurrency() => $_clearField(1);
}

class SettingsRelax extends $pb.GeneratedMessage {
  factory SettingsRelax({
    $core.bool? relaxed,
  }) {
    final result = SettingsRelax._();
    if (relaxed != null) result.relaxed = relaxed;
    return result;
  }

  SettingsRelax._();

  factory SettingsRelax.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsRelax()..mergeFromBuffer(data, registry);
  factory SettingsRelax.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsRelax()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsRelax',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SettingsRelax.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'relaxed')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsRelax clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsRelax copyWith(void Function(SettingsRelax) updates) =>
      super.copyWith((message) => updates(message as SettingsRelax))
          as SettingsRelax;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsRelax() / SettingsRelax.new instead')
  static SettingsRelax create() => SettingsRelax._();
  static $pb.GeneratedMessage $_createMessage() => SettingsRelax._();
  @$core.override
  SettingsRelax createEmptyInstance() => SettingsRelax._();
  @$core.pragma('dart2js:noInline')
  static SettingsRelax getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsRelax>(
          SettingsRelax.$_createMessage);
  static SettingsRelax? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get relaxed => $_getBF(0);
  @$pb.TagNumber(1)
  set relaxed($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRelaxed() => $_has(0);
  @$pb.TagNumber(1)
  void clearRelaxed() => $_clearField(1);
}

class HoursSet_RowsItem extends $pb.GeneratedMessage {
  factory HoursSet_RowsItem({
    $fixnum.Int64? day,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
  }) {
    final result = HoursSet_RowsItem._();
    if (day != null) result.day = day;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    return result;
  }

  HoursSet_RowsItem._();

  factory HoursSet_RowsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HoursSet_RowsItem()..mergeFromBuffer(data, registry);
  factory HoursSet_RowsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HoursSet_RowsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HoursSet.RowsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HoursSet_RowsItem.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HoursSet_RowsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HoursSet_RowsItem copyWith(void Function(HoursSet_RowsItem) updates) =>
      super.copyWith((message) => updates(message as HoursSet_RowsItem))
          as HoursSet_RowsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HoursSet_RowsItem() / HoursSet_RowsItem.new instead')
  static HoursSet_RowsItem create() => HoursSet_RowsItem._();
  static $pb.GeneratedMessage $_createMessage() => HoursSet_RowsItem._();
  @$core.override
  HoursSet_RowsItem createEmptyInstance() => HoursSet_RowsItem._();
  @$core.pragma('dart2js:noInline')
  static HoursSet_RowsItem getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HoursSet_RowsItem>(
          HoursSet_RowsItem.$_createMessage);
  static HoursSet_RowsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get day => $_getI64(0);
  @$pb.TagNumber(1)
  set day($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDay() => $_has(0);
  @$pb.TagNumber(1)
  void clearDay() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get starts => $_getI64(1);
  @$pb.TagNumber(2)
  set starts($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStarts() => $_has(1);
  @$pb.TagNumber(2)
  void clearStarts() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get ends => $_getI64(2);
  @$pb.TagNumber(3)
  set ends($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEnds() => $_has(2);
  @$pb.TagNumber(3)
  void clearEnds() => $_clearField(3);
}

class HoursSet extends $pb.GeneratedMessage {
  factory HoursSet({
    $core.List<$core.int>? holder,
    $fixnum.Int64? kind,
    $core.String? zone,
    $core.Iterable<HoursSet_RowsItem>? rows,
  }) {
    final result = HoursSet._();
    if (holder != null) result.holder = holder;
    if (kind != null) result.kind = kind;
    if (zone != null) result.zone = zone;
    if (rows != null) result.rows.addAll(rows);
    return result;
  }

  HoursSet._();

  factory HoursSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HoursSet()..mergeFromBuffer(data, registry);
  factory HoursSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HoursSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HoursSet',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HoursSet.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'holder', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'zone')
    ..pPM<HoursSet_RowsItem>(4, _omitFieldNames ? '' : 'rows',
        subBuilder: HoursSet_RowsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HoursSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HoursSet copyWith(void Function(HoursSet) updates) =>
      super.copyWith((message) => updates(message as HoursSet)) as HoursSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HoursSet() / HoursSet.new instead')
  static HoursSet create() => HoursSet._();
  static $pb.GeneratedMessage $_createMessage() => HoursSet._();
  @$core.override
  HoursSet createEmptyInstance() => HoursSet._();
  @$core.pragma('dart2js:noInline')
  static HoursSet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<HoursSet>(HoursSet.$_createMessage);
  static HoursSet? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get holder => $_getN(0);
  @$pb.TagNumber(1)
  set holder($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHolder() => $_has(0);
  @$pb.TagNumber(1)
  void clearHolder() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get zone => $_getSZ(2);
  @$pb.TagNumber(3)
  set zone($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasZone() => $_has(2);
  @$pb.TagNumber(3)
  void clearZone() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<HoursSet_RowsItem> get rows => $_getList(3);
}

class EnrolmentsJoin extends $pb.GeneratedMessage {
  factory EnrolmentsJoin({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
    $fixnum.Int64? kind,
  }) {
    final result = EnrolmentsJoin._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    if (kind != null) result.kind = kind;
    return result;
  }

  EnrolmentsJoin._();

  factory EnrolmentsJoin.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsJoin()..mergeFromBuffer(data, registry);
  factory EnrolmentsJoin.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsJoin()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsJoin',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsJoin.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsJoin clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsJoin copyWith(void Function(EnrolmentsJoin) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsJoin))
          as EnrolmentsJoin;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EnrolmentsJoin() / EnrolmentsJoin.new instead')
  static EnrolmentsJoin create() => EnrolmentsJoin._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsJoin._();
  @$core.override
  EnrolmentsJoin createEmptyInstance() => EnrolmentsJoin._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsJoin getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnrolmentsJoin>(
          EnrolmentsJoin.$_createMessage);
  static EnrolmentsJoin? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);
}

class EnrolmentsPause extends $pb.GeneratedMessage {
  factory EnrolmentsPause({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
  }) {
    final result = EnrolmentsPause._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    return result;
  }

  EnrolmentsPause._();

  factory EnrolmentsPause.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsPause()..mergeFromBuffer(data, registry);
  factory EnrolmentsPause.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsPause()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsPause',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsPause.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsPause clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsPause copyWith(void Function(EnrolmentsPause) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsPause))
          as EnrolmentsPause;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EnrolmentsPause() / EnrolmentsPause.new instead')
  static EnrolmentsPause create() => EnrolmentsPause._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsPause._();
  @$core.override
  EnrolmentsPause createEmptyInstance() => EnrolmentsPause._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsPause getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnrolmentsPause>(
          EnrolmentsPause.$_createMessage);
  static EnrolmentsPause? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);
}

class EnrolmentsResume extends $pb.GeneratedMessage {
  factory EnrolmentsResume({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
  }) {
    final result = EnrolmentsResume._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    return result;
  }

  EnrolmentsResume._();

  factory EnrolmentsResume.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsResume()..mergeFromBuffer(data, registry);
  factory EnrolmentsResume.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsResume()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsResume',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsResume.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsResume clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsResume copyWith(void Function(EnrolmentsResume) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsResume))
          as EnrolmentsResume;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EnrolmentsResume() / EnrolmentsResume.new instead')
  static EnrolmentsResume create() => EnrolmentsResume._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsResume._();
  @$core.override
  EnrolmentsResume createEmptyInstance() => EnrolmentsResume._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsResume getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnrolmentsResume>(
          EnrolmentsResume.$_createMessage);
  static EnrolmentsResume? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);
}

class EnrolmentsStop extends $pb.GeneratedMessage {
  factory EnrolmentsStop({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
  }) {
    final result = EnrolmentsStop._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    return result;
  }

  EnrolmentsStop._();

  factory EnrolmentsStop.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsStop()..mergeFromBuffer(data, registry);
  factory EnrolmentsStop.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsStop()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsStop',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsStop.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsStop clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsStop copyWith(void Function(EnrolmentsStop) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsStop))
          as EnrolmentsStop;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EnrolmentsStop() / EnrolmentsStop.new instead')
  static EnrolmentsStop create() => EnrolmentsStop._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsStop._();
  @$core.override
  EnrolmentsStop createEmptyInstance() => EnrolmentsStop._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsStop getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnrolmentsStop>(
          EnrolmentsStop.$_createMessage);
  static EnrolmentsStop? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);
}

class EnrolmentsMove extends $pb.GeneratedMessage {
  factory EnrolmentsMove({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? stream,
  }) {
    final result = EnrolmentsMove._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    if (stream != null) result.stream = stream;
    return result;
  }

  EnrolmentsMove._();

  factory EnrolmentsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsMove()..mergeFromBuffer(data, registry);
  factory EnrolmentsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsMove copyWith(void Function(EnrolmentsMove) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsMove))
          as EnrolmentsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EnrolmentsMove() / EnrolmentsMove.new instead')
  static EnrolmentsMove create() => EnrolmentsMove._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsMove._();
  @$core.override
  EnrolmentsMove createEmptyInstance() => EnrolmentsMove._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsMove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnrolmentsMove>(
          EnrolmentsMove.$_createMessage);
  static EnrolmentsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get stream => $_getN(2);
  @$pb.TagNumber(3)
  set stream($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStream() => $_has(2);
  @$pb.TagNumber(3)
  void clearStream() => $_clearField(3);
}

class EnrolmentsShare_RowsItem extends $pb.GeneratedMessage {
  factory EnrolmentsShare_RowsItem({
    $core.List<$core.int>? item,
    $fixnum.Int64? kind,
    $fixnum.Int64? mastery,
  }) {
    final result = EnrolmentsShare_RowsItem._();
    if (item != null) result.item = item;
    if (kind != null) result.kind = kind;
    if (mastery != null) result.mastery = mastery;
    return result;
  }

  EnrolmentsShare_RowsItem._();

  factory EnrolmentsShare_RowsItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsShare_RowsItem()..mergeFromBuffer(data, registry);
  factory EnrolmentsShare_RowsItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsShare_RowsItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsShare.RowsItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsShare_RowsItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'mastery', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsShare_RowsItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsShare_RowsItem copyWith(
          void Function(EnrolmentsShare_RowsItem) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsShare_RowsItem))
          as EnrolmentsShare_RowsItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use EnrolmentsShare_RowsItem() / EnrolmentsShare_RowsItem.new instead')
  static EnrolmentsShare_RowsItem create() => EnrolmentsShare_RowsItem._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsShare_RowsItem._();
  @$core.override
  EnrolmentsShare_RowsItem createEmptyInstance() =>
      EnrolmentsShare_RowsItem._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsShare_RowsItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EnrolmentsShare_RowsItem>(
          EnrolmentsShare_RowsItem.$_createMessage);
  static EnrolmentsShare_RowsItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get item => $_getN(0);
  @$pb.TagNumber(1)
  set item($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasItem() => $_has(0);
  @$pb.TagNumber(1)
  void clearItem() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get mastery => $_getI64(2);
  @$pb.TagNumber(3)
  set mastery($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMastery() => $_has(2);
  @$pb.TagNumber(3)
  void clearMastery() => $_clearField(3);
}

class EnrolmentsShare extends $pb.GeneratedMessage {
  factory EnrolmentsShare({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
    $core.Iterable<EnrolmentsShare_RowsItem>? rows,
  }) {
    final result = EnrolmentsShare._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    if (rows != null) result.rows.addAll(rows);
    return result;
  }

  EnrolmentsShare._();

  factory EnrolmentsShare.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsShare()..mergeFromBuffer(data, registry);
  factory EnrolmentsShare.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EnrolmentsShare()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnrolmentsShare',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: EnrolmentsShare.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..pPM<EnrolmentsShare_RowsItem>(3, _omitFieldNames ? '' : 'rows',
        subBuilder: EnrolmentsShare_RowsItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsShare clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnrolmentsShare copyWith(void Function(EnrolmentsShare) updates) =>
      super.copyWith((message) => updates(message as EnrolmentsShare))
          as EnrolmentsShare;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EnrolmentsShare() / EnrolmentsShare.new instead')
  static EnrolmentsShare create() => EnrolmentsShare._();
  static $pb.GeneratedMessage $_createMessage() => EnrolmentsShare._();
  @$core.override
  EnrolmentsShare createEmptyInstance() => EnrolmentsShare._();
  @$core.pragma('dart2js:noInline')
  static EnrolmentsShare getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnrolmentsShare>(
          EnrolmentsShare.$_createMessage);
  static EnrolmentsShare? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<EnrolmentsShare_RowsItem> get rows => $_getList(2);
}

class OffersAccept extends $pb.GeneratedMessage {
  factory OffersAccept({
    $core.List<$core.int>? id,
  }) {
    final result = OffersAccept._();
    if (id != null) result.id = id;
    return result;
  }

  OffersAccept._();

  factory OffersAccept.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OffersAccept()..mergeFromBuffer(data, registry);
  factory OffersAccept.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OffersAccept()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OffersAccept',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: OffersAccept.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OffersAccept clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OffersAccept copyWith(void Function(OffersAccept) updates) =>
      super.copyWith((message) => updates(message as OffersAccept))
          as OffersAccept;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use OffersAccept() / OffersAccept.new instead')
  static OffersAccept create() => OffersAccept._();
  static $pb.GeneratedMessage $_createMessage() => OffersAccept._();
  @$core.override
  OffersAccept createEmptyInstance() => OffersAccept._();
  @$core.pragma('dart2js:noInline')
  static OffersAccept getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OffersAccept>(
          OffersAccept.$_createMessage);
  static OffersAccept? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class OffersDecline extends $pb.GeneratedMessage {
  factory OffersDecline({
    $core.List<$core.int>? id,
  }) {
    final result = OffersDecline._();
    if (id != null) result.id = id;
    return result;
  }

  OffersDecline._();

  factory OffersDecline.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OffersDecline()..mergeFromBuffer(data, registry);
  factory OffersDecline.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OffersDecline()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OffersDecline',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: OffersDecline.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OffersDecline clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OffersDecline copyWith(void Function(OffersDecline) updates) =>
      super.copyWith((message) => updates(message as OffersDecline))
          as OffersDecline;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use OffersDecline() / OffersDecline.new instead')
  static OffersDecline create() => OffersDecline._();
  static $pb.GeneratedMessage $_createMessage() => OffersDecline._();
  @$core.override
  OffersDecline createEmptyInstance() => OffersDecline._();
  @$core.pragma('dart2js:noInline')
  static OffersDecline getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OffersDecline>(
          OffersDecline.$_createMessage);
  static OffersDecline? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class OffersMake extends $pb.GeneratedMessage {
  factory OffersMake({
    $core.List<$core.int>? id,
    $core.List<$core.int>? stream,
    $core.List<$core.int>? teacher,
  }) {
    final result = OffersMake._();
    if (id != null) result.id = id;
    if (stream != null) result.stream = stream;
    if (teacher != null) result.teacher = teacher;
    return result;
  }

  OffersMake._();

  factory OffersMake.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OffersMake()..mergeFromBuffer(data, registry);
  factory OffersMake.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OffersMake()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OffersMake',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: OffersMake.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OffersMake clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OffersMake copyWith(void Function(OffersMake) updates) =>
      super.copyWith((message) => updates(message as OffersMake)) as OffersMake;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use OffersMake() / OffersMake.new instead')
  static OffersMake create() => OffersMake._();
  static $pb.GeneratedMessage $_createMessage() => OffersMake._();
  @$core.override
  OffersMake createEmptyInstance() => OffersMake._();
  @$core.pragma('dart2js:noInline')
  static OffersMake getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<OffersMake>(OffersMake.$_createMessage);
  static OffersMake? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get stream => $_getN(1);
  @$pb.TagNumber(2)
  set stream($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStream() => $_has(1);
  @$pb.TagNumber(2)
  void clearStream() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get teacher => $_getN(2);
  @$pb.TagNumber(3)
  set teacher($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTeacher() => $_has(2);
  @$pb.TagNumber(3)
  void clearTeacher() => $_clearField(3);
}

class MeetingsAbsent extends $pb.GeneratedMessage {
  factory MeetingsAbsent({
    $core.List<$core.int>? id,
  }) {
    final result = MeetingsAbsent._();
    if (id != null) result.id = id;
    return result;
  }

  MeetingsAbsent._();

  factory MeetingsAbsent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsAbsent()..mergeFromBuffer(data, registry);
  factory MeetingsAbsent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsAbsent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MeetingsAbsent',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MeetingsAbsent.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsAbsent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsAbsent copyWith(void Function(MeetingsAbsent) updates) =>
      super.copyWith((message) => updates(message as MeetingsAbsent))
          as MeetingsAbsent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MeetingsAbsent() / MeetingsAbsent.new instead')
  static MeetingsAbsent create() => MeetingsAbsent._();
  static $pb.GeneratedMessage $_createMessage() => MeetingsAbsent._();
  @$core.override
  MeetingsAbsent createEmptyInstance() => MeetingsAbsent._();
  @$core.pragma('dart2js:noInline')
  static MeetingsAbsent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MeetingsAbsent>(
          MeetingsAbsent.$_createMessage);
  static MeetingsAbsent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class MeetingsAsk extends $pb.GeneratedMessage {
  factory MeetingsAsk({
    $core.List<$core.int>? id,
    $core.List<$core.int>? offer,
    $core.List<$core.int>? teacher,
  }) {
    final result = MeetingsAsk._();
    if (id != null) result.id = id;
    if (offer != null) result.offer = offer;
    if (teacher != null) result.teacher = teacher;
    return result;
  }

  MeetingsAsk._();

  factory MeetingsAsk.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsAsk()..mergeFromBuffer(data, registry);
  factory MeetingsAsk.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsAsk()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MeetingsAsk',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MeetingsAsk.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'offer', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsAsk clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsAsk copyWith(void Function(MeetingsAsk) updates) =>
      super.copyWith((message) => updates(message as MeetingsAsk))
          as MeetingsAsk;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MeetingsAsk() / MeetingsAsk.new instead')
  static MeetingsAsk create() => MeetingsAsk._();
  static $pb.GeneratedMessage $_createMessage() => MeetingsAsk._();
  @$core.override
  MeetingsAsk createEmptyInstance() => MeetingsAsk._();
  @$core.pragma('dart2js:noInline')
  static MeetingsAsk getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MeetingsAsk>(
          MeetingsAsk.$_createMessage);
  static MeetingsAsk? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get offer => $_getN(1);
  @$pb.TagNumber(2)
  set offer($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOffer() => $_has(1);
  @$pb.TagNumber(2)
  void clearOffer() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get teacher => $_getN(2);
  @$pb.TagNumber(3)
  set teacher($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTeacher() => $_has(2);
  @$pb.TagNumber(3)
  void clearTeacher() => $_clearField(3);
}

class MeetingsMove extends $pb.GeneratedMessage {
  factory MeetingsMove({
    $core.List<$core.int>? id,
    $fixnum.Int64? starts,
  }) {
    final result = MeetingsMove._();
    if (id != null) result.id = id;
    if (starts != null) result.starts = starts;
    return result;
  }

  MeetingsMove._();

  factory MeetingsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsMove()..mergeFromBuffer(data, registry);
  factory MeetingsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MeetingsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MeetingsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsMove copyWith(void Function(MeetingsMove) updates) =>
      super.copyWith((message) => updates(message as MeetingsMove))
          as MeetingsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MeetingsMove() / MeetingsMove.new instead')
  static MeetingsMove create() => MeetingsMove._();
  static $pb.GeneratedMessage $_createMessage() => MeetingsMove._();
  @$core.override
  MeetingsMove createEmptyInstance() => MeetingsMove._();
  @$core.pragma('dart2js:noInline')
  static MeetingsMove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MeetingsMove>(
          MeetingsMove.$_createMessage);
  static MeetingsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get starts => $_getI64(1);
  @$pb.TagNumber(2)
  set starts($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStarts() => $_has(1);
  @$pb.TagNumber(2)
  void clearStarts() => $_clearField(2);
}

class MeetingsCancel extends $pb.GeneratedMessage {
  factory MeetingsCancel({
    $core.List<$core.int>? id,
  }) {
    final result = MeetingsCancel._();
    if (id != null) result.id = id;
    return result;
  }

  MeetingsCancel._();

  factory MeetingsCancel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsCancel()..mergeFromBuffer(data, registry);
  factory MeetingsCancel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsCancel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MeetingsCancel',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MeetingsCancel.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsCancel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsCancel copyWith(void Function(MeetingsCancel) updates) =>
      super.copyWith((message) => updates(message as MeetingsCancel))
          as MeetingsCancel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MeetingsCancel() / MeetingsCancel.new instead')
  static MeetingsCancel create() => MeetingsCancel._();
  static $pb.GeneratedMessage $_createMessage() => MeetingsCancel._();
  @$core.override
  MeetingsCancel createEmptyInstance() => MeetingsCancel._();
  @$core.pragma('dart2js:noInline')
  static MeetingsCancel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MeetingsCancel>(
          MeetingsCancel.$_createMessage);
  static MeetingsCancel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class MeetingsTopic extends $pb.GeneratedMessage {
  factory MeetingsTopic({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? kind,
  }) {
    final result = MeetingsTopic._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (kind != null) result.kind = kind;
    return result;
  }

  MeetingsTopic._();

  factory MeetingsTopic.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsTopic()..mergeFromBuffer(data, registry);
  factory MeetingsTopic.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MeetingsTopic()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MeetingsTopic',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MeetingsTopic.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsTopic clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MeetingsTopic copyWith(void Function(MeetingsTopic) updates) =>
      super.copyWith((message) => updates(message as MeetingsTopic))
          as MeetingsTopic;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MeetingsTopic() / MeetingsTopic.new instead')
  static MeetingsTopic create() => MeetingsTopic._();
  static $pb.GeneratedMessage $_createMessage() => MeetingsTopic._();
  @$core.override
  MeetingsTopic createEmptyInstance() => MeetingsTopic._();
  @$core.pragma('dart2js:noInline')
  static MeetingsTopic getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MeetingsTopic>(
          MeetingsTopic.$_createMessage);
  static MeetingsTopic? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);
}

class PricesSet extends $pb.GeneratedMessage {
  factory PricesSet({
    $core.List<$core.int>? subject,
    $fixnum.Int64? kind,
    $fixnum.Int64? amount,
  }) {
    final result = PricesSet._();
    if (subject != null) result.subject = subject;
    if (kind != null) result.kind = kind;
    if (amount != null) result.amount = amount;
    return result;
  }

  PricesSet._();

  factory PricesSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PricesSet()..mergeFromBuffer(data, registry);
  factory PricesSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PricesSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PricesSet',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PricesSet.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PricesSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PricesSet copyWith(void Function(PricesSet) updates) =>
      super.copyWith((message) => updates(message as PricesSet)) as PricesSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PricesSet() / PricesSet.new instead')
  static PricesSet create() => PricesSet._();
  static $pb.GeneratedMessage $_createMessage() => PricesSet._();
  @$core.override
  PricesSet createEmptyInstance() => PricesSet._();
  @$core.pragma('dart2js:noInline')
  static PricesSet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PricesSet>(PricesSet.$_createMessage);
  static PricesSet? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get subject => $_getN(0);
  @$pb.TagNumber(1)
  set subject($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSubject() => $_has(0);
  @$pb.TagNumber(1)
  void clearSubject() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get amount => $_getI64(2);
  @$pb.TagNumber(3)
  set amount($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAmount() => $_has(2);
  @$pb.TagNumber(3)
  void clearAmount() => $_clearField(3);
}

class PricesRemove extends $pb.GeneratedMessage {
  factory PricesRemove({
    $core.List<$core.int>? subject,
    $fixnum.Int64? kind,
  }) {
    final result = PricesRemove._();
    if (subject != null) result.subject = subject;
    if (kind != null) result.kind = kind;
    return result;
  }

  PricesRemove._();

  factory PricesRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PricesRemove()..mergeFromBuffer(data, registry);
  factory PricesRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PricesRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PricesRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PricesRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PricesRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PricesRemove copyWith(void Function(PricesRemove) updates) =>
      super.copyWith((message) => updates(message as PricesRemove))
          as PricesRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PricesRemove() / PricesRemove.new instead')
  static PricesRemove create() => PricesRemove._();
  static $pb.GeneratedMessage $_createMessage() => PricesRemove._();
  @$core.override
  PricesRemove createEmptyInstance() => PricesRemove._();
  @$core.pragma('dart2js:noInline')
  static PricesRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PricesRemove>(
          PricesRemove.$_createMessage);
  static PricesRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get subject => $_getN(0);
  @$pb.TagNumber(1)
  set subject($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSubject() => $_has(0);
  @$pb.TagNumber(1)
  void clearSubject() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);
}

class RatesSet extends $pb.GeneratedMessage {
  factory RatesSet({
    $core.List<$core.int>? id,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? teacher,
    $fixnum.Int64? amount,
  }) {
    final result = RatesSet._();
    if (id != null) result.id = id;
    if (subject != null) result.subject = subject;
    if (teacher != null) result.teacher = teacher;
    if (amount != null) result.amount = amount;
    return result;
  }

  RatesSet._();

  factory RatesSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RatesSet()..mergeFromBuffer(data, registry);
  factory RatesSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RatesSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RatesSet',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RatesSet.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RatesSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RatesSet copyWith(void Function(RatesSet) updates) =>
      super.copyWith((message) => updates(message as RatesSet)) as RatesSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RatesSet() / RatesSet.new instead')
  static RatesSet create() => RatesSet._();
  static $pb.GeneratedMessage $_createMessage() => RatesSet._();
  @$core.override
  RatesSet createEmptyInstance() => RatesSet._();
  @$core.pragma('dart2js:noInline')
  static RatesSet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RatesSet>(RatesSet.$_createMessage);
  static RatesSet? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get teacher => $_getN(2);
  @$pb.TagNumber(3)
  set teacher($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTeacher() => $_has(2);
  @$pb.TagNumber(3)
  void clearTeacher() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get amount => $_getI64(3);
  @$pb.TagNumber(4)
  set amount($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAmount() => $_has(3);
  @$pb.TagNumber(4)
  void clearAmount() => $_clearField(4);
}

class RatesRemove extends $pb.GeneratedMessage {
  factory RatesRemove({
    $core.List<$core.int>? id,
  }) {
    final result = RatesRemove._();
    if (id != null) result.id = id;
    return result;
  }

  RatesRemove._();

  factory RatesRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RatesRemove()..mergeFromBuffer(data, registry);
  factory RatesRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RatesRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RatesRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RatesRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RatesRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RatesRemove copyWith(void Function(RatesRemove) updates) =>
      super.copyWith((message) => updates(message as RatesRemove))
          as RatesRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RatesRemove() / RatesRemove.new instead')
  static RatesRemove create() => RatesRemove._();
  static $pb.GeneratedMessage $_createMessage() => RatesRemove._();
  @$core.override
  RatesRemove createEmptyInstance() => RatesRemove._();
  @$core.pragma('dart2js:noInline')
  static RatesRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RatesRemove>(
          RatesRemove.$_createMessage);
  static RatesRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class SkillsAdd extends $pb.GeneratedMessage {
  factory SkillsAdd({
    $core.List<$core.int>? teacher,
    $core.List<$core.int>? subject,
  }) {
    final result = SkillsAdd._();
    if (teacher != null) result.teacher = teacher;
    if (subject != null) result.subject = subject;
    return result;
  }

  SkillsAdd._();

  factory SkillsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SkillsAdd()..mergeFromBuffer(data, registry);
  factory SkillsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SkillsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SkillsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SkillsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SkillsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SkillsAdd copyWith(void Function(SkillsAdd) updates) =>
      super.copyWith((message) => updates(message as SkillsAdd)) as SkillsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SkillsAdd() / SkillsAdd.new instead')
  static SkillsAdd create() => SkillsAdd._();
  static $pb.GeneratedMessage $_createMessage() => SkillsAdd._();
  @$core.override
  SkillsAdd createEmptyInstance() => SkillsAdd._();
  @$core.pragma('dart2js:noInline')
  static SkillsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SkillsAdd>(SkillsAdd.$_createMessage);
  static SkillsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get teacher => $_getN(0);
  @$pb.TagNumber(1)
  set teacher($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTeacher() => $_has(0);
  @$pb.TagNumber(1)
  void clearTeacher() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);
}

class SkillsRemove extends $pb.GeneratedMessage {
  factory SkillsRemove({
    $core.List<$core.int>? teacher,
    $core.List<$core.int>? subject,
  }) {
    final result = SkillsRemove._();
    if (teacher != null) result.teacher = teacher;
    if (subject != null) result.subject = subject;
    return result;
  }

  SkillsRemove._();

  factory SkillsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SkillsRemove()..mergeFromBuffer(data, registry);
  factory SkillsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SkillsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SkillsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: SkillsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SkillsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SkillsRemove copyWith(void Function(SkillsRemove) updates) =>
      super.copyWith((message) => updates(message as SkillsRemove))
          as SkillsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SkillsRemove() / SkillsRemove.new instead')
  static SkillsRemove create() => SkillsRemove._();
  static $pb.GeneratedMessage $_createMessage() => SkillsRemove._();
  @$core.override
  SkillsRemove createEmptyInstance() => SkillsRemove._();
  @$core.pragma('dart2js:noInline')
  static SkillsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SkillsRemove>(
          SkillsRemove.$_createMessage);
  static SkillsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get teacher => $_getN(0);
  @$pb.TagNumber(1)
  set teacher($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTeacher() => $_has(0);
  @$pb.TagNumber(1)
  void clearTeacher() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);
}

class PayoutsPay extends $pb.GeneratedMessage {
  factory PayoutsPay({
    $core.List<$core.int>? id,
    $core.List<$core.int>? teacher,
    $fixnum.Int64? until,
    $fixnum.Int64? amount,
    $fixnum.Int64? method,
    $core.String? reference,
  }) {
    final result = PayoutsPay._();
    if (id != null) result.id = id;
    if (teacher != null) result.teacher = teacher;
    if (until != null) result.until = until;
    if (amount != null) result.amount = amount;
    if (method != null) result.method = method;
    if (reference != null) result.reference = reference;
    return result;
  }

  PayoutsPay._();

  factory PayoutsPay.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PayoutsPay()..mergeFromBuffer(data, registry);
  factory PayoutsPay.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PayoutsPay()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PayoutsPay',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PayoutsPay.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'until', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'method', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'reference')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PayoutsPay clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PayoutsPay copyWith(void Function(PayoutsPay) updates) =>
      super.copyWith((message) => updates(message as PayoutsPay)) as PayoutsPay;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PayoutsPay() / PayoutsPay.new instead')
  static PayoutsPay create() => PayoutsPay._();
  static $pb.GeneratedMessage $_createMessage() => PayoutsPay._();
  @$core.override
  PayoutsPay createEmptyInstance() => PayoutsPay._();
  @$core.pragma('dart2js:noInline')
  static PayoutsPay getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PayoutsPay>(PayoutsPay.$_createMessage);
  static PayoutsPay? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get teacher => $_getN(1);
  @$pb.TagNumber(2)
  set teacher($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTeacher() => $_has(1);
  @$pb.TagNumber(2)
  void clearTeacher() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get until => $_getI64(2);
  @$pb.TagNumber(3)
  set until($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUntil() => $_has(2);
  @$pb.TagNumber(3)
  void clearUntil() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get amount => $_getI64(3);
  @$pb.TagNumber(4)
  set amount($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAmount() => $_has(3);
  @$pb.TagNumber(4)
  void clearAmount() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get method => $_getI64(4);
  @$pb.TagNumber(5)
  set method($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMethod() => $_has(4);
  @$pb.TagNumber(5)
  void clearMethod() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get reference => $_getSZ(5);
  @$pb.TagNumber(6)
  set reference($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasReference() => $_has(5);
  @$pb.TagNumber(6)
  void clearReference() => $_clearField(6);
}

class PayoutsUndo extends $pb.GeneratedMessage {
  factory PayoutsUndo({
    $core.List<$core.int>? id,
  }) {
    final result = PayoutsUndo._();
    if (id != null) result.id = id;
    return result;
  }

  PayoutsUndo._();

  factory PayoutsUndo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PayoutsUndo()..mergeFromBuffer(data, registry);
  factory PayoutsUndo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PayoutsUndo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PayoutsUndo',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PayoutsUndo.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PayoutsUndo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PayoutsUndo copyWith(void Function(PayoutsUndo) updates) =>
      super.copyWith((message) => updates(message as PayoutsUndo))
          as PayoutsUndo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PayoutsUndo() / PayoutsUndo.new instead')
  static PayoutsUndo create() => PayoutsUndo._();
  static $pb.GeneratedMessage $_createMessage() => PayoutsUndo._();
  @$core.override
  PayoutsUndo createEmptyInstance() => PayoutsUndo._();
  @$core.pragma('dart2js:noInline')
  static PayoutsUndo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PayoutsUndo>(
          PayoutsUndo.$_createMessage);
  static PayoutsUndo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TasksAnswer_PicksItem extends $pb.GeneratedMessage {
  factory TasksAnswer_PicksItem({
    $fixnum.Int64? part,
    $fixnum.Int64? option,
  }) {
    final result = TasksAnswer_PicksItem._();
    if (part != null) result.part = part;
    if (option != null) result.option = option;
    return result;
  }

  TasksAnswer_PicksItem._();

  factory TasksAnswer_PicksItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksAnswer_PicksItem()..mergeFromBuffer(data, registry);
  factory TasksAnswer_PicksItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksAnswer_PicksItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TasksAnswer.PicksItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TasksAnswer_PicksItem.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'part', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'option', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksAnswer_PicksItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksAnswer_PicksItem copyWith(
          void Function(TasksAnswer_PicksItem) updates) =>
      super.copyWith((message) => updates(message as TasksAnswer_PicksItem))
          as TasksAnswer_PicksItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TasksAnswer_PicksItem() / TasksAnswer_PicksItem.new instead')
  static TasksAnswer_PicksItem create() => TasksAnswer_PicksItem._();
  static $pb.GeneratedMessage $_createMessage() => TasksAnswer_PicksItem._();
  @$core.override
  TasksAnswer_PicksItem createEmptyInstance() => TasksAnswer_PicksItem._();
  @$core.pragma('dart2js:noInline')
  static TasksAnswer_PicksItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TasksAnswer_PicksItem>(
          TasksAnswer_PicksItem.$_createMessage);
  static TasksAnswer_PicksItem? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get part => $_getI64(0);
  @$pb.TagNumber(1)
  set part($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPart() => $_has(0);
  @$pb.TagNumber(1)
  void clearPart() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get option => $_getI64(1);
  @$pb.TagNumber(2)
  set option($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOption() => $_has(1);
  @$pb.TagNumber(2)
  void clearOption() => $_clearField(2);
}

class TasksAnswer extends $pb.GeneratedMessage {
  factory TasksAnswer({
    $core.List<$core.int>? id,
    $core.List<$core.int>? question,
    $core.Iterable<TasksAnswer_PicksItem>? picks,
  }) {
    final result = TasksAnswer._();
    if (id != null) result.id = id;
    if (question != null) result.question = question;
    if (picks != null) result.picks.addAll(picks);
    return result;
  }

  TasksAnswer._();

  factory TasksAnswer.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksAnswer()..mergeFromBuffer(data, registry);
  factory TasksAnswer.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksAnswer()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TasksAnswer',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TasksAnswer.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'question', $pb.PbFieldType.OY)
    ..pPM<TasksAnswer_PicksItem>(3, _omitFieldNames ? '' : 'picks',
        subBuilder: TasksAnswer_PicksItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksAnswer clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksAnswer copyWith(void Function(TasksAnswer) updates) =>
      super.copyWith((message) => updates(message as TasksAnswer))
          as TasksAnswer;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TasksAnswer() / TasksAnswer.new instead')
  static TasksAnswer create() => TasksAnswer._();
  static $pb.GeneratedMessage $_createMessage() => TasksAnswer._();
  @$core.override
  TasksAnswer createEmptyInstance() => TasksAnswer._();
  @$core.pragma('dart2js:noInline')
  static TasksAnswer getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TasksAnswer>(
          TasksAnswer.$_createMessage);
  static TasksAnswer? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get question => $_getN(1);
  @$pb.TagNumber(2)
  set question($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasQuestion() => $_has(1);
  @$pb.TagNumber(2)
  void clearQuestion() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<TasksAnswer_PicksItem> get picks => $_getList(2);
}

class TasksHand extends $pb.GeneratedMessage {
  factory TasksHand({
    $core.List<$core.int>? id,
  }) {
    final result = TasksHand._();
    if (id != null) result.id = id;
    return result;
  }

  TasksHand._();

  factory TasksHand.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksHand()..mergeFromBuffer(data, registry);
  factory TasksHand.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksHand()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TasksHand',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TasksHand.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksHand clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksHand copyWith(void Function(TasksHand) updates) =>
      super.copyWith((message) => updates(message as TasksHand)) as TasksHand;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TasksHand() / TasksHand.new instead')
  static TasksHand create() => TasksHand._();
  static $pb.GeneratedMessage $_createMessage() => TasksHand._();
  @$core.override
  TasksHand createEmptyInstance() => TasksHand._();
  @$core.pragma('dart2js:noInline')
  static TasksHand getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TasksHand>(TasksHand.$_createMessage);
  static TasksHand? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TasksMore extends $pb.GeneratedMessage {
  factory TasksMore({
    $core.List<$core.int>? student,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? topic,
  }) {
    final result = TasksMore._();
    if (student != null) result.student = student;
    if (subject != null) result.subject = subject;
    if (topic != null) result.topic = topic;
    return result;
  }

  TasksMore._();

  factory TasksMore.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksMore()..mergeFromBuffer(data, registry);
  factory TasksMore.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TasksMore()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TasksMore',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: TasksMore.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'topic', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksMore clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TasksMore copyWith(void Function(TasksMore) updates) =>
      super.copyWith((message) => updates(message as TasksMore)) as TasksMore;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TasksMore() / TasksMore.new instead')
  static TasksMore create() => TasksMore._();
  static $pb.GeneratedMessage $_createMessage() => TasksMore._();
  @$core.override
  TasksMore createEmptyInstance() => TasksMore._();
  @$core.pragma('dart2js:noInline')
  static TasksMore getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TasksMore>(TasksMore.$_createMessage);
  static TasksMore? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get subject => $_getN(1);
  @$pb.TagNumber(2)
  set subject($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get topic => $_getN(2);
  @$pb.TagNumber(3)
  set topic($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTopic() => $_has(2);
  @$pb.TagNumber(3)
  void clearTopic() => $_clearField(3);
}

class LimitsAdd extends $pb.GeneratedMessage {
  factory LimitsAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? teacher,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? grade,
    $core.List<$core.int>? stream,
    $fixnum.Int64? mode,
    $fixnum.Int64? days,
    $fixnum.Int64? periods,
    $core.bool? strong,
  }) {
    final result = LimitsAdd._();
    if (id != null) result.id = id;
    if (teacher != null) result.teacher = teacher;
    if (subject != null) result.subject = subject;
    if (grade != null) result.grade = grade;
    if (stream != null) result.stream = stream;
    if (mode != null) result.mode = mode;
    if (days != null) result.days = days;
    if (periods != null) result.periods = periods;
    if (strong != null) result.strong = strong;
    return result;
  }

  LimitsAdd._();

  factory LimitsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LimitsAdd()..mergeFromBuffer(data, registry);
  factory LimitsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LimitsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LimitsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LimitsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'grade', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'mode', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'days', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'periods', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(9, _omitFieldNames ? '' : 'strong')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LimitsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LimitsAdd copyWith(void Function(LimitsAdd) updates) =>
      super.copyWith((message) => updates(message as LimitsAdd)) as LimitsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LimitsAdd() / LimitsAdd.new instead')
  static LimitsAdd create() => LimitsAdd._();
  static $pb.GeneratedMessage $_createMessage() => LimitsAdd._();
  @$core.override
  LimitsAdd createEmptyInstance() => LimitsAdd._();
  @$core.pragma('dart2js:noInline')
  static LimitsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LimitsAdd>(LimitsAdd.$_createMessage);
  static LimitsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get teacher => $_getN(1);
  @$pb.TagNumber(2)
  set teacher($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTeacher() => $_has(1);
  @$pb.TagNumber(2)
  void clearTeacher() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get subject => $_getN(2);
  @$pb.TagNumber(3)
  set subject($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSubject() => $_has(2);
  @$pb.TagNumber(3)
  void clearSubject() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get grade => $_getN(3);
  @$pb.TagNumber(4)
  set grade($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGrade() => $_has(3);
  @$pb.TagNumber(4)
  void clearGrade() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get stream => $_getN(4);
  @$pb.TagNumber(5)
  set stream($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasStream() => $_has(4);
  @$pb.TagNumber(5)
  void clearStream() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get mode => $_getI64(5);
  @$pb.TagNumber(6)
  set mode($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMode() => $_has(5);
  @$pb.TagNumber(6)
  void clearMode() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get days => $_getI64(6);
  @$pb.TagNumber(7)
  set days($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDays() => $_has(6);
  @$pb.TagNumber(7)
  void clearDays() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get periods => $_getI64(7);
  @$pb.TagNumber(8)
  set periods($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPeriods() => $_has(7);
  @$pb.TagNumber(8)
  void clearPeriods() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get strong => $_getBF(8);
  @$pb.TagNumber(9)
  set strong($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasStrong() => $_has(8);
  @$pb.TagNumber(9)
  void clearStrong() => $_clearField(9);
}

class LimitsEdit extends $pb.GeneratedMessage {
  factory LimitsEdit({
    $core.List<$core.int>? id,
    $core.List<$core.int>? teacher,
    $core.List<$core.int>? subject,
    $core.List<$core.int>? grade,
    $core.List<$core.int>? stream,
    $fixnum.Int64? mode,
    $fixnum.Int64? days,
    $fixnum.Int64? periods,
    $core.bool? strong,
  }) {
    final result = LimitsEdit._();
    if (id != null) result.id = id;
    if (teacher != null) result.teacher = teacher;
    if (subject != null) result.subject = subject;
    if (grade != null) result.grade = grade;
    if (stream != null) result.stream = stream;
    if (mode != null) result.mode = mode;
    if (days != null) result.days = days;
    if (periods != null) result.periods = periods;
    if (strong != null) result.strong = strong;
    return result;
  }

  LimitsEdit._();

  factory LimitsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LimitsEdit()..mergeFromBuffer(data, registry);
  factory LimitsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LimitsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LimitsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LimitsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'grade', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'mode', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'days', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'periods', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(9, _omitFieldNames ? '' : 'strong')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LimitsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LimitsEdit copyWith(void Function(LimitsEdit) updates) =>
      super.copyWith((message) => updates(message as LimitsEdit)) as LimitsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LimitsEdit() / LimitsEdit.new instead')
  static LimitsEdit create() => LimitsEdit._();
  static $pb.GeneratedMessage $_createMessage() => LimitsEdit._();
  @$core.override
  LimitsEdit createEmptyInstance() => LimitsEdit._();
  @$core.pragma('dart2js:noInline')
  static LimitsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LimitsEdit>(LimitsEdit.$_createMessage);
  static LimitsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get teacher => $_getN(1);
  @$pb.TagNumber(2)
  set teacher($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTeacher() => $_has(1);
  @$pb.TagNumber(2)
  void clearTeacher() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get subject => $_getN(2);
  @$pb.TagNumber(3)
  set subject($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSubject() => $_has(2);
  @$pb.TagNumber(3)
  void clearSubject() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get grade => $_getN(3);
  @$pb.TagNumber(4)
  set grade($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGrade() => $_has(3);
  @$pb.TagNumber(4)
  void clearGrade() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get stream => $_getN(4);
  @$pb.TagNumber(5)
  set stream($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasStream() => $_has(4);
  @$pb.TagNumber(5)
  void clearStream() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get mode => $_getI64(5);
  @$pb.TagNumber(6)
  set mode($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMode() => $_has(5);
  @$pb.TagNumber(6)
  void clearMode() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get days => $_getI64(6);
  @$pb.TagNumber(7)
  set days($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDays() => $_has(6);
  @$pb.TagNumber(7)
  void clearDays() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get periods => $_getI64(7);
  @$pb.TagNumber(8)
  set periods($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPeriods() => $_has(7);
  @$pb.TagNumber(8)
  void clearPeriods() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get strong => $_getBF(8);
  @$pb.TagNumber(9)
  set strong($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasStrong() => $_has(8);
  @$pb.TagNumber(9)
  void clearStrong() => $_clearField(9);
}

class LimitsRemove extends $pb.GeneratedMessage {
  factory LimitsRemove({
    $core.List<$core.int>? id,
  }) {
    final result = LimitsRemove._();
    if (id != null) result.id = id;
    return result;
  }

  LimitsRemove._();

  factory LimitsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LimitsRemove()..mergeFromBuffer(data, registry);
  factory LimitsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LimitsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LimitsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LimitsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LimitsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LimitsRemove copyWith(void Function(LimitsRemove) updates) =>
      super.copyWith((message) => updates(message as LimitsRemove))
          as LimitsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LimitsRemove() / LimitsRemove.new instead')
  static LimitsRemove create() => LimitsRemove._();
  static $pb.GeneratedMessage $_createMessage() => LimitsRemove._();
  @$core.override
  LimitsRemove createEmptyInstance() => LimitsRemove._();
  @$core.pragma('dart2js:noInline')
  static LimitsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LimitsRemove>(
          LimitsRemove.$_createMessage);
  static LimitsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class CategoriesAdd extends $pb.GeneratedMessage {
  factory CategoriesAdd({
    $core.List<$core.int>? id,
    $core.String? name,
  }) {
    final result = CategoriesAdd._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    return result;
  }

  CategoriesAdd._();

  factory CategoriesAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CategoriesAdd()..mergeFromBuffer(data, registry);
  factory CategoriesAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CategoriesAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CategoriesAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CategoriesAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CategoriesAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CategoriesAdd copyWith(void Function(CategoriesAdd) updates) =>
      super.copyWith((message) => updates(message as CategoriesAdd))
          as CategoriesAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CategoriesAdd() / CategoriesAdd.new instead')
  static CategoriesAdd create() => CategoriesAdd._();
  static $pb.GeneratedMessage $_createMessage() => CategoriesAdd._();
  @$core.override
  CategoriesAdd createEmptyInstance() => CategoriesAdd._();
  @$core.pragma('dart2js:noInline')
  static CategoriesAdd getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CategoriesAdd>(
          CategoriesAdd.$_createMessage);
  static CategoriesAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class CategoriesRename extends $pb.GeneratedMessage {
  factory CategoriesRename({
    $core.List<$core.int>? id,
    $core.String? name,
  }) {
    final result = CategoriesRename._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    return result;
  }

  CategoriesRename._();

  factory CategoriesRename.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CategoriesRename()..mergeFromBuffer(data, registry);
  factory CategoriesRename.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CategoriesRename()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CategoriesRename',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CategoriesRename.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CategoriesRename clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CategoriesRename copyWith(void Function(CategoriesRename) updates) =>
      super.copyWith((message) => updates(message as CategoriesRename))
          as CategoriesRename;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CategoriesRename() / CategoriesRename.new instead')
  static CategoriesRename create() => CategoriesRename._();
  static $pb.GeneratedMessage $_createMessage() => CategoriesRename._();
  @$core.override
  CategoriesRename createEmptyInstance() => CategoriesRename._();
  @$core.pragma('dart2js:noInline')
  static CategoriesRename getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CategoriesRename>(
          CategoriesRename.$_createMessage);
  static CategoriesRename? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class CategoriesRemove extends $pb.GeneratedMessage {
  factory CategoriesRemove({
    $core.List<$core.int>? id,
  }) {
    final result = CategoriesRemove._();
    if (id != null) result.id = id;
    return result;
  }

  CategoriesRemove._();

  factory CategoriesRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CategoriesRemove()..mergeFromBuffer(data, registry);
  factory CategoriesRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CategoriesRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CategoriesRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CategoriesRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CategoriesRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CategoriesRemove copyWith(void Function(CategoriesRemove) updates) =>
      super.copyWith((message) => updates(message as CategoriesRemove))
          as CategoriesRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CategoriesRemove() / CategoriesRemove.new instead')
  static CategoriesRemove create() => CategoriesRemove._();
  static $pb.GeneratedMessage $_createMessage() => CategoriesRemove._();
  @$core.override
  CategoriesRemove createEmptyInstance() => CategoriesRemove._();
  @$core.pragma('dart2js:noInline')
  static CategoriesRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CategoriesRemove>(
          CategoriesRemove.$_createMessage);
  static CategoriesRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ExpensesPost extends $pb.GeneratedMessage {
  factory ExpensesPost({
    $core.List<$core.int>? id,
    $core.List<$core.int>? category,
    $fixnum.Int64? day,
    $fixnum.Int64? amount,
    $core.String? payee,
    $fixnum.Int64? method,
    $core.String? reference,
    $core.List<$core.int>? department,
    $core.String? note,
  }) {
    final result = ExpensesPost._();
    if (id != null) result.id = id;
    if (category != null) result.category = category;
    if (day != null) result.day = day;
    if (amount != null) result.amount = amount;
    if (payee != null) result.payee = payee;
    if (method != null) result.method = method;
    if (reference != null) result.reference = reference;
    if (department != null) result.department = department;
    if (note != null) result.note = note;
    return result;
  }

  ExpensesPost._();

  factory ExpensesPost.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExpensesPost()..mergeFromBuffer(data, registry);
  factory ExpensesPost.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExpensesPost()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExpensesPost',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExpensesPost.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'category', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(5, _omitFieldNames ? '' : 'payee')
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'method', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(7, _omitFieldNames ? '' : 'reference')
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'department', $pb.PbFieldType.OY)
    ..aOS(9, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExpensesPost clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExpensesPost copyWith(void Function(ExpensesPost) updates) =>
      super.copyWith((message) => updates(message as ExpensesPost))
          as ExpensesPost;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExpensesPost() / ExpensesPost.new instead')
  static ExpensesPost create() => ExpensesPost._();
  static $pb.GeneratedMessage $_createMessage() => ExpensesPost._();
  @$core.override
  ExpensesPost createEmptyInstance() => ExpensesPost._();
  @$core.pragma('dart2js:noInline')
  static ExpensesPost getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExpensesPost>(
          ExpensesPost.$_createMessage);
  static ExpensesPost? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get category => $_getN(1);
  @$pb.TagNumber(2)
  set category($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCategory() => $_has(1);
  @$pb.TagNumber(2)
  void clearCategory() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get day => $_getI64(2);
  @$pb.TagNumber(3)
  set day($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDay() => $_has(2);
  @$pb.TagNumber(3)
  void clearDay() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get amount => $_getI64(3);
  @$pb.TagNumber(4)
  set amount($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAmount() => $_has(3);
  @$pb.TagNumber(4)
  void clearAmount() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get payee => $_getSZ(4);
  @$pb.TagNumber(5)
  set payee($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPayee() => $_has(4);
  @$pb.TagNumber(5)
  void clearPayee() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get method => $_getI64(5);
  @$pb.TagNumber(6)
  set method($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMethod() => $_has(5);
  @$pb.TagNumber(6)
  void clearMethod() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get reference => $_getSZ(6);
  @$pb.TagNumber(7)
  set reference($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReference() => $_has(6);
  @$pb.TagNumber(7)
  void clearReference() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get department => $_getN(7);
  @$pb.TagNumber(8)
  set department($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDepartment() => $_has(7);
  @$pb.TagNumber(8)
  void clearDepartment() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get note => $_getSZ(8);
  @$pb.TagNumber(9)
  set note($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasNote() => $_has(8);
  @$pb.TagNumber(9)
  void clearNote() => $_clearField(9);
}

class ExpensesReverse extends $pb.GeneratedMessage {
  factory ExpensesReverse({
    $core.List<$core.int>? id,
    $core.List<$core.int>? expense,
    $core.String? reason,
  }) {
    final result = ExpensesReverse._();
    if (id != null) result.id = id;
    if (expense != null) result.expense = expense;
    if (reason != null) result.reason = reason;
    return result;
  }

  ExpensesReverse._();

  factory ExpensesReverse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExpensesReverse()..mergeFromBuffer(data, registry);
  factory ExpensesReverse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExpensesReverse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExpensesReverse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ExpensesReverse.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'expense', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExpensesReverse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExpensesReverse copyWith(void Function(ExpensesReverse) updates) =>
      super.copyWith((message) => updates(message as ExpensesReverse))
          as ExpensesReverse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExpensesReverse() / ExpensesReverse.new instead')
  static ExpensesReverse create() => ExpensesReverse._();
  static $pb.GeneratedMessage $_createMessage() => ExpensesReverse._();
  @$core.override
  ExpensesReverse createEmptyInstance() => ExpensesReverse._();
  @$core.pragma('dart2js:noInline')
  static ExpensesReverse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExpensesReverse>(
          ExpensesReverse.$_createMessage);
  static ExpensesReverse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get expense => $_getN(1);
  @$pb.TagNumber(2)
  set expense($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpense() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpense() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get reason => $_getSZ(2);
  @$pb.TagNumber(3)
  set reason($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasReason() => $_has(2);
  @$pb.TagNumber(3)
  void clearReason() => $_clearField(3);
}

class PurchasesCreate extends $pb.GeneratedMessage {
  factory PurchasesCreate({
    $core.List<$core.int>? id,
    $core.String? title,
    $core.List<$core.int>? department,
    $core.List<$core.int>? category,
    $core.String? payee,
  }) {
    final result = PurchasesCreate._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (department != null) result.department = department;
    if (category != null) result.category = category;
    if (payee != null) result.payee = payee;
    return result;
  }

  PurchasesCreate._();

  factory PurchasesCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesCreate()..mergeFromBuffer(data, registry);
  factory PurchasesCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'department', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'category', $pb.PbFieldType.OY)
    ..aOS(5, _omitFieldNames ? '' : 'payee')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesCreate copyWith(void Function(PurchasesCreate) updates) =>
      super.copyWith((message) => updates(message as PurchasesCreate))
          as PurchasesCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesCreate() / PurchasesCreate.new instead')
  static PurchasesCreate create() => PurchasesCreate._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesCreate._();
  @$core.override
  PurchasesCreate createEmptyInstance() => PurchasesCreate._();
  @$core.pragma('dart2js:noInline')
  static PurchasesCreate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesCreate>(
          PurchasesCreate.$_createMessage);
  static PurchasesCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get department => $_getN(2);
  @$pb.TagNumber(3)
  set department($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDepartment() => $_has(2);
  @$pb.TagNumber(3)
  void clearDepartment() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get category => $_getN(3);
  @$pb.TagNumber(4)
  set category($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCategory() => $_has(3);
  @$pb.TagNumber(4)
  void clearCategory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get payee => $_getSZ(4);
  @$pb.TagNumber(5)
  set payee($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPayee() => $_has(4);
  @$pb.TagNumber(5)
  void clearPayee() => $_clearField(5);
}

class PurchasesEdit extends $pb.GeneratedMessage {
  factory PurchasesEdit({
    $core.List<$core.int>? id,
    $core.String? title,
    $core.List<$core.int>? department,
    $core.List<$core.int>? category,
    $core.String? payee,
  }) {
    final result = PurchasesEdit._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (department != null) result.department = department;
    if (category != null) result.category = category;
    if (payee != null) result.payee = payee;
    return result;
  }

  PurchasesEdit._();

  factory PurchasesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesEdit()..mergeFromBuffer(data, registry);
  factory PurchasesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'department', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'category', $pb.PbFieldType.OY)
    ..aOS(5, _omitFieldNames ? '' : 'payee')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesEdit copyWith(void Function(PurchasesEdit) updates) =>
      super.copyWith((message) => updates(message as PurchasesEdit))
          as PurchasesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesEdit() / PurchasesEdit.new instead')
  static PurchasesEdit create() => PurchasesEdit._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesEdit._();
  @$core.override
  PurchasesEdit createEmptyInstance() => PurchasesEdit._();
  @$core.pragma('dart2js:noInline')
  static PurchasesEdit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesEdit>(
          PurchasesEdit.$_createMessage);
  static PurchasesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get department => $_getN(2);
  @$pb.TagNumber(3)
  set department($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDepartment() => $_has(2);
  @$pb.TagNumber(3)
  void clearDepartment() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get category => $_getN(3);
  @$pb.TagNumber(4)
  set category($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCategory() => $_has(3);
  @$pb.TagNumber(4)
  void clearCategory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get payee => $_getSZ(4);
  @$pb.TagNumber(5)
  set payee($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPayee() => $_has(4);
  @$pb.TagNumber(5)
  void clearPayee() => $_clearField(5);
}

class PurchasesSubmit extends $pb.GeneratedMessage {
  factory PurchasesSubmit({
    $core.List<$core.int>? id,
  }) {
    final result = PurchasesSubmit._();
    if (id != null) result.id = id;
    return result;
  }

  PurchasesSubmit._();

  factory PurchasesSubmit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesSubmit()..mergeFromBuffer(data, registry);
  factory PurchasesSubmit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesSubmit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesSubmit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesSubmit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesSubmit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesSubmit copyWith(void Function(PurchasesSubmit) updates) =>
      super.copyWith((message) => updates(message as PurchasesSubmit))
          as PurchasesSubmit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesSubmit() / PurchasesSubmit.new instead')
  static PurchasesSubmit create() => PurchasesSubmit._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesSubmit._();
  @$core.override
  PurchasesSubmit createEmptyInstance() => PurchasesSubmit._();
  @$core.pragma('dart2js:noInline')
  static PurchasesSubmit getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesSubmit>(
          PurchasesSubmit.$_createMessage);
  static PurchasesSubmit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PurchasesApprove extends $pb.GeneratedMessage {
  factory PurchasesApprove({
    $core.List<$core.int>? id,
  }) {
    final result = PurchasesApprove._();
    if (id != null) result.id = id;
    return result;
  }

  PurchasesApprove._();

  factory PurchasesApprove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesApprove()..mergeFromBuffer(data, registry);
  factory PurchasesApprove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesApprove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesApprove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesApprove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesApprove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesApprove copyWith(void Function(PurchasesApprove) updates) =>
      super.copyWith((message) => updates(message as PurchasesApprove))
          as PurchasesApprove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesApprove() / PurchasesApprove.new instead')
  static PurchasesApprove create() => PurchasesApprove._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesApprove._();
  @$core.override
  PurchasesApprove createEmptyInstance() => PurchasesApprove._();
  @$core.pragma('dart2js:noInline')
  static PurchasesApprove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesApprove>(
          PurchasesApprove.$_createMessage);
  static PurchasesApprove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PurchasesReject extends $pb.GeneratedMessage {
  factory PurchasesReject({
    $core.List<$core.int>? id,
    $core.String? reason,
  }) {
    final result = PurchasesReject._();
    if (id != null) result.id = id;
    if (reason != null) result.reason = reason;
    return result;
  }

  PurchasesReject._();

  factory PurchasesReject.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesReject()..mergeFromBuffer(data, registry);
  factory PurchasesReject.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesReject()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesReject',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesReject.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesReject clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesReject copyWith(void Function(PurchasesReject) updates) =>
      super.copyWith((message) => updates(message as PurchasesReject))
          as PurchasesReject;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesReject() / PurchasesReject.new instead')
  static PurchasesReject create() => PurchasesReject._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesReject._();
  @$core.override
  PurchasesReject createEmptyInstance() => PurchasesReject._();
  @$core.pragma('dart2js:noInline')
  static PurchasesReject getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesReject>(
          PurchasesReject.$_createMessage);
  static PurchasesReject? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get reason => $_getSZ(1);
  @$pb.TagNumber(2)
  set reason($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReason() => $_has(1);
  @$pb.TagNumber(2)
  void clearReason() => $_clearField(2);
}

class PurchasesRevise extends $pb.GeneratedMessage {
  factory PurchasesRevise({
    $core.List<$core.int>? id,
  }) {
    final result = PurchasesRevise._();
    if (id != null) result.id = id;
    return result;
  }

  PurchasesRevise._();

  factory PurchasesRevise.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesRevise()..mergeFromBuffer(data, registry);
  factory PurchasesRevise.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesRevise()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesRevise',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesRevise.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesRevise clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesRevise copyWith(void Function(PurchasesRevise) updates) =>
      super.copyWith((message) => updates(message as PurchasesRevise))
          as PurchasesRevise;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesRevise() / PurchasesRevise.new instead')
  static PurchasesRevise create() => PurchasesRevise._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesRevise._();
  @$core.override
  PurchasesRevise createEmptyInstance() => PurchasesRevise._();
  @$core.pragma('dart2js:noInline')
  static PurchasesRevise getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesRevise>(
          PurchasesRevise.$_createMessage);
  static PurchasesRevise? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PurchasesRelease extends $pb.GeneratedMessage {
  factory PurchasesRelease({
    $core.List<$core.int>? id,
    $core.List<$core.int>? expense,
    $fixnum.Int64? method,
    $core.String? reference,
  }) {
    final result = PurchasesRelease._();
    if (id != null) result.id = id;
    if (expense != null) result.expense = expense;
    if (method != null) result.method = method;
    if (reference != null) result.reference = reference;
    return result;
  }

  PurchasesRelease._();

  factory PurchasesRelease.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesRelease()..mergeFromBuffer(data, registry);
  factory PurchasesRelease.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesRelease()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesRelease',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesRelease.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'expense', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'method', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'reference')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesRelease clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesRelease copyWith(void Function(PurchasesRelease) updates) =>
      super.copyWith((message) => updates(message as PurchasesRelease))
          as PurchasesRelease;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesRelease() / PurchasesRelease.new instead')
  static PurchasesRelease create() => PurchasesRelease._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesRelease._();
  @$core.override
  PurchasesRelease createEmptyInstance() => PurchasesRelease._();
  @$core.pragma('dart2js:noInline')
  static PurchasesRelease getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesRelease>(
          PurchasesRelease.$_createMessage);
  static PurchasesRelease? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get expense => $_getN(1);
  @$pb.TagNumber(2)
  set expense($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasExpense() => $_has(1);
  @$pb.TagNumber(2)
  void clearExpense() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get method => $_getI64(2);
  @$pb.TagNumber(3)
  set method($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMethod() => $_has(2);
  @$pb.TagNumber(3)
  void clearMethod() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get reference => $_getSZ(3);
  @$pb.TagNumber(4)
  set reference($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReference() => $_has(3);
  @$pb.TagNumber(4)
  void clearReference() => $_clearField(4);
}

class PurchasesClose extends $pb.GeneratedMessage {
  factory PurchasesClose({
    $core.List<$core.int>? id,
    $core.String? note,
  }) {
    final result = PurchasesClose._();
    if (id != null) result.id = id;
    if (note != null) result.note = note;
    return result;
  }

  PurchasesClose._();

  factory PurchasesClose.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesClose()..mergeFromBuffer(data, registry);
  factory PurchasesClose.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesClose()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesClose',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesClose.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesClose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesClose copyWith(void Function(PurchasesClose) updates) =>
      super.copyWith((message) => updates(message as PurchasesClose))
          as PurchasesClose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesClose() / PurchasesClose.new instead')
  static PurchasesClose create() => PurchasesClose._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesClose._();
  @$core.override
  PurchasesClose createEmptyInstance() => PurchasesClose._();
  @$core.pragma('dart2js:noInline')
  static PurchasesClose getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesClose>(
          PurchasesClose.$_createMessage);
  static PurchasesClose? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get note => $_getSZ(1);
  @$pb.TagNumber(2)
  set note($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNote() => $_has(1);
  @$pb.TagNumber(2)
  void clearNote() => $_clearField(2);
}

class PurchasesDiscard extends $pb.GeneratedMessage {
  factory PurchasesDiscard({
    $core.List<$core.int>? id,
  }) {
    final result = PurchasesDiscard._();
    if (id != null) result.id = id;
    return result;
  }

  PurchasesDiscard._();

  factory PurchasesDiscard.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesDiscard()..mergeFromBuffer(data, registry);
  factory PurchasesDiscard.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PurchasesDiscard()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PurchasesDiscard',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PurchasesDiscard.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesDiscard clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PurchasesDiscard copyWith(void Function(PurchasesDiscard) updates) =>
      super.copyWith((message) => updates(message as PurchasesDiscard))
          as PurchasesDiscard;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PurchasesDiscard() / PurchasesDiscard.new instead')
  static PurchasesDiscard create() => PurchasesDiscard._();
  static $pb.GeneratedMessage $_createMessage() => PurchasesDiscard._();
  @$core.override
  PurchasesDiscard createEmptyInstance() => PurchasesDiscard._();
  @$core.pragma('dart2js:noInline')
  static PurchasesDiscard getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PurchasesDiscard>(
          PurchasesDiscard.$_createMessage);
  static PurchasesDiscard? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NeedsAdd extends $pb.GeneratedMessage {
  factory NeedsAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? purchase,
    $core.String? name,
    $fixnum.Int64? quantity,
    $core.String? unit,
    $fixnum.Int64? price,
    $fixnum.Int64? kind,
    $fixnum.Int64? position,
  }) {
    final result = NeedsAdd._();
    if (id != null) result.id = id;
    if (purchase != null) result.purchase = purchase;
    if (name != null) result.name = name;
    if (quantity != null) result.quantity = quantity;
    if (unit != null) result.unit = unit;
    if (price != null) result.price = price;
    if (kind != null) result.kind = kind;
    if (position != null) result.position = position;
    return result;
  }

  NeedsAdd._();

  factory NeedsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsAdd()..mergeFromBuffer(data, registry);
  factory NeedsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NeedsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NeedsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'purchase', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'quantity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(5, _omitFieldNames ? '' : 'unit')
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'price', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        8, _omitFieldNames ? '' : 'position', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsAdd copyWith(void Function(NeedsAdd) updates) =>
      super.copyWith((message) => updates(message as NeedsAdd)) as NeedsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NeedsAdd() / NeedsAdd.new instead')
  static NeedsAdd create() => NeedsAdd._();
  static $pb.GeneratedMessage $_createMessage() => NeedsAdd._();
  @$core.override
  NeedsAdd createEmptyInstance() => NeedsAdd._();
  @$core.pragma('dart2js:noInline')
  static NeedsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NeedsAdd>(NeedsAdd.$_createMessage);
  static NeedsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get purchase => $_getN(1);
  @$pb.TagNumber(2)
  set purchase($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPurchase() => $_has(1);
  @$pb.TagNumber(2)
  void clearPurchase() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get quantity => $_getI64(3);
  @$pb.TagNumber(4)
  set quantity($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasQuantity() => $_has(3);
  @$pb.TagNumber(4)
  void clearQuantity() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get unit => $_getSZ(4);
  @$pb.TagNumber(5)
  set unit($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUnit() => $_has(4);
  @$pb.TagNumber(5)
  void clearUnit() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get price => $_getI64(5);
  @$pb.TagNumber(6)
  set price($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPrice() => $_has(5);
  @$pb.TagNumber(6)
  void clearPrice() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get kind => $_getI64(6);
  @$pb.TagNumber(7)
  set kind($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasKind() => $_has(6);
  @$pb.TagNumber(7)
  void clearKind() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get position => $_getI64(7);
  @$pb.TagNumber(8)
  set position($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPosition() => $_has(7);
  @$pb.TagNumber(8)
  void clearPosition() => $_clearField(8);
}

class NeedsEdit extends $pb.GeneratedMessage {
  factory NeedsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? quantity,
    $core.String? unit,
    $fixnum.Int64? price,
    $fixnum.Int64? kind,
  }) {
    final result = NeedsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (quantity != null) result.quantity = quantity;
    if (unit != null) result.unit = unit;
    if (price != null) result.price = price;
    if (kind != null) result.kind = kind;
    return result;
  }

  NeedsEdit._();

  factory NeedsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsEdit()..mergeFromBuffer(data, registry);
  factory NeedsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NeedsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NeedsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'quantity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'unit')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'price', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsEdit copyWith(void Function(NeedsEdit) updates) =>
      super.copyWith((message) => updates(message as NeedsEdit)) as NeedsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NeedsEdit() / NeedsEdit.new instead')
  static NeedsEdit create() => NeedsEdit._();
  static $pb.GeneratedMessage $_createMessage() => NeedsEdit._();
  @$core.override
  NeedsEdit createEmptyInstance() => NeedsEdit._();
  @$core.pragma('dart2js:noInline')
  static NeedsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NeedsEdit>(NeedsEdit.$_createMessage);
  static NeedsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get quantity => $_getI64(2);
  @$pb.TagNumber(3)
  set quantity($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQuantity() => $_has(2);
  @$pb.TagNumber(3)
  void clearQuantity() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get unit => $_getSZ(3);
  @$pb.TagNumber(4)
  set unit($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUnit() => $_has(3);
  @$pb.TagNumber(4)
  void clearUnit() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get price => $_getI64(4);
  @$pb.TagNumber(5)
  set price($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPrice() => $_has(4);
  @$pb.TagNumber(5)
  void clearPrice() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get kind => $_getI64(5);
  @$pb.TagNumber(6)
  set kind($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasKind() => $_has(5);
  @$pb.TagNumber(6)
  void clearKind() => $_clearField(6);
}

class NeedsRemove extends $pb.GeneratedMessage {
  factory NeedsRemove({
    $core.List<$core.int>? id,
  }) {
    final result = NeedsRemove._();
    if (id != null) result.id = id;
    return result;
  }

  NeedsRemove._();

  factory NeedsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsRemove()..mergeFromBuffer(data, registry);
  factory NeedsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NeedsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NeedsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsRemove copyWith(void Function(NeedsRemove) updates) =>
      super.copyWith((message) => updates(message as NeedsRemove))
          as NeedsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NeedsRemove() / NeedsRemove.new instead')
  static NeedsRemove create() => NeedsRemove._();
  static $pb.GeneratedMessage $_createMessage() => NeedsRemove._();
  @$core.override
  NeedsRemove createEmptyInstance() => NeedsRemove._();
  @$core.pragma('dart2js:noInline')
  static NeedsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NeedsRemove>(
          NeedsRemove.$_createMessage);
  static NeedsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NeedsLink extends $pb.GeneratedMessage {
  factory NeedsLink({
    $core.List<$core.int>? need,
    $core.List<$core.int>? stock,
  }) {
    final result = NeedsLink._();
    if (need != null) result.need = need;
    if (stock != null) result.stock = stock;
    return result;
  }

  NeedsLink._();

  factory NeedsLink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsLink()..mergeFromBuffer(data, registry);
  factory NeedsLink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NeedsLink()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NeedsLink',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: NeedsLink.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'need', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'stock', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsLink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedsLink copyWith(void Function(NeedsLink) updates) =>
      super.copyWith((message) => updates(message as NeedsLink)) as NeedsLink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NeedsLink() / NeedsLink.new instead')
  static NeedsLink create() => NeedsLink._();
  static $pb.GeneratedMessage $_createMessage() => NeedsLink._();
  @$core.override
  NeedsLink createEmptyInstance() => NeedsLink._();
  @$core.pragma('dart2js:noInline')
  static NeedsLink getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NeedsLink>(NeedsLink.$_createMessage);
  static NeedsLink? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get need => $_getN(0);
  @$pb.TagNumber(1)
  set need($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNeed() => $_has(0);
  @$pb.TagNumber(1)
  void clearNeed() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get stock => $_getN(1);
  @$pb.TagNumber(2)
  set stock($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStock() => $_has(1);
  @$pb.TagNumber(2)
  void clearStock() => $_clearField(2);
}

class DeliveriesReceive extends $pb.GeneratedMessage {
  factory DeliveriesReceive({
    $core.List<$core.int>? id,
    $core.List<$core.int>? need,
    $fixnum.Int64? quantity,
    $fixnum.Int64? price,
    $fixnum.Int64? day,
    $core.String? note,
  }) {
    final result = DeliveriesReceive._();
    if (id != null) result.id = id;
    if (need != null) result.need = need;
    if (quantity != null) result.quantity = quantity;
    if (price != null) result.price = price;
    if (day != null) result.day = day;
    if (note != null) result.note = note;
    return result;
  }

  DeliveriesReceive._();

  factory DeliveriesReceive.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveriesReceive()..mergeFromBuffer(data, registry);
  factory DeliveriesReceive.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeliveriesReceive()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeliveriesReceive',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: DeliveriesReceive.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'need', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'quantity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'price', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveriesReceive clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeliveriesReceive copyWith(void Function(DeliveriesReceive) updates) =>
      super.copyWith((message) => updates(message as DeliveriesReceive))
          as DeliveriesReceive;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeliveriesReceive() / DeliveriesReceive.new instead')
  static DeliveriesReceive create() => DeliveriesReceive._();
  static $pb.GeneratedMessage $_createMessage() => DeliveriesReceive._();
  @$core.override
  DeliveriesReceive createEmptyInstance() => DeliveriesReceive._();
  @$core.pragma('dart2js:noInline')
  static DeliveriesReceive getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeliveriesReceive>(
          DeliveriesReceive.$_createMessage);
  static DeliveriesReceive? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get need => $_getN(1);
  @$pb.TagNumber(2)
  set need($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNeed() => $_has(1);
  @$pb.TagNumber(2)
  void clearNeed() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get quantity => $_getI64(2);
  @$pb.TagNumber(3)
  set quantity($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQuantity() => $_has(2);
  @$pb.TagNumber(3)
  void clearQuantity() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get price => $_getI64(3);
  @$pb.TagNumber(4)
  set price($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPrice() => $_has(3);
  @$pb.TagNumber(4)
  void clearPrice() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get day => $_getI64(4);
  @$pb.TagNumber(5)
  set day($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDay() => $_has(4);
  @$pb.TagNumber(5)
  void clearDay() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get note => $_getSZ(5);
  @$pb.TagNumber(6)
  set note($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNote() => $_has(5);
  @$pb.TagNumber(6)
  void clearNote() => $_clearField(6);
}

class PaySet extends $pb.GeneratedMessage {
  factory PaySet({
    $core.List<$core.int>? user,
    $fixnum.Int64? basic,
    $core.String? note,
  }) {
    final result = PaySet._();
    if (user != null) result.user = user;
    if (basic != null) result.basic = basic;
    if (note != null) result.note = note;
    return result;
  }

  PaySet._();

  factory PaySet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaySet()..mergeFromBuffer(data, registry);
  factory PaySet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PaySet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PaySet',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: PaySet.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'basic', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaySet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PaySet copyWith(void Function(PaySet) updates) =>
      super.copyWith((message) => updates(message as PaySet)) as PaySet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PaySet() / PaySet.new instead')
  static PaySet create() => PaySet._();
  static $pb.GeneratedMessage $_createMessage() => PaySet._();
  @$core.override
  PaySet createEmptyInstance() => PaySet._();
  @$core.pragma('dart2js:noInline')
  static PaySet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PaySet>(PaySet.$_createMessage);
  static PaySet? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get user => $_getN(0);
  @$pb.TagNumber(1)
  set user($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUser() => $_has(0);
  @$pb.TagNumber(1)
  void clearUser() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get basic => $_getI64(1);
  @$pb.TagNumber(2)
  set basic($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBasic() => $_has(1);
  @$pb.TagNumber(2)
  void clearBasic() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get note => $_getSZ(2);
  @$pb.TagNumber(3)
  set note($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNote() => $_has(2);
  @$pb.TagNumber(3)
  void clearNote() => $_clearField(3);
}

class AdjustsAdd extends $pb.GeneratedMessage {
  factory AdjustsAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? user,
    $fixnum.Int64? kind,
    $core.String? name,
    $fixnum.Int64? amount,
  }) {
    final result = AdjustsAdd._();
    if (id != null) result.id = id;
    if (user != null) result.user = user;
    if (kind != null) result.kind = kind;
    if (name != null) result.name = name;
    if (amount != null) result.amount = amount;
    return result;
  }

  AdjustsAdd._();

  factory AdjustsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdjustsAdd()..mergeFromBuffer(data, registry);
  factory AdjustsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdjustsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdjustsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AdjustsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'amount', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdjustsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdjustsAdd copyWith(void Function(AdjustsAdd) updates) =>
      super.copyWith((message) => updates(message as AdjustsAdd)) as AdjustsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdjustsAdd() / AdjustsAdd.new instead')
  static AdjustsAdd create() => AdjustsAdd._();
  static $pb.GeneratedMessage $_createMessage() => AdjustsAdd._();
  @$core.override
  AdjustsAdd createEmptyInstance() => AdjustsAdd._();
  @$core.pragma('dart2js:noInline')
  static AdjustsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdjustsAdd>(AdjustsAdd.$_createMessage);
  static AdjustsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get user => $_getN(1);
  @$pb.TagNumber(2)
  set user($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUser() => $_has(1);
  @$pb.TagNumber(2)
  void clearUser() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get name => $_getSZ(3);
  @$pb.TagNumber(4)
  set name($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasName() => $_has(3);
  @$pb.TagNumber(4)
  void clearName() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get amount => $_getI64(4);
  @$pb.TagNumber(5)
  set amount($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAmount() => $_has(4);
  @$pb.TagNumber(5)
  void clearAmount() => $_clearField(5);
}

class AdjustsRemove extends $pb.GeneratedMessage {
  factory AdjustsRemove({
    $core.List<$core.int>? id,
  }) {
    final result = AdjustsRemove._();
    if (id != null) result.id = id;
    return result;
  }

  AdjustsRemove._();

  factory AdjustsRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdjustsRemove()..mergeFromBuffer(data, registry);
  factory AdjustsRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdjustsRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdjustsRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AdjustsRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdjustsRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdjustsRemove copyWith(void Function(AdjustsRemove) updates) =>
      super.copyWith((message) => updates(message as AdjustsRemove))
          as AdjustsRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdjustsRemove() / AdjustsRemove.new instead')
  static AdjustsRemove create() => AdjustsRemove._();
  static $pb.GeneratedMessage $_createMessage() => AdjustsRemove._();
  @$core.override
  AdjustsRemove createEmptyInstance() => AdjustsRemove._();
  @$core.pragma('dart2js:noInline')
  static AdjustsRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AdjustsRemove>(
          AdjustsRemove.$_createMessage);
  static AdjustsRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class RunsCreate extends $pb.GeneratedMessage {
  factory RunsCreate({
    $core.List<$core.int>? id,
    $fixnum.Int64? month,
  }) {
    final result = RunsCreate._();
    if (id != null) result.id = id;
    if (month != null) result.month = month;
    return result;
  }

  RunsCreate._();

  factory RunsCreate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsCreate()..mergeFromBuffer(data, registry);
  factory RunsCreate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsCreate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RunsCreate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RunsCreate.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'month', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsCreate copyWith(void Function(RunsCreate) updates) =>
      super.copyWith((message) => updates(message as RunsCreate)) as RunsCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RunsCreate() / RunsCreate.new instead')
  static RunsCreate create() => RunsCreate._();
  static $pb.GeneratedMessage $_createMessage() => RunsCreate._();
  @$core.override
  RunsCreate createEmptyInstance() => RunsCreate._();
  @$core.pragma('dart2js:noInline')
  static RunsCreate getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RunsCreate>(RunsCreate.$_createMessage);
  static RunsCreate? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get month => $_getI64(1);
  @$pb.TagNumber(2)
  set month($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMonth() => $_has(1);
  @$pb.TagNumber(2)
  void clearMonth() => $_clearField(2);
}

class RunsRefresh extends $pb.GeneratedMessage {
  factory RunsRefresh({
    $core.List<$core.int>? id,
  }) {
    final result = RunsRefresh._();
    if (id != null) result.id = id;
    return result;
  }

  RunsRefresh._();

  factory RunsRefresh.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsRefresh()..mergeFromBuffer(data, registry);
  factory RunsRefresh.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsRefresh()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RunsRefresh',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RunsRefresh.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsRefresh clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsRefresh copyWith(void Function(RunsRefresh) updates) =>
      super.copyWith((message) => updates(message as RunsRefresh))
          as RunsRefresh;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RunsRefresh() / RunsRefresh.new instead')
  static RunsRefresh create() => RunsRefresh._();
  static $pb.GeneratedMessage $_createMessage() => RunsRefresh._();
  @$core.override
  RunsRefresh createEmptyInstance() => RunsRefresh._();
  @$core.pragma('dart2js:noInline')
  static RunsRefresh getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RunsRefresh>(
          RunsRefresh.$_createMessage);
  static RunsRefresh? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class RunsApprove extends $pb.GeneratedMessage {
  factory RunsApprove({
    $core.List<$core.int>? id,
  }) {
    final result = RunsApprove._();
    if (id != null) result.id = id;
    return result;
  }

  RunsApprove._();

  factory RunsApprove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsApprove()..mergeFromBuffer(data, registry);
  factory RunsApprove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsApprove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RunsApprove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RunsApprove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsApprove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsApprove copyWith(void Function(RunsApprove) updates) =>
      super.copyWith((message) => updates(message as RunsApprove))
          as RunsApprove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RunsApprove() / RunsApprove.new instead')
  static RunsApprove create() => RunsApprove._();
  static $pb.GeneratedMessage $_createMessage() => RunsApprove._();
  @$core.override
  RunsApprove createEmptyInstance() => RunsApprove._();
  @$core.pragma('dart2js:noInline')
  static RunsApprove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RunsApprove>(
          RunsApprove.$_createMessage);
  static RunsApprove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class RunsPay extends $pb.GeneratedMessage {
  factory RunsPay({
    $core.List<$core.int>? id,
    $fixnum.Int64? method,
    $core.String? reference,
  }) {
    final result = RunsPay._();
    if (id != null) result.id = id;
    if (method != null) result.method = method;
    if (reference != null) result.reference = reference;
    return result;
  }

  RunsPay._();

  factory RunsPay.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsPay()..mergeFromBuffer(data, registry);
  factory RunsPay.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsPay()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RunsPay',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RunsPay.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'method', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'reference')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsPay clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsPay copyWith(void Function(RunsPay) updates) =>
      super.copyWith((message) => updates(message as RunsPay)) as RunsPay;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RunsPay() / RunsPay.new instead')
  static RunsPay create() => RunsPay._();
  static $pb.GeneratedMessage $_createMessage() => RunsPay._();
  @$core.override
  RunsPay createEmptyInstance() => RunsPay._();
  @$core.pragma('dart2js:noInline')
  static RunsPay getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RunsPay>(RunsPay.$_createMessage);
  static RunsPay? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get method => $_getI64(1);
  @$pb.TagNumber(2)
  set method($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMethod() => $_has(1);
  @$pb.TagNumber(2)
  void clearMethod() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get reference => $_getSZ(2);
  @$pb.TagNumber(3)
  set reference($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasReference() => $_has(2);
  @$pb.TagNumber(3)
  void clearReference() => $_clearField(3);
}

class RunsDiscard extends $pb.GeneratedMessage {
  factory RunsDiscard({
    $core.List<$core.int>? id,
  }) {
    final result = RunsDiscard._();
    if (id != null) result.id = id;
    return result;
  }

  RunsDiscard._();

  factory RunsDiscard.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsDiscard()..mergeFromBuffer(data, registry);
  factory RunsDiscard.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RunsDiscard()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RunsDiscard',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RunsDiscard.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsDiscard clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RunsDiscard copyWith(void Function(RunsDiscard) updates) =>
      super.copyWith((message) => updates(message as RunsDiscard))
          as RunsDiscard;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RunsDiscard() / RunsDiscard.new instead')
  static RunsDiscard create() => RunsDiscard._();
  static $pb.GeneratedMessage $_createMessage() => RunsDiscard._();
  @$core.override
  RunsDiscard createEmptyInstance() => RunsDiscard._();
  @$core.pragma('dart2js:noInline')
  static RunsDiscard getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RunsDiscard>(
          RunsDiscard.$_createMessage);
  static RunsDiscard? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ClosingsClose extends $pb.GeneratedMessage {
  factory ClosingsClose({
    $core.List<$core.int>? id,
    $fixnum.Int64? kind,
    $core.List<$core.int>? term,
    $fixnum.Int64? month,
  }) {
    final result = ClosingsClose._();
    if (id != null) result.id = id;
    if (kind != null) result.kind = kind;
    if (term != null) result.term = term;
    if (month != null) result.month = month;
    return result;
  }

  ClosingsClose._();

  factory ClosingsClose.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ClosingsClose()..mergeFromBuffer(data, registry);
  factory ClosingsClose.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ClosingsClose()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ClosingsClose',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ClosingsClose.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'month', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ClosingsClose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ClosingsClose copyWith(void Function(ClosingsClose) updates) =>
      super.copyWith((message) => updates(message as ClosingsClose))
          as ClosingsClose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ClosingsClose() / ClosingsClose.new instead')
  static ClosingsClose create() => ClosingsClose._();
  static $pb.GeneratedMessage $_createMessage() => ClosingsClose._();
  @$core.override
  ClosingsClose createEmptyInstance() => ClosingsClose._();
  @$core.pragma('dart2js:noInline')
  static ClosingsClose getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ClosingsClose>(
          ClosingsClose.$_createMessage);
  static ClosingsClose? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get kind => $_getI64(1);
  @$pb.TagNumber(2)
  set kind($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKind() => $_has(1);
  @$pb.TagNumber(2)
  void clearKind() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get term => $_getN(2);
  @$pb.TagNumber(3)
  set term($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTerm() => $_has(2);
  @$pb.TagNumber(3)
  void clearTerm() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get month => $_getI64(3);
  @$pb.TagNumber(4)
  set month($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMonth() => $_has(3);
  @$pb.TagNumber(4)
  void clearMonth() => $_clearField(4);
}

class ClosingsReopen extends $pb.GeneratedMessage {
  factory ClosingsReopen({
    $core.List<$core.int>? id,
    $core.String? reason,
  }) {
    final result = ClosingsReopen._();
    if (id != null) result.id = id;
    if (reason != null) result.reason = reason;
    return result;
  }

  ClosingsReopen._();

  factory ClosingsReopen.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ClosingsReopen()..mergeFromBuffer(data, registry);
  factory ClosingsReopen.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ClosingsReopen()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ClosingsReopen',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ClosingsReopen.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ClosingsReopen clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ClosingsReopen copyWith(void Function(ClosingsReopen) updates) =>
      super.copyWith((message) => updates(message as ClosingsReopen))
          as ClosingsReopen;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ClosingsReopen() / ClosingsReopen.new instead')
  static ClosingsReopen create() => ClosingsReopen._();
  static $pb.GeneratedMessage $_createMessage() => ClosingsReopen._();
  @$core.override
  ClosingsReopen createEmptyInstance() => ClosingsReopen._();
  @$core.pragma('dart2js:noInline')
  static ClosingsReopen getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ClosingsReopen>(
          ClosingsReopen.$_createMessage);
  static ClosingsReopen? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get reason => $_getSZ(1);
  @$pb.TagNumber(2)
  set reason($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReason() => $_has(1);
  @$pb.TagNumber(2)
  void clearReason() => $_clearField(2);
}

class StoresAdd extends $pb.GeneratedMessage {
  factory StoresAdd({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? kind,
  }) {
    final result = StoresAdd._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (kind != null) result.kind = kind;
    return result;
  }

  StoresAdd._();

  factory StoresAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoresAdd()..mergeFromBuffer(data, registry);
  factory StoresAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoresAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StoresAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StoresAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoresAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoresAdd copyWith(void Function(StoresAdd) updates) =>
      super.copyWith((message) => updates(message as StoresAdd)) as StoresAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StoresAdd() / StoresAdd.new instead')
  static StoresAdd create() => StoresAdd._();
  static $pb.GeneratedMessage $_createMessage() => StoresAdd._();
  @$core.override
  StoresAdd createEmptyInstance() => StoresAdd._();
  @$core.pragma('dart2js:noInline')
  static StoresAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StoresAdd>(StoresAdd.$_createMessage);
  static StoresAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);
}

class StoresRename extends $pb.GeneratedMessage {
  factory StoresRename({
    $core.List<$core.int>? id,
    $core.String? name,
  }) {
    final result = StoresRename._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    return result;
  }

  StoresRename._();

  factory StoresRename.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoresRename()..mergeFromBuffer(data, registry);
  factory StoresRename.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoresRename()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StoresRename',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StoresRename.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoresRename clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoresRename copyWith(void Function(StoresRename) updates) =>
      super.copyWith((message) => updates(message as StoresRename))
          as StoresRename;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StoresRename() / StoresRename.new instead')
  static StoresRename create() => StoresRename._();
  static $pb.GeneratedMessage $_createMessage() => StoresRename._();
  @$core.override
  StoresRename createEmptyInstance() => StoresRename._();
  @$core.pragma('dart2js:noInline')
  static StoresRename getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StoresRename>(
          StoresRename.$_createMessage);
  static StoresRename? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class StockAdd extends $pb.GeneratedMessage {
  factory StockAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? store,
    $core.String? name,
    $core.String? unit,
    $fixnum.Int64? low,
    $core.String? hazard,
    $core.String? note,
  }) {
    final result = StockAdd._();
    if (id != null) result.id = id;
    if (store != null) result.store = store;
    if (name != null) result.name = name;
    if (unit != null) result.unit = unit;
    if (low != null) result.low = low;
    if (hazard != null) result.hazard = hazard;
    if (note != null) result.note = note;
    return result;
  }

  StockAdd._();

  factory StockAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StockAdd()..mergeFromBuffer(data, registry);
  factory StockAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StockAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StockAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StockAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'store', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'unit')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'low', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'hazard')
    ..aOS(7, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StockAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StockAdd copyWith(void Function(StockAdd) updates) =>
      super.copyWith((message) => updates(message as StockAdd)) as StockAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StockAdd() / StockAdd.new instead')
  static StockAdd create() => StockAdd._();
  static $pb.GeneratedMessage $_createMessage() => StockAdd._();
  @$core.override
  StockAdd createEmptyInstance() => StockAdd._();
  @$core.pragma('dart2js:noInline')
  static StockAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StockAdd>(StockAdd.$_createMessage);
  static StockAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get store => $_getN(1);
  @$pb.TagNumber(2)
  set store($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStore() => $_has(1);
  @$pb.TagNumber(2)
  void clearStore() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get unit => $_getSZ(3);
  @$pb.TagNumber(4)
  set unit($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUnit() => $_has(3);
  @$pb.TagNumber(4)
  void clearUnit() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get low => $_getI64(4);
  @$pb.TagNumber(5)
  set low($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLow() => $_has(4);
  @$pb.TagNumber(5)
  void clearLow() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get hazard => $_getSZ(5);
  @$pb.TagNumber(6)
  set hazard($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHazard() => $_has(5);
  @$pb.TagNumber(6)
  void clearHazard() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get note => $_getSZ(6);
  @$pb.TagNumber(7)
  set note($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasNote() => $_has(6);
  @$pb.TagNumber(7)
  void clearNote() => $_clearField(7);
}

class StockArchive extends $pb.GeneratedMessage {
  factory StockArchive({
    $core.List<$core.int>? id,
    $core.bool? archived,
  }) {
    final result = StockArchive._();
    if (id != null) result.id = id;
    if (archived != null) result.archived = archived;
    return result;
  }

  StockArchive._();

  factory StockArchive.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StockArchive()..mergeFromBuffer(data, registry);
  factory StockArchive.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StockArchive()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StockArchive',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StockArchive.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'archived')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StockArchive clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StockArchive copyWith(void Function(StockArchive) updates) =>
      super.copyWith((message) => updates(message as StockArchive))
          as StockArchive;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StockArchive() / StockArchive.new instead')
  static StockArchive create() => StockArchive._();
  static $pb.GeneratedMessage $_createMessage() => StockArchive._();
  @$core.override
  StockArchive createEmptyInstance() => StockArchive._();
  @$core.pragma('dart2js:noInline')
  static StockArchive getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StockArchive>(
          StockArchive.$_createMessage);
  static StockArchive? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get archived => $_getBF(1);
  @$pb.TagNumber(2)
  set archived($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasArchived() => $_has(1);
  @$pb.TagNumber(2)
  void clearArchived() => $_clearField(2);
}

class StockEdit extends $pb.GeneratedMessage {
  factory StockEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? unit,
    $fixnum.Int64? low,
    $core.String? hazard,
    $core.String? note,
  }) {
    final result = StockEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (unit != null) result.unit = unit;
    if (low != null) result.low = low;
    if (hazard != null) result.hazard = hazard;
    if (note != null) result.note = note;
    return result;
  }

  StockEdit._();

  factory StockEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StockEdit()..mergeFromBuffer(data, registry);
  factory StockEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StockEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StockEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: StockEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'unit')
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'low', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(5, _omitFieldNames ? '' : 'hazard')
    ..aOS(6, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StockEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StockEdit copyWith(void Function(StockEdit) updates) =>
      super.copyWith((message) => updates(message as StockEdit)) as StockEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StockEdit() / StockEdit.new instead')
  static StockEdit create() => StockEdit._();
  static $pb.GeneratedMessage $_createMessage() => StockEdit._();
  @$core.override
  StockEdit createEmptyInstance() => StockEdit._();
  @$core.pragma('dart2js:noInline')
  static StockEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StockEdit>(StockEdit.$_createMessage);
  static StockEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get unit => $_getSZ(2);
  @$pb.TagNumber(3)
  set unit($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUnit() => $_has(2);
  @$pb.TagNumber(3)
  void clearUnit() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get low => $_getI64(3);
  @$pb.TagNumber(4)
  set low($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLow() => $_has(3);
  @$pb.TagNumber(4)
  void clearLow() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get hazard => $_getSZ(4);
  @$pb.TagNumber(5)
  set hazard($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHazard() => $_has(4);
  @$pb.TagNumber(5)
  void clearHazard() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get note => $_getSZ(5);
  @$pb.TagNumber(6)
  set note($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNote() => $_has(5);
  @$pb.TagNumber(6)
  void clearNote() => $_clearField(6);
}

class MovementsReceive extends $pb.GeneratedMessage {
  factory MovementsReceive({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? qty,
    $fixnum.Int64? cost,
    $core.String? code,
    $fixnum.Int64? expiry,
    $core.String? reason,
    $fixnum.Int64? refkind,
    $core.List<$core.int>? ref,
  }) {
    final result = MovementsReceive._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (qty != null) result.qty = qty;
    if (cost != null) result.cost = cost;
    if (code != null) result.code = code;
    if (expiry != null) result.expiry = expiry;
    if (reason != null) result.reason = reason;
    if (refkind != null) result.refkind = refkind;
    if (ref != null) result.ref = ref;
    return result;
  }

  MovementsReceive._();

  factory MovementsReceive.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsReceive()..mergeFromBuffer(data, registry);
  factory MovementsReceive.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsReceive()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MovementsReceive',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MovementsReceive.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'qty', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'cost', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(5, _omitFieldNames ? '' : 'code')
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'expiry', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(7, _omitFieldNames ? '' : 'reason')
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'refkind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'ref', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsReceive clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsReceive copyWith(void Function(MovementsReceive) updates) =>
      super.copyWith((message) => updates(message as MovementsReceive))
          as MovementsReceive;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MovementsReceive() / MovementsReceive.new instead')
  static MovementsReceive create() => MovementsReceive._();
  static $pb.GeneratedMessage $_createMessage() => MovementsReceive._();
  @$core.override
  MovementsReceive createEmptyInstance() => MovementsReceive._();
  @$core.pragma('dart2js:noInline')
  static MovementsReceive getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MovementsReceive>(
          MovementsReceive.$_createMessage);
  static MovementsReceive? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get qty => $_getI64(2);
  @$pb.TagNumber(3)
  set qty($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQty() => $_has(2);
  @$pb.TagNumber(3)
  void clearQty() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get cost => $_getI64(3);
  @$pb.TagNumber(4)
  set cost($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCost() => $_has(3);
  @$pb.TagNumber(4)
  void clearCost() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get code => $_getSZ(4);
  @$pb.TagNumber(5)
  set code($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCode() => $_has(4);
  @$pb.TagNumber(5)
  void clearCode() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get expiry => $_getI64(5);
  @$pb.TagNumber(6)
  set expiry($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExpiry() => $_has(5);
  @$pb.TagNumber(6)
  void clearExpiry() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get reason => $_getSZ(6);
  @$pb.TagNumber(7)
  set reason($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReason() => $_has(6);
  @$pb.TagNumber(7)
  void clearReason() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get refkind => $_getI64(7);
  @$pb.TagNumber(8)
  set refkind($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRefkind() => $_has(7);
  @$pb.TagNumber(8)
  void clearRefkind() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.List<$core.int> get ref => $_getN(8);
  @$pb.TagNumber(9)
  set ref($core.List<$core.int> value) => $_setBytes(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRef() => $_has(8);
  @$pb.TagNumber(9)
  void clearRef() => $_clearField(9);
}

class MovementsOut extends $pb.GeneratedMessage {
  factory MovementsOut({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? kind,
    $fixnum.Int64? qty,
    $core.List<$core.int>? batch,
    $fixnum.Int64? cost,
    $core.String? reason,
    $fixnum.Int64? refkind,
    $core.List<$core.int>? ref,
  }) {
    final result = MovementsOut._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (kind != null) result.kind = kind;
    if (qty != null) result.qty = qty;
    if (batch != null) result.batch = batch;
    if (cost != null) result.cost = cost;
    if (reason != null) result.reason = reason;
    if (refkind != null) result.refkind = refkind;
    if (ref != null) result.ref = ref;
    return result;
  }

  MovementsOut._();

  factory MovementsOut.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsOut()..mergeFromBuffer(data, registry);
  factory MovementsOut.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsOut()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MovementsOut',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MovementsOut.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'qty', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'batch', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'cost', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(7, _omitFieldNames ? '' : 'reason')
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'refkind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        9, _omitFieldNames ? '' : 'ref', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsOut clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsOut copyWith(void Function(MovementsOut) updates) =>
      super.copyWith((message) => updates(message as MovementsOut))
          as MovementsOut;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MovementsOut() / MovementsOut.new instead')
  static MovementsOut create() => MovementsOut._();
  static $pb.GeneratedMessage $_createMessage() => MovementsOut._();
  @$core.override
  MovementsOut createEmptyInstance() => MovementsOut._();
  @$core.pragma('dart2js:noInline')
  static MovementsOut getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MovementsOut>(
          MovementsOut.$_createMessage);
  static MovementsOut? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get qty => $_getI64(3);
  @$pb.TagNumber(4)
  set qty($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasQty() => $_has(3);
  @$pb.TagNumber(4)
  void clearQty() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get batch => $_getN(4);
  @$pb.TagNumber(5)
  set batch($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBatch() => $_has(4);
  @$pb.TagNumber(5)
  void clearBatch() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get cost => $_getI64(5);
  @$pb.TagNumber(6)
  set cost($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCost() => $_has(5);
  @$pb.TagNumber(6)
  void clearCost() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get reason => $_getSZ(6);
  @$pb.TagNumber(7)
  set reason($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReason() => $_has(6);
  @$pb.TagNumber(7)
  void clearReason() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get refkind => $_getI64(7);
  @$pb.TagNumber(8)
  set refkind($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRefkind() => $_has(7);
  @$pb.TagNumber(8)
  void clearRefkind() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.List<$core.int> get ref => $_getN(8);
  @$pb.TagNumber(9)
  set ref($core.List<$core.int> value) => $_setBytes(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRef() => $_has(8);
  @$pb.TagNumber(9)
  void clearRef() => $_clearField(9);
}

class MovementsBack extends $pb.GeneratedMessage {
  factory MovementsBack({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? qty,
    $core.List<$core.int>? batch,
    $core.String? reason,
    $fixnum.Int64? refkind,
    $core.List<$core.int>? ref,
  }) {
    final result = MovementsBack._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (qty != null) result.qty = qty;
    if (batch != null) result.batch = batch;
    if (reason != null) result.reason = reason;
    if (refkind != null) result.refkind = refkind;
    if (ref != null) result.ref = ref;
    return result;
  }

  MovementsBack._();

  factory MovementsBack.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsBack()..mergeFromBuffer(data, registry);
  factory MovementsBack.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsBack()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MovementsBack',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MovementsBack.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'qty', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'batch', $pb.PbFieldType.OY)
    ..aOS(5, _omitFieldNames ? '' : 'reason')
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'refkind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'ref', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsBack clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsBack copyWith(void Function(MovementsBack) updates) =>
      super.copyWith((message) => updates(message as MovementsBack))
          as MovementsBack;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MovementsBack() / MovementsBack.new instead')
  static MovementsBack create() => MovementsBack._();
  static $pb.GeneratedMessage $_createMessage() => MovementsBack._();
  @$core.override
  MovementsBack createEmptyInstance() => MovementsBack._();
  @$core.pragma('dart2js:noInline')
  static MovementsBack getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MovementsBack>(
          MovementsBack.$_createMessage);
  static MovementsBack? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get qty => $_getI64(2);
  @$pb.TagNumber(3)
  set qty($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQty() => $_has(2);
  @$pb.TagNumber(3)
  void clearQty() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get batch => $_getN(3);
  @$pb.TagNumber(4)
  set batch($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBatch() => $_has(3);
  @$pb.TagNumber(4)
  void clearBatch() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get reason => $_getSZ(4);
  @$pb.TagNumber(5)
  set reason($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasReason() => $_has(4);
  @$pb.TagNumber(5)
  void clearReason() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get refkind => $_getI64(5);
  @$pb.TagNumber(6)
  set refkind($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRefkind() => $_has(5);
  @$pb.TagNumber(6)
  void clearRefkind() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get ref => $_getN(6);
  @$pb.TagNumber(7)
  set ref($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRef() => $_has(6);
  @$pb.TagNumber(7)
  void clearRef() => $_clearField(7);
}

class MovementsMove extends $pb.GeneratedMessage {
  factory MovementsMove({
    $core.List<$core.int>? id,
    $core.List<$core.int>? into,
    $core.List<$core.int>? item,
    $core.List<$core.int>? to,
    $fixnum.Int64? qty,
    $core.List<$core.int>? batch,
    $core.String? reason,
  }) {
    final result = MovementsMove._();
    if (id != null) result.id = id;
    if (into != null) result.into = into;
    if (item != null) result.item = item;
    if (to != null) result.to = to;
    if (qty != null) result.qty = qty;
    if (batch != null) result.batch = batch;
    if (reason != null) result.reason = reason;
    return result;
  }

  MovementsMove._();

  factory MovementsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsMove()..mergeFromBuffer(data, registry);
  factory MovementsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MovementsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MovementsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'into', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'to', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'qty', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        6, _omitFieldNames ? '' : 'batch', $pb.PbFieldType.OY)
    ..aOS(7, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsMove copyWith(void Function(MovementsMove) updates) =>
      super.copyWith((message) => updates(message as MovementsMove))
          as MovementsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MovementsMove() / MovementsMove.new instead')
  static MovementsMove create() => MovementsMove._();
  static $pb.GeneratedMessage $_createMessage() => MovementsMove._();
  @$core.override
  MovementsMove createEmptyInstance() => MovementsMove._();
  @$core.pragma('dart2js:noInline')
  static MovementsMove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MovementsMove>(
          MovementsMove.$_createMessage);
  static MovementsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get into => $_getN(1);
  @$pb.TagNumber(2)
  set into($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInto() => $_has(1);
  @$pb.TagNumber(2)
  void clearInto() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get item => $_getN(2);
  @$pb.TagNumber(3)
  set item($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasItem() => $_has(2);
  @$pb.TagNumber(3)
  void clearItem() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get to => $_getN(3);
  @$pb.TagNumber(4)
  set to($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTo() => $_has(3);
  @$pb.TagNumber(4)
  void clearTo() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get qty => $_getI64(4);
  @$pb.TagNumber(5)
  set qty($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasQty() => $_has(4);
  @$pb.TagNumber(5)
  void clearQty() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get batch => $_getN(5);
  @$pb.TagNumber(6)
  set batch($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasBatch() => $_has(5);
  @$pb.TagNumber(6)
  void clearBatch() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get reason => $_getSZ(6);
  @$pb.TagNumber(7)
  set reason($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReason() => $_has(6);
  @$pb.TagNumber(7)
  void clearReason() => $_clearField(7);
}

class MovementsFix extends $pb.GeneratedMessage {
  factory MovementsFix({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? delta,
    $core.List<$core.int>? batch,
    $core.String? reason,
  }) {
    final result = MovementsFix._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (delta != null) result.delta = delta;
    if (batch != null) result.batch = batch;
    if (reason != null) result.reason = reason;
    return result;
  }

  MovementsFix._();

  factory MovementsFix.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsFix()..mergeFromBuffer(data, registry);
  factory MovementsFix.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MovementsFix()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MovementsFix',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MovementsFix.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'delta', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'batch', $pb.PbFieldType.OY)
    ..aOS(5, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsFix clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MovementsFix copyWith(void Function(MovementsFix) updates) =>
      super.copyWith((message) => updates(message as MovementsFix))
          as MovementsFix;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MovementsFix() / MovementsFix.new instead')
  static MovementsFix create() => MovementsFix._();
  static $pb.GeneratedMessage $_createMessage() => MovementsFix._();
  @$core.override
  MovementsFix createEmptyInstance() => MovementsFix._();
  @$core.pragma('dart2js:noInline')
  static MovementsFix getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MovementsFix>(
          MovementsFix.$_createMessage);
  static MovementsFix? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get delta => $_getI64(2);
  @$pb.TagNumber(3)
  set delta($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDelta() => $_has(2);
  @$pb.TagNumber(3)
  void clearDelta() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get batch => $_getN(3);
  @$pb.TagNumber(4)
  set batch($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBatch() => $_has(3);
  @$pb.TagNumber(4)
  void clearBatch() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get reason => $_getSZ(4);
  @$pb.TagNumber(5)
  set reason($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasReason() => $_has(4);
  @$pb.TagNumber(5)
  void clearReason() => $_clearField(5);
}

class CountsCount_LinesItem extends $pb.GeneratedMessage {
  factory CountsCount_LinesItem({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? counted,
    $core.String? note,
  }) {
    final result = CountsCount_LinesItem._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (counted != null) result.counted = counted;
    if (note != null) result.note = note;
    return result;
  }

  CountsCount_LinesItem._();

  factory CountsCount_LinesItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CountsCount_LinesItem()..mergeFromBuffer(data, registry);
  factory CountsCount_LinesItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CountsCount_LinesItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CountsCount.LinesItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CountsCount_LinesItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'counted', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CountsCount_LinesItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CountsCount_LinesItem copyWith(
          void Function(CountsCount_LinesItem) updates) =>
      super.copyWith((message) => updates(message as CountsCount_LinesItem))
          as CountsCount_LinesItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CountsCount_LinesItem() / CountsCount_LinesItem.new instead')
  static CountsCount_LinesItem create() => CountsCount_LinesItem._();
  static $pb.GeneratedMessage $_createMessage() => CountsCount_LinesItem._();
  @$core.override
  CountsCount_LinesItem createEmptyInstance() => CountsCount_LinesItem._();
  @$core.pragma('dart2js:noInline')
  static CountsCount_LinesItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CountsCount_LinesItem>(
          CountsCount_LinesItem.$_createMessage);
  static CountsCount_LinesItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get counted => $_getI64(2);
  @$pb.TagNumber(3)
  set counted($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCounted() => $_has(2);
  @$pb.TagNumber(3)
  void clearCounted() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get note => $_getSZ(3);
  @$pb.TagNumber(4)
  set note($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasNote() => $_has(3);
  @$pb.TagNumber(4)
  void clearNote() => $_clearField(4);
}

class CountsCount extends $pb.GeneratedMessage {
  factory CountsCount({
    $core.List<$core.int>? store,
    $core.Iterable<CountsCount_LinesItem>? lines,
  }) {
    final result = CountsCount._();
    if (store != null) result.store = store;
    if (lines != null) result.lines.addAll(lines);
    return result;
  }

  CountsCount._();

  factory CountsCount.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CountsCount()..mergeFromBuffer(data, registry);
  factory CountsCount.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CountsCount()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CountsCount',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CountsCount.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'store', $pb.PbFieldType.OY)
    ..pPM<CountsCount_LinesItem>(2, _omitFieldNames ? '' : 'lines',
        subBuilder: CountsCount_LinesItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CountsCount clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CountsCount copyWith(void Function(CountsCount) updates) =>
      super.copyWith((message) => updates(message as CountsCount))
          as CountsCount;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CountsCount() / CountsCount.new instead')
  static CountsCount create() => CountsCount._();
  static $pb.GeneratedMessage $_createMessage() => CountsCount._();
  @$core.override
  CountsCount createEmptyInstance() => CountsCount._();
  @$core.pragma('dart2js:noInline')
  static CountsCount getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CountsCount>(
          CountsCount.$_createMessage);
  static CountsCount? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get store => $_getN(0);
  @$pb.TagNumber(1)
  set store($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStore() => $_has(0);
  @$pb.TagNumber(1)
  void clearStore() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<CountsCount_LinesItem> get lines => $_getList(1);
}

class AssetsAdd extends $pb.GeneratedMessage {
  factory AssetsAdd({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? tag,
    $core.String? category,
    $core.String? place,
    $fixnum.Int64? condition,
    $fixnum.Int64? cost,
    $core.List<$core.int>? purchase,
    $fixnum.Int64? bought,
    $core.String? note,
  }) {
    final result = AssetsAdd._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (tag != null) result.tag = tag;
    if (category != null) result.category = category;
    if (place != null) result.place = place;
    if (condition != null) result.condition = condition;
    if (cost != null) result.cost = cost;
    if (purchase != null) result.purchase = purchase;
    if (bought != null) result.bought = bought;
    if (note != null) result.note = note;
    return result;
  }

  AssetsAdd._();

  factory AssetsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetsAdd()..mergeFromBuffer(data, registry);
  factory AssetsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssetsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssetsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'tag')
    ..aOS(4, _omitFieldNames ? '' : 'category')
    ..aOS(5, _omitFieldNames ? '' : 'place')
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'condition', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'cost', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        8, _omitFieldNames ? '' : 'purchase', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(9, _omitFieldNames ? '' : 'bought', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(10, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetsAdd copyWith(void Function(AssetsAdd) updates) =>
      super.copyWith((message) => updates(message as AssetsAdd)) as AssetsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssetsAdd() / AssetsAdd.new instead')
  static AssetsAdd create() => AssetsAdd._();
  static $pb.GeneratedMessage $_createMessage() => AssetsAdd._();
  @$core.override
  AssetsAdd createEmptyInstance() => AssetsAdd._();
  @$core.pragma('dart2js:noInline')
  static AssetsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AssetsAdd>(AssetsAdd.$_createMessage);
  static AssetsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get tag => $_getSZ(2);
  @$pb.TagNumber(3)
  set tag($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTag() => $_has(2);
  @$pb.TagNumber(3)
  void clearTag() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get category => $_getSZ(3);
  @$pb.TagNumber(4)
  set category($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCategory() => $_has(3);
  @$pb.TagNumber(4)
  void clearCategory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get place => $_getSZ(4);
  @$pb.TagNumber(5)
  set place($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPlace() => $_has(4);
  @$pb.TagNumber(5)
  void clearPlace() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get condition => $_getI64(5);
  @$pb.TagNumber(6)
  set condition($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCondition() => $_has(5);
  @$pb.TagNumber(6)
  void clearCondition() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get cost => $_getI64(6);
  @$pb.TagNumber(7)
  set cost($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCost() => $_has(6);
  @$pb.TagNumber(7)
  void clearCost() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.int> get purchase => $_getN(7);
  @$pb.TagNumber(8)
  set purchase($core.List<$core.int> value) => $_setBytes(7, value);
  @$pb.TagNumber(8)
  $core.bool hasPurchase() => $_has(7);
  @$pb.TagNumber(8)
  void clearPurchase() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get bought => $_getI64(8);
  @$pb.TagNumber(9)
  set bought($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasBought() => $_has(8);
  @$pb.TagNumber(9)
  void clearBought() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get note => $_getSZ(9);
  @$pb.TagNumber(10)
  set note($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasNote() => $_has(9);
  @$pb.TagNumber(10)
  void clearNote() => $_clearField(10);
}

class AssetsEdit extends $pb.GeneratedMessage {
  factory AssetsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? category,
    $core.String? place,
    $fixnum.Int64? condition,
    $core.String? note,
  }) {
    final result = AssetsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (category != null) result.category = category;
    if (place != null) result.place = place;
    if (condition != null) result.condition = condition;
    if (note != null) result.note = note;
    return result;
  }

  AssetsEdit._();

  factory AssetsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetsEdit()..mergeFromBuffer(data, registry);
  factory AssetsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssetsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssetsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'category')
    ..aOS(4, _omitFieldNames ? '' : 'place')
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'condition', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetsEdit copyWith(void Function(AssetsEdit) updates) =>
      super.copyWith((message) => updates(message as AssetsEdit)) as AssetsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssetsEdit() / AssetsEdit.new instead')
  static AssetsEdit create() => AssetsEdit._();
  static $pb.GeneratedMessage $_createMessage() => AssetsEdit._();
  @$core.override
  AssetsEdit createEmptyInstance() => AssetsEdit._();
  @$core.pragma('dart2js:noInline')
  static AssetsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AssetsEdit>(AssetsEdit.$_createMessage);
  static AssetsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get category => $_getSZ(2);
  @$pb.TagNumber(3)
  set category($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCategory() => $_has(2);
  @$pb.TagNumber(3)
  void clearCategory() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get place => $_getSZ(3);
  @$pb.TagNumber(4)
  set place($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPlace() => $_has(3);
  @$pb.TagNumber(4)
  void clearPlace() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get condition => $_getI64(4);
  @$pb.TagNumber(5)
  set condition($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCondition() => $_has(4);
  @$pb.TagNumber(5)
  void clearCondition() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get note => $_getSZ(5);
  @$pb.TagNumber(6)
  set note($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNote() => $_has(5);
  @$pb.TagNumber(6)
  void clearNote() => $_clearField(6);
}

class AssetsStatus extends $pb.GeneratedMessage {
  factory AssetsStatus({
    $core.List<$core.int>? id,
    $fixnum.Int64? status,
    $core.String? note,
  }) {
    final result = AssetsStatus._();
    if (id != null) result.id = id;
    if (status != null) result.status = status;
    if (note != null) result.note = note;
    return result;
  }

  AssetsStatus._();

  factory AssetsStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetsStatus()..mergeFromBuffer(data, registry);
  factory AssetsStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AssetsStatus()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AssetsStatus',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: AssetsStatus.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(3, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetsStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AssetsStatus copyWith(void Function(AssetsStatus) updates) =>
      super.copyWith((message) => updates(message as AssetsStatus))
          as AssetsStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AssetsStatus() / AssetsStatus.new instead')
  static AssetsStatus create() => AssetsStatus._();
  static $pb.GeneratedMessage $_createMessage() => AssetsStatus._();
  @$core.override
  AssetsStatus createEmptyInstance() => AssetsStatus._();
  @$core.pragma('dart2js:noInline')
  static AssetsStatus getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AssetsStatus>(
          AssetsStatus.$_createMessage);
  static AssetsStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get status => $_getI64(1);
  @$pb.TagNumber(2)
  set status($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get note => $_getSZ(2);
  @$pb.TagNumber(3)
  set note($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNote() => $_has(2);
  @$pb.TagNumber(3)
  void clearNote() => $_clearField(3);
}

class ServicesLog extends $pb.GeneratedMessage {
  factory ServicesLog({
    $core.List<$core.int>? id,
    $core.List<$core.int>? asset,
    $fixnum.Int64? kind,
    $core.String? note,
    $fixnum.Int64? cost,
    $fixnum.Int64? next,
    $core.bool? done,
  }) {
    final result = ServicesLog._();
    if (id != null) result.id = id;
    if (asset != null) result.asset = asset;
    if (kind != null) result.kind = kind;
    if (note != null) result.note = note;
    if (cost != null) result.cost = cost;
    if (next != null) result.next = next;
    if (done != null) result.done = done;
    return result;
  }

  ServicesLog._();

  factory ServicesLog.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ServicesLog()..mergeFromBuffer(data, registry);
  factory ServicesLog.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ServicesLog()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServicesLog',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: ServicesLog.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'asset', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'note')
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'cost', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(6, _omitFieldNames ? '' : 'next', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(7, _omitFieldNames ? '' : 'done')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServicesLog clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServicesLog copyWith(void Function(ServicesLog) updates) =>
      super.copyWith((message) => updates(message as ServicesLog))
          as ServicesLog;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ServicesLog() / ServicesLog.new instead')
  static ServicesLog create() => ServicesLog._();
  static $pb.GeneratedMessage $_createMessage() => ServicesLog._();
  @$core.override
  ServicesLog createEmptyInstance() => ServicesLog._();
  @$core.pragma('dart2js:noInline')
  static ServicesLog getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServicesLog>(
          ServicesLog.$_createMessage);
  static ServicesLog? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get asset => $_getN(1);
  @$pb.TagNumber(2)
  set asset($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAsset() => $_has(1);
  @$pb.TagNumber(2)
  void clearAsset() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get note => $_getSZ(3);
  @$pb.TagNumber(4)
  set note($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasNote() => $_has(3);
  @$pb.TagNumber(4)
  void clearNote() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get cost => $_getI64(4);
  @$pb.TagNumber(5)
  set cost($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCost() => $_has(4);
  @$pb.TagNumber(5)
  void clearCost() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get next => $_getI64(5);
  @$pb.TagNumber(6)
  set next($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNext() => $_has(5);
  @$pb.TagNumber(6)
  void clearNext() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get done => $_getBF(6);
  @$pb.TagNumber(7)
  set done($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDone() => $_has(6);
  @$pb.TagNumber(7)
  void clearDone() => $_clearField(7);
}

class BooksAdd extends $pb.GeneratedMessage {
  factory BooksAdd({
    $core.List<$core.int>? id,
    $core.String? title,
    $core.String? author,
    $core.String? subject,
    $core.String? category,
    $core.String? shelf,
    $core.String? isbn,
  }) {
    final result = BooksAdd._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (author != null) result.author = author;
    if (subject != null) result.subject = subject;
    if (category != null) result.category = category;
    if (shelf != null) result.shelf = shelf;
    if (isbn != null) result.isbn = isbn;
    return result;
  }

  BooksAdd._();

  factory BooksAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BooksAdd()..mergeFromBuffer(data, registry);
  factory BooksAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BooksAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BooksAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BooksAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'author')
    ..aOS(4, _omitFieldNames ? '' : 'subject')
    ..aOS(5, _omitFieldNames ? '' : 'category')
    ..aOS(6, _omitFieldNames ? '' : 'shelf')
    ..aOS(7, _omitFieldNames ? '' : 'isbn')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BooksAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BooksAdd copyWith(void Function(BooksAdd) updates) =>
      super.copyWith((message) => updates(message as BooksAdd)) as BooksAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BooksAdd() / BooksAdd.new instead')
  static BooksAdd create() => BooksAdd._();
  static $pb.GeneratedMessage $_createMessage() => BooksAdd._();
  @$core.override
  BooksAdd createEmptyInstance() => BooksAdd._();
  @$core.pragma('dart2js:noInline')
  static BooksAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BooksAdd>(BooksAdd.$_createMessage);
  static BooksAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get author => $_getSZ(2);
  @$pb.TagNumber(3)
  set author($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAuthor() => $_has(2);
  @$pb.TagNumber(3)
  void clearAuthor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get subject => $_getSZ(3);
  @$pb.TagNumber(4)
  set subject($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSubject() => $_has(3);
  @$pb.TagNumber(4)
  void clearSubject() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get category => $_getSZ(4);
  @$pb.TagNumber(5)
  set category($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCategory() => $_has(4);
  @$pb.TagNumber(5)
  void clearCategory() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get shelf => $_getSZ(5);
  @$pb.TagNumber(6)
  set shelf($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasShelf() => $_has(5);
  @$pb.TagNumber(6)
  void clearShelf() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get isbn => $_getSZ(6);
  @$pb.TagNumber(7)
  set isbn($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIsbn() => $_has(6);
  @$pb.TagNumber(7)
  void clearIsbn() => $_clearField(7);
}

class BooksEdit extends $pb.GeneratedMessage {
  factory BooksEdit({
    $core.List<$core.int>? id,
    $core.String? title,
    $core.String? author,
    $core.String? subject,
    $core.String? category,
    $core.String? shelf,
  }) {
    final result = BooksEdit._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (author != null) result.author = author;
    if (subject != null) result.subject = subject;
    if (category != null) result.category = category;
    if (shelf != null) result.shelf = shelf;
    return result;
  }

  BooksEdit._();

  factory BooksEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BooksEdit()..mergeFromBuffer(data, registry);
  factory BooksEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BooksEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BooksEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BooksEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'author')
    ..aOS(4, _omitFieldNames ? '' : 'subject')
    ..aOS(5, _omitFieldNames ? '' : 'category')
    ..aOS(6, _omitFieldNames ? '' : 'shelf')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BooksEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BooksEdit copyWith(void Function(BooksEdit) updates) =>
      super.copyWith((message) => updates(message as BooksEdit)) as BooksEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BooksEdit() / BooksEdit.new instead')
  static BooksEdit create() => BooksEdit._();
  static $pb.GeneratedMessage $_createMessage() => BooksEdit._();
  @$core.override
  BooksEdit createEmptyInstance() => BooksEdit._();
  @$core.pragma('dart2js:noInline')
  static BooksEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BooksEdit>(BooksEdit.$_createMessage);
  static BooksEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get author => $_getSZ(2);
  @$pb.TagNumber(3)
  set author($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAuthor() => $_has(2);
  @$pb.TagNumber(3)
  void clearAuthor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get subject => $_getSZ(3);
  @$pb.TagNumber(4)
  set subject($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSubject() => $_has(3);
  @$pb.TagNumber(4)
  void clearSubject() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get category => $_getSZ(4);
  @$pb.TagNumber(5)
  set category($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCategory() => $_has(4);
  @$pb.TagNumber(5)
  void clearCategory() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get shelf => $_getSZ(5);
  @$pb.TagNumber(6)
  set shelf($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasShelf() => $_has(5);
  @$pb.TagNumber(6)
  void clearShelf() => $_clearField(6);
}

class CopiesAdd extends $pb.GeneratedMessage {
  factory CopiesAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? book,
    $core.String? code,
    $core.String? shelf,
  }) {
    final result = CopiesAdd._();
    if (id != null) result.id = id;
    if (book != null) result.book = book;
    if (code != null) result.code = code;
    if (shelf != null) result.shelf = shelf;
    return result;
  }

  CopiesAdd._();

  factory CopiesAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopiesAdd()..mergeFromBuffer(data, registry);
  factory CopiesAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopiesAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CopiesAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CopiesAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'book', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'code')
    ..aOS(4, _omitFieldNames ? '' : 'shelf')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopiesAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopiesAdd copyWith(void Function(CopiesAdd) updates) =>
      super.copyWith((message) => updates(message as CopiesAdd)) as CopiesAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CopiesAdd() / CopiesAdd.new instead')
  static CopiesAdd create() => CopiesAdd._();
  static $pb.GeneratedMessage $_createMessage() => CopiesAdd._();
  @$core.override
  CopiesAdd createEmptyInstance() => CopiesAdd._();
  @$core.pragma('dart2js:noInline')
  static CopiesAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CopiesAdd>(CopiesAdd.$_createMessage);
  static CopiesAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get book => $_getN(1);
  @$pb.TagNumber(2)
  set book($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBook() => $_has(1);
  @$pb.TagNumber(2)
  void clearBook() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get code => $_getSZ(2);
  @$pb.TagNumber(3)
  set code($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCode() => $_has(2);
  @$pb.TagNumber(3)
  void clearCode() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get shelf => $_getSZ(3);
  @$pb.TagNumber(4)
  set shelf($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasShelf() => $_has(3);
  @$pb.TagNumber(4)
  void clearShelf() => $_clearField(4);
}

class CopiesShelve extends $pb.GeneratedMessage {
  factory CopiesShelve({
    $core.List<$core.int>? id,
    $core.String? shelf,
  }) {
    final result = CopiesShelve._();
    if (id != null) result.id = id;
    if (shelf != null) result.shelf = shelf;
    return result;
  }

  CopiesShelve._();

  factory CopiesShelve.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopiesShelve()..mergeFromBuffer(data, registry);
  factory CopiesShelve.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopiesShelve()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CopiesShelve',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CopiesShelve.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'shelf')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopiesShelve clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopiesShelve copyWith(void Function(CopiesShelve) updates) =>
      super.copyWith((message) => updates(message as CopiesShelve))
          as CopiesShelve;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CopiesShelve() / CopiesShelve.new instead')
  static CopiesShelve create() => CopiesShelve._();
  static $pb.GeneratedMessage $_createMessage() => CopiesShelve._();
  @$core.override
  CopiesShelve createEmptyInstance() => CopiesShelve._();
  @$core.pragma('dart2js:noInline')
  static CopiesShelve getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CopiesShelve>(
          CopiesShelve.$_createMessage);
  static CopiesShelve? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get shelf => $_getSZ(1);
  @$pb.TagNumber(2)
  set shelf($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasShelf() => $_has(1);
  @$pb.TagNumber(2)
  void clearShelf() => $_clearField(2);
}

class CopiesMend extends $pb.GeneratedMessage {
  factory CopiesMend({
    $core.List<$core.int>? id,
  }) {
    final result = CopiesMend._();
    if (id != null) result.id = id;
    return result;
  }

  CopiesMend._();

  factory CopiesMend.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopiesMend()..mergeFromBuffer(data, registry);
  factory CopiesMend.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopiesMend()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CopiesMend',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CopiesMend.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopiesMend clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopiesMend copyWith(void Function(CopiesMend) updates) =>
      super.copyWith((message) => updates(message as CopiesMend)) as CopiesMend;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CopiesMend() / CopiesMend.new instead')
  static CopiesMend create() => CopiesMend._();
  static $pb.GeneratedMessage $_createMessage() => CopiesMend._();
  @$core.override
  CopiesMend createEmptyInstance() => CopiesMend._();
  @$core.pragma('dart2js:noInline')
  static CopiesMend getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CopiesMend>(CopiesMend.$_createMessage);
  static CopiesMend? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class LoansLend extends $pb.GeneratedMessage {
  factory LoansLend({
    $core.List<$core.int>? id,
    $core.List<$core.int>? copy,
    $fixnum.Int64? kind,
    $core.List<$core.int>? borrower,
    $core.String? note,
  }) {
    final result = LoansLend._();
    if (id != null) result.id = id;
    if (copy != null) result.copy = copy;
    if (kind != null) result.kind = kind;
    if (borrower != null) result.borrower = borrower;
    if (note != null) result.note = note;
    return result;
  }

  LoansLend._();

  factory LoansLend.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansLend()..mergeFromBuffer(data, registry);
  factory LoansLend.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansLend()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LoansLend',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LoansLend.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'copy', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'kind', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'borrower', $pb.PbFieldType.OY)
    ..aOS(5, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansLend clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansLend copyWith(void Function(LoansLend) updates) =>
      super.copyWith((message) => updates(message as LoansLend)) as LoansLend;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LoansLend() / LoansLend.new instead')
  static LoansLend create() => LoansLend._();
  static $pb.GeneratedMessage $_createMessage() => LoansLend._();
  @$core.override
  LoansLend createEmptyInstance() => LoansLend._();
  @$core.pragma('dart2js:noInline')
  static LoansLend getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LoansLend>(LoansLend.$_createMessage);
  static LoansLend? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get copy => $_getN(1);
  @$pb.TagNumber(2)
  set copy($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCopy() => $_has(1);
  @$pb.TagNumber(2)
  void clearCopy() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get kind => $_getI64(2);
  @$pb.TagNumber(3)
  set kind($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get borrower => $_getN(3);
  @$pb.TagNumber(4)
  set borrower($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBorrower() => $_has(3);
  @$pb.TagNumber(4)
  void clearBorrower() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get note => $_getSZ(4);
  @$pb.TagNumber(5)
  set note($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNote() => $_has(4);
  @$pb.TagNumber(5)
  void clearNote() => $_clearField(5);
}

class LoansRenew extends $pb.GeneratedMessage {
  factory LoansRenew({
    $core.List<$core.int>? id,
  }) {
    final result = LoansRenew._();
    if (id != null) result.id = id;
    return result;
  }

  LoansRenew._();

  factory LoansRenew.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansRenew()..mergeFromBuffer(data, registry);
  factory LoansRenew.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansRenew()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LoansRenew',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LoansRenew.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansRenew clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansRenew copyWith(void Function(LoansRenew) updates) =>
      super.copyWith((message) => updates(message as LoansRenew)) as LoansRenew;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LoansRenew() / LoansRenew.new instead')
  static LoansRenew create() => LoansRenew._();
  static $pb.GeneratedMessage $_createMessage() => LoansRenew._();
  @$core.override
  LoansRenew createEmptyInstance() => LoansRenew._();
  @$core.pragma('dart2js:noInline')
  static LoansRenew getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LoansRenew>(LoansRenew.$_createMessage);
  static LoansRenew? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class LoansReturn extends $pb.GeneratedMessage {
  factory LoansReturn({
    $core.List<$core.int>? id,
  }) {
    final result = LoansReturn._();
    if (id != null) result.id = id;
    return result;
  }

  LoansReturn._();

  factory LoansReturn.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansReturn()..mergeFromBuffer(data, registry);
  factory LoansReturn.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansReturn()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LoansReturn',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LoansReturn.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansReturn clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansReturn copyWith(void Function(LoansReturn) updates) =>
      super.copyWith((message) => updates(message as LoansReturn))
          as LoansReturn;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LoansReturn() / LoansReturn.new instead')
  static LoansReturn create() => LoansReturn._();
  static $pb.GeneratedMessage $_createMessage() => LoansReturn._();
  @$core.override
  LoansReturn createEmptyInstance() => LoansReturn._();
  @$core.pragma('dart2js:noInline')
  static LoansReturn getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LoansReturn>(
          LoansReturn.$_createMessage);
  static LoansReturn? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class LoansLose extends $pb.GeneratedMessage {
  factory LoansLose({
    $core.List<$core.int>? id,
    $core.String? note,
  }) {
    final result = LoansLose._();
    if (id != null) result.id = id;
    if (note != null) result.note = note;
    return result;
  }

  LoansLose._();

  factory LoansLose.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansLose()..mergeFromBuffer(data, registry);
  factory LoansLose.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansLose()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LoansLose',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LoansLose.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansLose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansLose copyWith(void Function(LoansLose) updates) =>
      super.copyWith((message) => updates(message as LoansLose)) as LoansLose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LoansLose() / LoansLose.new instead')
  static LoansLose create() => LoansLose._();
  static $pb.GeneratedMessage $_createMessage() => LoansLose._();
  @$core.override
  LoansLose createEmptyInstance() => LoansLose._();
  @$core.pragma('dart2js:noInline')
  static LoansLose getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LoansLose>(LoansLose.$_createMessage);
  static LoansLose? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get note => $_getSZ(1);
  @$pb.TagNumber(2)
  set note($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNote() => $_has(1);
  @$pb.TagNumber(2)
  void clearNote() => $_clearField(2);
}

class LoansDamage extends $pb.GeneratedMessage {
  factory LoansDamage({
    $core.List<$core.int>? id,
    $core.String? note,
  }) {
    final result = LoansDamage._();
    if (id != null) result.id = id;
    if (note != null) result.note = note;
    return result;
  }

  LoansDamage._();

  factory LoansDamage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansDamage()..mergeFromBuffer(data, registry);
  factory LoansDamage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LoansDamage()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LoansDamage',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LoansDamage.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansDamage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LoansDamage copyWith(void Function(LoansDamage) updates) =>
      super.copyWith((message) => updates(message as LoansDamage))
          as LoansDamage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LoansDamage() / LoansDamage.new instead')
  static LoansDamage create() => LoansDamage._();
  static $pb.GeneratedMessage $_createMessage() => LoansDamage._();
  @$core.override
  LoansDamage createEmptyInstance() => LoansDamage._();
  @$core.pragma('dart2js:noInline')
  static LoansDamage getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LoansDamage>(
          LoansDamage.$_createMessage);
  static LoansDamage? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get note => $_getSZ(1);
  @$pb.TagNumber(2)
  set note($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNote() => $_has(1);
  @$pb.TagNumber(2)
  void clearNote() => $_clearField(2);
}

class HousesAdd extends $pb.GeneratedMessage {
  factory HousesAdd({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? gender,
  }) {
    final result = HousesAdd._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (gender != null) result.gender = gender;
    return result;
  }

  HousesAdd._();

  factory HousesAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousesAdd()..mergeFromBuffer(data, registry);
  factory HousesAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousesAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HousesAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HousesAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'gender', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousesAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousesAdd copyWith(void Function(HousesAdd) updates) =>
      super.copyWith((message) => updates(message as HousesAdd)) as HousesAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HousesAdd() / HousesAdd.new instead')
  static HousesAdd create() => HousesAdd._();
  static $pb.GeneratedMessage $_createMessage() => HousesAdd._();
  @$core.override
  HousesAdd createEmptyInstance() => HousesAdd._();
  @$core.pragma('dart2js:noInline')
  static HousesAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<HousesAdd>(HousesAdd.$_createMessage);
  static HousesAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get gender => $_getI64(2);
  @$pb.TagNumber(3)
  set gender($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGender() => $_has(2);
  @$pb.TagNumber(3)
  void clearGender() => $_clearField(3);
}

class HousesEdit extends $pb.GeneratedMessage {
  factory HousesEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? gender,
  }) {
    final result = HousesEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (gender != null) result.gender = gender;
    return result;
  }

  HousesEdit._();

  factory HousesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousesEdit()..mergeFromBuffer(data, registry);
  factory HousesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HousesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HousesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'gender', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousesEdit copyWith(void Function(HousesEdit) updates) =>
      super.copyWith((message) => updates(message as HousesEdit)) as HousesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HousesEdit() / HousesEdit.new instead')
  static HousesEdit create() => HousesEdit._();
  static $pb.GeneratedMessage $_createMessage() => HousesEdit._();
  @$core.override
  HousesEdit createEmptyInstance() => HousesEdit._();
  @$core.pragma('dart2js:noInline')
  static HousesEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<HousesEdit>(HousesEdit.$_createMessage);
  static HousesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get gender => $_getI64(2);
  @$pb.TagNumber(3)
  set gender($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasGender() => $_has(2);
  @$pb.TagNumber(3)
  void clearGender() => $_clearField(3);
}

class HousestaffAssign extends $pb.GeneratedMessage {
  factory HousestaffAssign({
    $core.List<$core.int>? house,
    $core.List<$core.int>? user,
    $fixnum.Int64? role,
  }) {
    final result = HousestaffAssign._();
    if (house != null) result.house = house;
    if (user != null) result.user = user;
    if (role != null) result.role = role;
    return result;
  }

  HousestaffAssign._();

  factory HousestaffAssign.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousestaffAssign()..mergeFromBuffer(data, registry);
  factory HousestaffAssign.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousestaffAssign()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HousestaffAssign',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HousestaffAssign.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'house', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'role', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousestaffAssign clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousestaffAssign copyWith(void Function(HousestaffAssign) updates) =>
      super.copyWith((message) => updates(message as HousestaffAssign))
          as HousestaffAssign;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HousestaffAssign() / HousestaffAssign.new instead')
  static HousestaffAssign create() => HousestaffAssign._();
  static $pb.GeneratedMessage $_createMessage() => HousestaffAssign._();
  @$core.override
  HousestaffAssign createEmptyInstance() => HousestaffAssign._();
  @$core.pragma('dart2js:noInline')
  static HousestaffAssign getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HousestaffAssign>(
          HousestaffAssign.$_createMessage);
  static HousestaffAssign? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get house => $_getN(0);
  @$pb.TagNumber(1)
  set house($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHouse() => $_has(0);
  @$pb.TagNumber(1)
  void clearHouse() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get user => $_getN(1);
  @$pb.TagNumber(2)
  set user($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUser() => $_has(1);
  @$pb.TagNumber(2)
  void clearUser() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get role => $_getI64(2);
  @$pb.TagNumber(3)
  set role($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRole() => $_has(2);
  @$pb.TagNumber(3)
  void clearRole() => $_clearField(3);
}

class HousestaffRemove extends $pb.GeneratedMessage {
  factory HousestaffRemove({
    $core.List<$core.int>? house,
    $core.List<$core.int>? user,
  }) {
    final result = HousestaffRemove._();
    if (house != null) result.house = house;
    if (user != null) result.user = user;
    return result;
  }

  HousestaffRemove._();

  factory HousestaffRemove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousestaffRemove()..mergeFromBuffer(data, registry);
  factory HousestaffRemove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HousestaffRemove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HousestaffRemove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: HousestaffRemove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'house', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'user', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousestaffRemove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HousestaffRemove copyWith(void Function(HousestaffRemove) updates) =>
      super.copyWith((message) => updates(message as HousestaffRemove))
          as HousestaffRemove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HousestaffRemove() / HousestaffRemove.new instead')
  static HousestaffRemove create() => HousestaffRemove._();
  static $pb.GeneratedMessage $_createMessage() => HousestaffRemove._();
  @$core.override
  HousestaffRemove createEmptyInstance() => HousestaffRemove._();
  @$core.pragma('dart2js:noInline')
  static HousestaffRemove getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HousestaffRemove>(
          HousestaffRemove.$_createMessage);
  static HousestaffRemove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get house => $_getN(0);
  @$pb.TagNumber(1)
  set house($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHouse() => $_has(0);
  @$pb.TagNumber(1)
  void clearHouse() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get user => $_getN(1);
  @$pb.TagNumber(2)
  set user($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUser() => $_has(1);
  @$pb.TagNumber(2)
  void clearUser() => $_clearField(2);
}

class CubesAdd extends $pb.GeneratedMessage {
  factory CubesAdd({
    $core.List<$core.int>? id,
    $core.List<$core.int>? house,
    $core.String? name,
    $fixnum.Int64? capacity,
  }) {
    final result = CubesAdd._();
    if (id != null) result.id = id;
    if (house != null) result.house = house;
    if (name != null) result.name = name;
    if (capacity != null) result.capacity = capacity;
    return result;
  }

  CubesAdd._();

  factory CubesAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CubesAdd()..mergeFromBuffer(data, registry);
  factory CubesAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CubesAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CubesAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CubesAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'house', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'capacity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CubesAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CubesAdd copyWith(void Function(CubesAdd) updates) =>
      super.copyWith((message) => updates(message as CubesAdd)) as CubesAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CubesAdd() / CubesAdd.new instead')
  static CubesAdd create() => CubesAdd._();
  static $pb.GeneratedMessage $_createMessage() => CubesAdd._();
  @$core.override
  CubesAdd createEmptyInstance() => CubesAdd._();
  @$core.pragma('dart2js:noInline')
  static CubesAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CubesAdd>(CubesAdd.$_createMessage);
  static CubesAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get house => $_getN(1);
  @$pb.TagNumber(2)
  set house($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHouse() => $_has(1);
  @$pb.TagNumber(2)
  void clearHouse() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get capacity => $_getI64(3);
  @$pb.TagNumber(4)
  set capacity($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCapacity() => $_has(3);
  @$pb.TagNumber(4)
  void clearCapacity() => $_clearField(4);
}

class CubesEdit extends $pb.GeneratedMessage {
  factory CubesEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $fixnum.Int64? capacity,
  }) {
    final result = CubesEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (capacity != null) result.capacity = capacity;
    return result;
  }

  CubesEdit._();

  factory CubesEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CubesEdit()..mergeFromBuffer(data, registry);
  factory CubesEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CubesEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CubesEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: CubesEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'capacity', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CubesEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CubesEdit copyWith(void Function(CubesEdit) updates) =>
      super.copyWith((message) => updates(message as CubesEdit)) as CubesEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CubesEdit() / CubesEdit.new instead')
  static CubesEdit create() => CubesEdit._();
  static $pb.GeneratedMessage $_createMessage() => CubesEdit._();
  @$core.override
  CubesEdit createEmptyInstance() => CubesEdit._();
  @$core.pragma('dart2js:noInline')
  static CubesEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CubesEdit>(CubesEdit.$_createMessage);
  static CubesEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get capacity => $_getI64(2);
  @$pb.TagNumber(3)
  set capacity($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCapacity() => $_has(2);
  @$pb.TagNumber(3)
  void clearCapacity() => $_clearField(3);
}

class BedsPlace extends $pb.GeneratedMessage {
  factory BedsPlace({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $core.List<$core.int>? cube,
    $core.List<$core.int>? term,
  }) {
    final result = BedsPlace._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (cube != null) result.cube = cube;
    if (term != null) result.term = term;
    return result;
  }

  BedsPlace._();

  factory BedsPlace.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BedsPlace()..mergeFromBuffer(data, registry);
  factory BedsPlace.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BedsPlace()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BedsPlace',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BedsPlace.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'cube', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'term', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BedsPlace clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BedsPlace copyWith(void Function(BedsPlace) updates) =>
      super.copyWith((message) => updates(message as BedsPlace)) as BedsPlace;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BedsPlace() / BedsPlace.new instead')
  static BedsPlace create() => BedsPlace._();
  static $pb.GeneratedMessage $_createMessage() => BedsPlace._();
  @$core.override
  BedsPlace createEmptyInstance() => BedsPlace._();
  @$core.pragma('dart2js:noInline')
  static BedsPlace getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BedsPlace>(BedsPlace.$_createMessage);
  static BedsPlace? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get cube => $_getN(2);
  @$pb.TagNumber(3)
  set cube($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCube() => $_has(2);
  @$pb.TagNumber(3)
  void clearCube() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get term => $_getN(3);
  @$pb.TagNumber(4)
  set term($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTerm() => $_has(3);
  @$pb.TagNumber(4)
  void clearTerm() => $_clearField(4);
}

class BedsMove extends $pb.GeneratedMessage {
  factory BedsMove({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $core.List<$core.int>? cube,
  }) {
    final result = BedsMove._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (cube != null) result.cube = cube;
    return result;
  }

  BedsMove._();

  factory BedsMove.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BedsMove()..mergeFromBuffer(data, registry);
  factory BedsMove.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BedsMove()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BedsMove',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BedsMove.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'cube', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BedsMove clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BedsMove copyWith(void Function(BedsMove) updates) =>
      super.copyWith((message) => updates(message as BedsMove)) as BedsMove;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BedsMove() / BedsMove.new instead')
  static BedsMove create() => BedsMove._();
  static $pb.GeneratedMessage $_createMessage() => BedsMove._();
  @$core.override
  BedsMove createEmptyInstance() => BedsMove._();
  @$core.pragma('dart2js:noInline')
  static BedsMove getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BedsMove>(BedsMove.$_createMessage);
  static BedsMove? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get cube => $_getN(2);
  @$pb.TagNumber(3)
  set cube($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCube() => $_has(2);
  @$pb.TagNumber(3)
  void clearCube() => $_clearField(3);
}

class BedsEnd extends $pb.GeneratedMessage {
  factory BedsEnd({
    $core.List<$core.int>? student,
  }) {
    final result = BedsEnd._();
    if (student != null) result.student = student;
    return result;
  }

  BedsEnd._();

  factory BedsEnd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BedsEnd()..mergeFromBuffer(data, registry);
  factory BedsEnd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BedsEnd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BedsEnd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BedsEnd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BedsEnd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BedsEnd copyWith(void Function(BedsEnd) updates) =>
      super.copyWith((message) => updates(message as BedsEnd)) as BedsEnd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BedsEnd() / BedsEnd.new instead')
  static BedsEnd create() => BedsEnd._();
  static $pb.GeneratedMessage $_createMessage() => BedsEnd._();
  @$core.override
  BedsEnd createEmptyInstance() => BedsEnd._();
  @$core.pragma('dart2js:noInline')
  static BedsEnd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<BedsEnd>(BedsEnd.$_createMessage);
  static BedsEnd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);
}

class RollsMark_MarksItem extends $pb.GeneratedMessage {
  factory RollsMark_MarksItem({
    $core.List<$core.int>? student,
    $core.bool? present,
    $core.String? note,
  }) {
    final result = RollsMark_MarksItem._();
    if (student != null) result.student = student;
    if (present != null) result.present = present;
    if (note != null) result.note = note;
    return result;
  }

  RollsMark_MarksItem._();

  factory RollsMark_MarksItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RollsMark_MarksItem()..mergeFromBuffer(data, registry);
  factory RollsMark_MarksItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RollsMark_MarksItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RollsMark.MarksItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RollsMark_MarksItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'present')
    ..aOS(3, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RollsMark_MarksItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RollsMark_MarksItem copyWith(void Function(RollsMark_MarksItem) updates) =>
      super.copyWith((message) => updates(message as RollsMark_MarksItem))
          as RollsMark_MarksItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use RollsMark_MarksItem() / RollsMark_MarksItem.new instead')
  static RollsMark_MarksItem create() => RollsMark_MarksItem._();
  static $pb.GeneratedMessage $_createMessage() => RollsMark_MarksItem._();
  @$core.override
  RollsMark_MarksItem createEmptyInstance() => RollsMark_MarksItem._();
  @$core.pragma('dart2js:noInline')
  static RollsMark_MarksItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RollsMark_MarksItem>(
          RollsMark_MarksItem.$_createMessage);
  static RollsMark_MarksItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get student => $_getN(0);
  @$pb.TagNumber(1)
  set student($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStudent() => $_has(0);
  @$pb.TagNumber(1)
  void clearStudent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get present => $_getBF(1);
  @$pb.TagNumber(2)
  set present($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPresent() => $_has(1);
  @$pb.TagNumber(2)
  void clearPresent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get note => $_getSZ(2);
  @$pb.TagNumber(3)
  set note($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNote() => $_has(2);
  @$pb.TagNumber(3)
  void clearNote() => $_clearField(3);
}

class RollsMark extends $pb.GeneratedMessage {
  factory RollsMark({
    $fixnum.Int64? day,
    $fixnum.Int64? round,
    $core.Iterable<RollsMark_MarksItem>? marks,
  }) {
    final result = RollsMark._();
    if (day != null) result.day = day;
    if (round != null) result.round = round;
    if (marks != null) result.marks.addAll(marks);
    return result;
  }

  RollsMark._();

  factory RollsMark.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RollsMark()..mergeFromBuffer(data, registry);
  factory RollsMark.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RollsMark()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RollsMark',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: RollsMark.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'round', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..pPM<RollsMark_MarksItem>(3, _omitFieldNames ? '' : 'marks',
        subBuilder: RollsMark_MarksItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RollsMark clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RollsMark copyWith(void Function(RollsMark) updates) =>
      super.copyWith((message) => updates(message as RollsMark)) as RollsMark;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RollsMark() / RollsMark.new instead')
  static RollsMark create() => RollsMark._();
  static $pb.GeneratedMessage $_createMessage() => RollsMark._();
  @$core.override
  RollsMark createEmptyInstance() => RollsMark._();
  @$core.pragma('dart2js:noInline')
  static RollsMark getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RollsMark>(RollsMark.$_createMessage);
  static RollsMark? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get day => $_getI64(0);
  @$pb.TagNumber(1)
  set day($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDay() => $_has(0);
  @$pb.TagNumber(1)
  void clearDay() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get round => $_getI64(1);
  @$pb.TagNumber(2)
  set round($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRound() => $_has(1);
  @$pb.TagNumber(2)
  void clearRound() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<RollsMark_MarksItem> get marks => $_getList(2);
}

class LeavesOut extends $pb.GeneratedMessage {
  factory LeavesOut({
    $core.List<$core.int>? id,
    $core.List<$core.int>? student,
    $fixnum.Int64? expected,
    $core.String? reason,
    $core.List<$core.int>? allowed,
  }) {
    final result = LeavesOut._();
    if (id != null) result.id = id;
    if (student != null) result.student = student;
    if (expected != null) result.expected = expected;
    if (reason != null) result.reason = reason;
    if (allowed != null) result.allowed = allowed;
    return result;
  }

  LeavesOut._();

  factory LeavesOut.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeavesOut()..mergeFromBuffer(data, registry);
  factory LeavesOut.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeavesOut()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LeavesOut',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LeavesOut.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'student', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'expected', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'reason')
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'allowed', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeavesOut clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeavesOut copyWith(void Function(LeavesOut) updates) =>
      super.copyWith((message) => updates(message as LeavesOut)) as LeavesOut;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LeavesOut() / LeavesOut.new instead')
  static LeavesOut create() => LeavesOut._();
  static $pb.GeneratedMessage $_createMessage() => LeavesOut._();
  @$core.override
  LeavesOut createEmptyInstance() => LeavesOut._();
  @$core.pragma('dart2js:noInline')
  static LeavesOut getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LeavesOut>(LeavesOut.$_createMessage);
  static LeavesOut? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get student => $_getN(1);
  @$pb.TagNumber(2)
  set student($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStudent() => $_has(1);
  @$pb.TagNumber(2)
  void clearStudent() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get expected => $_getI64(2);
  @$pb.TagNumber(3)
  set expected($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExpected() => $_has(2);
  @$pb.TagNumber(3)
  void clearExpected() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get reason => $_getSZ(3);
  @$pb.TagNumber(4)
  set reason($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReason() => $_has(3);
  @$pb.TagNumber(4)
  void clearReason() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get allowed => $_getN(4);
  @$pb.TagNumber(5)
  set allowed($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAllowed() => $_has(4);
  @$pb.TagNumber(5)
  void clearAllowed() => $_clearField(5);
}

class LeavesBack extends $pb.GeneratedMessage {
  factory LeavesBack({
    $core.List<$core.int>? id,
  }) {
    final result = LeavesBack._();
    if (id != null) result.id = id;
    return result;
  }

  LeavesBack._();

  factory LeavesBack.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeavesBack()..mergeFromBuffer(data, registry);
  factory LeavesBack.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeavesBack()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LeavesBack',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LeavesBack.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeavesBack clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeavesBack copyWith(void Function(LeavesBack) updates) =>
      super.copyWith((message) => updates(message as LeavesBack)) as LeavesBack;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LeavesBack() / LeavesBack.new instead')
  static LeavesBack create() => LeavesBack._();
  static $pb.GeneratedMessage $_createMessage() => LeavesBack._();
  @$core.override
  LeavesBack createEmptyInstance() => LeavesBack._();
  @$core.pragma('dart2js:noInline')
  static LeavesBack getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LeavesBack>(LeavesBack.$_createMessage);
  static LeavesBack? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class MenusSet extends $pb.GeneratedMessage {
  factory MenusSet({
    $core.List<$core.int>? id,
    $fixnum.Int64? day,
    $fixnum.Int64? meal,
    $core.String? dish,
    $core.String? note,
  }) {
    final result = MenusSet._();
    if (id != null) result.id = id;
    if (day != null) result.day = day;
    if (meal != null) result.meal = meal;
    if (dish != null) result.dish = dish;
    if (note != null) result.note = note;
    return result;
  }

  MenusSet._();

  factory MenusSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenusSet()..mergeFromBuffer(data, registry);
  factory MenusSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenusSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MenusSet',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MenusSet.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'meal', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(4, _omitFieldNames ? '' : 'dish')
    ..aOS(5, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenusSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenusSet copyWith(void Function(MenusSet) updates) =>
      super.copyWith((message) => updates(message as MenusSet)) as MenusSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MenusSet() / MenusSet.new instead')
  static MenusSet create() => MenusSet._();
  static $pb.GeneratedMessage $_createMessage() => MenusSet._();
  @$core.override
  MenusSet createEmptyInstance() => MenusSet._();
  @$core.pragma('dart2js:noInline')
  static MenusSet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MenusSet>(MenusSet.$_createMessage);
  static MenusSet? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get meal => $_getI64(2);
  @$pb.TagNumber(3)
  set meal($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMeal() => $_has(2);
  @$pb.TagNumber(3)
  void clearMeal() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get dish => $_getSZ(3);
  @$pb.TagNumber(4)
  set dish($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDish() => $_has(3);
  @$pb.TagNumber(4)
  void clearDish() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get note => $_getSZ(4);
  @$pb.TagNumber(5)
  set note($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNote() => $_has(4);
  @$pb.TagNumber(5)
  void clearNote() => $_clearField(5);
}

class MenusClear extends $pb.GeneratedMessage {
  factory MenusClear({
    $core.List<$core.int>? id,
  }) {
    final result = MenusClear._();
    if (id != null) result.id = id;
    return result;
  }

  MenusClear._();

  factory MenusClear.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenusClear()..mergeFromBuffer(data, registry);
  factory MenusClear.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MenusClear()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MenusClear',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MenusClear.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenusClear clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MenusClear copyWith(void Function(MenusClear) updates) =>
      super.copyWith((message) => updates(message as MenusClear)) as MenusClear;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MenusClear() / MenusClear.new instead')
  static MenusClear create() => MenusClear._();
  static $pb.GeneratedMessage $_createMessage() => MenusClear._();
  @$core.override
  MenusClear createEmptyInstance() => MenusClear._();
  @$core.pragma('dart2js:noInline')
  static MenusClear getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MenusClear>(MenusClear.$_createMessage);
  static MenusClear? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class MealsServe_LinesItem extends $pb.GeneratedMessage {
  factory MealsServe_LinesItem({
    $core.List<$core.int>? id,
    $core.List<$core.int>? item,
    $fixnum.Int64? qty,
    $core.List<$core.int>? batch,
    $core.bool? waste,
  }) {
    final result = MealsServe_LinesItem._();
    if (id != null) result.id = id;
    if (item != null) result.item = item;
    if (qty != null) result.qty = qty;
    if (batch != null) result.batch = batch;
    if (waste != null) result.waste = waste;
    return result;
  }

  MealsServe_LinesItem._();

  factory MealsServe_LinesItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MealsServe_LinesItem()..mergeFromBuffer(data, registry);
  factory MealsServe_LinesItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MealsServe_LinesItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MealsServe.LinesItem',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MealsServe_LinesItem.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'item', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'qty', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'batch', $pb.PbFieldType.OY)
    ..aOB(5, _omitFieldNames ? '' : 'waste')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MealsServe_LinesItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MealsServe_LinesItem copyWith(void Function(MealsServe_LinesItem) updates) =>
      super.copyWith((message) => updates(message as MealsServe_LinesItem))
          as MealsServe_LinesItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use MealsServe_LinesItem() / MealsServe_LinesItem.new instead')
  static MealsServe_LinesItem create() => MealsServe_LinesItem._();
  static $pb.GeneratedMessage $_createMessage() => MealsServe_LinesItem._();
  @$core.override
  MealsServe_LinesItem createEmptyInstance() => MealsServe_LinesItem._();
  @$core.pragma('dart2js:noInline')
  static MealsServe_LinesItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MealsServe_LinesItem>(
          MealsServe_LinesItem.$_createMessage);
  static MealsServe_LinesItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get item => $_getN(1);
  @$pb.TagNumber(2)
  set item($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasItem() => $_has(1);
  @$pb.TagNumber(2)
  void clearItem() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get qty => $_getI64(2);
  @$pb.TagNumber(3)
  set qty($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQty() => $_has(2);
  @$pb.TagNumber(3)
  void clearQty() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get batch => $_getN(3);
  @$pb.TagNumber(4)
  set batch($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBatch() => $_has(3);
  @$pb.TagNumber(4)
  void clearBatch() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get waste => $_getBF(4);
  @$pb.TagNumber(5)
  set waste($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWaste() => $_has(4);
  @$pb.TagNumber(5)
  void clearWaste() => $_clearField(5);
}

class MealsServe extends $pb.GeneratedMessage {
  factory MealsServe({
    $core.List<$core.int>? id,
    $fixnum.Int64? day,
    $fixnum.Int64? meal,
    $fixnum.Int64? served,
    $fixnum.Int64? wasted,
    $core.String? note,
    $core.Iterable<MealsServe_LinesItem>? lines,
  }) {
    final result = MealsServe._();
    if (id != null) result.id = id;
    if (day != null) result.day = day;
    if (meal != null) result.meal = meal;
    if (served != null) result.served = served;
    if (wasted != null) result.wasted = wasted;
    if (note != null) result.note = note;
    if (lines != null) result.lines.addAll(lines);
    return result;
  }

  MealsServe._();

  factory MealsServe.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MealsServe()..mergeFromBuffer(data, registry);
  factory MealsServe.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MealsServe()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MealsServe',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: MealsServe.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'day', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'meal', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'served', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(5, _omitFieldNames ? '' : 'wasted', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(6, _omitFieldNames ? '' : 'note')
    ..pPM<MealsServe_LinesItem>(7, _omitFieldNames ? '' : 'lines',
        subBuilder: MealsServe_LinesItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MealsServe clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MealsServe copyWith(void Function(MealsServe) updates) =>
      super.copyWith((message) => updates(message as MealsServe)) as MealsServe;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MealsServe() / MealsServe.new instead')
  static MealsServe create() => MealsServe._();
  static $pb.GeneratedMessage $_createMessage() => MealsServe._();
  @$core.override
  MealsServe createEmptyInstance() => MealsServe._();
  @$core.pragma('dart2js:noInline')
  static MealsServe getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MealsServe>(MealsServe.$_createMessage);
  static MealsServe? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get day => $_getI64(1);
  @$pb.TagNumber(2)
  set day($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDay() => $_has(1);
  @$pb.TagNumber(2)
  void clearDay() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get meal => $_getI64(2);
  @$pb.TagNumber(3)
  set meal($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMeal() => $_has(2);
  @$pb.TagNumber(3)
  void clearMeal() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get served => $_getI64(3);
  @$pb.TagNumber(4)
  set served($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasServed() => $_has(3);
  @$pb.TagNumber(4)
  void clearServed() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get wasted => $_getI64(4);
  @$pb.TagNumber(5)
  set wasted($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWasted() => $_has(4);
  @$pb.TagNumber(5)
  void clearWasted() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get note => $_getSZ(5);
  @$pb.TagNumber(6)
  set note($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNote() => $_has(5);
  @$pb.TagNumber(6)
  void clearNote() => $_clearField(6);

  @$pb.TagNumber(7)
  $pb.PbList<MealsServe_LinesItem> get lines => $_getList(6);
}

class LabsAdd extends $pb.GeneratedMessage {
  factory LabsAdd({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.List<$core.int>? store,
    $core.String? place,
  }) {
    final result = LabsAdd._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (store != null) result.store = store;
    if (place != null) result.place = place;
    return result;
  }

  LabsAdd._();

  factory LabsAdd.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LabsAdd()..mergeFromBuffer(data, registry);
  factory LabsAdd.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LabsAdd()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LabsAdd',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LabsAdd.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'store', $pb.PbFieldType.OY)
    ..aOS(4, _omitFieldNames ? '' : 'place')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LabsAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LabsAdd copyWith(void Function(LabsAdd) updates) =>
      super.copyWith((message) => updates(message as LabsAdd)) as LabsAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LabsAdd() / LabsAdd.new instead')
  static LabsAdd create() => LabsAdd._();
  static $pb.GeneratedMessage $_createMessage() => LabsAdd._();
  @$core.override
  LabsAdd createEmptyInstance() => LabsAdd._();
  @$core.pragma('dart2js:noInline')
  static LabsAdd getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LabsAdd>(LabsAdd.$_createMessage);
  static LabsAdd? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get store => $_getN(2);
  @$pb.TagNumber(3)
  set store($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStore() => $_has(2);
  @$pb.TagNumber(3)
  void clearStore() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get place => $_getSZ(3);
  @$pb.TagNumber(4)
  set place($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPlace() => $_has(3);
  @$pb.TagNumber(4)
  void clearPlace() => $_clearField(4);
}

class LabsEdit extends $pb.GeneratedMessage {
  factory LabsEdit({
    $core.List<$core.int>? id,
    $core.String? name,
    $core.String? place,
  }) {
    final result = LabsEdit._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (place != null) result.place = place;
    return result;
  }

  LabsEdit._();

  factory LabsEdit.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LabsEdit()..mergeFromBuffer(data, registry);
  factory LabsEdit.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LabsEdit()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LabsEdit',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: LabsEdit.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'place')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LabsEdit clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LabsEdit copyWith(void Function(LabsEdit) updates) =>
      super.copyWith((message) => updates(message as LabsEdit)) as LabsEdit;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LabsEdit() / LabsEdit.new instead')
  static LabsEdit create() => LabsEdit._();
  static $pb.GeneratedMessage $_createMessage() => LabsEdit._();
  @$core.override
  LabsEdit createEmptyInstance() => LabsEdit._();
  @$core.pragma('dart2js:noInline')
  static LabsEdit getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LabsEdit>(LabsEdit.$_createMessage);
  static LabsEdit? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get place => $_getSZ(2);
  @$pb.TagNumber(3)
  set place($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPlace() => $_has(2);
  @$pb.TagNumber(3)
  void clearPlace() => $_clearField(3);
}

class BookingsBook extends $pb.GeneratedMessage {
  factory BookingsBook({
    $core.List<$core.int>? id,
    $core.List<$core.int>? lab,
    $core.List<$core.int>? teacher,
    $core.List<$core.int>? stream,
    $core.List<$core.int>? subject,
    $core.String? topic,
    $fixnum.Int64? starts,
    $fixnum.Int64? ends,
  }) {
    final result = BookingsBook._();
    if (id != null) result.id = id;
    if (lab != null) result.lab = lab;
    if (teacher != null) result.teacher = teacher;
    if (stream != null) result.stream = stream;
    if (subject != null) result.subject = subject;
    if (topic != null) result.topic = topic;
    if (starts != null) result.starts = starts;
    if (ends != null) result.ends = ends;
    return result;
  }

  BookingsBook._();

  factory BookingsBook.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BookingsBook()..mergeFromBuffer(data, registry);
  factory BookingsBook.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BookingsBook()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BookingsBook',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BookingsBook.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'lab', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'teacher', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'stream', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'subject', $pb.PbFieldType.OY)
    ..aOS(6, _omitFieldNames ? '' : 'topic')
    ..a<$fixnum.Int64>(7, _omitFieldNames ? '' : 'starts', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(8, _omitFieldNames ? '' : 'ends', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BookingsBook clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BookingsBook copyWith(void Function(BookingsBook) updates) =>
      super.copyWith((message) => updates(message as BookingsBook))
          as BookingsBook;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BookingsBook() / BookingsBook.new instead')
  static BookingsBook create() => BookingsBook._();
  static $pb.GeneratedMessage $_createMessage() => BookingsBook._();
  @$core.override
  BookingsBook createEmptyInstance() => BookingsBook._();
  @$core.pragma('dart2js:noInline')
  static BookingsBook getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BookingsBook>(
          BookingsBook.$_createMessage);
  static BookingsBook? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get lab => $_getN(1);
  @$pb.TagNumber(2)
  set lab($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLab() => $_has(1);
  @$pb.TagNumber(2)
  void clearLab() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get teacher => $_getN(2);
  @$pb.TagNumber(3)
  set teacher($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTeacher() => $_has(2);
  @$pb.TagNumber(3)
  void clearTeacher() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get stream => $_getN(3);
  @$pb.TagNumber(4)
  set stream($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStream() => $_has(3);
  @$pb.TagNumber(4)
  void clearStream() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get subject => $_getN(4);
  @$pb.TagNumber(5)
  set subject($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSubject() => $_has(4);
  @$pb.TagNumber(5)
  void clearSubject() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get topic => $_getSZ(5);
  @$pb.TagNumber(6)
  set topic($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTopic() => $_has(5);
  @$pb.TagNumber(6)
  void clearTopic() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get starts => $_getI64(6);
  @$pb.TagNumber(7)
  set starts($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasStarts() => $_has(6);
  @$pb.TagNumber(7)
  void clearStarts() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get ends => $_getI64(7);
  @$pb.TagNumber(8)
  set ends($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasEnds() => $_has(7);
  @$pb.TagNumber(8)
  void clearEnds() => $_clearField(8);
}

class BookingsCancel extends $pb.GeneratedMessage {
  factory BookingsCancel({
    $core.List<$core.int>? id,
  }) {
    final result = BookingsCancel._();
    if (id != null) result.id = id;
    return result;
  }

  BookingsCancel._();

  factory BookingsCancel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BookingsCancel()..mergeFromBuffer(data, registry);
  factory BookingsCancel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BookingsCancel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BookingsCancel',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BookingsCancel.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BookingsCancel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BookingsCancel copyWith(void Function(BookingsCancel) updates) =>
      super.copyWith((message) => updates(message as BookingsCancel))
          as BookingsCancel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BookingsCancel() / BookingsCancel.new instead')
  static BookingsCancel create() => BookingsCancel._();
  static $pb.GeneratedMessage $_createMessage() => BookingsCancel._();
  @$core.override
  BookingsCancel createEmptyInstance() => BookingsCancel._();
  @$core.pragma('dart2js:noInline')
  static BookingsCancel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BookingsCancel>(
          BookingsCancel.$_createMessage);
  static BookingsCancel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class BookingsFinish extends $pb.GeneratedMessage {
  factory BookingsFinish({
    $core.List<$core.int>? id,
  }) {
    final result = BookingsFinish._();
    if (id != null) result.id = id;
    return result;
  }

  BookingsFinish._();

  factory BookingsFinish.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BookingsFinish()..mergeFromBuffer(data, registry);
  factory BookingsFinish.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BookingsFinish()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BookingsFinish',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: BookingsFinish.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BookingsFinish clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BookingsFinish copyWith(void Function(BookingsFinish) updates) =>
      super.copyWith((message) => updates(message as BookingsFinish))
          as BookingsFinish;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BookingsFinish() / BookingsFinish.new instead')
  static BookingsFinish create() => BookingsFinish._();
  static $pb.GeneratedMessage $_createMessage() => BookingsFinish._();
  @$core.override
  BookingsFinish createEmptyInstance() => BookingsFinish._();
  @$core.pragma('dart2js:noInline')
  static BookingsFinish getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BookingsFinish>(
          BookingsFinish.$_createMessage);
  static BookingsFinish? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class KeepingBoarding extends $pb.GeneratedMessage {
  factory KeepingBoarding({
    $core.bool? on,
  }) {
    final result = KeepingBoarding._();
    if (on != null) result.on = on;
    return result;
  }

  KeepingBoarding._();

  factory KeepingBoarding.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      KeepingBoarding()..mergeFromBuffer(data, registry);
  factory KeepingBoarding.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      KeepingBoarding()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'KeepingBoarding',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: KeepingBoarding.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'on')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  KeepingBoarding clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  KeepingBoarding copyWith(void Function(KeepingBoarding) updates) =>
      super.copyWith((message) => updates(message as KeepingBoarding))
          as KeepingBoarding;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use KeepingBoarding() / KeepingBoarding.new instead')
  static KeepingBoarding create() => KeepingBoarding._();
  static $pb.GeneratedMessage $_createMessage() => KeepingBoarding._();
  @$core.override
  KeepingBoarding createEmptyInstance() => KeepingBoarding._();
  @$core.pragma('dart2js:noInline')
  static KeepingBoarding getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<KeepingBoarding>(
          KeepingBoarding.$_createMessage);
  static KeepingBoarding? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get on => $_getBF(0);
  @$pb.TagNumber(1)
  set on($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOn() => $_has(0);
  @$pb.TagNumber(1)
  void clearOn() => $_clearField(1);
}

class KeepingLibrary extends $pb.GeneratedMessage {
  factory KeepingLibrary({
    $fixnum.Int64? max,
    $fixnum.Int64? days,
  }) {
    final result = KeepingLibrary._();
    if (max != null) result.max = max;
    if (days != null) result.days = days;
    return result;
  }

  KeepingLibrary._();

  factory KeepingLibrary.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      KeepingLibrary()..mergeFromBuffer(data, registry);
  factory KeepingLibrary.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      KeepingLibrary()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'KeepingLibrary',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'eduxal.school.v1'),
      createEmptyInstance: KeepingLibrary.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'max', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'days', $pb.PbFieldType.OS6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  KeepingLibrary clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  KeepingLibrary copyWith(void Function(KeepingLibrary) updates) =>
      super.copyWith((message) => updates(message as KeepingLibrary))
          as KeepingLibrary;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use KeepingLibrary() / KeepingLibrary.new instead')
  static KeepingLibrary create() => KeepingLibrary._();
  static $pb.GeneratedMessage $_createMessage() => KeepingLibrary._();
  @$core.override
  KeepingLibrary createEmptyInstance() => KeepingLibrary._();
  @$core.pragma('dart2js:noInline')
  static KeepingLibrary getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<KeepingLibrary>(
          KeepingLibrary.$_createMessage);
  static KeepingLibrary? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get max => $_getI64(0);
  @$pb.TagNumber(1)
  set max($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMax() => $_has(0);
  @$pb.TagNumber(1)
  void clearMax() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get days => $_getI64(1);
  @$pb.TagNumber(2)
  set days($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDays() => $_has(1);
  @$pb.TagNumber(2)
  void clearDays() => $_clearField(2);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
