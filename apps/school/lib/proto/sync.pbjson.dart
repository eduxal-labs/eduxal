// This is a generated file - do not edit.
//
// Generated from sync.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use codeDescriptor instead')
const Code$json = {
  '1': 'Code',
  '2': [
    {'1': 'CODE_OK', '2': 0},
    {'1': 'CODE_BAD_ARGS', '2': 1},
    {'1': 'CODE_FORBIDDEN', '2': 2},
    {'1': 'CODE_NOT_FOUND', '2': 3},
    {'1': 'CODE_CONFLICT', '2': 4},
    {'1': 'CODE_STATE', '2': 5},
    {'1': 'CODE_UNAVAILABLE', '2': 6},
    {'1': 'CODE_UNKNOWN_ACTION', '2': 7},
    {'1': 'CODE_VERSION', '2': 8},
  ],
};

/// Descriptor for `Code`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List codeDescriptor = $convert.base64Decode(
    'CgRDb2RlEgsKB0NPREVfT0sQABIRCg1DT0RFX0JBRF9BUkdTEAESEgoOQ09ERV9GT1JCSURERU'
    '4QAhISCg5DT0RFX05PVF9GT1VORBADEhEKDUNPREVfQ09ORkxJQ1QQBBIOCgpDT0RFX1NUQVRF'
    'EAUSFAoQQ09ERV9VTkFWQUlMQUJMRRAGEhcKE0NPREVfVU5LTk9XTl9BQ1RJT04QBxIQCgxDT0'
    'RFX1ZFUlNJT04QCA==');

@$core.Deprecated('Use scopeDescriptor instead')
const Scope$json = {
  '1': 'Scope',
  '2': [
    {'1': 'SCOPE_SCHOOL', '2': 0},
    {'1': 'SCOPE_GRADE', '2': 1},
    {'1': 'SCOPE_STREAM', '2': 2},
    {'1': 'SCOPE_SUBJECT', '2': 3},
    {'1': 'SCOPE_STUDENT', '2': 4},
    {'1': 'SCOPE_DEPARTMENT', '2': 5},
  ],
};

/// Descriptor for `Scope`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List scopeDescriptor = $convert.base64Decode(
    'CgVTY29wZRIQCgxTQ09QRV9TQ0hPT0wQABIPCgtTQ09QRV9HUkFERRABEhAKDFNDT1BFX1NUUk'
    'VBTRACEhEKDVNDT1BFX1NVQkpFQ1QQAxIRCg1TQ09QRV9TVFVERU5UEAQSFAoQU0NPUEVfREVQ'
    'QVJUTUVOVBAF');

@$core.Deprecated('Use relationDescriptor instead')
const Relation$json = {
  '1': 'Relation',
  '2': [
    {'1': 'RELATION_SELF', '2': 0},
    {'1': 'RELATION_GUARDIAN', '2': 1},
    {'1': 'RELATION_TEACHES', '2': 2},
    {'1': 'RELATION_CLASS', '2': 3},
    {'1': 'RELATION_AUTHOR', '2': 4},
    {'1': 'RELATION_DEPARTMENT', '2': 5},
    {'1': 'RELATION_TEACHER', '2': 6},
    {'1': 'RELATION_STAFF', '2': 7},
    {'1': 'RELATION_MEMBER', '2': 8},
    {'1': 'RELATION_COLLEAGUE', '2': 9},
    {'1': 'RELATION_STUDENT', '2': 10},
    {'1': 'RELATION_BELONGS', '2': 11},
    {'1': 'RELATION_HEADS', '2': 12},
    {'1': 'RELATION_DEPUTIES', '2': 13},
    {'1': 'RELATION_DEPUTY', '2': 14},
  ],
};

/// Descriptor for `Relation`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List relationDescriptor = $convert.base64Decode(
    'CghSZWxhdGlvbhIRCg1SRUxBVElPTl9TRUxGEAASFQoRUkVMQVRJT05fR1VBUkRJQU4QARIUCh'
    'BSRUxBVElPTl9URUFDSEVTEAISEgoOUkVMQVRJT05fQ0xBU1MQAxITCg9SRUxBVElPTl9BVVRI'
    'T1IQBBIXChNSRUxBVElPTl9ERVBBUlRNRU5UEAUSFAoQUkVMQVRJT05fVEVBQ0hFUhAGEhIKDl'
    'JFTEFUSU9OX1NUQUZGEAcSEwoPUkVMQVRJT05fTUVNQkVSEAgSFgoSUkVMQVRJT05fQ09MTEVB'
    'R1VFEAkSFAoQUkVMQVRJT05fU1RVREVOVBAKEhQKEFJFTEFUSU9OX0JFTE9OR1MQCxISCg5SRU'
    'xBVElPTl9IRUFEUxAMEhUKEVJFTEFUSU9OX0RFUFVUSUVTEA0SEwoPUkVMQVRJT05fREVQVVRZ'
    'EA4=');

@$core.Deprecated('Use resumeDescriptor instead')
const Resume$json = {
  '1': 'Resume',
  '2': [
    {'1': 'token', '3': 1, '4': 1, '5': 9, '10': 'token'},
  ],
};

/// Descriptor for `Resume`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resumeDescriptor =
    $convert.base64Decode('CgZSZXN1bWUSFAoFdG9rZW4YASABKAlSBXRva2Vu');

@$core.Deprecated('Use batchDescriptor instead')
const Batch$json = {
  '1': 'Batch',
  '2': [
    {
      '1': 'rows',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.Row',
      '10': 'rows'
    },
  ],
};

/// Descriptor for `Batch`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List batchDescriptor = $convert.base64Decode(
    'CgVCYXRjaBIpCgRyb3dzGAEgAygLMhUuZWR1eGFsLnNjaG9vbC52MS5Sb3dSBHJvd3M=');

@$core.Deprecated('Use rowDescriptor instead')
const Row$json = {
  '1': 'Row',
  '2': [
    {'1': 'resource', '3': 1, '4': 1, '5': 13, '10': 'resource'},
    {'1': 'deleted', '3': 2, '4': 1, '5': 8, '10': 'deleted'},
    {
      '1': 'fields',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.Field',
      '10': 'fields'
    },
  ],
};

/// Descriptor for `Row`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rowDescriptor = $convert.base64Decode(
    'CgNSb3cSGgoIcmVzb3VyY2UYASABKA1SCHJlc291cmNlEhgKB2RlbGV0ZWQYAiABKAhSB2RlbG'
    'V0ZWQSLwoGZmllbGRzGAMgAygLMhcuZWR1eGFsLnNjaG9vbC52MS5GaWVsZFIGZmllbGRz');

@$core.Deprecated('Use fieldDescriptor instead')
const Field$json = {
  '1': 'Field',
  '2': [
    {'1': 'column', '3': 1, '4': 1, '5': 13, '10': 'column'},
    {'1': 'int', '3': 2, '4': 1, '5': 18, '9': 0, '10': 'int'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'text'},
    {'1': 'blob', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'blob'},
  ],
  '8': [
    {'1': 'value'},
  ],
};

/// Descriptor for `Field`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fieldDescriptor = $convert.base64Decode(
    'CgVGaWVsZBIWCgZjb2x1bW4YASABKA1SBmNvbHVtbhISCgNpbnQYAiABKBJIAFIDaW50EhQKBH'
    'RleHQYAyABKAlIAFIEdGV4dBIUCgRibG9iGAQgASgMSABSBGJsb2JCBwoFdmFsdWU=');

@$core.Deprecated('Use resultDescriptor instead')
const Result$json = {
  '1': 'Result',
  '2': [
    {'1': 'change', '3': 1, '4': 1, '5': 6, '10': 'change'},
    {'1': 'code', '3': 2, '4': 1, '5': 18, '10': 'code'},
    {'1': 'error', '3': 3, '4': 1, '5': 9, '10': 'error'},
    {'1': 'message', '3': 4, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `Result`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultDescriptor = $convert.base64Decode(
    'CgZSZXN1bHQSFgoGY2hhbmdlGAEgASgGUgZjaGFuZ2USEgoEY29kZRgCIAEoElIEY29kZRIUCg'
    'VlcnJvchgDIAEoCVIFZXJyb3ISGAoHbWVzc2FnZRgEIAEoCVIHbWVzc2FnZQ==');

@$core.Deprecated('Use readyDescriptor instead')
const Ready$json = {
  '1': 'Ready',
  '2': [
    {'1': 'token', '3': 1, '4': 1, '5': 9, '10': 'token'},
    {'1': 'time', '3': 2, '4': 1, '5': 18, '10': 'time'},
    {'1': 'user', '3': 3, '4': 1, '5': 12, '10': 'user'},
    {'1': 'owner', '3': 4, '4': 1, '5': 8, '10': 'owner'},
    {
      '1': 'can',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.Grant',
      '10': 'can'
    },
    {'1': 'school', '3': 6, '4': 1, '5': 12, '10': 'school'},
    {'1': 'kind', '3': 7, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
    {'1': 'test', '3': 8, '4': 1, '5': 18, '9': 1, '10': 'test', '17': true},
  ],
  '8': [
    {'1': '_kind'},
    {'1': '_test'},
  ],
};

/// Descriptor for `Ready`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List readyDescriptor = $convert.base64Decode(
    'CgVSZWFkeRIUCgV0b2tlbhgBIAEoCVIFdG9rZW4SEgoEdGltZRgCIAEoElIEdGltZRISCgR1c2'
    'VyGAMgASgMUgR1c2VyEhQKBW93bmVyGAQgASgIUgVvd25lchIpCgNjYW4YBSADKAsyFy5lZHV4'
    'YWwuc2Nob29sLnYxLkdyYW50UgNjYW4SFgoGc2Nob29sGAYgASgMUgZzY2hvb2wSFwoEa2luZB'
    'gHIAEoEkgAUgRraW5kiAEBEhcKBHRlc3QYCCABKBJIAVIEdGVzdIgBAUIHCgVfa2luZEIHCgVf'
    'dGVzdA==');

@$core.Deprecated('Use grantDescriptor instead')
const Grant$json = {
  '1': 'Grant',
  '2': [
    {'1': 'resource', '3': 1, '4': 1, '5': 18, '10': 'resource'},
    {'1': 'action', '3': 2, '4': 1, '5': 18, '10': 'action'},
    {'1': 'guard', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'guard', '17': true},
    {'1': 'scope', '3': 4, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'object',
      '17': true
    },
    {'1': 'rule', '3': 6, '4': 1, '5': 18, '9': 2, '10': 'rule', '17': true},
    {'1': 'path', '3': 7, '4': 1, '5': 9, '9': 3, '10': 'path', '17': true},
  ],
  '8': [
    {'1': '_guard'},
    {'1': '_object'},
    {'1': '_rule'},
    {'1': '_path'},
  ],
};

/// Descriptor for `Grant`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List grantDescriptor = $convert.base64Decode(
    'CgVHcmFudBIaCghyZXNvdXJjZRgBIAEoElIIcmVzb3VyY2USFgoGYWN0aW9uGAIgASgSUgZhY3'
    'Rpb24SGQoFZ3VhcmQYAyABKBJIAFIFZ3VhcmSIAQESFAoFc2NvcGUYBCABKBJSBXNjb3BlEhsK'
    'Bm9iamVjdBgFIAEoDEgBUgZvYmplY3SIAQESFwoEcnVsZRgGIAEoEkgCUgRydWxliAEBEhcKBH'
    'BhdGgYByABKAlIA1IEcGF0aIgBAUIICgZfZ3VhcmRCCQoHX29iamVjdEIHCgVfcnVsZUIHCgVf'
    'cGF0aA==');
