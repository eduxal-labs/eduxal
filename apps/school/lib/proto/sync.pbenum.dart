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

import 'package:protobuf/protobuf.dart' as $pb;

class Code extends $pb.ProtobufEnum {
  static const Code CODE_OK = Code._(0, _omitEnumNames ? '' : 'CODE_OK');
  static const Code CODE_BAD_ARGS =
      Code._(1, _omitEnumNames ? '' : 'CODE_BAD_ARGS');
  static const Code CODE_FORBIDDEN =
      Code._(2, _omitEnumNames ? '' : 'CODE_FORBIDDEN');
  static const Code CODE_NOT_FOUND =
      Code._(3, _omitEnumNames ? '' : 'CODE_NOT_FOUND');
  static const Code CODE_CONFLICT =
      Code._(4, _omitEnumNames ? '' : 'CODE_CONFLICT');
  static const Code CODE_STATE = Code._(5, _omitEnumNames ? '' : 'CODE_STATE');
  static const Code CODE_UNAVAILABLE =
      Code._(6, _omitEnumNames ? '' : 'CODE_UNAVAILABLE');
  static const Code CODE_UNKNOWN_ACTION =
      Code._(7, _omitEnumNames ? '' : 'CODE_UNKNOWN_ACTION');
  static const Code CODE_VERSION =
      Code._(8, _omitEnumNames ? '' : 'CODE_VERSION');

  static const $core.List<Code> values = <Code>[
    CODE_OK,
    CODE_BAD_ARGS,
    CODE_FORBIDDEN,
    CODE_NOT_FOUND,
    CODE_CONFLICT,
    CODE_STATE,
    CODE_UNAVAILABLE,
    CODE_UNKNOWN_ACTION,
    CODE_VERSION,
  ];

  static final $core.List<Code?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 8);
  static Code? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Code._(super.value, super.name);
}

class Scope extends $pb.ProtobufEnum {
  static const Scope SCOPE_SCHOOL =
      Scope._(0, _omitEnumNames ? '' : 'SCOPE_SCHOOL');
  static const Scope SCOPE_GRADE =
      Scope._(1, _omitEnumNames ? '' : 'SCOPE_GRADE');
  static const Scope SCOPE_STREAM =
      Scope._(2, _omitEnumNames ? '' : 'SCOPE_STREAM');
  static const Scope SCOPE_SUBJECT =
      Scope._(3, _omitEnumNames ? '' : 'SCOPE_SUBJECT');
  static const Scope SCOPE_STUDENT =
      Scope._(4, _omitEnumNames ? '' : 'SCOPE_STUDENT');
  static const Scope SCOPE_DEPARTMENT =
      Scope._(5, _omitEnumNames ? '' : 'SCOPE_DEPARTMENT');

  static const $core.List<Scope> values = <Scope>[
    SCOPE_SCHOOL,
    SCOPE_GRADE,
    SCOPE_STREAM,
    SCOPE_SUBJECT,
    SCOPE_STUDENT,
    SCOPE_DEPARTMENT,
  ];

  static final $core.List<Scope?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static Scope? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Scope._(super.value, super.name);
}

class Relation extends $pb.ProtobufEnum {
  static const Relation RELATION_SELF =
      Relation._(0, _omitEnumNames ? '' : 'RELATION_SELF');
  static const Relation RELATION_GUARDIAN =
      Relation._(1, _omitEnumNames ? '' : 'RELATION_GUARDIAN');
  static const Relation RELATION_TEACHES =
      Relation._(2, _omitEnumNames ? '' : 'RELATION_TEACHES');
  static const Relation RELATION_CLASS =
      Relation._(3, _omitEnumNames ? '' : 'RELATION_CLASS');
  static const Relation RELATION_AUTHOR =
      Relation._(4, _omitEnumNames ? '' : 'RELATION_AUTHOR');
  static const Relation RELATION_DEPARTMENT =
      Relation._(5, _omitEnumNames ? '' : 'RELATION_DEPARTMENT');
  static const Relation RELATION_TEACHER =
      Relation._(6, _omitEnumNames ? '' : 'RELATION_TEACHER');
  static const Relation RELATION_STAFF =
      Relation._(7, _omitEnumNames ? '' : 'RELATION_STAFF');
  static const Relation RELATION_MEMBER =
      Relation._(8, _omitEnumNames ? '' : 'RELATION_MEMBER');
  static const Relation RELATION_COLLEAGUE =
      Relation._(9, _omitEnumNames ? '' : 'RELATION_COLLEAGUE');
  static const Relation RELATION_STUDENT =
      Relation._(10, _omitEnumNames ? '' : 'RELATION_STUDENT');
  static const Relation RELATION_BELONGS =
      Relation._(11, _omitEnumNames ? '' : 'RELATION_BELONGS');
  static const Relation RELATION_HEADS =
      Relation._(12, _omitEnumNames ? '' : 'RELATION_HEADS');
  static const Relation RELATION_DEPUTIES =
      Relation._(13, _omitEnumNames ? '' : 'RELATION_DEPUTIES');
  static const Relation RELATION_DEPUTY =
      Relation._(14, _omitEnumNames ? '' : 'RELATION_DEPUTY');

  static const $core.List<Relation> values = <Relation>[
    RELATION_SELF,
    RELATION_GUARDIAN,
    RELATION_TEACHES,
    RELATION_CLASS,
    RELATION_AUTHOR,
    RELATION_DEPARTMENT,
    RELATION_TEACHER,
    RELATION_STAFF,
    RELATION_MEMBER,
    RELATION_COLLEAGUE,
    RELATION_STUDENT,
    RELATION_BELONGS,
    RELATION_HEADS,
    RELATION_DEPUTIES,
    RELATION_DEPUTY,
  ];

  static final $core.List<Relation?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 14);
  static Relation? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Relation._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
