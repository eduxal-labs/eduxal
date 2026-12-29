// This is a generated file - do not edit.
//
// Generated from actions.proto.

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

@$core.Deprecated('Use resourceDescriptor instead')
const Resource$json = {
  '1': 'Resource',
  '2': [
    {'1': 'RESOURCE_USERS', '2': 0},
    {'1': 'RESOURCE_MEMBERSHIPS', '2': 1},
    {'1': 'RESOURCE_STAFF', '2': 2},
    {'1': 'RESOURCE_TEACHERS', '2': 3},
    {'1': 'RESOURCE_DEPARTMENTS', '2': 4},
    {'1': 'RESOURCE_ASSIGNMENTS', '2': 5},
    {'1': 'RESOURCE_ROLES', '2': 6},
    {'1': 'RESOURCE_PERMISSIONS', '2': 7},
    {'1': 'RESOURCE_RELATIONS', '2': 8},
    {'1': 'RESOURCE_STUDENTS', '2': 9},
    {'1': 'RESOURCE_IDENTIFIERS', '2': 10},
    {'1': 'RESOURCE_GUARDIANS', '2': 11},
    {'1': 'RESOURCE_PLACEMENTS', '2': 12},
    {'1': 'RESOURCE_RECORDS', '2': 13},
    {'1': 'RESOURCE_TRANSFERS', '2': 14},
    {'1': 'RESOURCE_CURRICULUMS', '2': 15},
    {'1': 'RESOURCE_GRADES', '2': 16},
    {'1': 'RESOURCE_SUBJECTS', '2': 17},
    {'1': 'RESOURCE_TOPICS', '2': 18},
    {'1': 'RESOURCE_LESSONS', '2': 19},
    {'1': 'RESOURCE_FORMATS', '2': 20},
    {'1': 'RESOURCE_BANDS', '2': 21},
    {'1': 'RESOURCE_TERMS', '2': 22},
    {'1': 'RESOURCE_STREAMS', '2': 23},
    {'1': 'RESOURCE_ALLOCATIONS', '2': 24},
    {'1': 'RESOURCE_SCHEDULES', '2': 25},
    {'1': 'RESOURCE_PERIODS', '2': 26},
    {'1': 'RESOURCE_TIMETABLES', '2': 27},
    {'1': 'RESOURCE_SLOTS', '2': 28},
    {'1': 'RESOURCE_PROGRESS', '2': 29},
    {'1': 'RESOURCE_REGISTERS', '2': 30},
    {'1': 'RESOURCE_ATTENDANCE', '2': 31},
    {'1': 'RESOURCE_ASSESSMENTS', '2': 32},
    {'1': 'RESOURCE_HOMEWORKS', '2': 33},
    {'1': 'RESOURCE_COVERAGE', '2': 34},
    {'1': 'RESOURCE_EXAMS', '2': 35},
    {'1': 'RESOURCE_PAPERS', '2': 36},
    {'1': 'RESOURCE_RESULTS', '2': 37},
    {'1': 'RESOURCE_ANSWERS', '2': 38},
    {'1': 'RESOURCE_ATTEMPTS', '2': 39},
    {'1': 'RESOURCE_REPORTS', '2': 40},
    {'1': 'RESOURCE_LINES', '2': 41},
    {'1': 'RESOURCE_STRUCTURES', '2': 42},
    {'1': 'RESOURCE_FEES', '2': 43},
    {'1': 'RESOURCE_CHOICES', '2': 44},
    {'1': 'RESOURCE_INVOICES', '2': 45},
    {'1': 'RESOURCE_ITEMS', '2': 46},
    {'1': 'RESOURCE_WAIVERS', '2': 47},
    {'1': 'RESOURCE_PAYMENTS', '2': 48},
    {'1': 'RESOURCE_SETTLEMENTS', '2': 49},
    {'1': 'RESOURCE_REQUESTS', '2': 50},
    {'1': 'RESOURCE_INCIDENTS', '2': 51},
    {'1': 'RESOURCE_CONDITIONS', '2': 52},
    {'1': 'RESOURCE_VISITS', '2': 53},
    {'1': 'RESOURCE_NOTICES', '2': 54},
    {'1': 'RESOURCE_TARGETS', '2': 55},
    {'1': 'RESOURCE_READS', '2': 56},
    {'1': 'RESOURCE_AUDIT', '2': 57},
    {'1': 'RESOURCE_CHANNELS', '2': 58},
    {'1': 'RESOURCE_SETTINGS', '2': 59},
    {'1': 'RESOURCE_SHEETS', '2': 60},
    {'1': 'RESOURCE_HOURS', '2': 61},
    {'1': 'RESOURCE_ENROLMENTS', '2': 62},
    {'1': 'RESOURCE_OFFERS', '2': 63},
    {'1': 'RESOURCE_MEETINGS', '2': 64},
    {'1': 'RESOURCE_PRESENCE', '2': 65},
    {'1': 'RESOURCE_PRICES', '2': 66},
    {'1': 'RESOURCE_RATES', '2': 67},
    {'1': 'RESOURCE_SKILLS', '2': 68},
    {'1': 'RESOURCE_PAYOUTS', '2': 69},
    {'1': 'RESOURCE_TASKS', '2': 70},
    {'1': 'RESOURCE_REPLIES', '2': 71},
    {'1': 'RESOURCE_LIMITS', '2': 72},
    {'1': 'RESOURCE_CATEGORIES', '2': 73},
    {'1': 'RESOURCE_EXPENSES', '2': 74},
    {'1': 'RESOURCE_PURCHASES', '2': 75},
    {'1': 'RESOURCE_NEEDS', '2': 76},
    {'1': 'RESOURCE_DELIVERIES', '2': 77},
    {'1': 'RESOURCE_PAY', '2': 78},
    {'1': 'RESOURCE_ADJUSTS', '2': 79},
    {'1': 'RESOURCE_RUNS', '2': 80},
    {'1': 'RESOURCE_PAYSLIPS', '2': 81},
    {'1': 'RESOURCE_CLOSINGS', '2': 82},
    {'1': 'RESOURCE_TALLIES', '2': 83},
    {'1': 'RESOURCE_ADVANCES', '2': 84},
    {'1': 'RESOURCE_RECOVERIES', '2': 85},
    {'1': 'RESOURCE_CHARGES', '2': 86},
    {'1': 'RESOURCE_PAYRULES', '2': 87},
    {'1': 'RESOURCE_DISPUTES', '2': 88},
    {'1': 'RESOURCE_DISPUTESTEPS', '2': 89},
    {'1': 'RESOURCE_DISBURSEMENTS', '2': 100},
    {'1': 'RESOURCE_DSTEPS', '2': 101},
    {'1': 'RESOURCE_PAYSET', '2': 102},
    {'1': 'RESOURCE_RECON', '2': 103},
    {'1': 'RESOURCE_STAFFLOANS', '2': 105},
    {'1': 'RESOURCE_LOANEVENTS', '2': 106},
    {'1': 'RESOURCE_LOANLIMITS', '2': 107},
    {'1': 'RESOURCE_OVERS', '2': 108},
    {'1': 'RESOURCE_PAYRECEIPTS', '2': 109},
    {'1': 'RESOURCE_STORES', '2': 110},
    {'1': 'RESOURCE_STOCK', '2': 111},
    {'1': 'RESOURCE_BATCHES', '2': 112},
    {'1': 'RESOURCE_MOVEMENTS', '2': 113},
    {'1': 'RESOURCE_COUNTS', '2': 114},
    {'1': 'RESOURCE_ASSETS', '2': 115},
    {'1': 'RESOURCE_SERVICES', '2': 116},
    {'1': 'RESOURCE_BOOKS', '2': 117},
    {'1': 'RESOURCE_COPIES', '2': 118},
    {'1': 'RESOURCE_LOANS', '2': 119},
    {'1': 'RESOURCE_HOUSES', '2': 120},
    {'1': 'RESOURCE_HOUSESTAFF', '2': 121},
    {'1': 'RESOURCE_CUBES', '2': 122},
    {'1': 'RESOURCE_BEDS', '2': 123},
    {'1': 'RESOURCE_ROLLS', '2': 124},
    {'1': 'RESOURCE_LEAVES', '2': 125},
    {'1': 'RESOURCE_MENUS', '2': 126},
    {'1': 'RESOURCE_MEALS', '2': 127},
    {'1': 'RESOURCE_LABS', '2': 128},
    {'1': 'RESOURCE_BOOKINGS', '2': 129},
    {'1': 'RESOURCE_KEEPING', '2': 130},
    {'1': 'RESOURCE_DOSES', '2': 135},
    {'1': 'RESOURCE_RESTOCKS', '2': 136},
    {'1': 'RESOURCE_CASES', '2': 137},
    {'1': 'RESOURCE_STATEMENTS', '2': 138},
    {'1': 'RESOURCE_LEVELS', '2': 139},
    {'1': 'RESOURCE_CONTACTS', '2': 140},
    {'1': 'RESOURCE_DAMAGES', '2': 141},
    {'1': 'RESOURCE_SHARES', '2': 142},
    {'1': 'RESOURCE_REVERSALS', '2': 143},
  ],
};

/// Descriptor for `Resource`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List resourceDescriptor = $convert.base64Decode(
    'CghSZXNvdXJjZRISCg5SRVNPVVJDRV9VU0VSUxAAEhgKFFJFU09VUkNFX01FTUJFUlNISVBTEA'
    'ESEgoOUkVTT1VSQ0VfU1RBRkYQAhIVChFSRVNPVVJDRV9URUFDSEVSUxADEhgKFFJFU09VUkNF'
    'X0RFUEFSVE1FTlRTEAQSGAoUUkVTT1VSQ0VfQVNTSUdOTUVOVFMQBRISCg5SRVNPVVJDRV9ST0'
    'xFUxAGEhgKFFJFU09VUkNFX1BFUk1JU1NJT05TEAcSFgoSUkVTT1VSQ0VfUkVMQVRJT05TEAgS'
    'FQoRUkVTT1VSQ0VfU1RVREVOVFMQCRIYChRSRVNPVVJDRV9JREVOVElGSUVSUxAKEhYKElJFU0'
    '9VUkNFX0dVQVJESUFOUxALEhcKE1JFU09VUkNFX1BMQUNFTUVOVFMQDBIUChBSRVNPVVJDRV9S'
    'RUNPUkRTEA0SFgoSUkVTT1VSQ0VfVFJBTlNGRVJTEA4SGAoUUkVTT1VSQ0VfQ1VSUklDVUxVTV'
    'MQDxITCg9SRVNPVVJDRV9HUkFERVMQEBIVChFSRVNPVVJDRV9TVUJKRUNUUxAREhMKD1JFU09V'
    'UkNFX1RPUElDUxASEhQKEFJFU09VUkNFX0xFU1NPTlMQExIUChBSRVNPVVJDRV9GT1JNQVRTEB'
    'QSEgoOUkVTT1VSQ0VfQkFORFMQFRISCg5SRVNPVVJDRV9URVJNUxAWEhQKEFJFU09VUkNFX1NU'
    'UkVBTVMQFxIYChRSRVNPVVJDRV9BTExPQ0FUSU9OUxAYEhYKElJFU09VUkNFX1NDSEVEVUxFUx'
    'AZEhQKEFJFU09VUkNFX1BFUklPRFMQGhIXChNSRVNPVVJDRV9USU1FVEFCTEVTEBsSEgoOUkVT'
    'T1VSQ0VfU0xPVFMQHBIVChFSRVNPVVJDRV9QUk9HUkVTUxAdEhYKElJFU09VUkNFX1JFR0lTVE'
    'VSUxAeEhcKE1JFU09VUkNFX0FUVEVOREFOQ0UQHxIYChRSRVNPVVJDRV9BU1NFU1NNRU5UUxAg'
    'EhYKElJFU09VUkNFX0hPTUVXT1JLUxAhEhUKEVJFU09VUkNFX0NPVkVSQUdFECISEgoOUkVTT1'
    'VSQ0VfRVhBTVMQIxITCg9SRVNPVVJDRV9QQVBFUlMQJBIUChBSRVNPVVJDRV9SRVNVTFRTECUS'
    'FAoQUkVTT1VSQ0VfQU5TV0VSUxAmEhUKEVJFU09VUkNFX0FUVEVNUFRTECcSFAoQUkVTT1VSQ0'
    'VfUkVQT1JUUxAoEhIKDlJFU09VUkNFX0xJTkVTECkSFwoTUkVTT1VSQ0VfU1RSVUNUVVJFUxAq'
    'EhEKDVJFU09VUkNFX0ZFRVMQKxIUChBSRVNPVVJDRV9DSE9JQ0VTECwSFQoRUkVTT1VSQ0VfSU'
    '5WT0lDRVMQLRISCg5SRVNPVVJDRV9JVEVNUxAuEhQKEFJFU09VUkNFX1dBSVZFUlMQLxIVChFS'
    'RVNPVVJDRV9QQVlNRU5UUxAwEhgKFFJFU09VUkNFX1NFVFRMRU1FTlRTEDESFQoRUkVTT1VSQ0'
    'VfUkVRVUVTVFMQMhIWChJSRVNPVVJDRV9JTkNJREVOVFMQMxIXChNSRVNPVVJDRV9DT05ESVRJ'
    'T05TEDQSEwoPUkVTT1VSQ0VfVklTSVRTEDUSFAoQUkVTT1VSQ0VfTk9USUNFUxA2EhQKEFJFU0'
    '9VUkNFX1RBUkdFVFMQNxISCg5SRVNPVVJDRV9SRUFEUxA4EhIKDlJFU09VUkNFX0FVRElUEDkS'
    'FQoRUkVTT1VSQ0VfQ0hBTk5FTFMQOhIVChFSRVNPVVJDRV9TRVRUSU5HUxA7EhMKD1JFU09VUk'
    'NFX1NIRUVUUxA8EhIKDlJFU09VUkNFX0hPVVJTED0SFwoTUkVTT1VSQ0VfRU5ST0xNRU5UUxA+'
    'EhMKD1JFU09VUkNFX09GRkVSUxA/EhUKEVJFU09VUkNFX01FRVRJTkdTEEASFQoRUkVTT1VSQ0'
    'VfUFJFU0VOQ0UQQRITCg9SRVNPVVJDRV9QUklDRVMQQhISCg5SRVNPVVJDRV9SQVRFUxBDEhMK'
    'D1JFU09VUkNFX1NLSUxMUxBEEhQKEFJFU09VUkNFX1BBWU9VVFMQRRISCg5SRVNPVVJDRV9UQV'
    'NLUxBGEhQKEFJFU09VUkNFX1JFUExJRVMQRxITCg9SRVNPVVJDRV9MSU1JVFMQSBIXChNSRVNP'
    'VVJDRV9DQVRFR09SSUVTEEkSFQoRUkVTT1VSQ0VfRVhQRU5TRVMQShIWChJSRVNPVVJDRV9QVV'
    'JDSEFTRVMQSxISCg5SRVNPVVJDRV9ORUVEUxBMEhcKE1JFU09VUkNFX0RFTElWRVJJRVMQTRIQ'
    'CgxSRVNPVVJDRV9QQVkQThIUChBSRVNPVVJDRV9BREpVU1RTEE8SEQoNUkVTT1VSQ0VfUlVOUx'
    'BQEhUKEVJFU09VUkNFX1BBWVNMSVBTEFESFQoRUkVTT1VSQ0VfQ0xPU0lOR1MQUhIUChBSRVNP'
    'VVJDRV9UQUxMSUVTEFMSFQoRUkVTT1VSQ0VfQURWQU5DRVMQVBIXChNSRVNPVVJDRV9SRUNPVk'
    'VSSUVTEFUSFAoQUkVTT1VSQ0VfQ0hBUkdFUxBWEhUKEVJFU09VUkNFX1BBWVJVTEVTEFcSFQoR'
    'UkVTT1VSQ0VfRElTUFVURVMQWBIZChVSRVNPVVJDRV9ESVNQVVRFU1RFUFMQWRIaChZSRVNPVV'
    'JDRV9ESVNCVVJTRU1FTlRTEGQSEwoPUkVTT1VSQ0VfRFNURVBTEGUSEwoPUkVTT1VSQ0VfUEFZ'
    'U0VUEGYSEgoOUkVTT1VSQ0VfUkVDT04QZxIXChNSRVNPVVJDRV9TVEFGRkxPQU5TEGkSFwoTUk'
    'VTT1VSQ0VfTE9BTkVWRU5UUxBqEhcKE1JFU09VUkNFX0xPQU5MSU1JVFMQaxISCg5SRVNPVVJD'
    'RV9PVkVSUxBsEhgKFFJFU09VUkNFX1BBWVJFQ0VJUFRTEG0SEwoPUkVTT1VSQ0VfU1RPUkVTEG'
    '4SEgoOUkVTT1VSQ0VfU1RPQ0sQbxIUChBSRVNPVVJDRV9CQVRDSEVTEHASFgoSUkVTT1VSQ0Vf'
    'TU9WRU1FTlRTEHESEwoPUkVTT1VSQ0VfQ09VTlRTEHISEwoPUkVTT1VSQ0VfQVNTRVRTEHMSFQ'
    'oRUkVTT1VSQ0VfU0VSVklDRVMQdBISCg5SRVNPVVJDRV9CT09LUxB1EhMKD1JFU09VUkNFX0NP'
    'UElFUxB2EhIKDlJFU09VUkNFX0xPQU5TEHcSEwoPUkVTT1VSQ0VfSE9VU0VTEHgSFwoTUkVTT1'
    'VSQ0VfSE9VU0VTVEFGRhB5EhIKDlJFU09VUkNFX0NVQkVTEHoSEQoNUkVTT1VSQ0VfQkVEUxB7'
    'EhIKDlJFU09VUkNFX1JPTExTEHwSEwoPUkVTT1VSQ0VfTEVBVkVTEH0SEgoOUkVTT1VSQ0VfTU'
    'VOVVMQfhISCg5SRVNPVVJDRV9NRUFMUxB/EhIKDVJFU09VUkNFX0xBQlMQgAESFgoRUkVTT1VS'
    'Q0VfQk9PS0lOR1MQgQESFQoQUkVTT1VSQ0VfS0VFUElORxCCARITCg5SRVNPVVJDRV9ET1NFUx'
    'CHARIWChFSRVNPVVJDRV9SRVNUT0NLUxCIARITCg5SRVNPVVJDRV9DQVNFUxCJARIYChNSRVNP'
    'VVJDRV9TVEFURU1FTlRTEIoBEhQKD1JFU09VUkNFX0xFVkVMUxCLARIWChFSRVNPVVJDRV9DT0'
    '5UQUNUUxCMARIVChBSRVNPVVJDRV9EQU1BR0VTEI0BEhQKD1JFU09VUkNFX1NIQVJFUxCOARIX'
    'ChJSRVNPVVJDRV9SRVZFUlNBTFMQjwE=');

@$core.Deprecated('Use usersActionDescriptor instead')
const UsersAction$json = {
  '1': 'UsersAction',
  '2': [
    {'1': 'USERS_CONTACT', '2': 0},
    {'1': 'USERS_EMAIL', '2': 1},
  ],
};

/// Descriptor for `UsersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List usersActionDescriptor = $convert.base64Decode(
    'CgtVc2Vyc0FjdGlvbhIRCg1VU0VSU19DT05UQUNUEAASDwoLVVNFUlNfRU1BSUwQAQ==');

@$core.Deprecated('Use membershipsActionDescriptor instead')
const MembershipsAction$json = {
  '1': 'MembershipsAction',
  '2': [
    {'1': 'MEMBERSHIPS_LIST', '2': 0},
    {'1': 'MEMBERSHIPS_VIEW', '2': 1},
    {'1': 'MEMBERSHIPS_INVITE', '2': 2},
    {'1': 'MEMBERSHIPS_RESEND', '2': 3},
    {'1': 'MEMBERSHIPS_CANCEL', '2': 4},
    {'1': 'MEMBERSHIPS_REVOKE', '2': 5},
    {'1': 'MEMBERSHIPS_OWN', '2': 6},
    {'1': 'MEMBERSHIPS_DISOWN', '2': 7},
    {'1': 'MEMBERSHIPS_ACCEPT', '2': 8},
    {'1': 'MEMBERSHIPS_DECLINE', '2': 9},
    {'1': 'MEMBERSHIPS_LEAVE', '2': 10},
  ],
};

/// Descriptor for `MembershipsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List membershipsActionDescriptor = $convert.base64Decode(
    'ChFNZW1iZXJzaGlwc0FjdGlvbhIUChBNRU1CRVJTSElQU19MSVNUEAASFAoQTUVNQkVSU0hJUF'
    'NfVklFVxABEhYKEk1FTUJFUlNISVBTX0lOVklURRACEhYKEk1FTUJFUlNISVBTX1JFU0VORBAD'
    'EhYKEk1FTUJFUlNISVBTX0NBTkNFTBAEEhYKEk1FTUJFUlNISVBTX1JFVk9LRRAFEhMKD01FTU'
    'JFUlNISVBTX09XThAGEhYKEk1FTUJFUlNISVBTX0RJU09XThAHEhYKEk1FTUJFUlNISVBTX0FD'
    'Q0VQVBAIEhcKE01FTUJFUlNISVBTX0RFQ0xJTkUQCRIVChFNRU1CRVJTSElQU19MRUFWRRAK');

@$core.Deprecated('Use staffActionDescriptor instead')
const StaffAction$json = {
  '1': 'StaffAction',
  '2': [
    {'1': 'STAFF_LIST', '2': 0},
    {'1': 'STAFF_VIEW', '2': 1},
    {'1': 'STAFF_ADD', '2': 2},
    {'1': 'STAFF_TITLE', '2': 3},
    {'1': 'STAFF_STATUS', '2': 4},
    {'1': 'STAFF_IMPORT', '2': 5},
  ],
};

/// Descriptor for `StaffAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List staffActionDescriptor = $convert.base64Decode(
    'CgtTdGFmZkFjdGlvbhIOCgpTVEFGRl9MSVNUEAASDgoKU1RBRkZfVklFVxABEg0KCVNUQUZGX0'
    'FERBACEg8KC1NUQUZGX1RJVExFEAMSEAoMU1RBRkZfU1RBVFVTEAQSEAoMU1RBRkZfSU1QT1JU'
    'EAU=');

@$core.Deprecated('Use teachersActionDescriptor instead')
const TeachersAction$json = {
  '1': 'TeachersAction',
  '2': [
    {'1': 'TEACHERS_LIST', '2': 0},
    {'1': 'TEACHERS_VIEW', '2': 1},
    {'1': 'TEACHERS_REGISTER', '2': 2},
    {'1': 'TEACHERS_LICENSE', '2': 3},
    {'1': 'TEACHERS_REMOVE', '2': 4},
  ],
};

/// Descriptor for `TeachersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List teachersActionDescriptor = $convert.base64Decode(
    'Cg5UZWFjaGVyc0FjdGlvbhIRCg1URUFDSEVSU19MSVNUEAASEQoNVEVBQ0hFUlNfVklFVxABEh'
    'UKEVRFQUNIRVJTX1JFR0lTVEVSEAISFAoQVEVBQ0hFUlNfTElDRU5TRRADEhMKD1RFQUNIRVJT'
    'X1JFTU9WRRAE');

@$core.Deprecated('Use departmentsActionDescriptor instead')
const DepartmentsAction$json = {
  '1': 'DepartmentsAction',
  '2': [
    {'1': 'DEPARTMENTS_LIST', '2': 0},
    {'1': 'DEPARTMENTS_VIEW', '2': 1},
    {'1': 'DEPARTMENTS_CREATE', '2': 2},
    {'1': 'DEPARTMENTS_EDIT', '2': 3},
    {'1': 'DEPARTMENTS_MOVE', '2': 4},
    {'1': 'DEPARTMENTS_DELETE', '2': 5},
  ],
};

/// Descriptor for `DepartmentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List departmentsActionDescriptor = $convert.base64Decode(
    'ChFEZXBhcnRtZW50c0FjdGlvbhIUChBERVBBUlRNRU5UU19MSVNUEAASFAoQREVQQVJUTUVOVF'
    'NfVklFVxABEhYKEkRFUEFSVE1FTlRTX0NSRUFURRACEhQKEERFUEFSVE1FTlRTX0VESVQQAxIU'
    'ChBERVBBUlRNRU5UU19NT1ZFEAQSFgoSREVQQVJUTUVOVFNfREVMRVRFEAU=');

@$core.Deprecated('Use assignmentsActionDescriptor instead')
const AssignmentsAction$json = {
  '1': 'AssignmentsAction',
  '2': [
    {'1': 'ASSIGNMENTS_LIST', '2': 0},
    {'1': 'ASSIGNMENTS_ADD', '2': 1},
    {'1': 'ASSIGNMENTS_REMOVE', '2': 2},
    {'1': 'ASSIGNMENTS_HEAD', '2': 3},
  ],
};

/// Descriptor for `AssignmentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List assignmentsActionDescriptor = $convert.base64Decode(
    'ChFBc3NpZ25tZW50c0FjdGlvbhIUChBBU1NJR05NRU5UU19MSVNUEAASEwoPQVNTSUdOTUVOVF'
    'NfQUREEAESFgoSQVNTSUdOTUVOVFNfUkVNT1ZFEAISFAoQQVNTSUdOTUVOVFNfSEVBRBAD');

@$core.Deprecated('Use rolesActionDescriptor instead')
const RolesAction$json = {
  '1': 'RolesAction',
  '2': [
    {'1': 'ROLES_LIST', '2': 0},
    {'1': 'ROLES_VIEW', '2': 1},
    {'1': 'ROLES_CREATE', '2': 2},
    {'1': 'ROLES_EDIT', '2': 3},
    {'1': 'ROLES_CLONE', '2': 4},
    {'1': 'ROLES_ENABLE', '2': 5},
    {'1': 'ROLES_DELETE', '2': 6},
  ],
};

/// Descriptor for `RolesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List rolesActionDescriptor = $convert.base64Decode(
    'CgtSb2xlc0FjdGlvbhIOCgpST0xFU19MSVNUEAASDgoKUk9MRVNfVklFVxABEhAKDFJPTEVTX0'
    'NSRUFURRACEg4KClJPTEVTX0VESVQQAxIPCgtST0xFU19DTE9ORRAEEhAKDFJPTEVTX0VOQUJM'
    'RRAFEhAKDFJPTEVTX0RFTEVURRAG');

@$core.Deprecated('Use permissionsActionDescriptor instead')
const PermissionsAction$json = {
  '1': 'PermissionsAction',
  '2': [
    {'1': 'PERMISSIONS_VIEW', '2': 0},
    {'1': 'PERMISSIONS_ADD', '2': 1},
    {'1': 'PERMISSIONS_REMOVE', '2': 2},
  ],
};

/// Descriptor for `PermissionsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List permissionsActionDescriptor = $convert.base64Decode(
    'ChFQZXJtaXNzaW9uc0FjdGlvbhIUChBQRVJNSVNTSU9OU19WSUVXEAASEwoPUEVSTUlTU0lPTl'
    'NfQUREEAESFgoSUEVSTUlTU0lPTlNfUkVNT1ZFEAI=');

@$core.Deprecated('Use relationsActionDescriptor instead')
const RelationsAction$json = {
  '1': 'RelationsAction',
  '2': [
    {'1': 'RELATIONS_LIST', '2': 0},
    {'1': 'RELATIONS_ASSIGN', '2': 1},
    {'1': 'RELATIONS_REVOKE', '2': 2},
  ],
};

/// Descriptor for `RelationsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List relationsActionDescriptor = $convert.base64Decode(
    'Cg9SZWxhdGlvbnNBY3Rpb24SEgoOUkVMQVRJT05TX0xJU1QQABIUChBSRUxBVElPTlNfQVNTSU'
    'dOEAESFAoQUkVMQVRJT05TX1JFVk9LRRAC');

@$core.Deprecated('Use studentsActionDescriptor instead')
const StudentsAction$json = {
  '1': 'StudentsAction',
  '2': [
    {'1': 'STUDENTS_LIST', '2': 0},
    {'1': 'STUDENTS_VIEW', '2': 1},
    {'1': 'STUDENTS_ADMIT', '2': 2},
    {'1': 'STUDENTS_EDIT', '2': 3},
    {'1': 'STUDENTS_STATUS', '2': 4},
    {'1': 'STUDENTS_PHOTO', '2': 5},
    {'1': 'STUDENTS_EXPORT', '2': 6},
    {'1': 'STUDENTS_DELETE', '2': 7},
    {'1': 'STUDENTS_IMPORT', '2': 8},
    {'1': 'STUDENTS_ACCOUNT', '2': 9},
    {'1': 'STUDENTS_RELEASE', '2': 10},
  ],
};

/// Descriptor for `StudentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List studentsActionDescriptor = $convert.base64Decode(
    'Cg5TdHVkZW50c0FjdGlvbhIRCg1TVFVERU5UU19MSVNUEAASEQoNU1RVREVOVFNfVklFVxABEh'
    'IKDlNUVURFTlRTX0FETUlUEAISEQoNU1RVREVOVFNfRURJVBADEhMKD1NUVURFTlRTX1NUQVRV'
    'UxAEEhIKDlNUVURFTlRTX1BIT1RPEAUSEwoPU1RVREVOVFNfRVhQT1JUEAYSEwoPU1RVREVOVF'
    'NfREVMRVRFEAcSEwoPU1RVREVOVFNfSU1QT1JUEAgSFAoQU1RVREVOVFNfQUNDT1VOVBAJEhQK'
    'EFNUVURFTlRTX1JFTEVBU0UQCg==');

@$core.Deprecated('Use identifiersActionDescriptor instead')
const IdentifiersAction$json = {
  '1': 'IdentifiersAction',
  '2': [
    {'1': 'IDENTIFIERS_VIEW', '2': 0},
    {'1': 'IDENTIFIERS_ADD', '2': 1},
    {'1': 'IDENTIFIERS_EDIT', '2': 2},
    {'1': 'IDENTIFIERS_REMOVE', '2': 3},
  ],
};

/// Descriptor for `IdentifiersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List identifiersActionDescriptor = $convert.base64Decode(
    'ChFJZGVudGlmaWVyc0FjdGlvbhIUChBJREVOVElGSUVSU19WSUVXEAASEwoPSURFTlRJRklFUl'
    'NfQUREEAESFAoQSURFTlRJRklFUlNfRURJVBACEhYKEklERU5USUZJRVJTX1JFTU9WRRAD');

@$core.Deprecated('Use guardiansActionDescriptor instead')
const GuardiansAction$json = {
  '1': 'GuardiansAction',
  '2': [
    {'1': 'GUARDIANS_LIST', '2': 0},
    {'1': 'GUARDIANS_CONTACT', '2': 1},
    {'1': 'GUARDIANS_LINK', '2': 2},
    {'1': 'GUARDIANS_FLAGS', '2': 3},
    {'1': 'GUARDIANS_UNLINK', '2': 4},
  ],
};

/// Descriptor for `GuardiansAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List guardiansActionDescriptor = $convert.base64Decode(
    'Cg9HdWFyZGlhbnNBY3Rpb24SEgoOR1VBUkRJQU5TX0xJU1QQABIVChFHVUFSRElBTlNfQ09OVE'
    'FDVBABEhIKDkdVQVJESUFOU19MSU5LEAISEwoPR1VBUkRJQU5TX0ZMQUdTEAMSFAoQR1VBUkRJ'
    'QU5TX1VOTElOSxAE');

@$core.Deprecated('Use placementsActionDescriptor instead')
const PlacementsAction$json = {
  '1': 'PlacementsAction',
  '2': [
    {'1': 'PLACEMENTS_VIEW', '2': 0},
    {'1': 'PLACEMENTS_PLACE', '2': 1},
    {'1': 'PLACEMENTS_MOVE', '2': 2},
    {'1': 'PLACEMENTS_END', '2': 3},
    {'1': 'PLACEMENTS_PROMOTE', '2': 4},
  ],
};

/// Descriptor for `PlacementsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List placementsActionDescriptor = $convert.base64Decode(
    'ChBQbGFjZW1lbnRzQWN0aW9uEhMKD1BMQUNFTUVOVFNfVklFVxAAEhQKEFBMQUNFTUVOVFNfUE'
    'xBQ0UQARITCg9QTEFDRU1FTlRTX01PVkUQAhISCg5QTEFDRU1FTlRTX0VORBADEhYKElBMQUNF'
    'TUVOVFNfUFJPTU9URRAE');

@$core.Deprecated('Use recordsActionDescriptor instead')
const RecordsAction$json = {
  '1': 'RecordsAction',
  '2': [
    {'1': 'RECORDS_HISTORY', '2': 0},
    {'1': 'RECORDS_TRANSCRIPT', '2': 1},
  ],
};

/// Descriptor for `RecordsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List recordsActionDescriptor = $convert.base64Decode(
    'Cg1SZWNvcmRzQWN0aW9uEhMKD1JFQ09SRFNfSElTVE9SWRAAEhYKElJFQ09SRFNfVFJBTlNDUk'
    'lQVBAB');

@$core.Deprecated('Use transfersActionDescriptor instead')
const TransfersAction$json = {
  '1': 'TransfersAction',
  '2': [
    {'1': 'TRANSFERS_VIEW', '2': 0},
    {'1': 'TRANSFERS_RELEASE', '2': 1},
    {'1': 'TRANSFERS_APPROVE', '2': 2},
    {'1': 'TRANSFERS_OVERRIDE', '2': 3},
    {'1': 'TRANSFERS_CANCEL', '2': 4},
    {'1': 'TRANSFERS_CLAIM', '2': 5},
    {'1': 'TRANSFERS_DOWNLOAD', '2': 6},
  ],
};

/// Descriptor for `TransfersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List transfersActionDescriptor = $convert.base64Decode(
    'Cg9UcmFuc2ZlcnNBY3Rpb24SEgoOVFJBTlNGRVJTX1ZJRVcQABIVChFUUkFOU0ZFUlNfUkVMRU'
    'FTRRABEhUKEVRSQU5TRkVSU19BUFBST1ZFEAISFgoSVFJBTlNGRVJTX09WRVJSSURFEAMSFAoQ'
    'VFJBTlNGRVJTX0NBTkNFTBAEEhMKD1RSQU5TRkVSU19DTEFJTRAFEhYKElRSQU5TRkVSU19ET1'
    'dOTE9BRBAG');

@$core.Deprecated('Use curriculumsActionDescriptor instead')
const CurriculumsAction$json = {
  '1': 'CurriculumsAction',
  '2': [
    {'1': 'CURRICULUMS_VIEW', '2': 0},
    {'1': 'CURRICULUMS_RANKING', '2': 1},
  ],
};

/// Descriptor for `CurriculumsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List curriculumsActionDescriptor = $convert.base64Decode(
    'ChFDdXJyaWN1bHVtc0FjdGlvbhIUChBDVVJSSUNVTFVNU19WSUVXEAASFwoTQ1VSUklDVUxVTV'
    'NfUkFOS0lORxAB');

@$core.Deprecated('Use gradesActionDescriptor instead')
const GradesAction$json = {
  '1': 'GradesAction',
  '2': [
    {'1': 'GRADES_VIEW', '2': 0},
  ],
};

/// Descriptor for `GradesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List gradesActionDescriptor =
    $convert.base64Decode('CgxHcmFkZXNBY3Rpb24SDwoLR1JBREVTX1ZJRVcQAA==');

@$core.Deprecated('Use subjectsActionDescriptor instead')
const SubjectsAction$json = {
  '1': 'SubjectsAction',
  '2': [
    {'1': 'SUBJECTS_VIEW', '2': 0},
  ],
};

/// Descriptor for `SubjectsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List subjectsActionDescriptor =
    $convert.base64Decode('Cg5TdWJqZWN0c0FjdGlvbhIRCg1TVUJKRUNUU19WSUVXEAA=');

@$core.Deprecated('Use topicsActionDescriptor instead')
const TopicsAction$json = {
  '1': 'TopicsAction',
  '2': [
    {'1': 'TOPICS_VIEW', '2': 0},
  ],
};

/// Descriptor for `TopicsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List topicsActionDescriptor =
    $convert.base64Decode('CgxUb3BpY3NBY3Rpb24SDwoLVE9QSUNTX1ZJRVcQAA==');

@$core.Deprecated('Use lessonsActionDescriptor instead')
const LessonsAction$json = {
  '1': 'LessonsAction',
  '2': [
    {'1': 'LESSONS_VIEW', '2': 0},
  ],
};

/// Descriptor for `LessonsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List lessonsActionDescriptor =
    $convert.base64Decode('Cg1MZXNzb25zQWN0aW9uEhAKDExFU1NPTlNfVklFVxAA');

@$core.Deprecated('Use formatsActionDescriptor instead')
const FormatsAction$json = {
  '1': 'FormatsAction',
  '2': [
    {'1': 'FORMATS_VIEW', '2': 0},
  ],
};

/// Descriptor for `FormatsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List formatsActionDescriptor =
    $convert.base64Decode('Cg1Gb3JtYXRzQWN0aW9uEhAKDEZPUk1BVFNfVklFVxAA');

@$core.Deprecated('Use bandsActionDescriptor instead')
const BandsAction$json = {
  '1': 'BandsAction',
  '2': [
    {'1': 'BANDS_VIEW', '2': 0},
  ],
};

/// Descriptor for `BandsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List bandsActionDescriptor =
    $convert.base64Decode('CgtCYW5kc0FjdGlvbhIOCgpCQU5EU19WSUVXEAA=');

@$core.Deprecated('Use termsActionDescriptor instead')
const TermsAction$json = {
  '1': 'TermsAction',
  '2': [
    {'1': 'TERMS_LIST', '2': 0},
    {'1': 'TERMS_CREATE', '2': 1},
    {'1': 'TERMS_EDIT', '2': 2},
    {'1': 'TERMS_DELETE', '2': 3},
  ],
};

/// Descriptor for `TermsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List termsActionDescriptor = $convert.base64Decode(
    'CgtUZXJtc0FjdGlvbhIOCgpURVJNU19MSVNUEAASEAoMVEVSTVNfQ1JFQVRFEAESDgoKVEVSTV'
    'NfRURJVBACEhAKDFRFUk1TX0RFTEVURRAD');

@$core.Deprecated('Use streamsActionDescriptor instead')
const StreamsAction$json = {
  '1': 'StreamsAction',
  '2': [
    {'1': 'STREAMS_LIST', '2': 0},
    {'1': 'STREAMS_VIEW', '2': 1},
    {'1': 'STREAMS_CREATE', '2': 2},
    {'1': 'STREAMS_RENAME', '2': 3},
    {'1': 'STREAMS_SCHEDULE', '2': 4},
    {'1': 'STREAMS_CLOSE', '2': 5},
  ],
};

/// Descriptor for `StreamsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List streamsActionDescriptor = $convert.base64Decode(
    'Cg1TdHJlYW1zQWN0aW9uEhAKDFNUUkVBTVNfTElTVBAAEhAKDFNUUkVBTVNfVklFVxABEhIKDl'
    'NUUkVBTVNfQ1JFQVRFEAISEgoOU1RSRUFNU19SRU5BTUUQAxIUChBTVFJFQU1TX1NDSEVEVUxF'
    'EAQSEQoNU1RSRUFNU19DTE9TRRAF');

@$core.Deprecated('Use allocationsActionDescriptor instead')
const AllocationsAction$json = {
  '1': 'AllocationsAction',
  '2': [
    {'1': 'ALLOCATIONS_LIST', '2': 0},
    {'1': 'ALLOCATIONS_ALLOCATE', '2': 1},
    {'1': 'ALLOCATIONS_TEACHER', '2': 2},
    {'1': 'ALLOCATIONS_LOAD', '2': 3},
    {'1': 'ALLOCATIONS_REMOVE', '2': 4},
  ],
};

/// Descriptor for `AllocationsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List allocationsActionDescriptor = $convert.base64Decode(
    'ChFBbGxvY2F0aW9uc0FjdGlvbhIUChBBTExPQ0FUSU9OU19MSVNUEAASGAoUQUxMT0NBVElPTl'
    'NfQUxMT0NBVEUQARIXChNBTExPQ0FUSU9OU19URUFDSEVSEAISFAoQQUxMT0NBVElPTlNfTE9B'
    'RBADEhYKEkFMTE9DQVRJT05TX1JFTU9WRRAE');

@$core.Deprecated('Use schedulesActionDescriptor instead')
const SchedulesAction$json = {
  '1': 'SchedulesAction',
  '2': [
    {'1': 'SCHEDULES_VIEW', '2': 0},
    {'1': 'SCHEDULES_CREATE', '2': 1},
    {'1': 'SCHEDULES_EDIT', '2': 2},
    {'1': 'SCHEDULES_DELETE', '2': 3},
    {'1': 'SCHEDULES_DAYS', '2': 4},
  ],
};

/// Descriptor for `SchedulesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List schedulesActionDescriptor = $convert.base64Decode(
    'Cg9TY2hlZHVsZXNBY3Rpb24SEgoOU0NIRURVTEVTX1ZJRVcQABIUChBTQ0hFRFVMRVNfQ1JFQV'
    'RFEAESEgoOU0NIRURVTEVTX0VESVQQAhIUChBTQ0hFRFVMRVNfREVMRVRFEAMSEgoOU0NIRURV'
    'TEVTX0RBWVMQBA==');

@$core.Deprecated('Use periodsActionDescriptor instead')
const PeriodsAction$json = {
  '1': 'PeriodsAction',
  '2': [
    {'1': 'PERIODS_VIEW', '2': 0},
    {'1': 'PERIODS_CREATE', '2': 1},
    {'1': 'PERIODS_EDIT', '2': 2},
    {'1': 'PERIODS_DELETE', '2': 3},
  ],
};

/// Descriptor for `PeriodsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List periodsActionDescriptor = $convert.base64Decode(
    'Cg1QZXJpb2RzQWN0aW9uEhAKDFBFUklPRFNfVklFVxAAEhIKDlBFUklPRFNfQ1JFQVRFEAESEA'
    'oMUEVSSU9EU19FRElUEAISEgoOUEVSSU9EU19ERUxFVEUQAw==');

@$core.Deprecated('Use timetablesActionDescriptor instead')
const TimetablesAction$json = {
  '1': 'TimetablesAction',
  '2': [
    {'1': 'TIMETABLES_LIST', '2': 0},
    {'1': 'TIMETABLES_DRAFTS', '2': 1},
    {'1': 'TIMETABLES_GENERATE', '2': 2},
    {'1': 'TIMETABLES_EDIT', '2': 3},
    {'1': 'TIMETABLES_PUBLISH', '2': 4},
    {'1': 'TIMETABLES_ARCHIVE', '2': 5},
    {'1': 'TIMETABLES_CREATE', '2': 6},
    {'1': 'TIMETABLES_DELETE', '2': 7},
  ],
};

/// Descriptor for `TimetablesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List timetablesActionDescriptor = $convert.base64Decode(
    'ChBUaW1ldGFibGVzQWN0aW9uEhMKD1RJTUVUQUJMRVNfTElTVBAAEhUKEVRJTUVUQUJMRVNfRF'
    'JBRlRTEAESFwoTVElNRVRBQkxFU19HRU5FUkFURRACEhMKD1RJTUVUQUJMRVNfRURJVBADEhYK'
    'ElRJTUVUQUJMRVNfUFVCTElTSBAEEhYKElRJTUVUQUJMRVNfQVJDSElWRRAFEhUKEVRJTUVUQU'
    'JMRVNfQ1JFQVRFEAYSFQoRVElNRVRBQkxFU19ERUxFVEUQBw==');

@$core.Deprecated('Use slotsActionDescriptor instead')
const SlotsAction$json = {
  '1': 'SlotsAction',
  '2': [
    {'1': 'SLOTS_VIEW', '2': 0},
    {'1': 'SLOTS_ADD', '2': 1},
    {'1': 'SLOTS_MOVE', '2': 2},
    {'1': 'SLOTS_REMOVE', '2': 3},
    {'1': 'SLOTS_DRAFTS', '2': 4},
  ],
};

/// Descriptor for `SlotsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List slotsActionDescriptor = $convert.base64Decode(
    'CgtTbG90c0FjdGlvbhIOCgpTTE9UU19WSUVXEAASDQoJU0xPVFNfQUREEAESDgoKU0xPVFNfTU'
    '9WRRACEhAKDFNMT1RTX1JFTU9WRRADEhAKDFNMT1RTX0RSQUZUUxAE');

@$core.Deprecated('Use progressActionDescriptor instead')
const ProgressAction$json = {
  '1': 'ProgressAction',
  '2': [
    {'1': 'PROGRESS_VIEW', '2': 0},
  ],
};

/// Descriptor for `ProgressAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List progressActionDescriptor =
    $convert.base64Decode('Cg5Qcm9ncmVzc0FjdGlvbhIRCg1QUk9HUkVTU19WSUVXEAA=');

@$core.Deprecated('Use registersActionDescriptor instead')
const RegistersAction$json = {
  '1': 'RegistersAction',
  '2': [
    {'1': 'REGISTERS_VIEW', '2': 0},
    {'1': 'REGISTERS_TAKE', '2': 1},
    {'1': 'REGISTERS_REOPEN', '2': 2},
  ],
};

/// Descriptor for `RegistersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List registersActionDescriptor = $convert.base64Decode(
    'Cg9SZWdpc3RlcnNBY3Rpb24SEgoOUkVHSVNURVJTX1ZJRVcQABISCg5SRUdJU1RFUlNfVEFLRR'
    'ABEhQKEFJFR0lTVEVSU19SRU9QRU4QAg==');

@$core.Deprecated('Use attendanceActionDescriptor instead')
const AttendanceAction$json = {
  '1': 'AttendanceAction',
  '2': [
    {'1': 'ATTENDANCE_VIEW', '2': 0},
    {'1': 'ATTENDANCE_MARK', '2': 1},
    {'1': 'ATTENDANCE_EXCUSE', '2': 2},
    {'1': 'ATTENDANCE_REASON', '2': 3},
    {'1': 'ATTENDANCE_CLEAR', '2': 4},
  ],
};

/// Descriptor for `AttendanceAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List attendanceActionDescriptor = $convert.base64Decode(
    'ChBBdHRlbmRhbmNlQWN0aW9uEhMKD0FUVEVOREFOQ0VfVklFVxAAEhMKD0FUVEVOREFOQ0VfTU'
    'FSSxABEhUKEUFUVEVOREFOQ0VfRVhDVVNFEAISFQoRQVRURU5EQU5DRV9SRUFTT04QAxIUChBB'
    'VFRFTkRBTkNFX0NMRUFSEAQ=');

@$core.Deprecated('Use assessmentsActionDescriptor instead')
const AssessmentsAction$json = {
  '1': 'AssessmentsAction',
  '2': [
    {'1': 'ASSESSMENTS_LIST', '2': 0},
    {'1': 'ASSESSMENTS_VIEW', '2': 1},
    {'1': 'ASSESSMENTS_CREATE', '2': 2},
    {'1': 'ASSESSMENTS_EDIT', '2': 3},
    {'1': 'ASSESSMENTS_QUESTIONS', '2': 4},
    {'1': 'ASSESSMENTS_DELETE', '2': 5},
  ],
};

/// Descriptor for `AssessmentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List assessmentsActionDescriptor = $convert.base64Decode(
    'ChFBc3Nlc3NtZW50c0FjdGlvbhIUChBBU1NFU1NNRU5UU19MSVNUEAASFAoQQVNTRVNTTUVOVF'
    'NfVklFVxABEhYKEkFTU0VTU01FTlRTX0NSRUFURRACEhQKEEFTU0VTU01FTlRTX0VESVQQAxIZ'
    'ChVBU1NFU1NNRU5UU19RVUVTVElPTlMQBBIWChJBU1NFU1NNRU5UU19ERUxFVEUQBQ==');

@$core.Deprecated('Use homeworksActionDescriptor instead')
const HomeworksAction$json = {
  '1': 'HomeworksAction',
  '2': [
    {'1': 'HOMEWORKS_LIST', '2': 0},
    {'1': 'HOMEWORKS_VIEW', '2': 1},
    {'1': 'HOMEWORKS_SET', '2': 2},
    {'1': 'HOMEWORKS_EDIT', '2': 3},
    {'1': 'HOMEWORKS_DELETE', '2': 4},
  ],
};

/// Descriptor for `HomeworksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List homeworksActionDescriptor = $convert.base64Decode(
    'Cg9Ib21ld29ya3NBY3Rpb24SEgoOSE9NRVdPUktTX0xJU1QQABISCg5IT01FV09SS1NfVklFVx'
    'ABEhEKDUhPTUVXT1JLU19TRVQQAhISCg5IT01FV09SS1NfRURJVBADEhQKEEhPTUVXT1JLU19E'
    'RUxFVEUQBA==');

@$core.Deprecated('Use examsActionDescriptor instead')
const ExamsAction$json = {
  '1': 'ExamsAction',
  '2': [
    {'1': 'EXAMS_LIST', '2': 0},
    {'1': 'EXAMS_VIEW', '2': 1},
    {'1': 'EXAMS_CREATE', '2': 2},
    {'1': 'EXAMS_EDIT', '2': 3},
    {'1': 'EXAMS_SCHEDULE', '2': 4},
    {'1': 'EXAMS_MARK', '2': 5},
    {'1': 'EXAMS_PUBLISH', '2': 6},
    {'1': 'EXAMS_DELETE', '2': 7},
  ],
};

/// Descriptor for `ExamsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examsActionDescriptor = $convert.base64Decode(
    'CgtFeGFtc0FjdGlvbhIOCgpFWEFNU19MSVNUEAASDgoKRVhBTVNfVklFVxABEhAKDEVYQU1TX0'
    'NSRUFURRACEg4KCkVYQU1TX0VESVQQAxISCg5FWEFNU19TQ0hFRFVMRRAEEg4KCkVYQU1TX01B'
    'UksQBRIRCg1FWEFNU19QVUJMSVNIEAYSEAoMRVhBTVNfREVMRVRFEAc=');

@$core.Deprecated('Use papersActionDescriptor instead')
const PapersAction$json = {
  '1': 'PapersAction',
  '2': [
    {'1': 'PAPERS_VIEW', '2': 0},
    {'1': 'PAPERS_ADD', '2': 1},
    {'1': 'PAPERS_EDIT', '2': 2},
    {'1': 'PAPERS_CONTENT', '2': 3},
    {'1': 'PAPERS_REMOVE', '2': 4},
  ],
};

/// Descriptor for `PapersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List papersActionDescriptor = $convert.base64Decode(
    'CgxQYXBlcnNBY3Rpb24SDwoLUEFQRVJTX1ZJRVcQABIOCgpQQVBFUlNfQUREEAESDwoLUEFQRV'
    'JTX0VESVQQAhISCg5QQVBFUlNfQ09OVEVOVBADEhEKDVBBUEVSU19SRU1PVkUQBA==');

@$core.Deprecated('Use resultsActionDescriptor instead')
const ResultsAction$json = {
  '1': 'ResultsAction',
  '2': [
    {'1': 'RESULTS_VIEW', '2': 0},
    {'1': 'RESULTS_SCAN', '2': 1},
    {'1': 'RESULTS_SCORE', '2': 2},
    {'1': 'RESULTS_OVERRIDE', '2': 3},
    {'1': 'RESULTS_REVIEW', '2': 4},
    {'1': 'RESULTS_EXPORT', '2': 5},
    {'1': 'RESULTS_RELEASE', '2': 6},
    {'1': 'RESULTS_PLACE', '2': 7},
    {'1': 'RESULTS_DISCARD', '2': 8},
    {'1': 'RESULTS_REMARK', '2': 9},
  ],
};

/// Descriptor for `ResultsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List resultsActionDescriptor = $convert.base64Decode(
    'Cg1SZXN1bHRzQWN0aW9uEhAKDFJFU1VMVFNfVklFVxAAEhAKDFJFU1VMVFNfU0NBThABEhEKDV'
    'JFU1VMVFNfU0NPUkUQAhIUChBSRVNVTFRTX09WRVJSSURFEAMSEgoOUkVTVUxUU19SRVZJRVcQ'
    'BBISCg5SRVNVTFRTX0VYUE9SVBAFEhMKD1JFU1VMVFNfUkVMRUFTRRAGEhEKDVJFU1VMVFNfUE'
    'xBQ0UQBxITCg9SRVNVTFRTX0RJU0NBUkQQCBISCg5SRVNVTFRTX1JFTUFSSxAJ');

@$core.Deprecated('Use answersActionDescriptor instead')
const AnswersAction$json = {
  '1': 'AnswersAction',
  '2': [
    {'1': 'ANSWERS_VIEW', '2': 0},
    {'1': 'ANSWERS_MARK', '2': 1},
    {'1': 'ANSWERS_FEEDBACK', '2': 2},
  ],
};

/// Descriptor for `AnswersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List answersActionDescriptor = $convert.base64Decode(
    'Cg1BbnN3ZXJzQWN0aW9uEhAKDEFOU1dFUlNfVklFVxAAEhAKDEFOU1dFUlNfTUFSSxABEhQKEE'
    'FOU1dFUlNfRkVFREJBQ0sQAg==');

@$core.Deprecated('Use attemptsActionDescriptor instead')
const AttemptsAction$json = {
  '1': 'AttemptsAction',
  '2': [
    {'1': 'ATTEMPTS_VIEW', '2': 0},
  ],
};

/// Descriptor for `AttemptsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List attemptsActionDescriptor =
    $convert.base64Decode('Cg5BdHRlbXB0c0FjdGlvbhIRCg1BVFRFTVBUU19WSUVXEAA=');

@$core.Deprecated('Use reportsActionDescriptor instead')
const ReportsAction$json = {
  '1': 'ReportsAction',
  '2': [
    {'1': 'REPORTS_VIEW', '2': 0},
    {'1': 'REPORTS_COMMENT', '2': 1},
    {'1': 'REPORTS_REMARK', '2': 2},
    {'1': 'REPORTS_PUBLISH', '2': 3},
    {'1': 'REPORTS_UNPUBLISH', '2': 4},
    {'1': 'REPORTS_PRINT', '2': 5},
    {'1': 'REPORTS_PUBLISH_ALL', '2': 6},
  ],
};

/// Descriptor for `ReportsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List reportsActionDescriptor = $convert.base64Decode(
    'Cg1SZXBvcnRzQWN0aW9uEhAKDFJFUE9SVFNfVklFVxAAEhMKD1JFUE9SVFNfQ09NTUVOVBABEh'
    'IKDlJFUE9SVFNfUkVNQVJLEAISEwoPUkVQT1JUU19QVUJMSVNIEAMSFQoRUkVQT1JUU19VTlBV'
    'QkxJU0gQBBIRCg1SRVBPUlRTX1BSSU5UEAUSFwoTUkVQT1JUU19QVUJMSVNIX0FMTBAG');

@$core.Deprecated('Use linesActionDescriptor instead')
const LinesAction$json = {
  '1': 'LinesAction',
  '2': [
    {'1': 'LINES_VIEW', '2': 0},
    {'1': 'LINES_COMMENT', '2': 1},
  ],
};

/// Descriptor for `LinesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List linesActionDescriptor = $convert.base64Decode(
    'CgtMaW5lc0FjdGlvbhIOCgpMSU5FU19WSUVXEAASEQoNTElORVNfQ09NTUVOVBAB');

@$core.Deprecated('Use structuresActionDescriptor instead')
const StructuresAction$json = {
  '1': 'StructuresAction',
  '2': [
    {'1': 'STRUCTURES_LIST', '2': 0},
    {'1': 'STRUCTURES_VIEW', '2': 1},
    {'1': 'STRUCTURES_CREATE', '2': 2},
    {'1': 'STRUCTURES_EDIT', '2': 3},
    {'1': 'STRUCTURES_PUBLISH', '2': 4},
    {'1': 'STRUCTURES_CLOSE', '2': 5},
    {'1': 'STRUCTURES_COPY', '2': 6},
    {'1': 'STRUCTURES_REFRESH', '2': 7},
    {'1': 'STRUCTURES_PLAN', '2': 8},
    {'1': 'STRUCTURES_ASSIGN', '2': 9},
  ],
};

/// Descriptor for `StructuresAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List structuresActionDescriptor = $convert.base64Decode(
    'ChBTdHJ1Y3R1cmVzQWN0aW9uEhMKD1NUUlVDVFVSRVNfTElTVBAAEhMKD1NUUlVDVFVSRVNfVk'
    'lFVxABEhUKEVNUUlVDVFVSRVNfQ1JFQVRFEAISEwoPU1RSVUNUVVJFU19FRElUEAMSFgoSU1RS'
    'VUNUVVJFU19QVUJMSVNIEAQSFAoQU1RSVUNUVVJFU19DTE9TRRAFEhMKD1NUUlVDVFVSRVNfQ0'
    '9QWRAGEhYKElNUUlVDVFVSRVNfUkVGUkVTSBAHEhMKD1NUUlVDVFVSRVNfUExBThAIEhUKEVNU'
    'UlVDVFVSRVNfQVNTSUdOEAk=');

@$core.Deprecated('Use feesActionDescriptor instead')
const FeesAction$json = {
  '1': 'FeesAction',
  '2': [
    {'1': 'FEES_VIEW', '2': 0},
    {'1': 'FEES_ADD', '2': 1},
    {'1': 'FEES_EDIT', '2': 2},
    {'1': 'FEES_REMOVE', '2': 3},
  ],
};

/// Descriptor for `FeesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List feesActionDescriptor = $convert.base64Decode(
    'CgpGZWVzQWN0aW9uEg0KCUZFRVNfVklFVxAAEgwKCEZFRVNfQUREEAESDQoJRkVFU19FRElUEA'
    'ISDwoLRkVFU19SRU1PVkUQAw==');

@$core.Deprecated('Use choicesActionDescriptor instead')
const ChoicesAction$json = {
  '1': 'ChoicesAction',
  '2': [
    {'1': 'CHOICES_VIEW', '2': 0},
    {'1': 'CHOICES_IN', '2': 1},
    {'1': 'CHOICES_OUT', '2': 2},
  ],
};

/// Descriptor for `ChoicesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List choicesActionDescriptor = $convert.base64Decode(
    'Cg1DaG9pY2VzQWN0aW9uEhAKDENIT0lDRVNfVklFVxAAEg4KCkNIT0lDRVNfSU4QARIPCgtDSE'
    '9JQ0VTX09VVBAC');

@$core.Deprecated('Use invoicesActionDescriptor instead')
const InvoicesAction$json = {
  '1': 'InvoicesAction',
  '2': [
    {'1': 'INVOICES_LIST', '2': 0},
    {'1': 'INVOICES_VIEW', '2': 1},
    {'1': 'INVOICES_CHARGE', '2': 2},
    {'1': 'INVOICES_CANCEL', '2': 3},
    {'1': 'INVOICES_SEND', '2': 4},
    {'1': 'INVOICES_EXPORT', '2': 5},
  ],
};

/// Descriptor for `InvoicesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List invoicesActionDescriptor = $convert.base64Decode(
    'Cg5JbnZvaWNlc0FjdGlvbhIRCg1JTlZPSUNFU19MSVNUEAASEQoNSU5WT0lDRVNfVklFVxABEh'
    'MKD0lOVk9JQ0VTX0NIQVJHRRACEhMKD0lOVk9JQ0VTX0NBTkNFTBADEhEKDUlOVk9JQ0VTX1NF'
    'TkQQBBITCg9JTlZPSUNFU19FWFBPUlQQBQ==');

@$core.Deprecated('Use waiversActionDescriptor instead')
const WaiversAction$json = {
  '1': 'WaiversAction',
  '2': [
    {'1': 'WAIVERS_LIST', '2': 0},
    {'1': 'WAIVERS_VIEW', '2': 1},
    {'1': 'WAIVERS_CREATE', '2': 2},
    {'1': 'WAIVERS_APPROVE', '2': 3},
    {'1': 'WAIVERS_END', '2': 4},
    {'1': 'WAIVERS_DELETE', '2': 5},
  ],
};

/// Descriptor for `WaiversAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List waiversActionDescriptor = $convert.base64Decode(
    'Cg1XYWl2ZXJzQWN0aW9uEhAKDFdBSVZFUlNfTElTVBAAEhAKDFdBSVZFUlNfVklFVxABEhIKDl'
    'dBSVZFUlNfQ1JFQVRFEAISEwoPV0FJVkVSU19BUFBST1ZFEAMSDwoLV0FJVkVSU19FTkQQBBIS'
    'Cg5XQUlWRVJTX0RFTEVURRAF');

@$core.Deprecated('Use paymentsActionDescriptor instead')
const PaymentsAction$json = {
  '1': 'PaymentsAction',
  '2': [
    {'1': 'PAYMENTS_LIST', '2': 0},
    {'1': 'PAYMENTS_VIEW', '2': 1},
    {'1': 'PAYMENTS_CASH', '2': 2},
    {'1': 'PAYMENTS_BANK', '2': 3},
    {'1': 'PAYMENTS_APPLY', '2': 4},
    {'1': 'PAYMENTS_REVERSE', '2': 5},
    {'1': 'PAYMENTS_RECEIPT', '2': 6},
    {'1': 'PAYMENTS_STATEMENT', '2': 7},
  ],
};

/// Descriptor for `PaymentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List paymentsActionDescriptor = $convert.base64Decode(
    'Cg5QYXltZW50c0FjdGlvbhIRCg1QQVlNRU5UU19MSVNUEAASEQoNUEFZTUVOVFNfVklFVxABEh'
    'EKDVBBWU1FTlRTX0NBU0gQAhIRCg1QQVlNRU5UU19CQU5LEAMSEgoOUEFZTUVOVFNfQVBQTFkQ'
    'BBIUChBQQVlNRU5UU19SRVZFUlNFEAUSFAoQUEFZTUVOVFNfUkVDRUlQVBAGEhYKElBBWU1FTl'
    'RTX1NUQVRFTUVOVBAH');

@$core.Deprecated('Use requestsActionDescriptor instead')
const RequestsAction$json = {
  '1': 'RequestsAction',
  '2': [
    {'1': 'REQUESTS_VIEW', '2': 0},
    {'1': 'REQUESTS_PUSH', '2': 1},
    {'1': 'REQUESTS_CANCEL', '2': 2},
  ],
};

/// Descriptor for `RequestsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List requestsActionDescriptor = $convert.base64Decode(
    'Cg5SZXF1ZXN0c0FjdGlvbhIRCg1SRVFVRVNUU19WSUVXEAASEQoNUkVRVUVTVFNfUFVTSBABEh'
    'MKD1JFUVVFU1RTX0NBTkNFTBAC');

@$core.Deprecated('Use incidentsActionDescriptor instead')
const IncidentsAction$json = {
  '1': 'IncidentsAction',
  '2': [
    {'1': 'INCIDENTS_LIST', '2': 0},
    {'1': 'INCIDENTS_VIEW', '2': 1},
    {'1': 'INCIDENTS_REPORT', '2': 2},
    {'1': 'INCIDENTS_EDIT', '2': 3},
    {'1': 'INCIDENTS_DECIDE', '2': 4},
    {'1': 'INCIDENTS_NOTIFY', '2': 5},
    {'1': 'INCIDENTS_CLOSE', '2': 6},
    {'1': 'INCIDENTS_PART', '2': 7},
    {'1': 'INCIDENTS_LEVEL', '2': 8},
    {'1': 'INCIDENTS_SERVED', '2': 9},
    {'1': 'INCIDENTS_APPEAL', '2': 10},
    {'1': 'INCIDENTS_RULE', '2': 11},
    {'1': 'INCIDENTS_FOLLOW', '2': 12},
    {'1': 'INCIDENTS_MINE', '2': 13},
  ],
};

/// Descriptor for `IncidentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List incidentsActionDescriptor = $convert.base64Decode(
    'Cg9JbmNpZGVudHNBY3Rpb24SEgoOSU5DSURFTlRTX0xJU1QQABISCg5JTkNJREVOVFNfVklFVx'
    'ABEhQKEElOQ0lERU5UU19SRVBPUlQQAhISCg5JTkNJREVOVFNfRURJVBADEhQKEElOQ0lERU5U'
    'U19ERUNJREUQBBIUChBJTkNJREVOVFNfTk9USUZZEAUSEwoPSU5DSURFTlRTX0NMT1NFEAYSEg'
    'oOSU5DSURFTlRTX1BBUlQQBxITCg9JTkNJREVOVFNfTEVWRUwQCBIUChBJTkNJREVOVFNfU0VS'
    'VkVEEAkSFAoQSU5DSURFTlRTX0FQUEVBTBAKEhIKDklOQ0lERU5UU19SVUxFEAsSFAoQSU5DSU'
    'RFTlRTX0ZPTExPVxAMEhIKDklOQ0lERU5UU19NSU5FEA0=');

@$core.Deprecated('Use conditionsActionDescriptor instead')
const ConditionsAction$json = {
  '1': 'ConditionsAction',
  '2': [
    {'1': 'CONDITIONS_CRITICAL', '2': 0},
    {'1': 'CONDITIONS_VIEW', '2': 1},
    {'1': 'CONDITIONS_ADD', '2': 2},
    {'1': 'CONDITIONS_EDIT', '2': 3},
    {'1': 'CONDITIONS_REMOVE', '2': 4},
  ],
};

/// Descriptor for `ConditionsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List conditionsActionDescriptor = $convert.base64Decode(
    'ChBDb25kaXRpb25zQWN0aW9uEhcKE0NPTkRJVElPTlNfQ1JJVElDQUwQABITCg9DT05ESVRJT0'
    '5TX1ZJRVcQARISCg5DT05ESVRJT05TX0FERBACEhMKD0NPTkRJVElPTlNfRURJVBADEhUKEUNP'
    'TkRJVElPTlNfUkVNT1ZFEAQ=');

@$core.Deprecated('Use visitsActionDescriptor instead')
const VisitsAction$json = {
  '1': 'VisitsAction',
  '2': [
    {'1': 'VISITS_LIST', '2': 0},
    {'1': 'VISITS_VIEW', '2': 1},
    {'1': 'VISITS_LOG', '2': 2},
    {'1': 'VISITS_EDIT', '2': 3},
    {'1': 'VISITS_HOME', '2': 4},
    {'1': 'VISITS_STATUS', '2': 5},
    {'1': 'VISITS_RECORD', '2': 6},
    {'1': 'VISITS_CHANGE', '2': 7},
    {'1': 'VISITS_LEAVE', '2': 8},
    {'1': 'VISITS_TOLD', '2': 9},
  ],
};

/// Descriptor for `VisitsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List visitsActionDescriptor = $convert.base64Decode(
    'CgxWaXNpdHNBY3Rpb24SDwoLVklTSVRTX0xJU1QQABIPCgtWSVNJVFNfVklFVxABEg4KClZJU0'
    'lUU19MT0cQAhIPCgtWSVNJVFNfRURJVBADEg8KC1ZJU0lUU19IT01FEAQSEQoNVklTSVRTX1NU'
    'QVRVUxAFEhEKDVZJU0lUU19SRUNPUkQQBhIRCg1WSVNJVFNfQ0hBTkdFEAcSEAoMVklTSVRTX0'
    'xFQVZFEAgSDwoLVklTSVRTX1RPTEQQCQ==');

@$core.Deprecated('Use noticesActionDescriptor instead')
const NoticesAction$json = {
  '1': 'NoticesAction',
  '2': [
    {'1': 'NOTICES_LIST', '2': 0},
    {'1': 'NOTICES_VIEW', '2': 1},
    {'1': 'NOTICES_DRAFT', '2': 2},
    {'1': 'NOTICES_EDIT', '2': 3},
    {'1': 'NOTICES_PUBLISH', '2': 4},
    {'1': 'NOTICES_PIN', '2': 5},
    {'1': 'NOTICES_WITHDRAW', '2': 6},
    {'1': 'NOTICES_DELETE', '2': 7},
    {'1': 'NOTICES_REMIND', '2': 8},
  ],
};

/// Descriptor for `NoticesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List noticesActionDescriptor = $convert.base64Decode(
    'Cg1Ob3RpY2VzQWN0aW9uEhAKDE5PVElDRVNfTElTVBAAEhAKDE5PVElDRVNfVklFVxABEhEKDU'
    '5PVElDRVNfRFJBRlQQAhIQCgxOT1RJQ0VTX0VESVQQAxITCg9OT1RJQ0VTX1BVQkxJU0gQBBIP'
    'CgtOT1RJQ0VTX1BJThAFEhQKEE5PVElDRVNfV0lUSERSQVcQBhISCg5OT1RJQ0VTX0RFTEVURR'
    'AHEhIKDk5PVElDRVNfUkVNSU5EEAg=');

@$core.Deprecated('Use readsActionDescriptor instead')
const ReadsAction$json = {
  '1': 'ReadsAction',
  '2': [
    {'1': 'READS_VIEW', '2': 0},
    {'1': 'READS_MARK', '2': 1},
  ],
};

/// Descriptor for `ReadsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List readsActionDescriptor = $convert.base64Decode(
    'CgtSZWFkc0FjdGlvbhIOCgpSRUFEU19WSUVXEAASDgoKUkVBRFNfTUFSSxAB');

@$core.Deprecated('Use auditActionDescriptor instead')
const AuditAction$json = {
  '1': 'AuditAction',
  '2': [
    {'1': 'AUDIT_VIEW', '2': 0},
    {'1': 'AUDIT_EXPORT', '2': 1},
  ],
};

/// Descriptor for `AuditAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List auditActionDescriptor = $convert.base64Decode(
    'CgtBdWRpdEFjdGlvbhIOCgpBVURJVF9WSUVXEAASEAoMQVVESVRfRVhQT1JUEAE=');

@$core.Deprecated('Use channelsActionDescriptor instead')
const ChannelsAction$json = {
  '1': 'ChannelsAction',
  '2': [
    {'1': 'CHANNELS_VIEW', '2': 0},
    {'1': 'CHANNELS_MANAGE', '2': 1},
  ],
};

/// Descriptor for `ChannelsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List channelsActionDescriptor = $convert.base64Decode(
    'Cg5DaGFubmVsc0FjdGlvbhIRCg1DSEFOTkVMU19WSUVXEAASEwoPQ0hBTk5FTFNfTUFOQUdFEA'
    'E=');

@$core.Deprecated('Use settingsActionDescriptor instead')
const SettingsAction$json = {
  '1': 'SettingsAction',
  '2': [
    {'1': 'SETTINGS_VIEW', '2': 0},
    {'1': 'SETTINGS_DAYS', '2': 1},
    {'1': 'SETTINGS_ONLINE', '2': 2},
    {'1': 'SETTINGS_CAPS', '2': 3},
    {'1': 'SETTINGS_CURRENCY', '2': 4},
    {'1': 'SETTINGS_RELAX', '2': 5},
    {'1': 'SETTINGS_ZONE', '2': 6},
  ],
};

/// Descriptor for `SettingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List settingsActionDescriptor = $convert.base64Decode(
    'Cg5TZXR0aW5nc0FjdGlvbhIRCg1TRVRUSU5HU19WSUVXEAASEQoNU0VUVElOR1NfREFZUxABEh'
    'MKD1NFVFRJTkdTX09OTElORRACEhEKDVNFVFRJTkdTX0NBUFMQAxIVChFTRVRUSU5HU19DVVJS'
    'RU5DWRAEEhIKDlNFVFRJTkdTX1JFTEFYEAUSEQoNU0VUVElOR1NfWk9ORRAG');

@$core.Deprecated('Use hoursActionDescriptor instead')
const HoursAction$json = {
  '1': 'HoursAction',
  '2': [
    {'1': 'HOURS_VIEW', '2': 0},
    {'1': 'HOURS_SET', '2': 1},
  ],
};

/// Descriptor for `HoursAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List hoursActionDescriptor = $convert.base64Decode(
    'CgtIb3Vyc0FjdGlvbhIOCgpIT1VSU19WSUVXEAASDQoJSE9VUlNfU0VUEAE=');

@$core.Deprecated('Use enrolmentsActionDescriptor instead')
const EnrolmentsAction$json = {
  '1': 'EnrolmentsAction',
  '2': [
    {'1': 'ENROLMENTS_VIEW', '2': 0},
    {'1': 'ENROLMENTS_JOIN', '2': 1},
    {'1': 'ENROLMENTS_PAUSE', '2': 2},
    {'1': 'ENROLMENTS_RESUME', '2': 3},
    {'1': 'ENROLMENTS_STOP', '2': 4},
    {'1': 'ENROLMENTS_MOVE', '2': 5},
    {'1': 'ENROLMENTS_SHARE', '2': 6},
  ],
};

/// Descriptor for `EnrolmentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List enrolmentsActionDescriptor = $convert.base64Decode(
    'ChBFbnJvbG1lbnRzQWN0aW9uEhMKD0VOUk9MTUVOVFNfVklFVxAAEhMKD0VOUk9MTUVOVFNfSk'
    '9JThABEhQKEEVOUk9MTUVOVFNfUEFVU0UQAhIVChFFTlJPTE1FTlRTX1JFU1VNRRADEhMKD0VO'
    'Uk9MTUVOVFNfU1RPUBAEEhMKD0VOUk9MTUVOVFNfTU9WRRAFEhQKEEVOUk9MTUVOVFNfU0hBUk'
    'UQBg==');

@$core.Deprecated('Use offersActionDescriptor instead')
const OffersAction$json = {
  '1': 'OffersAction',
  '2': [
    {'1': 'OFFERS_VIEW', '2': 0},
    {'1': 'OFFERS_ACCEPT', '2': 1},
    {'1': 'OFFERS_DECLINE', '2': 2},
    {'1': 'OFFERS_MAKE', '2': 3},
  ],
};

/// Descriptor for `OffersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List offersActionDescriptor = $convert.base64Decode(
    'CgxPZmZlcnNBY3Rpb24SDwoLT0ZGRVJTX1ZJRVcQABIRCg1PRkZFUlNfQUNDRVBUEAESEgoOT0'
    'ZGRVJTX0RFQ0xJTkUQAhIPCgtPRkZFUlNfTUFLRRAD');

@$core.Deprecated('Use meetingsActionDescriptor instead')
const MeetingsAction$json = {
  '1': 'MeetingsAction',
  '2': [
    {'1': 'MEETINGS_VIEW', '2': 0},
    {'1': 'MEETINGS_ABSENT', '2': 1},
    {'1': 'MEETINGS_ASK', '2': 2},
    {'1': 'MEETINGS_MOVE', '2': 3},
    {'1': 'MEETINGS_CANCEL', '2': 4},
    {'1': 'MEETINGS_TOPIC', '2': 5},
  ],
};

/// Descriptor for `MeetingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List meetingsActionDescriptor = $convert.base64Decode(
    'Cg5NZWV0aW5nc0FjdGlvbhIRCg1NRUVUSU5HU19WSUVXEAASEwoPTUVFVElOR1NfQUJTRU5UEA'
    'ESEAoMTUVFVElOR1NfQVNLEAISEQoNTUVFVElOR1NfTU9WRRADEhMKD01FRVRJTkdTX0NBTkNF'
    'TBAEEhIKDk1FRVRJTkdTX1RPUElDEAU=');

@$core.Deprecated('Use presenceActionDescriptor instead')
const PresenceAction$json = {
  '1': 'PresenceAction',
  '2': [
    {'1': 'PRESENCE_VIEW', '2': 0},
  ],
};

/// Descriptor for `PresenceAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List presenceActionDescriptor =
    $convert.base64Decode('Cg5QcmVzZW5jZUFjdGlvbhIRCg1QUkVTRU5DRV9WSUVXEAA=');

@$core.Deprecated('Use pricesActionDescriptor instead')
const PricesAction$json = {
  '1': 'PricesAction',
  '2': [
    {'1': 'PRICES_VIEW', '2': 0},
    {'1': 'PRICES_SET', '2': 1},
    {'1': 'PRICES_REMOVE', '2': 2},
  ],
};

/// Descriptor for `PricesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List pricesActionDescriptor = $convert.base64Decode(
    'CgxQcmljZXNBY3Rpb24SDwoLUFJJQ0VTX1ZJRVcQABIOCgpQUklDRVNfU0VUEAESEQoNUFJJQ0'
    'VTX1JFTU9WRRAC');

@$core.Deprecated('Use ratesActionDescriptor instead')
const RatesAction$json = {
  '1': 'RatesAction',
  '2': [
    {'1': 'RATES_VIEW', '2': 0},
    {'1': 'RATES_SET', '2': 1},
    {'1': 'RATES_REMOVE', '2': 2},
  ],
};

/// Descriptor for `RatesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List ratesActionDescriptor = $convert.base64Decode(
    'CgtSYXRlc0FjdGlvbhIOCgpSQVRFU19WSUVXEAASDQoJUkFURVNfU0VUEAESEAoMUkFURVNfUk'
    'VNT1ZFEAI=');

@$core.Deprecated('Use skillsActionDescriptor instead')
const SkillsAction$json = {
  '1': 'SkillsAction',
  '2': [
    {'1': 'SKILLS_VIEW', '2': 0},
    {'1': 'SKILLS_ADD', '2': 1},
    {'1': 'SKILLS_REMOVE', '2': 2},
  ],
};

/// Descriptor for `SkillsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List skillsActionDescriptor = $convert.base64Decode(
    'CgxTa2lsbHNBY3Rpb24SDwoLU0tJTExTX1ZJRVcQABIOCgpTS0lMTFNfQUREEAESEQoNU0tJTE'
    'xTX1JFTU9WRRAC');

@$core.Deprecated('Use payoutsActionDescriptor instead')
const PayoutsAction$json = {
  '1': 'PayoutsAction',
  '2': [
    {'1': 'PAYOUTS_VIEW', '2': 0},
    {'1': 'PAYOUTS_PAY', '2': 1},
    {'1': 'PAYOUTS_UNDO', '2': 2},
  ],
};

/// Descriptor for `PayoutsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List payoutsActionDescriptor = $convert.base64Decode(
    'Cg1QYXlvdXRzQWN0aW9uEhAKDFBBWU9VVFNfVklFVxAAEg8KC1BBWU9VVFNfUEFZEAESEAoMUE'
    'FZT1VUU19VTkRPEAI=');

@$core.Deprecated('Use tasksActionDescriptor instead')
const TasksAction$json = {
  '1': 'TasksAction',
  '2': [
    {'1': 'TASKS_VIEW', '2': 0},
    {'1': 'TASKS_ANSWER', '2': 1},
    {'1': 'TASKS_HAND', '2': 2},
    {'1': 'TASKS_MORE', '2': 3},
  ],
};

/// Descriptor for `TasksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List tasksActionDescriptor = $convert.base64Decode(
    'CgtUYXNrc0FjdGlvbhIOCgpUQVNLU19WSUVXEAASEAoMVEFTS1NfQU5TV0VSEAESDgoKVEFTS1'
    'NfSEFORBACEg4KClRBU0tTX01PUkUQAw==');

@$core.Deprecated('Use limitsActionDescriptor instead')
const LimitsAction$json = {
  '1': 'LimitsAction',
  '2': [
    {'1': 'LIMITS_VIEW', '2': 0},
    {'1': 'LIMITS_ADD', '2': 1},
    {'1': 'LIMITS_EDIT', '2': 2},
    {'1': 'LIMITS_REMOVE', '2': 3},
  ],
};

/// Descriptor for `LimitsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List limitsActionDescriptor = $convert.base64Decode(
    'CgxMaW1pdHNBY3Rpb24SDwoLTElNSVRTX1ZJRVcQABIOCgpMSU1JVFNfQUREEAESDwoLTElNSV'
    'RTX0VESVQQAhIRCg1MSU1JVFNfUkVNT1ZFEAM=');

@$core.Deprecated('Use categoriesActionDescriptor instead')
const CategoriesAction$json = {
  '1': 'CategoriesAction',
  '2': [
    {'1': 'CATEGORIES_LIST', '2': 0},
    {'1': 'CATEGORIES_ADD', '2': 1},
    {'1': 'CATEGORIES_RENAME', '2': 2},
    {'1': 'CATEGORIES_REMOVE', '2': 3},
  ],
};

/// Descriptor for `CategoriesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List categoriesActionDescriptor = $convert.base64Decode(
    'ChBDYXRlZ29yaWVzQWN0aW9uEhMKD0NBVEVHT1JJRVNfTElTVBAAEhIKDkNBVEVHT1JJRVNfQU'
    'REEAESFQoRQ0FURUdPUklFU19SRU5BTUUQAhIVChFDQVRFR09SSUVTX1JFTU9WRRAD');

@$core.Deprecated('Use expensesActionDescriptor instead')
const ExpensesAction$json = {
  '1': 'ExpensesAction',
  '2': [
    {'1': 'EXPENSES_LIST', '2': 0},
    {'1': 'EXPENSES_VIEW', '2': 1},
    {'1': 'EXPENSES_POST', '2': 2},
    {'1': 'EXPENSES_REVERSE', '2': 3},
    {'1': 'EXPENSES_PHOTO', '2': 4},
  ],
};

/// Descriptor for `ExpensesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List expensesActionDescriptor = $convert.base64Decode(
    'Cg5FeHBlbnNlc0FjdGlvbhIRCg1FWFBFTlNFU19MSVNUEAASEQoNRVhQRU5TRVNfVklFVxABEh'
    'EKDUVYUEVOU0VTX1BPU1QQAhIUChBFWFBFTlNFU19SRVZFUlNFEAMSEgoORVhQRU5TRVNfUEhP'
    'VE8QBA==');

@$core.Deprecated('Use purchasesActionDescriptor instead')
const PurchasesAction$json = {
  '1': 'PurchasesAction',
  '2': [
    {'1': 'PURCHASES_LIST', '2': 0},
    {'1': 'PURCHASES_VIEW', '2': 1},
    {'1': 'PURCHASES_CREATE', '2': 2},
    {'1': 'PURCHASES_EDIT', '2': 3},
    {'1': 'PURCHASES_SUBMIT', '2': 4},
    {'1': 'PURCHASES_APPROVE', '2': 5},
    {'1': 'PURCHASES_REJECT', '2': 6},
    {'1': 'PURCHASES_REVISE', '2': 7},
    {'1': 'PURCHASES_RELEASE', '2': 8},
    {'1': 'PURCHASES_CLOSE', '2': 9},
    {'1': 'PURCHASES_DISCARD', '2': 10},
  ],
};

/// Descriptor for `PurchasesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List purchasesActionDescriptor = $convert.base64Decode(
    'Cg9QdXJjaGFzZXNBY3Rpb24SEgoOUFVSQ0hBU0VTX0xJU1QQABISCg5QVVJDSEFTRVNfVklFVx'
    'ABEhQKEFBVUkNIQVNFU19DUkVBVEUQAhISCg5QVVJDSEFTRVNfRURJVBADEhQKEFBVUkNIQVNF'
    'U19TVUJNSVQQBBIVChFQVVJDSEFTRVNfQVBQUk9WRRAFEhQKEFBVUkNIQVNFU19SRUpFQ1QQBh'
    'IUChBQVVJDSEFTRVNfUkVWSVNFEAcSFQoRUFVSQ0hBU0VTX1JFTEVBU0UQCBITCg9QVVJDSEFT'
    'RVNfQ0xPU0UQCRIVChFQVVJDSEFTRVNfRElTQ0FSRBAK');

@$core.Deprecated('Use needsActionDescriptor instead')
const NeedsAction$json = {
  '1': 'NeedsAction',
  '2': [
    {'1': 'NEEDS_LIST', '2': 0},
    {'1': 'NEEDS_ADD', '2': 1},
    {'1': 'NEEDS_EDIT', '2': 2},
    {'1': 'NEEDS_REMOVE', '2': 3},
    {'1': 'NEEDS_LINK', '2': 4},
  ],
};

/// Descriptor for `NeedsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List needsActionDescriptor = $convert.base64Decode(
    'CgtOZWVkc0FjdGlvbhIOCgpORUVEU19MSVNUEAASDQoJTkVFRFNfQUREEAESDgoKTkVFRFNfRU'
    'RJVBACEhAKDE5FRURTX1JFTU9WRRADEg4KCk5FRURTX0xJTksQBA==');

@$core.Deprecated('Use deliveriesActionDescriptor instead')
const DeliveriesAction$json = {
  '1': 'DeliveriesAction',
  '2': [
    {'1': 'DELIVERIES_LIST', '2': 0},
    {'1': 'DELIVERIES_RECEIVE', '2': 1},
  ],
};

/// Descriptor for `DeliveriesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deliveriesActionDescriptor = $convert.base64Decode(
    'ChBEZWxpdmVyaWVzQWN0aW9uEhMKD0RFTElWRVJJRVNfTElTVBAAEhYKEkRFTElWRVJJRVNfUk'
    'VDRUlWRRAB');

@$core.Deprecated('Use payActionDescriptor instead')
const PayAction$json = {
  '1': 'PayAction',
  '2': [
    {'1': 'PAY_LIST', '2': 0},
    {'1': 'PAY_VIEW', '2': 1},
    {'1': 'PAY_SET', '2': 2},
    {'1': 'PAY_SAVE', '2': 3},
    {'1': 'PAY_MANY', '2': 4},
  ],
};

/// Descriptor for `PayAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List payActionDescriptor = $convert.base64Decode(
    'CglQYXlBY3Rpb24SDAoIUEFZX0xJU1QQABIMCghQQVlfVklFVxABEgsKB1BBWV9TRVQQAhIMCg'
    'hQQVlfU0FWRRADEgwKCFBBWV9NQU5ZEAQ=');

@$core.Deprecated('Use adjustsActionDescriptor instead')
const AdjustsAction$json = {
  '1': 'AdjustsAction',
  '2': [
    {'1': 'ADJUSTS_LIST', '2': 0},
    {'1': 'ADJUSTS_ADD', '2': 1},
    {'1': 'ADJUSTS_REMOVE', '2': 2},
  ],
};

/// Descriptor for `AdjustsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List adjustsActionDescriptor = $convert.base64Decode(
    'Cg1BZGp1c3RzQWN0aW9uEhAKDEFESlVTVFNfTElTVBAAEg8KC0FESlVTVFNfQUREEAESEgoOQU'
    'RKVVNUU19SRU1PVkUQAg==');

@$core.Deprecated('Use runsActionDescriptor instead')
const RunsAction$json = {
  '1': 'RunsAction',
  '2': [
    {'1': 'RUNS_LIST', '2': 0},
    {'1': 'RUNS_VIEW', '2': 1},
    {'1': 'RUNS_PAID', '2': 2},
    {'1': 'RUNS_CREATE', '2': 3},
    {'1': 'RUNS_REFRESH', '2': 4},
    {'1': 'RUNS_APPROVE', '2': 5},
    {'1': 'RUNS_PAY', '2': 6},
    {'1': 'RUNS_REPAY', '2': 7},
    {'1': 'RUNS_DISCARD', '2': 8},
    {'1': 'RUNS_RECOVER', '2': 9},
    {'1': 'RUNS_BACK', '2': 10},
  ],
};

/// Descriptor for `RunsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List runsActionDescriptor = $convert.base64Decode(
    'CgpSdW5zQWN0aW9uEg0KCVJVTlNfTElTVBAAEg0KCVJVTlNfVklFVxABEg0KCVJVTlNfUEFJRB'
    'ACEg8KC1JVTlNfQ1JFQVRFEAMSEAoMUlVOU19SRUZSRVNIEAQSEAoMUlVOU19BUFBST1ZFEAUS'
    'DAoIUlVOU19QQVkQBhIOCgpSVU5TX1JFUEFZEAcSEAoMUlVOU19ESVNDQVJEEAgSEAoMUlVOU1'
    '9SRUNPVkVSEAkSDQoJUlVOU19CQUNLEAo=');

@$core.Deprecated('Use payslipsActionDescriptor instead')
const PayslipsAction$json = {
  '1': 'PayslipsAction',
  '2': [
    {'1': 'PAYSLIPS_LIST', '2': 0},
    {'1': 'PAYSLIPS_VIEW', '2': 1},
    {'1': 'PAYSLIPS_MINE', '2': 2},
    {'1': 'PAYSLIPS_PRINT', '2': 3},
  ],
};

/// Descriptor for `PayslipsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List payslipsActionDescriptor = $convert.base64Decode(
    'Cg5QYXlzbGlwc0FjdGlvbhIRCg1QQVlTTElQU19MSVNUEAASEQoNUEFZU0xJUFNfVklFVxABEh'
    'EKDVBBWVNMSVBTX01JTkUQAhISCg5QQVlTTElQU19QUklOVBAD');

@$core.Deprecated('Use closingsActionDescriptor instead')
const ClosingsAction$json = {
  '1': 'ClosingsAction',
  '2': [
    {'1': 'CLOSINGS_LIST', '2': 0},
    {'1': 'CLOSINGS_CLOSE', '2': 1},
    {'1': 'CLOSINGS_REOPEN', '2': 2},
  ],
};

/// Descriptor for `ClosingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List closingsActionDescriptor = $convert.base64Decode(
    'Cg5DbG9zaW5nc0FjdGlvbhIRCg1DTE9TSU5HU19MSVNUEAASEgoOQ0xPU0lOR1NfQ0xPU0UQAR'
    'ITCg9DTE9TSU5HU19SRU9QRU4QAg==');

@$core.Deprecated('Use talliesActionDescriptor instead')
const TalliesAction$json = {
  '1': 'TalliesAction',
  '2': [
    {'1': 'TALLIES_VIEW', '2': 0},
  ],
};

/// Descriptor for `TalliesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List talliesActionDescriptor =
    $convert.base64Decode('Cg1UYWxsaWVzQWN0aW9uEhAKDFRBTExJRVNfVklFVxAA');

@$core.Deprecated('Use advancesActionDescriptor instead')
const AdvancesAction$json = {
  '1': 'AdvancesAction',
  '2': [
    {'1': 'ADVANCES_LIST', '2': 0},
    {'1': 'ADVANCES_REQUEST', '2': 1},
    {'1': 'ADVANCES_WITHDRAW', '2': 2},
    {'1': 'ADVANCES_APPROVE', '2': 3},
    {'1': 'ADVANCES_REFUSE', '2': 4},
    {'1': 'ADVANCES_PAY', '2': 5},
  ],
};

/// Descriptor for `AdvancesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List advancesActionDescriptor = $convert.base64Decode(
    'Cg5BZHZhbmNlc0FjdGlvbhIRCg1BRFZBTkNFU19MSVNUEAASFAoQQURWQU5DRVNfUkVRVUVTVB'
    'ABEhUKEUFEVkFOQ0VTX1dJVEhEUkFXEAISFAoQQURWQU5DRVNfQVBQUk9WRRADEhMKD0FEVkFO'
    'Q0VTX1JFRlVTRRAEEhAKDEFEVkFOQ0VTX1BBWRAF');

@$core.Deprecated('Use recoveriesActionDescriptor instead')
const RecoveriesAction$json = {
  '1': 'RecoveriesAction',
  '2': [
    {'1': 'RECOVERIES_LIST', '2': 0},
  ],
};

/// Descriptor for `RecoveriesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List recoveriesActionDescriptor = $convert
    .base64Decode('ChBSZWNvdmVyaWVzQWN0aW9uEhMKD1JFQ09WRVJJRVNfTElTVBAA');

@$core.Deprecated('Use chargesActionDescriptor instead')
const ChargesAction$json = {
  '1': 'ChargesAction',
  '2': [
    {'1': 'CHARGES_LIST', '2': 0},
    {'1': 'CHARGES_ADD', '2': 1},
    {'1': 'CHARGES_REMOVE', '2': 2},
  ],
};

/// Descriptor for `ChargesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List chargesActionDescriptor = $convert.base64Decode(
    'Cg1DaGFyZ2VzQWN0aW9uEhAKDENIQVJHRVNfTElTVBAAEg8KC0NIQVJHRVNfQUREEAESEgoOQ0'
    'hBUkdFU19SRU1PVkUQAg==');

@$core.Deprecated('Use payrulesActionDescriptor instead')
const PayrulesAction$json = {
  '1': 'PayrulesAction',
  '2': [
    {'1': 'PAYRULES_VIEW', '2': 0},
    {'1': 'PAYRULES_SET', '2': 1},
  ],
};

/// Descriptor for `PayrulesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List payrulesActionDescriptor = $convert.base64Decode(
    'Cg5QYXlydWxlc0FjdGlvbhIRCg1QQVlSVUxFU19WSUVXEAASEAoMUEFZUlVMRVNfU0VUEAE=');

@$core.Deprecated('Use disputesActionDescriptor instead')
const DisputesAction$json = {
  '1': 'DisputesAction',
  '2': [
    {'1': 'DISPUTES_LIST', '2': 0},
    {'1': 'DISPUTES_OPEN', '2': 1},
    {'1': 'DISPUTES_BEHALF', '2': 2},
    {'1': 'DISPUTES_ANSWER', '2': 3},
    {'1': 'DISPUTES_AGREE', '2': 4},
    {'1': 'DISPUTES_GOT', '2': 5},
    {'1': 'DISPUTES_STILL', '2': 6},
    {'1': 'DISPUTES_DECIDE', '2': 7},
    {'1': 'DISPUTES_WITHDRAW', '2': 8},
    {'1': 'DISPUTES_REOPEN', '2': 9},
    {'1': 'DISPUTES_NOTE', '2': 10},
    {'1': 'DISPUTES_LATE', '2': 11},
  ],
};

/// Descriptor for `DisputesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List disputesActionDescriptor = $convert.base64Decode(
    'Cg5EaXNwdXRlc0FjdGlvbhIRCg1ESVNQVVRFU19MSVNUEAASEQoNRElTUFVURVNfT1BFThABEh'
    'MKD0RJU1BVVEVTX0JFSEFMRhACEhMKD0RJU1BVVEVTX0FOU1dFUhADEhIKDkRJU1BVVEVTX0FH'
    'UkVFEAQSEAoMRElTUFVURVNfR09UEAUSEgoORElTUFVURVNfU1RJTEwQBhITCg9ESVNQVVRFU1'
    '9ERUNJREUQBxIVChFESVNQVVRFU19XSVRIRFJBVxAIEhMKD0RJU1BVVEVTX1JFT1BFThAJEhEK'
    'DURJU1BVVEVTX05PVEUQChIRCg1ESVNQVVRFU19MQVRFEAs=');

@$core.Deprecated('Use disputestepsActionDescriptor instead')
const DisputestepsAction$json = {
  '1': 'DisputestepsAction',
  '2': [
    {'1': 'DISPUTESTEPS_LIST', '2': 0},
  ],
};

/// Descriptor for `DisputestepsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List disputestepsActionDescriptor =
    $convert.base64Decode(
        'ChJEaXNwdXRlc3RlcHNBY3Rpb24SFQoRRElTUFVURVNURVBTX0xJU1QQAA==');

@$core.Deprecated('Use disbursementsActionDescriptor instead')
const DisbursementsAction$json = {
  '1': 'DisbursementsAction',
  '2': [
    {'1': 'DISBURSEMENTS_LIST', '2': 0},
    {'1': 'DISBURSEMENTS_PREPARE', '2': 1},
    {'1': 'DISBURSEMENTS_APPROVE', '2': 2},
    {'1': 'DISBURSEMENTS_CANCEL', '2': 3},
    {'1': 'DISBURSEMENTS_RETRY', '2': 4},
    {'1': 'DISBURSEMENTS_RECORD', '2': 5},
    {'1': 'DISBURSEMENTS_CONFIRM', '2': 6},
    {'1': 'DISBURSEMENTS_SETTLE', '2': 7},
    {'1': 'DISBURSEMENTS_RECHECK', '2': 8},
    {'1': 'DISBURSEMENTS_REVERSE', '2': 9},
    {'1': 'DISBURSEMENTS_SEND', '2': 10},
  ],
};

/// Descriptor for `DisbursementsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List disbursementsActionDescriptor = $convert.base64Decode(
    'ChNEaXNidXJzZW1lbnRzQWN0aW9uEhYKEkRJU0JVUlNFTUVOVFNfTElTVBAAEhkKFURJU0JVUl'
    'NFTUVOVFNfUFJFUEFSRRABEhkKFURJU0JVUlNFTUVOVFNfQVBQUk9WRRACEhgKFERJU0JVUlNF'
    'TUVOVFNfQ0FOQ0VMEAMSFwoTRElTQlVSU0VNRU5UU19SRVRSWRAEEhgKFERJU0JVUlNFTUVOVF'
    'NfUkVDT1JEEAUSGQoVRElTQlVSU0VNRU5UU19DT05GSVJNEAYSGAoURElTQlVSU0VNRU5UU19T'
    'RVRUTEUQBxIZChVESVNCVVJTRU1FTlRTX1JFQ0hFQ0sQCBIZChVESVNCVVJTRU1FTlRTX1JFVk'
    'VSU0UQCRIWChJESVNCVVJTRU1FTlRTX1NFTkQQCg==');

@$core.Deprecated('Use dstepsActionDescriptor instead')
const DstepsAction$json = {
  '1': 'DstepsAction',
  '2': [
    {'1': 'DSTEPS_LIST', '2': 0},
  ],
};

/// Descriptor for `DstepsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List dstepsActionDescriptor =
    $convert.base64Decode('CgxEc3RlcHNBY3Rpb24SDwoLRFNURVBTX0xJU1QQAA==');

@$core.Deprecated('Use paysetActionDescriptor instead')
const PaysetAction$json = {
  '1': 'PaysetAction',
  '2': [
    {'1': 'PAYSET_VIEW', '2': 0},
    {'1': 'PAYSET_LIMITS', '2': 1},
    {'1': 'PAYSET_CHANNEL', '2': 2},
    {'1': 'PAYSET_ENABLE', '2': 3},
    {'1': 'PAYSET_PAUSE', '2': 4},
  ],
};

/// Descriptor for `PaysetAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List paysetActionDescriptor = $convert.base64Decode(
    'CgxQYXlzZXRBY3Rpb24SDwoLUEFZU0VUX1ZJRVcQABIRCg1QQVlTRVRfTElNSVRTEAESEgoOUE'
    'FZU0VUX0NIQU5ORUwQAhIRCg1QQVlTRVRfRU5BQkxFEAMSEAoMUEFZU0VUX1BBVVNFEAQ=');

@$core.Deprecated('Use reconActionDescriptor instead')
const ReconAction$json = {
  '1': 'ReconAction',
  '2': [
    {'1': 'RECON_LIST', '2': 0},
    {'1': 'RECON_RESOLVE', '2': 1},
  ],
};

/// Descriptor for `ReconAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List reconActionDescriptor = $convert.base64Decode(
    'CgtSZWNvbkFjdGlvbhIOCgpSRUNPTl9MSVNUEAASEQoNUkVDT05fUkVTT0xWRRAB');

@$core.Deprecated('Use staffloansActionDescriptor instead')
const StaffloansAction$json = {
  '1': 'StaffloansAction',
  '2': [
    {'1': 'STAFFLOANS_LIST', '2': 0},
    {'1': 'STAFFLOANS_REQUEST', '2': 1},
    {'1': 'STAFFLOANS_ENTER', '2': 2},
    {'1': 'STAFFLOANS_WITHDRAW', '2': 3},
    {'1': 'STAFFLOANS_APPROVE', '2': 4},
    {'1': 'STAFFLOANS_REFUSE', '2': 5},
    {'1': 'STAFFLOANS_ACCEPT', '2': 6},
    {'1': 'STAFFLOANS_PAY', '2': 7},
    {'1': 'STAFFLOANS_CHANGE', '2': 8},
    {'1': 'STAFFLOANS_SKIP', '2': 9},
    {'1': 'STAFFLOANS_REPAY', '2': 10},
    {'1': 'STAFFLOANS_TAKEALL', '2': 11},
    {'1': 'STAFFLOANS_WRITEOFF', '2': 12},
  ],
};

/// Descriptor for `StaffloansAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List staffloansActionDescriptor = $convert.base64Decode(
    'ChBTdGFmZmxvYW5zQWN0aW9uEhMKD1NUQUZGTE9BTlNfTElTVBAAEhYKElNUQUZGTE9BTlNfUk'
    'VRVUVTVBABEhQKEFNUQUZGTE9BTlNfRU5URVIQAhIXChNTVEFGRkxPQU5TX1dJVEhEUkFXEAMS'
    'FgoSU1RBRkZMT0FOU19BUFBST1ZFEAQSFQoRU1RBRkZMT0FOU19SRUZVU0UQBRIVChFTVEFGRk'
    'xPQU5TX0FDQ0VQVBAGEhIKDlNUQUZGTE9BTlNfUEFZEAcSFQoRU1RBRkZMT0FOU19DSEFOR0UQ'
    'CBITCg9TVEFGRkxPQU5TX1NLSVAQCRIUChBTVEFGRkxPQU5TX1JFUEFZEAoSFgoSU1RBRkZMT0'
    'FOU19UQUtFQUxMEAsSFwoTU1RBRkZMT0FOU19XUklURU9GRhAM');

@$core.Deprecated('Use loaneventsActionDescriptor instead')
const LoaneventsAction$json = {
  '1': 'LoaneventsAction',
  '2': [
    {'1': 'LOANEVENTS_LIST', '2': 0},
  ],
};

/// Descriptor for `LoaneventsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List loaneventsActionDescriptor = $convert
    .base64Decode('ChBMb2FuZXZlbnRzQWN0aW9uEhMKD0xPQU5FVkVOVFNfTElTVBAA');

@$core.Deprecated('Use loanlimitsActionDescriptor instead')
const LoanlimitsAction$json = {
  '1': 'LoanlimitsAction',
  '2': [
    {'1': 'LOANLIMITS_VIEW', '2': 0},
    {'1': 'LOANLIMITS_DETAIL', '2': 1},
    {'1': 'LOANLIMITS_SET', '2': 2},
    {'1': 'LOANLIMITS_EXCEPT', '2': 3},
    {'1': 'LOANLIMITS_UNEXCEPT', '2': 4},
  ],
};

/// Descriptor for `LoanlimitsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List loanlimitsActionDescriptor = $convert.base64Decode(
    'ChBMb2FubGltaXRzQWN0aW9uEhMKD0xPQU5MSU1JVFNfVklFVxAAEhUKEUxPQU5MSU1JVFNfRE'
    'VUQUlMEAESEgoOTE9BTkxJTUlUU19TRVQQAhIVChFMT0FOTElNSVRTX0VYQ0VQVBADEhcKE0xP'
    'QU5MSU1JVFNfVU5FWENFUFQQBA==');

@$core.Deprecated('Use oversActionDescriptor instead')
const OversAction$json = {
  '1': 'OversAction',
  '2': [
    {'1': 'OVERS_LIST', '2': 0},
  ],
};

/// Descriptor for `OversAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List oversActionDescriptor =
    $convert.base64Decode('CgtPdmVyc0FjdGlvbhIOCgpPVkVSU19MSVNUEAA=');

@$core.Deprecated('Use payreceiptsActionDescriptor instead')
const PayreceiptsAction$json = {
  '1': 'PayreceiptsAction',
  '2': [
    {'1': 'PAYRECEIPTS_LIST', '2': 0},
    {'1': 'PAYRECEIPTS_CONFIRM', '2': 1},
  ],
};

/// Descriptor for `PayreceiptsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List payreceiptsActionDescriptor = $convert.base64Decode(
    'ChFQYXlyZWNlaXB0c0FjdGlvbhIUChBQQVlSRUNFSVBUU19MSVNUEAASFwoTUEFZUkVDRUlQVF'
    'NfQ09ORklSTRAB');

@$core.Deprecated('Use storesActionDescriptor instead')
const StoresAction$json = {
  '1': 'StoresAction',
  '2': [
    {'1': 'STORES_LIST', '2': 0},
    {'1': 'STORES_ADD', '2': 1},
    {'1': 'STORES_RENAME', '2': 2},
  ],
};

/// Descriptor for `StoresAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List storesActionDescriptor = $convert.base64Decode(
    'CgxTdG9yZXNBY3Rpb24SDwoLU1RPUkVTX0xJU1QQABIOCgpTVE9SRVNfQUREEAESEQoNU1RPUk'
    'VTX1JFTkFNRRAC');

@$core.Deprecated('Use stockActionDescriptor instead')
const StockAction$json = {
  '1': 'StockAction',
  '2': [
    {'1': 'STOCK_LIST', '2': 0},
    {'1': 'STOCK_ADD', '2': 1},
    {'1': 'STOCK_ARCHIVE', '2': 2},
    {'1': 'STOCK_EDIT', '2': 3},
  ],
};

/// Descriptor for `StockAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List stockActionDescriptor = $convert.base64Decode(
    'CgtTdG9ja0FjdGlvbhIOCgpTVE9DS19MSVNUEAASDQoJU1RPQ0tfQUREEAESEQoNU1RPQ0tfQV'
    'JDSElWRRACEg4KClNUT0NLX0VESVQQAw==');

@$core.Deprecated('Use batchesActionDescriptor instead')
const BatchesAction$json = {
  '1': 'BatchesAction',
  '2': [
    {'1': 'BATCHES_LIST', '2': 0},
  ],
};

/// Descriptor for `BatchesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List batchesActionDescriptor =
    $convert.base64Decode('Cg1CYXRjaGVzQWN0aW9uEhAKDEJBVENIRVNfTElTVBAA');

@$core.Deprecated('Use movementsActionDescriptor instead')
const MovementsAction$json = {
  '1': 'MovementsAction',
  '2': [
    {'1': 'MOVEMENTS_LIST', '2': 0},
    {'1': 'MOVEMENTS_RECEIVE', '2': 1},
    {'1': 'MOVEMENTS_OUT', '2': 2},
    {'1': 'MOVEMENTS_BACK', '2': 3},
    {'1': 'MOVEMENTS_MOVE', '2': 4},
    {'1': 'MOVEMENTS_FIX', '2': 5},
  ],
};

/// Descriptor for `MovementsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List movementsActionDescriptor = $convert.base64Decode(
    'Cg9Nb3ZlbWVudHNBY3Rpb24SEgoOTU9WRU1FTlRTX0xJU1QQABIVChFNT1ZFTUVOVFNfUkVDRU'
    'lWRRABEhEKDU1PVkVNRU5UU19PVVQQAhISCg5NT1ZFTUVOVFNfQkFDSxADEhIKDk1PVkVNRU5U'
    'U19NT1ZFEAQSEQoNTU9WRU1FTlRTX0ZJWBAF');

@$core.Deprecated('Use countsActionDescriptor instead')
const CountsAction$json = {
  '1': 'CountsAction',
  '2': [
    {'1': 'COUNTS_LIST', '2': 0},
    {'1': 'COUNTS_COUNT', '2': 1},
  ],
};

/// Descriptor for `CountsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List countsActionDescriptor = $convert.base64Decode(
    'CgxDb3VudHNBY3Rpb24SDwoLQ09VTlRTX0xJU1QQABIQCgxDT1VOVFNfQ09VTlQQAQ==');

@$core.Deprecated('Use assetsActionDescriptor instead')
const AssetsAction$json = {
  '1': 'AssetsAction',
  '2': [
    {'1': 'ASSETS_LIST', '2': 0},
    {'1': 'ASSETS_ADD', '2': 1},
    {'1': 'ASSETS_EDIT', '2': 2},
    {'1': 'ASSETS_STATUS', '2': 3},
  ],
};

/// Descriptor for `AssetsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List assetsActionDescriptor = $convert.base64Decode(
    'CgxBc3NldHNBY3Rpb24SDwoLQVNTRVRTX0xJU1QQABIOCgpBU1NFVFNfQUREEAESDwoLQVNTRV'
    'RTX0VESVQQAhIRCg1BU1NFVFNfU1RBVFVTEAM=');

@$core.Deprecated('Use servicesActionDescriptor instead')
const ServicesAction$json = {
  '1': 'ServicesAction',
  '2': [
    {'1': 'SERVICES_LIST', '2': 0},
    {'1': 'SERVICES_LOG', '2': 1},
  ],
};

/// Descriptor for `ServicesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List servicesActionDescriptor = $convert.base64Decode(
    'Cg5TZXJ2aWNlc0FjdGlvbhIRCg1TRVJWSUNFU19MSVNUEAASEAoMU0VSVklDRVNfTE9HEAE=');

@$core.Deprecated('Use booksActionDescriptor instead')
const BooksAction$json = {
  '1': 'BooksAction',
  '2': [
    {'1': 'BOOKS_LIST', '2': 0},
    {'1': 'BOOKS_ADD', '2': 1},
    {'1': 'BOOKS_EDIT', '2': 2},
  ],
};

/// Descriptor for `BooksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List booksActionDescriptor = $convert.base64Decode(
    'CgtCb29rc0FjdGlvbhIOCgpCT09LU19MSVNUEAASDQoJQk9PS1NfQUREEAESDgoKQk9PS1NfRU'
    'RJVBAC');

@$core.Deprecated('Use copiesActionDescriptor instead')
const CopiesAction$json = {
  '1': 'CopiesAction',
  '2': [
    {'1': 'COPIES_LIST', '2': 0},
    {'1': 'COPIES_ADD', '2': 1},
    {'1': 'COPIES_SHELVE', '2': 2},
    {'1': 'COPIES_MEND', '2': 3},
  ],
};

/// Descriptor for `CopiesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List copiesActionDescriptor = $convert.base64Decode(
    'CgxDb3BpZXNBY3Rpb24SDwoLQ09QSUVTX0xJU1QQABIOCgpDT1BJRVNfQUREEAESEQoNQ09QSU'
    'VTX1NIRUxWRRACEg8KC0NPUElFU19NRU5EEAM=');

@$core.Deprecated('Use loansActionDescriptor instead')
const LoansAction$json = {
  '1': 'LoansAction',
  '2': [
    {'1': 'LOANS_LIST', '2': 0},
    {'1': 'LOANS_LEND', '2': 1},
    {'1': 'LOANS_RENEW', '2': 2},
    {'1': 'LOANS_RETURN', '2': 3},
    {'1': 'LOANS_LOSE', '2': 4},
    {'1': 'LOANS_DAMAGE', '2': 5},
  ],
};

/// Descriptor for `LoansAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List loansActionDescriptor = $convert.base64Decode(
    'CgtMb2Fuc0FjdGlvbhIOCgpMT0FOU19MSVNUEAASDgoKTE9BTlNfTEVORBABEg8KC0xPQU5TX1'
    'JFTkVXEAISEAoMTE9BTlNfUkVUVVJOEAMSDgoKTE9BTlNfTE9TRRAEEhAKDExPQU5TX0RBTUFH'
    'RRAF');

@$core.Deprecated('Use housesActionDescriptor instead')
const HousesAction$json = {
  '1': 'HousesAction',
  '2': [
    {'1': 'HOUSES_LIST', '2': 0},
    {'1': 'HOUSES_ADD', '2': 1},
    {'1': 'HOUSES_EDIT', '2': 2},
  ],
};

/// Descriptor for `HousesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List housesActionDescriptor = $convert.base64Decode(
    'CgxIb3VzZXNBY3Rpb24SDwoLSE9VU0VTX0xJU1QQABIOCgpIT1VTRVNfQUREEAESDwoLSE9VU0'
    'VTX0VESVQQAg==');

@$core.Deprecated('Use housestaffActionDescriptor instead')
const HousestaffAction$json = {
  '1': 'HousestaffAction',
  '2': [
    {'1': 'HOUSESTAFF_LIST', '2': 0},
    {'1': 'HOUSESTAFF_ASSIGN', '2': 1},
    {'1': 'HOUSESTAFF_REMOVE', '2': 2},
  ],
};

/// Descriptor for `HousestaffAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List housestaffActionDescriptor = $convert.base64Decode(
    'ChBIb3VzZXN0YWZmQWN0aW9uEhMKD0hPVVNFU1RBRkZfTElTVBAAEhUKEUhPVVNFU1RBRkZfQV'
    'NTSUdOEAESFQoRSE9VU0VTVEFGRl9SRU1PVkUQAg==');

@$core.Deprecated('Use cubesActionDescriptor instead')
const CubesAction$json = {
  '1': 'CubesAction',
  '2': [
    {'1': 'CUBES_LIST', '2': 0},
    {'1': 'CUBES_ADD', '2': 1},
    {'1': 'CUBES_EDIT', '2': 2},
  ],
};

/// Descriptor for `CubesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List cubesActionDescriptor = $convert.base64Decode(
    'CgtDdWJlc0FjdGlvbhIOCgpDVUJFU19MSVNUEAASDQoJQ1VCRVNfQUREEAESDgoKQ1VCRVNfRU'
    'RJVBAC');

@$core.Deprecated('Use bedsActionDescriptor instead')
const BedsAction$json = {
  '1': 'BedsAction',
  '2': [
    {'1': 'BEDS_LIST', '2': 0},
    {'1': 'BEDS_PLACE', '2': 1},
    {'1': 'BEDS_MOVE', '2': 2},
    {'1': 'BEDS_END', '2': 3},
  ],
};

/// Descriptor for `BedsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List bedsActionDescriptor = $convert.base64Decode(
    'CgpCZWRzQWN0aW9uEg0KCUJFRFNfTElTVBAAEg4KCkJFRFNfUExBQ0UQARINCglCRURTX01PVk'
    'UQAhIMCghCRURTX0VORBAD');

@$core.Deprecated('Use rollsActionDescriptor instead')
const RollsAction$json = {
  '1': 'RollsAction',
  '2': [
    {'1': 'ROLLS_LIST', '2': 0},
    {'1': 'ROLLS_MARK', '2': 1},
  ],
};

/// Descriptor for `RollsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List rollsActionDescriptor = $convert.base64Decode(
    'CgtSb2xsc0FjdGlvbhIOCgpST0xMU19MSVNUEAASDgoKUk9MTFNfTUFSSxAB');

@$core.Deprecated('Use leavesActionDescriptor instead')
const LeavesAction$json = {
  '1': 'LeavesAction',
  '2': [
    {'1': 'LEAVES_LIST', '2': 0},
    {'1': 'LEAVES_OUT', '2': 1},
    {'1': 'LEAVES_BACK', '2': 2},
  ],
};

/// Descriptor for `LeavesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List leavesActionDescriptor = $convert.base64Decode(
    'CgxMZWF2ZXNBY3Rpb24SDwoLTEVBVkVTX0xJU1QQABIOCgpMRUFWRVNfT1VUEAESDwoLTEVBVk'
    'VTX0JBQ0sQAg==');

@$core.Deprecated('Use menusActionDescriptor instead')
const MenusAction$json = {
  '1': 'MenusAction',
  '2': [
    {'1': 'MENUS_LIST', '2': 0},
    {'1': 'MENUS_SET', '2': 1},
    {'1': 'MENUS_CLEAR', '2': 2},
  ],
};

/// Descriptor for `MenusAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List menusActionDescriptor = $convert.base64Decode(
    'CgtNZW51c0FjdGlvbhIOCgpNRU5VU19MSVNUEAASDQoJTUVOVVNfU0VUEAESDwoLTUVOVVNfQ0'
    'xFQVIQAg==');

@$core.Deprecated('Use mealsActionDescriptor instead')
const MealsAction$json = {
  '1': 'MealsAction',
  '2': [
    {'1': 'MEALS_LIST', '2': 0},
    {'1': 'MEALS_SERVE', '2': 1},
  ],
};

/// Descriptor for `MealsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List mealsActionDescriptor = $convert.base64Decode(
    'CgtNZWFsc0FjdGlvbhIOCgpNRUFMU19MSVNUEAASDwoLTUVBTFNfU0VSVkUQAQ==');

@$core.Deprecated('Use labsActionDescriptor instead')
const LabsAction$json = {
  '1': 'LabsAction',
  '2': [
    {'1': 'LABS_LIST', '2': 0},
    {'1': 'LABS_ADD', '2': 1},
    {'1': 'LABS_EDIT', '2': 2},
  ],
};

/// Descriptor for `LabsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List labsActionDescriptor = $convert.base64Decode(
    'CgpMYWJzQWN0aW9uEg0KCUxBQlNfTElTVBAAEgwKCExBQlNfQUREEAESDQoJTEFCU19FRElUEA'
    'I=');

@$core.Deprecated('Use bookingsActionDescriptor instead')
const BookingsAction$json = {
  '1': 'BookingsAction',
  '2': [
    {'1': 'BOOKINGS_LIST', '2': 0},
    {'1': 'BOOKINGS_BOOK', '2': 1},
    {'1': 'BOOKINGS_CANCEL', '2': 2},
    {'1': 'BOOKINGS_FINISH', '2': 3},
  ],
};

/// Descriptor for `BookingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List bookingsActionDescriptor = $convert.base64Decode(
    'Cg5Cb29raW5nc0FjdGlvbhIRCg1CT09LSU5HU19MSVNUEAASEQoNQk9PS0lOR1NfQk9PSxABEh'
    'MKD0JPT0tJTkdTX0NBTkNFTBACEhMKD0JPT0tJTkdTX0ZJTklTSBAD');

@$core.Deprecated('Use keepingActionDescriptor instead')
const KeepingAction$json = {
  '1': 'KeepingAction',
  '2': [
    {'1': 'KEEPING_VIEW', '2': 0},
    {'1': 'KEEPING_BOARDING', '2': 1},
    {'1': 'KEEPING_LIBRARY', '2': 2},
  ],
};

/// Descriptor for `KeepingAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List keepingActionDescriptor = $convert.base64Decode(
    'Cg1LZWVwaW5nQWN0aW9uEhAKDEtFRVBJTkdfVklFVxAAEhQKEEtFRVBJTkdfQk9BUkRJTkcQAR'
    'ITCg9LRUVQSU5HX0xJQlJBUlkQAg==');

@$core.Deprecated('Use dosesActionDescriptor instead')
const DosesAction$json = {
  '1': 'DosesAction',
  '2': [
    {'1': 'DOSES_VIEW', '2': 0},
    {'1': 'DOSES_GIVE', '2': 1},
    {'1': 'DOSES_REPORT', '2': 2},
  ],
};

/// Descriptor for `DosesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List dosesActionDescriptor = $convert.base64Decode(
    'CgtEb3Nlc0FjdGlvbhIOCgpET1NFU19WSUVXEAASDgoKRE9TRVNfR0lWRRABEhAKDERPU0VTX1'
    'JFUE9SVBAC');

@$core.Deprecated('Use restocksActionDescriptor instead')
const RestocksAction$json = {
  '1': 'RestocksAction',
  '2': [
    {'1': 'RESTOCKS_VIEW', '2': 0},
    {'1': 'RESTOCKS_ASK', '2': 1},
  ],
};

/// Descriptor for `RestocksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List restocksActionDescriptor = $convert.base64Decode(
    'Cg5SZXN0b2Nrc0FjdGlvbhIRCg1SRVNUT0NLU19WSUVXEAASEAoMUkVTVE9DS1NfQVNLEAE=');

@$core.Deprecated('Use casesActionDescriptor instead')
const CasesAction$json = {
  '1': 'CasesAction',
  '2': [
    {'1': 'CASES_LIST', '2': 0},
    {'1': 'CASES_VIEW', '2': 1},
    {'1': 'CASES_MINE', '2': 2},
    {'1': 'CASES_OPEN', '2': 3},
    {'1': 'CASES_ADD', '2': 4},
    {'1': 'CASES_EDIT', '2': 5},
    {'1': 'CASES_HEARING', '2': 6},
    {'1': 'CASES_DECIDE', '2': 7},
    {'1': 'CASES_CLOSE', '2': 8},
    {'1': 'CASES_REOPEN', '2': 9},
    {'1': 'CASES_EVIDENCE', '2': 10},
  ],
};

/// Descriptor for `CasesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List casesActionDescriptor = $convert.base64Decode(
    'CgtDYXNlc0FjdGlvbhIOCgpDQVNFU19MSVNUEAASDgoKQ0FTRVNfVklFVxABEg4KCkNBU0VTX0'
    '1JTkUQAhIOCgpDQVNFU19PUEVOEAMSDQoJQ0FTRVNfQUREEAQSDgoKQ0FTRVNfRURJVBAFEhEK'
    'DUNBU0VTX0hFQVJJTkcQBhIQCgxDQVNFU19ERUNJREUQBxIPCgtDQVNFU19DTE9TRRAIEhAKDE'
    'NBU0VTX1JFT1BFThAJEhIKDkNBU0VTX0VWSURFTkNFEAo=');

@$core.Deprecated('Use statementsActionDescriptor instead')
const StatementsAction$json = {
  '1': 'StatementsAction',
  '2': [
    {'1': 'STATEMENTS_VIEW', '2': 0},
    {'1': 'STATEMENTS_ADD', '2': 1},
    {'1': 'STATEMENTS_REMOVE', '2': 2},
  ],
};

/// Descriptor for `StatementsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List statementsActionDescriptor = $convert.base64Decode(
    'ChBTdGF0ZW1lbnRzQWN0aW9uEhMKD1NUQVRFTUVOVFNfVklFVxAAEhIKDlNUQVRFTUVOVFNfQU'
    'REEAESFQoRU1RBVEVNRU5UU19SRU1PVkUQAg==');

@$core.Deprecated('Use levelsActionDescriptor instead')
const LevelsAction$json = {
  '1': 'LevelsAction',
  '2': [
    {'1': 'LEVELS_VIEW', '2': 0},
    {'1': 'LEVELS_ADD', '2': 1},
    {'1': 'LEVELS_EDIT', '2': 2},
    {'1': 'LEVELS_REMOVE', '2': 3},
  ],
};

/// Descriptor for `LevelsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List levelsActionDescriptor = $convert.base64Decode(
    'CgxMZXZlbHNBY3Rpb24SDwoLTEVWRUxTX1ZJRVcQABIOCgpMRVZFTFNfQUREEAESDwoLTEVWRU'
    'xTX0VESVQQAhIRCg1MRVZFTFNfUkVNT1ZFEAM=');

@$core.Deprecated('Use contactsActionDescriptor instead')
const ContactsAction$json = {
  '1': 'ContactsAction',
  '2': [
    {'1': 'CONTACTS_VIEW', '2': 0},
    {'1': 'CONTACTS_LOG', '2': 1},
  ],
};

/// Descriptor for `ContactsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List contactsActionDescriptor = $convert.base64Decode(
    'Cg5Db250YWN0c0FjdGlvbhIRCg1DT05UQUNUU19WSUVXEAASEAoMQ09OVEFDVFNfTE9HEAE=');

@$core.Deprecated('Use damagesActionDescriptor instead')
const DamagesAction$json = {
  '1': 'DamagesAction',
  '2': [
    {'1': 'DAMAGES_LIST', '2': 0},
    {'1': 'DAMAGES_VIEW', '2': 1},
    {'1': 'DAMAGES_MINE', '2': 2},
    {'1': 'DAMAGES_REPORT', '2': 3},
    {'1': 'DAMAGES_APPROVE', '2': 4},
    {'1': 'DAMAGES_WAIVE', '2': 5},
    {'1': 'DAMAGES_REDUCE', '2': 6},
    {'1': 'DAMAGES_CANCEL', '2': 7},
    {'1': 'DAMAGES_FIXED', '2': 8},
    {'1': 'DAMAGES_REPLACE', '2': 9},
  ],
};

/// Descriptor for `DamagesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List damagesActionDescriptor = $convert.base64Decode(
    'Cg1EYW1hZ2VzQWN0aW9uEhAKDERBTUFHRVNfTElTVBAAEhAKDERBTUFHRVNfVklFVxABEhAKDE'
    'RBTUFHRVNfTUlORRACEhIKDkRBTUFHRVNfUkVQT1JUEAMSEwoPREFNQUdFU19BUFBST1ZFEAQS'
    'EQoNREFNQUdFU19XQUlWRRAFEhIKDkRBTUFHRVNfUkVEVUNFEAYSEgoOREFNQUdFU19DQU5DRU'
    'wQBxIRCg1EQU1BR0VTX0ZJWEVEEAgSEwoPREFNQUdFU19SRVBMQUNFEAk=');

@$core.Deprecated('Use membershipsInviteDescriptor instead')
const MembershipsInvite$json = {
  '1': 'MembershipsInvite',
  '2': [
    {'1': 'phone', '3': 1, '4': 1, '5': 9, '10': 'phone'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'email', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'email', '17': true},
  ],
  '8': [
    {'1': '_email'},
  ],
};

/// Descriptor for `MembershipsInvite`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsInviteDescriptor = $convert.base64Decode(
    'ChFNZW1iZXJzaGlwc0ludml0ZRIUCgVwaG9uZRgBIAEoCVIFcGhvbmUSEgoEbmFtZRgCIAEoCV'
    'IEbmFtZRIZCgVlbWFpbBgDIAEoCUgAUgVlbWFpbIgBAUIICgZfZW1haWw=');

@$core.Deprecated('Use membershipsResendDescriptor instead')
const MembershipsResend$json = {
  '1': 'MembershipsResend',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `MembershipsResend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsResendDescriptor = $convert
    .base64Decode('ChFNZW1iZXJzaGlwc1Jlc2VuZBISCgR1c2VyGAEgASgMUgR1c2Vy');

@$core.Deprecated('Use membershipsCancelDescriptor instead')
const MembershipsCancel$json = {
  '1': 'MembershipsCancel',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `MembershipsCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsCancelDescriptor = $convert
    .base64Decode('ChFNZW1iZXJzaGlwc0NhbmNlbBISCgR1c2VyGAEgASgMUgR1c2Vy');

@$core.Deprecated('Use membershipsRevokeDescriptor instead')
const MembershipsRevoke$json = {
  '1': 'MembershipsRevoke',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `MembershipsRevoke`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsRevokeDescriptor = $convert
    .base64Decode('ChFNZW1iZXJzaGlwc1Jldm9rZRISCgR1c2VyGAEgASgMUgR1c2Vy');

@$core.Deprecated('Use membershipsOwnDescriptor instead')
const MembershipsOwn$json = {
  '1': 'MembershipsOwn',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `MembershipsOwn`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsOwnDescriptor =
    $convert.base64Decode('Cg5NZW1iZXJzaGlwc093bhISCgR1c2VyGAEgASgMUgR1c2Vy');

@$core.Deprecated('Use membershipsDisownDescriptor instead')
const MembershipsDisown$json = {
  '1': 'MembershipsDisown',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `MembershipsDisown`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsDisownDescriptor = $convert
    .base64Decode('ChFNZW1iZXJzaGlwc0Rpc293bhISCgR1c2VyGAEgASgMUgR1c2Vy');

@$core.Deprecated('Use membershipsAcceptDescriptor instead')
const MembershipsAccept$json = {
  '1': 'MembershipsAccept',
};

/// Descriptor for `MembershipsAccept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsAcceptDescriptor =
    $convert.base64Decode('ChFNZW1iZXJzaGlwc0FjY2VwdA==');

@$core.Deprecated('Use membershipsDeclineDescriptor instead')
const MembershipsDecline$json = {
  '1': 'MembershipsDecline',
};

/// Descriptor for `MembershipsDecline`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsDeclineDescriptor =
    $convert.base64Decode('ChJNZW1iZXJzaGlwc0RlY2xpbmU=');

@$core.Deprecated('Use membershipsLeaveDescriptor instead')
const MembershipsLeave$json = {
  '1': 'MembershipsLeave',
};

/// Descriptor for `MembershipsLeave`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List membershipsLeaveDescriptor =
    $convert.base64Decode('ChBNZW1iZXJzaGlwc0xlYXZl');

@$core.Deprecated('Use staffAddDescriptor instead')
const StaffAdd$json = {
  '1': 'StaffAdd',
  '2': [
    {'1': 'phone', '3': 1, '4': 1, '5': 9, '10': 'phone'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'email', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'email', '17': true},
    {'1': 'title', '3': 4, '4': 1, '5': 9, '10': 'title'},
    {'1': 'teacher', '3': 5, '4': 1, '5': 8, '10': 'teacher'},
    {
      '1': 'license',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'license',
      '17': true
    },
    {'1': 'issuer', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'issuer', '17': true},
  ],
  '8': [
    {'1': '_email'},
    {'1': '_license'},
    {'1': '_issuer'},
  ],
};

/// Descriptor for `StaffAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffAddDescriptor = $convert.base64Decode(
    'CghTdGFmZkFkZBIUCgVwaG9uZRgBIAEoCVIFcGhvbmUSEgoEbmFtZRgCIAEoCVIEbmFtZRIZCg'
    'VlbWFpbBgDIAEoCUgAUgVlbWFpbIgBARIUCgV0aXRsZRgEIAEoCVIFdGl0bGUSGAoHdGVhY2hl'
    'chgFIAEoCFIHdGVhY2hlchIdCgdsaWNlbnNlGAYgASgJSAFSB2xpY2Vuc2WIAQESGwoGaXNzdW'
    'VyGAcgASgJSAJSBmlzc3VlcogBAUIICgZfZW1haWxCCgoIX2xpY2Vuc2VCCQoHX2lzc3Vlcg==');

@$core.Deprecated('Use staffTitleDescriptor instead')
const StaffTitle$json = {
  '1': 'StaffTitle',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
  ],
};

/// Descriptor for `StaffTitle`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffTitleDescriptor = $convert.base64Decode(
    'CgpTdGFmZlRpdGxlEhIKBHVzZXIYASABKAxSBHVzZXISFAoFdGl0bGUYAiABKAlSBXRpdGxl');

@$core.Deprecated('Use staffStatusDescriptor instead')
const StaffStatus$json = {
  '1': 'StaffStatus',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {'1': 'status', '3': 2, '4': 1, '5': 18, '10': 'status'},
  ],
};

/// Descriptor for `StaffStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffStatusDescriptor = $convert.base64Decode(
    'CgtTdGFmZlN0YXR1cxISCgR1c2VyGAEgASgMUgR1c2VyEhYKBnN0YXR1cxgCIAEoElIGc3RhdH'
    'Vz');

@$core.Deprecated('Use staffImportDescriptor instead')
const StaffImport$json = {
  '1': 'StaffImport',
  '2': [
    {
      '1': 'rows',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.StaffImport.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [StaffImport_RowsItem$json],
};

@$core.Deprecated('Use staffImportDescriptor instead')
const StaffImport_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'phone', '3': 1, '4': 1, '5': 9, '10': 'phone'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'email', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'email', '17': true},
    {'1': 'title', '3': 4, '4': 1, '5': 9, '10': 'title'},
    {'1': 'teacher', '3': 5, '4': 1, '5': 8, '10': 'teacher'},
    {
      '1': 'license',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'license',
      '17': true
    },
    {'1': 'issuer', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'issuer', '17': true},
  ],
  '8': [
    {'1': '_email'},
    {'1': '_license'},
    {'1': '_issuer'},
  ],
};

/// Descriptor for `StaffImport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffImportDescriptor = $convert.base64Decode(
    'CgtTdGFmZkltcG9ydBI6CgRyb3dzGAEgAygLMiYuZWR1eGFsLnNjaG9vbC52MS5TdGFmZkltcG'
    '9ydC5Sb3dzSXRlbVIEcm93cxrcAQoIUm93c0l0ZW0SFAoFcGhvbmUYASABKAlSBXBob25lEhIK'
    'BG5hbWUYAiABKAlSBG5hbWUSGQoFZW1haWwYAyABKAlIAFIFZW1haWyIAQESFAoFdGl0bGUYBC'
    'ABKAlSBXRpdGxlEhgKB3RlYWNoZXIYBSABKAhSB3RlYWNoZXISHQoHbGljZW5zZRgGIAEoCUgB'
    'UgdsaWNlbnNliAEBEhsKBmlzc3VlchgHIAEoCUgCUgZpc3N1ZXKIAQFCCAoGX2VtYWlsQgoKCF'
    '9saWNlbnNlQgkKB19pc3N1ZXI=');

@$core.Deprecated('Use teachersRegisterDescriptor instead')
const TeachersRegister$json = {
  '1': 'TeachersRegister',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {
      '1': 'license',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'license',
      '17': true
    },
    {'1': 'issuer', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'issuer', '17': true},
    {'1': 'title', '3': 4, '4': 1, '5': 9, '9': 2, '10': 'title', '17': true},
  ],
  '8': [
    {'1': '_license'},
    {'1': '_issuer'},
    {'1': '_title'},
  ],
};

/// Descriptor for `TeachersRegister`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List teachersRegisterDescriptor = $convert.base64Decode(
    'ChBUZWFjaGVyc1JlZ2lzdGVyEhIKBHVzZXIYASABKAxSBHVzZXISHQoHbGljZW5zZRgCIAEoCU'
    'gAUgdsaWNlbnNliAEBEhsKBmlzc3VlchgDIAEoCUgBUgZpc3N1ZXKIAQESGQoFdGl0bGUYBCAB'
    'KAlIAlIFdGl0bGWIAQFCCgoIX2xpY2Vuc2VCCQoHX2lzc3VlckIICgZfdGl0bGU=');

@$core.Deprecated('Use teachersLicenseDescriptor instead')
const TeachersLicense$json = {
  '1': 'TeachersLicense',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {
      '1': 'license',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'license',
      '17': true
    },
    {'1': 'issuer', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'issuer', '17': true},
    {'1': 'clear', '3': 4, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_license'},
    {'1': '_issuer'},
  ],
};

/// Descriptor for `TeachersLicense`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List teachersLicenseDescriptor = $convert.base64Decode(
    'Cg9UZWFjaGVyc0xpY2Vuc2USEgoEdXNlchgBIAEoDFIEdXNlchIdCgdsaWNlbnNlGAIgASgJSA'
    'BSB2xpY2Vuc2WIAQESGwoGaXNzdWVyGAMgASgJSAFSBmlzc3VlcogBARIUCgVjbGVhchgEIAMo'
    'ElIFY2xlYXJCCgoIX2xpY2Vuc2VCCQoHX2lzc3Vlcg==');

@$core.Deprecated('Use teachersRemoveDescriptor instead')
const TeachersRemove$json = {
  '1': 'TeachersRemove',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `TeachersRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List teachersRemoveDescriptor =
    $convert.base64Decode('Cg5UZWFjaGVyc1JlbW92ZRISCgR1c2VyGAEgASgMUgR1c2Vy');

@$core.Deprecated('Use departmentsCreateDescriptor instead')
const DepartmentsCreate$json = {
  '1': 'DepartmentsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'description',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'description',
      '17': true
    },
    {
      '1': 'parent',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'parent',
      '17': true
    },
  ],
  '8': [
    {'1': '_description'},
    {'1': '_parent'},
  ],
};

/// Descriptor for `DepartmentsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List departmentsCreateDescriptor = $convert.base64Decode(
    'ChFEZXBhcnRtZW50c0NyZWF0ZRIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZR'
    'IlCgtkZXNjcmlwdGlvbhgDIAEoCUgAUgtkZXNjcmlwdGlvbogBARIbCgZwYXJlbnQYBCABKAxI'
    'AVIGcGFyZW50iAEBQg4KDF9kZXNjcmlwdGlvbkIJCgdfcGFyZW50');

@$core.Deprecated('Use departmentsEditDescriptor instead')
const DepartmentsEdit$json = {
  '1': 'DepartmentsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'description',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'description',
      '17': true
    },
    {'1': 'clear', '3': 4, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_description'},
  ],
};

/// Descriptor for `DepartmentsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List departmentsEditDescriptor = $convert.base64Decode(
    'Cg9EZXBhcnRtZW50c0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZY'
    'gBARIlCgtkZXNjcmlwdGlvbhgDIAEoCUgBUgtkZXNjcmlwdGlvbogBARIUCgVjbGVhchgEIAMo'
    'ElIFY2xlYXJCBwoFX25hbWVCDgoMX2Rlc2NyaXB0aW9u');

@$core.Deprecated('Use departmentsMoveDescriptor instead')
const DepartmentsMove$json = {
  '1': 'DepartmentsMove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'parent',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'parent',
      '17': true
    },
  ],
  '8': [
    {'1': '_parent'},
  ],
};

/// Descriptor for `DepartmentsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List departmentsMoveDescriptor = $convert.base64Decode(
    'Cg9EZXBhcnRtZW50c01vdmUSDgoCaWQYASABKAxSAmlkEhsKBnBhcmVudBgCIAEoDEgAUgZwYX'
    'JlbnSIAQFCCQoHX3BhcmVudA==');

@$core.Deprecated('Use departmentsDeleteDescriptor instead')
const DepartmentsDelete$json = {
  '1': 'DepartmentsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DepartmentsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List departmentsDeleteDescriptor =
    $convert.base64Decode('ChFEZXBhcnRtZW50c0RlbGV0ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use assignmentsAddDescriptor instead')
const AssignmentsAdd$json = {
  '1': 'AssignmentsAdd',
  '2': [
    {'1': 'staff', '3': 1, '4': 1, '5': 12, '10': 'staff'},
    {'1': 'department', '3': 2, '4': 1, '5': 12, '10': 'department'},
  ],
};

/// Descriptor for `AssignmentsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assignmentsAddDescriptor = $convert.base64Decode(
    'Cg5Bc3NpZ25tZW50c0FkZBIUCgVzdGFmZhgBIAEoDFIFc3RhZmYSHgoKZGVwYXJ0bWVudBgCIA'
    'EoDFIKZGVwYXJ0bWVudA==');

@$core.Deprecated('Use assignmentsRemoveDescriptor instead')
const AssignmentsRemove$json = {
  '1': 'AssignmentsRemove',
  '2': [
    {'1': 'staff', '3': 1, '4': 1, '5': 12, '10': 'staff'},
    {'1': 'department', '3': 2, '4': 1, '5': 12, '10': 'department'},
  ],
};

/// Descriptor for `AssignmentsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assignmentsRemoveDescriptor = $convert.base64Decode(
    'ChFBc3NpZ25tZW50c1JlbW92ZRIUCgVzdGFmZhgBIAEoDFIFc3RhZmYSHgoKZGVwYXJ0bWVudB'
    'gCIAEoDFIKZGVwYXJ0bWVudA==');

@$core.Deprecated('Use assignmentsHeadDescriptor instead')
const AssignmentsHead$json = {
  '1': 'AssignmentsHead',
  '2': [
    {'1': 'staff', '3': 1, '4': 1, '5': 12, '10': 'staff'},
    {'1': 'department', '3': 2, '4': 1, '5': 12, '10': 'department'},
    {'1': 'head', '3': 3, '4': 1, '5': 8, '10': 'head'},
  ],
};

/// Descriptor for `AssignmentsHead`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assignmentsHeadDescriptor = $convert.base64Decode(
    'Cg9Bc3NpZ25tZW50c0hlYWQSFAoFc3RhZmYYASABKAxSBXN0YWZmEh4KCmRlcGFydG1lbnQYAi'
    'ABKAxSCmRlcGFydG1lbnQSEgoEaGVhZBgDIAEoCFIEaGVhZA==');

@$core.Deprecated('Use rolesCreateDescriptor instead')
const RolesCreate$json = {
  '1': 'RolesCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'description',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'description',
      '17': true
    },
  ],
  '8': [
    {'1': '_description'},
  ],
};

/// Descriptor for `RolesCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rolesCreateDescriptor = $convert.base64Decode(
    'CgtSb2xlc0NyZWF0ZRIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRIlCgtkZX'
    'NjcmlwdGlvbhgDIAEoCUgAUgtkZXNjcmlwdGlvbogBAUIOCgxfZGVzY3JpcHRpb24=');

@$core.Deprecated('Use rolesEditDescriptor instead')
const RolesEdit$json = {
  '1': 'RolesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'description',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'description',
      '17': true
    },
    {'1': 'clear', '3': 4, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_description'},
  ],
};

/// Descriptor for `RolesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rolesEditDescriptor = $convert.base64Decode(
    'CglSb2xlc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBARIlCg'
    'tkZXNjcmlwdGlvbhgDIAEoCUgBUgtkZXNjcmlwdGlvbogBARIUCgVjbGVhchgEIAMoElIFY2xl'
    'YXJCBwoFX25hbWVCDgoMX2Rlc2NyaXB0aW9u');

@$core.Deprecated('Use rolesCloneDescriptor instead')
const RolesClone$json = {
  '1': 'RolesClone',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'source', '3': 2, '4': 1, '5': 12, '10': 'source'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `RolesClone`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rolesCloneDescriptor = $convert.base64Decode(
    'CgpSb2xlc0Nsb25lEg4KAmlkGAEgASgMUgJpZBIWCgZzb3VyY2UYAiABKAxSBnNvdXJjZRISCg'
    'RuYW1lGAMgASgJUgRuYW1l');

@$core.Deprecated('Use rolesEnableDescriptor instead')
const RolesEnable$json = {
  '1': 'RolesEnable',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'enabled', '3': 2, '4': 1, '5': 8, '10': 'enabled'},
  ],
};

/// Descriptor for `RolesEnable`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rolesEnableDescriptor = $convert.base64Decode(
    'CgtSb2xlc0VuYWJsZRIOCgJpZBgBIAEoDFICaWQSGAoHZW5hYmxlZBgCIAEoCFIHZW5hYmxlZA'
    '==');

@$core.Deprecated('Use rolesDeleteDescriptor instead')
const RolesDelete$json = {
  '1': 'RolesDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RolesDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rolesDeleteDescriptor =
    $convert.base64Decode('CgtSb2xlc0RlbGV0ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use permissionsAddDescriptor instead')
const PermissionsAdd$json = {
  '1': 'PermissionsAdd',
  '2': [
    {'1': 'role', '3': 1, '4': 1, '5': 12, '10': 'role'},
    {'1': 'resource', '3': 2, '4': 1, '5': 18, '10': 'resource'},
    {'1': 'action', '3': 3, '4': 1, '5': 18, '10': 'action'},
    {'1': 'guard', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'guard', '17': true},
    {
      '1': 'relation',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'relation',
      '17': true
    },
    {'1': 'path', '3': 6, '4': 1, '5': 9, '9': 2, '10': 'path', '17': true},
  ],
  '8': [
    {'1': '_guard'},
    {'1': '_relation'},
    {'1': '_path'},
  ],
};

/// Descriptor for `PermissionsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List permissionsAddDescriptor = $convert.base64Decode(
    'Cg5QZXJtaXNzaW9uc0FkZBISCgRyb2xlGAEgASgMUgRyb2xlEhoKCHJlc291cmNlGAIgASgSUg'
    'hyZXNvdXJjZRIWCgZhY3Rpb24YAyABKBJSBmFjdGlvbhIZCgVndWFyZBgEIAEoEkgAUgVndWFy'
    'ZIgBARIfCghyZWxhdGlvbhgFIAEoEkgBUghyZWxhdGlvbogBARIXCgRwYXRoGAYgASgJSAJSBH'
    'BhdGiIAQFCCAoGX2d1YXJkQgsKCV9yZWxhdGlvbkIHCgVfcGF0aA==');

@$core.Deprecated('Use permissionsRemoveDescriptor instead')
const PermissionsRemove$json = {
  '1': 'PermissionsRemove',
  '2': [
    {'1': 'role', '3': 1, '4': 1, '5': 12, '10': 'role'},
    {'1': 'resource', '3': 2, '4': 1, '5': 18, '10': 'resource'},
    {'1': 'action', '3': 3, '4': 1, '5': 18, '10': 'action'},
  ],
};

/// Descriptor for `PermissionsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List permissionsRemoveDescriptor = $convert.base64Decode(
    'ChFQZXJtaXNzaW9uc1JlbW92ZRISCgRyb2xlGAEgASgMUgRyb2xlEhoKCHJlc291cmNlGAIgAS'
    'gSUghyZXNvdXJjZRIWCgZhY3Rpb24YAyABKBJSBmFjdGlvbg==');

@$core.Deprecated('Use relationsAssignDescriptor instead')
const RelationsAssign$json = {
  '1': 'RelationsAssign',
  '2': [
    {'1': 'role', '3': 1, '4': 1, '5': 12, '10': 'role'},
    {'1': 'scope', '3': 2, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'object',
      '17': true
    },
    {'1': 'kind', '3': 4, '4': 1, '5': 18, '10': 'kind'},
    {
      '1': 'holder',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'holder',
      '17': true
    },
    {
      '1': 'relation',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'relation',
      '17': true
    },
    {
      '1': 'expires',
      '3': 7,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'expires',
      '17': true
    },
  ],
  '8': [
    {'1': '_object'},
    {'1': '_holder'},
    {'1': '_relation'},
    {'1': '_expires'},
  ],
};

/// Descriptor for `RelationsAssign`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List relationsAssignDescriptor = $convert.base64Decode(
    'Cg9SZWxhdGlvbnNBc3NpZ24SEgoEcm9sZRgBIAEoDFIEcm9sZRIUCgVzY29wZRgCIAEoElIFc2'
    'NvcGUSGwoGb2JqZWN0GAMgASgMSABSBm9iamVjdIgBARISCgRraW5kGAQgASgSUgRraW5kEhsK'
    'BmhvbGRlchgFIAEoDEgBUgZob2xkZXKIAQESHwoIcmVsYXRpb24YBiABKBJIAlIIcmVsYXRpb2'
    '6IAQESHQoHZXhwaXJlcxgHIAEoEkgDUgdleHBpcmVziAEBQgkKB19vYmplY3RCCQoHX2hvbGRl'
    'ckILCglfcmVsYXRpb25CCgoIX2V4cGlyZXM=');

@$core.Deprecated('Use relationsRevokeDescriptor instead')
const RelationsRevoke$json = {
  '1': 'RelationsRevoke',
  '2': [
    {'1': 'role', '3': 1, '4': 1, '5': 12, '10': 'role'},
    {'1': 'scope', '3': 2, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'object',
      '17': true
    },
    {'1': 'kind', '3': 4, '4': 1, '5': 18, '10': 'kind'},
    {
      '1': 'holder',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'holder',
      '17': true
    },
    {
      '1': 'relation',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'relation',
      '17': true
    },
  ],
  '8': [
    {'1': '_object'},
    {'1': '_holder'},
    {'1': '_relation'},
  ],
};

/// Descriptor for `RelationsRevoke`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List relationsRevokeDescriptor = $convert.base64Decode(
    'Cg9SZWxhdGlvbnNSZXZva2USEgoEcm9sZRgBIAEoDFIEcm9sZRIUCgVzY29wZRgCIAEoElIFc2'
    'NvcGUSGwoGb2JqZWN0GAMgASgMSABSBm9iamVjdIgBARISCgRraW5kGAQgASgSUgRraW5kEhsK'
    'BmhvbGRlchgFIAEoDEgBUgZob2xkZXKIAQESHwoIcmVsYXRpb24YBiABKBJIAlIIcmVsYXRpb2'
    '6IAQFCCQoHX29iamVjdEIJCgdfaG9sZGVyQgsKCV9yZWxhdGlvbg==');

@$core.Deprecated('Use studentsAdmitDescriptor instead')
const StudentsAdmit$json = {
  '1': 'StudentsAdmit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'number', '3': 3, '4': 1, '5': 18, '10': 'number'},
    {'1': 'gender', '3': 4, '4': 1, '5': 18, '10': 'gender'},
    {'1': 'born', '3': 5, '4': 1, '5': 18, '9': 0, '10': 'born', '17': true},
    {
      '1': 'stream',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'stream',
      '17': true
    },
    {'1': 'phone', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'phone', '17': true},
    {
      '1': 'identifier',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'identifier',
      '17': true
    },
  ],
  '8': [
    {'1': '_born'},
    {'1': '_stream'},
    {'1': '_phone'},
    {'1': '_identifier'},
  ],
};

/// Descriptor for `StudentsAdmit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsAdmitDescriptor = $convert.base64Decode(
    'Cg1TdHVkZW50c0FkbWl0Eg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEhYKBm'
    '51bWJlchgDIAEoElIGbnVtYmVyEhYKBmdlbmRlchgEIAEoElIGZ2VuZGVyEhcKBGJvcm4YBSAB'
    'KBJIAFIEYm9ybogBARIbCgZzdHJlYW0YBiABKAxIAVIGc3RyZWFtiAEBEhkKBXBob25lGAcgAS'
    'gJSAJSBXBob25liAEBEiMKCmlkZW50aWZpZXIYCCABKAlIA1IKaWRlbnRpZmllcogBAUIHCgVf'
    'Ym9ybkIJCgdfc3RyZWFtQggKBl9waG9uZUINCgtfaWRlbnRpZmllcg==');

@$core.Deprecated('Use studentsEditDescriptor instead')
const StudentsEdit$json = {
  '1': 'StudentsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'number',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'number',
      '17': true
    },
    {
      '1': 'gender',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'gender',
      '17': true
    },
    {'1': 'born', '3': 5, '4': 1, '5': 18, '9': 3, '10': 'born', '17': true},
    {'1': 'clear', '3': 6, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_number'},
    {'1': '_gender'},
    {'1': '_born'},
  ],
};

/// Descriptor for `StudentsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsEditDescriptor = $convert.base64Decode(
    'CgxTdHVkZW50c0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBAR'
    'IbCgZudW1iZXIYAyABKBJIAVIGbnVtYmVyiAEBEhsKBmdlbmRlchgEIAEoEkgCUgZnZW5kZXKI'
    'AQESFwoEYm9ybhgFIAEoEkgDUgRib3JuiAEBEhQKBWNsZWFyGAYgAygSUgVjbGVhckIHCgVfbm'
    'FtZUIJCgdfbnVtYmVyQgkKB19nZW5kZXJCBwoFX2Jvcm4=');

@$core.Deprecated('Use studentsStatusDescriptor instead')
const StudentsStatus$json = {
  '1': 'StudentsStatus',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'status', '3': 2, '4': 1, '5': 18, '10': 'status'},
  ],
};

/// Descriptor for `StudentsStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsStatusDescriptor = $convert.base64Decode(
    'Cg5TdHVkZW50c1N0YXR1cxIOCgJpZBgBIAEoDFICaWQSFgoGc3RhdHVzGAIgASgSUgZzdGF0dX'
    'M=');

@$core.Deprecated('Use studentsPhotoDescriptor instead')
const StudentsPhoto$json = {
  '1': 'StudentsPhoto',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'photo', '3': 2, '4': 1, '5': 18, '9': 0, '10': 'photo', '17': true},
  ],
  '8': [
    {'1': '_photo'},
  ],
};

/// Descriptor for `StudentsPhoto`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsPhotoDescriptor = $convert.base64Decode(
    'Cg1TdHVkZW50c1Bob3RvEg4KAmlkGAEgASgMUgJpZBIZCgVwaG90bxgCIAEoEkgAUgVwaG90b4'
    'gBAUIICgZfcGhvdG8=');

@$core.Deprecated('Use studentsDeleteDescriptor instead')
const StudentsDelete$json = {
  '1': 'StudentsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StudentsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsDeleteDescriptor =
    $convert.base64Decode('Cg5TdHVkZW50c0RlbGV0ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use studentsImportDescriptor instead')
const StudentsImport$json = {
  '1': 'StudentsImport',
  '2': [
    {
      '1': 'rows',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.StudentsImport.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [StudentsImport_RowsItem$json],
};

@$core.Deprecated('Use studentsImportDescriptor instead')
const StudentsImport_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'number', '3': 3, '4': 1, '5': 18, '10': 'number'},
    {'1': 'gender', '3': 4, '4': 1, '5': 18, '10': 'gender'},
    {'1': 'born', '3': 5, '4': 1, '5': 18, '9': 0, '10': 'born', '17': true},
    {
      '1': 'stream',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'stream',
      '17': true
    },
    {'1': 'phone', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'phone', '17': true},
    {
      '1': 'identifier',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'identifier',
      '17': true
    },
  ],
  '8': [
    {'1': '_born'},
    {'1': '_stream'},
    {'1': '_phone'},
    {'1': '_identifier'},
  ],
};

/// Descriptor for `StudentsImport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsImportDescriptor = $convert.base64Decode(
    'Cg5TdHVkZW50c0ltcG9ydBI9CgRyb3dzGAEgAygLMikuZWR1eGFsLnNjaG9vbC52MS5TdHVkZW'
    '50c0ltcG9ydC5Sb3dzSXRlbVIEcm93cxqBAgoIUm93c0l0ZW0SDgoCaWQYASABKAxSAmlkEhIK'
    'BG5hbWUYAiABKAlSBG5hbWUSFgoGbnVtYmVyGAMgASgSUgZudW1iZXISFgoGZ2VuZGVyGAQgAS'
    'gSUgZnZW5kZXISFwoEYm9ybhgFIAEoEkgAUgRib3JuiAEBEhsKBnN0cmVhbRgGIAEoDEgBUgZz'
    'dHJlYW2IAQESGQoFcGhvbmUYByABKAlIAlIFcGhvbmWIAQESIwoKaWRlbnRpZmllchgIIAEoCU'
    'gDUgppZGVudGlmaWVyiAEBQgcKBV9ib3JuQgkKB19zdHJlYW1CCAoGX3Bob25lQg0KC19pZGVu'
    'dGlmaWVy');

@$core.Deprecated('Use studentsAccountDescriptor instead')
const StudentsAccount$json = {
  '1': 'StudentsAccount',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'phone', '3': 2, '4': 1, '5': 9, '10': 'phone'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
  ],
  '8': [
    {'1': '_name'},
  ],
};

/// Descriptor for `StudentsAccount`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsAccountDescriptor = $convert.base64Decode(
    'Cg9TdHVkZW50c0FjY291bnQSDgoCaWQYASABKAxSAmlkEhQKBXBob25lGAIgASgJUgVwaG9uZR'
    'IXCgRuYW1lGAMgASgJSABSBG5hbWWIAQFCBwoFX25hbWU=');

@$core.Deprecated('Use studentsReleaseDescriptor instead')
const StudentsRelease$json = {
  '1': 'StudentsRelease',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StudentsRelease`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsReleaseDescriptor =
    $convert.base64Decode('Cg9TdHVkZW50c1JlbGVhc2USDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use identifiersAddDescriptor instead')
const IdentifiersAdd$json = {
  '1': 'IdentifiersAdd',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'scheme', '3': 2, '4': 1, '5': 9, '10': 'scheme'},
    {'1': 'value', '3': 3, '4': 1, '5': 9, '10': 'value'},
  ],
};

/// Descriptor for `IdentifiersAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List identifiersAddDescriptor = $convert.base64Decode(
    'Cg5JZGVudGlmaWVyc0FkZBIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhYKBnNjaGVtZRgCIA'
    'EoCVIGc2NoZW1lEhQKBXZhbHVlGAMgASgJUgV2YWx1ZQ==');

@$core.Deprecated('Use identifiersEditDescriptor instead')
const IdentifiersEdit$json = {
  '1': 'IdentifiersEdit',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'scheme', '3': 2, '4': 1, '5': 9, '10': 'scheme'},
    {'1': 'value', '3': 3, '4': 1, '5': 9, '10': 'value'},
  ],
};

/// Descriptor for `IdentifiersEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List identifiersEditDescriptor = $convert.base64Decode(
    'Cg9JZGVudGlmaWVyc0VkaXQSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIWCgZzY2hlbWUYAi'
    'ABKAlSBnNjaGVtZRIUCgV2YWx1ZRgDIAEoCVIFdmFsdWU=');

@$core.Deprecated('Use identifiersRemoveDescriptor instead')
const IdentifiersRemove$json = {
  '1': 'IdentifiersRemove',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'scheme', '3': 2, '4': 1, '5': 9, '10': 'scheme'},
  ],
};

/// Descriptor for `IdentifiersRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List identifiersRemoveDescriptor = $convert.base64Decode(
    'ChFJZGVudGlmaWVyc1JlbW92ZRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhYKBnNjaGVtZR'
    'gCIAEoCVIGc2NoZW1l');

@$core.Deprecated('Use guardiansLinkDescriptor instead')
const GuardiansLink$json = {
  '1': 'GuardiansLink',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'phone', '3': 2, '4': 1, '5': 9, '10': 'phone'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'email', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'email', '17': true},
    {'1': 'kind', '3': 5, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'primary', '3': 6, '4': 1, '5': 8, '10': 'primary'},
    {'1': 'fees', '3': 7, '4': 1, '5': 8, '10': 'fees'},
    {'1': 'pickup', '3': 8, '4': 1, '5': 8, '10': 'pickup'},
  ],
  '8': [
    {'1': '_email'},
  ],
};

/// Descriptor for `GuardiansLink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List guardiansLinkDescriptor = $convert.base64Decode(
    'Cg1HdWFyZGlhbnNMaW5rEhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSFAoFcGhvbmUYAiABKA'
    'lSBXBob25lEhIKBG5hbWUYAyABKAlSBG5hbWUSGQoFZW1haWwYBCABKAlIAFIFZW1haWyIAQES'
    'EgoEa2luZBgFIAEoElIEa2luZBIYCgdwcmltYXJ5GAYgASgIUgdwcmltYXJ5EhIKBGZlZXMYBy'
    'ABKAhSBGZlZXMSFgoGcGlja3VwGAggASgIUgZwaWNrdXBCCAoGX2VtYWls');

@$core.Deprecated('Use guardiansFlagsDescriptor instead')
const GuardiansFlags$json = {
  '1': 'GuardiansFlags',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
    {
      '1': 'primary',
      '3': 4,
      '4': 1,
      '5': 8,
      '9': 1,
      '10': 'primary',
      '17': true
    },
    {'1': 'fees', '3': 5, '4': 1, '5': 8, '9': 2, '10': 'fees', '17': true},
    {'1': 'pickup', '3': 6, '4': 1, '5': 8, '9': 3, '10': 'pickup', '17': true},
  ],
  '8': [
    {'1': '_kind'},
    {'1': '_primary'},
    {'1': '_fees'},
    {'1': '_pickup'},
  ],
};

/// Descriptor for `GuardiansFlags`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List guardiansFlagsDescriptor = $convert.base64Decode(
    'Cg5HdWFyZGlhbnNGbGFncxIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhIKBHVzZXIYAiABKA'
    'xSBHVzZXISFwoEa2luZBgDIAEoEkgAUgRraW5kiAEBEh0KB3ByaW1hcnkYBCABKAhIAVIHcHJp'
    'bWFyeYgBARIXCgRmZWVzGAUgASgISAJSBGZlZXOIAQESGwoGcGlja3VwGAYgASgISANSBnBpY2'
    't1cIgBAUIHCgVfa2luZEIKCghfcHJpbWFyeUIHCgVfZmVlc0IJCgdfcGlja3Vw');

@$core.Deprecated('Use guardiansUnlinkDescriptor instead')
const GuardiansUnlink$json = {
  '1': 'GuardiansUnlink',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `GuardiansUnlink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List guardiansUnlinkDescriptor = $convert.base64Decode(
    'Cg9HdWFyZGlhbnNVbmxpbmsSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBISCgR1c2VyGAIgAS'
    'gMUgR1c2Vy');

@$core.Deprecated('Use placementsPlaceDescriptor instead')
const PlacementsPlace$json = {
  '1': 'PlacementsPlace',
  '2': [
    {'1': 'stream', '3': 1, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
  ],
};

/// Descriptor for `PlacementsPlace`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsPlaceDescriptor = $convert.base64Decode(
    'Cg9QbGFjZW1lbnRzUGxhY2USFgoGc3RyZWFtGAEgASgMUgZzdHJlYW0SGAoHc3R1ZGVudBgCIA'
    'EoDFIHc3R1ZGVudA==');

@$core.Deprecated('Use placementsMoveDescriptor instead')
const PlacementsMove$json = {
  '1': 'PlacementsMove',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'from', '3': 2, '4': 1, '5': 12, '10': 'from'},
    {'1': 'to', '3': 3, '4': 1, '5': 12, '10': 'to'},
  ],
};

/// Descriptor for `PlacementsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsMoveDescriptor = $convert.base64Decode(
    'Cg5QbGFjZW1lbnRzTW92ZRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhIKBGZyb20YAiABKA'
    'xSBGZyb20SDgoCdG8YAyABKAxSAnRv');

@$core.Deprecated('Use placementsEndDescriptor instead')
const PlacementsEnd$json = {
  '1': 'PlacementsEnd',
  '2': [
    {'1': 'stream', '3': 1, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
  ],
};

/// Descriptor for `PlacementsEnd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsEndDescriptor = $convert.base64Decode(
    'Cg1QbGFjZW1lbnRzRW5kEhYKBnN0cmVhbRgBIAEoDFIGc3RyZWFtEhgKB3N0dWRlbnQYAiABKA'
    'xSB3N0dWRlbnQ=');

@$core.Deprecated('Use placementsPromoteDescriptor instead')
const PlacementsPromote$json = {
  '1': 'PlacementsPromote',
  '2': [
    {'1': 'from', '3': 1, '4': 1, '5': 12, '10': 'from'},
    {'1': 'to', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'to', '17': true},
    {'1': 'students', '3': 3, '4': 3, '5': 12, '10': 'students'},
  ],
  '8': [
    {'1': '_to'},
  ],
};

/// Descriptor for `PlacementsPromote`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsPromoteDescriptor = $convert.base64Decode(
    'ChFQbGFjZW1lbnRzUHJvbW90ZRISCgRmcm9tGAEgASgMUgRmcm9tEhMKAnRvGAIgASgMSABSAn'
    'RviAEBEhoKCHN0dWRlbnRzGAMgAygMUghzdHVkZW50c0IFCgNfdG8=');

@$core.Deprecated('Use transfersReleaseDescriptor instead')
const TransfersRelease$json = {
  '1': 'TransfersRelease',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'health', '3': 2, '4': 1, '5': 8, '10': 'health'},
    {'1': 'incidents', '3': 3, '4': 1, '5': 8, '10': 'incidents'},
    {'1': 'id', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'id', '17': true},
  ],
  '8': [
    {'1': '_id'},
  ],
};

/// Descriptor for `TransfersRelease`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List transfersReleaseDescriptor = $convert.base64Decode(
    'ChBUcmFuc2ZlcnNSZWxlYXNlEhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSFgoGaGVhbHRoGA'
    'IgASgIUgZoZWFsdGgSHAoJaW5jaWRlbnRzGAMgASgIUglpbmNpZGVudHMSEwoCaWQYBCABKAxI'
    'AFICaWSIAQFCBQoDX2lk');

@$core.Deprecated('Use transfersApproveDescriptor instead')
const TransfersApprove$json = {
  '1': 'TransfersApprove',
  '2': [
    {'1': 'transfer', '3': 1, '4': 1, '5': 12, '10': 'transfer'},
    {'1': 'health', '3': 2, '4': 1, '5': 8, '9': 0, '10': 'health', '17': true},
    {
      '1': 'incidents',
      '3': 3,
      '4': 1,
      '5': 8,
      '9': 1,
      '10': 'incidents',
      '17': true
    },
  ],
  '8': [
    {'1': '_health'},
    {'1': '_incidents'},
  ],
};

/// Descriptor for `TransfersApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List transfersApproveDescriptor = $convert.base64Decode(
    'ChBUcmFuc2ZlcnNBcHByb3ZlEhoKCHRyYW5zZmVyGAEgASgMUgh0cmFuc2ZlchIbCgZoZWFsdG'
    'gYAiABKAhIAFIGaGVhbHRoiAEBEiEKCWluY2lkZW50cxgDIAEoCEgBUglpbmNpZGVudHOIAQFC'
    'CQoHX2hlYWx0aEIMCgpfaW5jaWRlbnRz');

@$core.Deprecated('Use transfersOverrideDescriptor instead')
const TransfersOverride$json = {
  '1': 'TransfersOverride',
  '2': [
    {'1': 'transfer', '3': 1, '4': 1, '5': 12, '10': 'transfer'},
  ],
};

/// Descriptor for `TransfersOverride`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List transfersOverrideDescriptor = $convert.base64Decode(
    'ChFUcmFuc2ZlcnNPdmVycmlkZRIaCgh0cmFuc2ZlchgBIAEoDFIIdHJhbnNmZXI=');

@$core.Deprecated('Use transfersCancelDescriptor instead')
const TransfersCancel$json = {
  '1': 'TransfersCancel',
  '2': [
    {'1': 'transfer', '3': 1, '4': 1, '5': 12, '10': 'transfer'},
  ],
};

/// Descriptor for `TransfersCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List transfersCancelDescriptor = $convert.base64Decode(
    'Cg9UcmFuc2ZlcnNDYW5jZWwSGgoIdHJhbnNmZXIYASABKAxSCHRyYW5zZmVy');

@$core.Deprecated('Use transfersClaimDescriptor instead')
const TransfersClaim$json = {
  '1': 'TransfersClaim',
  '2': [
    {'1': 'code', '3': 1, '4': 1, '5': 9, '10': 'code'},
    {
      '1': 'stream',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'stream',
      '17': true
    },
  ],
  '8': [
    {'1': '_stream'},
  ],
};

/// Descriptor for `TransfersClaim`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List transfersClaimDescriptor = $convert.base64Decode(
    'Cg5UcmFuc2ZlcnNDbGFpbRISCgRjb2RlGAEgASgJUgRjb2RlEhsKBnN0cmVhbRgCIAEoDEgAUg'
    'ZzdHJlYW2IAQFCCQoHX3N0cmVhbQ==');

@$core.Deprecated('Use curriculumsRankingDescriptor instead')
const CurriculumsRanking$json = {
  '1': 'CurriculumsRanking',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'ranking', '3': 2, '4': 1, '5': 8, '10': 'ranking'},
  ],
};

/// Descriptor for `CurriculumsRanking`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List curriculumsRankingDescriptor = $convert.base64Decode(
    'ChJDdXJyaWN1bHVtc1JhbmtpbmcSDgoCaWQYASABKAxSAmlkEhgKB3JhbmtpbmcYAiABKAhSB3'
    'Jhbmtpbmc=');

@$core.Deprecated('Use termsCreateDescriptor instead')
const TermsCreate$json = {
  '1': 'TermsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'year', '3': 2, '4': 1, '5': 18, '10': 'year'},
    {'1': 'number', '3': 3, '4': 1, '5': 18, '10': 'number'},
    {'1': 'name', '3': 4, '4': 1, '5': 9, '10': 'name'},
    {'1': 'starts', '3': 5, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 6, '4': 1, '5': 18, '10': 'ends'},
  ],
};

/// Descriptor for `TermsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsCreateDescriptor = $convert.base64Decode(
    'CgtUZXJtc0NyZWF0ZRIOCgJpZBgBIAEoDFICaWQSEgoEeWVhchgCIAEoElIEeWVhchIWCgZudW'
    '1iZXIYAyABKBJSBm51bWJlchISCgRuYW1lGAQgASgJUgRuYW1lEhYKBnN0YXJ0cxgFIAEoElIG'
    'c3RhcnRzEhIKBGVuZHMYBiABKBJSBGVuZHM=');

@$core.Deprecated('Use termsEditDescriptor instead')
const TermsEdit$json = {
  '1': 'TermsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'starts',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'starts',
      '17': true
    },
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'ends', '17': true},
    {'1': 'clear', '3': 5, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_starts'},
    {'1': '_ends'},
  ],
};

/// Descriptor for `TermsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsEditDescriptor = $convert.base64Decode(
    'CglUZXJtc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBARIbCg'
    'ZzdGFydHMYAyABKBJIAVIGc3RhcnRziAEBEhcKBGVuZHMYBCABKBJIAlIEZW5kc4gBARIUCgVj'
    'bGVhchgFIAMoElIFY2xlYXJCBwoFX25hbWVCCQoHX3N0YXJ0c0IHCgVfZW5kcw==');

@$core.Deprecated('Use termsDeleteDescriptor instead')
const TermsDelete$json = {
  '1': 'TermsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `TermsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsDeleteDescriptor =
    $convert.base64Decode('CgtUZXJtc0RlbGV0ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use streamsCreateDescriptor instead')
const StreamsCreate$json = {
  '1': 'StreamsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'year', '3': 4, '4': 1, '5': 18, '10': 'year'},
    {
      '1': 'schedule',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'schedule',
      '17': true
    },
  ],
  '8': [
    {'1': '_schedule'},
  ],
};

/// Descriptor for `StreamsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamsCreateDescriptor = $convert.base64Decode(
    'Cg1TdHJlYW1zQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBIUCgVncmFkZRgCIAEoDFIFZ3JhZGUSEg'
    'oEbmFtZRgDIAEoCVIEbmFtZRISCgR5ZWFyGAQgASgSUgR5ZWFyEh8KCHNjaGVkdWxlGAUgASgM'
    'SABSCHNjaGVkdWxliAEBQgsKCV9zY2hlZHVsZQ==');

@$core.Deprecated('Use streamsRenameDescriptor instead')
const StreamsRename$json = {
  '1': 'StreamsRename',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `StreamsRename`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamsRenameDescriptor = $convert.base64Decode(
    'Cg1TdHJlYW1zUmVuYW1lEg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1l');

@$core.Deprecated('Use streamsScheduleDescriptor instead')
const StreamsSchedule$json = {
  '1': 'StreamsSchedule',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'schedule',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'schedule',
      '17': true
    },
  ],
  '8': [
    {'1': '_schedule'},
  ],
};

/// Descriptor for `StreamsSchedule`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamsScheduleDescriptor = $convert.base64Decode(
    'Cg9TdHJlYW1zU2NoZWR1bGUSDgoCaWQYASABKAxSAmlkEh8KCHNjaGVkdWxlGAIgASgMSABSCH'
    'NjaGVkdWxliAEBQgsKCV9zY2hlZHVsZQ==');

@$core.Deprecated('Use streamsCloseDescriptor instead')
const StreamsClose$json = {
  '1': 'StreamsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StreamsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamsCloseDescriptor =
    $convert.base64Decode('CgxTdHJlYW1zQ2xvc2USDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use allocationsAllocateDescriptor instead')
const AllocationsAllocate$json = {
  '1': 'AllocationsAllocate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'subject', '3': 3, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'teacher', '3': 4, '4': 1, '5': 12, '10': 'teacher'},
    {'1': 'weekly', '3': 5, '4': 1, '5': 18, '10': 'weekly'},
    {'1': 'doubles', '3': 6, '4': 1, '5': 18, '10': 'doubles'},
  ],
};

/// Descriptor for `AllocationsAllocate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List allocationsAllocateDescriptor = $convert.base64Decode(
    'ChNBbGxvY2F0aW9uc0FsbG9jYXRlEg4KAmlkGAEgASgMUgJpZBIWCgZzdHJlYW0YAiABKAxSBn'
    'N0cmVhbRIYCgdzdWJqZWN0GAMgASgMUgdzdWJqZWN0EhgKB3RlYWNoZXIYBCABKAxSB3RlYWNo'
    'ZXISFgoGd2Vla2x5GAUgASgSUgZ3ZWVrbHkSGAoHZG91YmxlcxgGIAEoElIHZG91Ymxlcw==');

@$core.Deprecated('Use allocationsTeacherDescriptor instead')
const AllocationsTeacher$json = {
  '1': 'AllocationsTeacher',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'teacher', '3': 2, '4': 1, '5': 12, '10': 'teacher'},
  ],
};

/// Descriptor for `AllocationsTeacher`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List allocationsTeacherDescriptor = $convert.base64Decode(
    'ChJBbGxvY2F0aW9uc1RlYWNoZXISDgoCaWQYASABKAxSAmlkEhgKB3RlYWNoZXIYAiABKAxSB3'
    'RlYWNoZXI=');

@$core.Deprecated('Use allocationsLoadDescriptor instead')
const AllocationsLoad$json = {
  '1': 'AllocationsLoad',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'weekly', '3': 2, '4': 1, '5': 18, '10': 'weekly'},
    {'1': 'doubles', '3': 3, '4': 1, '5': 18, '10': 'doubles'},
  ],
};

/// Descriptor for `AllocationsLoad`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List allocationsLoadDescriptor = $convert.base64Decode(
    'Cg9BbGxvY2F0aW9uc0xvYWQSDgoCaWQYASABKAxSAmlkEhYKBndlZWtseRgCIAEoElIGd2Vla2'
    'x5EhgKB2RvdWJsZXMYAyABKBJSB2RvdWJsZXM=');

@$core.Deprecated('Use allocationsRemoveDescriptor instead')
const AllocationsRemove$json = {
  '1': 'AllocationsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AllocationsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List allocationsRemoveDescriptor =
    $convert.base64Decode('ChFBbGxvY2F0aW9uc1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use schedulesCreateDescriptor instead')
const SchedulesCreate$json = {
  '1': 'SchedulesCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'base', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'base', '17': true},
    {'1': 'days', '3': 4, '4': 1, '5': 18, '9': 1, '10': 'days', '17': true},
  ],
  '8': [
    {'1': '_base'},
    {'1': '_days'},
  ],
};

/// Descriptor for `SchedulesCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List schedulesCreateDescriptor = $convert.base64Decode(
    'Cg9TY2hlZHVsZXNDcmVhdGUSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSFw'
    'oEYmFzZRgDIAEoDEgAUgRiYXNliAEBEhcKBGRheXMYBCABKBJIAVIEZGF5c4gBAUIHCgVfYmFz'
    'ZUIHCgVfZGF5cw==');

@$core.Deprecated('Use schedulesEditDescriptor instead')
const SchedulesEdit$json = {
  '1': 'SchedulesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `SchedulesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List schedulesEditDescriptor = $convert.base64Decode(
    'Cg1TY2hlZHVsZXNFZGl0Eg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1l');

@$core.Deprecated('Use schedulesDeleteDescriptor instead')
const SchedulesDelete$json = {
  '1': 'SchedulesDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SchedulesDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List schedulesDeleteDescriptor =
    $convert.base64Decode('Cg9TY2hlZHVsZXNEZWxldGUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use schedulesDaysDescriptor instead')
const SchedulesDays$json = {
  '1': 'SchedulesDays',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'days', '3': 2, '4': 1, '5': 18, '10': 'days'},
  ],
};

/// Descriptor for `SchedulesDays`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List schedulesDaysDescriptor = $convert.base64Decode(
    'Cg1TY2hlZHVsZXNEYXlzEg4KAmlkGAEgASgMUgJpZBISCgRkYXlzGAIgASgSUgRkYXlz');

@$core.Deprecated('Use periodsCreateDescriptor instead')
const PeriodsCreate$json = {
  '1': 'PeriodsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'schedule', '3': 2, '4': 1, '5': 12, '10': 'schedule'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 5, '4': 1, '5': 18, '10': 'ends'},
    {'1': 'kind', '3': 6, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'position', '3': 7, '4': 1, '5': 18, '10': 'position'},
  ],
};

/// Descriptor for `PeriodsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List periodsCreateDescriptor = $convert.base64Decode(
    'Cg1QZXJpb2RzQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBIaCghzY2hlZHVsZRgCIAEoDFIIc2NoZW'
    'R1bGUSEgoEbmFtZRgDIAEoCVIEbmFtZRIWCgZzdGFydHMYBCABKBJSBnN0YXJ0cxISCgRlbmRz'
    'GAUgASgSUgRlbmRzEhIKBGtpbmQYBiABKBJSBGtpbmQSGgoIcG9zaXRpb24YByABKBJSCHBvc2'
    'l0aW9u');

@$core.Deprecated('Use periodsEditDescriptor instead')
const PeriodsEdit$json = {
  '1': 'PeriodsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'starts',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'starts',
      '17': true
    },
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'ends', '17': true},
    {'1': 'kind', '3': 5, '4': 1, '5': 18, '9': 3, '10': 'kind', '17': true},
    {
      '1': 'position',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'position',
      '17': true
    },
    {'1': 'clear', '3': 7, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_starts'},
    {'1': '_ends'},
    {'1': '_kind'},
    {'1': '_position'},
  ],
};

/// Descriptor for `PeriodsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List periodsEditDescriptor = $convert.base64Decode(
    'CgtQZXJpb2RzRWRpdBIOCgJpZBgBIAEoDFICaWQSFwoEbmFtZRgCIAEoCUgAUgRuYW1liAEBEh'
    'sKBnN0YXJ0cxgDIAEoEkgBUgZzdGFydHOIAQESFwoEZW5kcxgEIAEoEkgCUgRlbmRziAEBEhcK'
    'BGtpbmQYBSABKBJIA1IEa2luZIgBARIfCghwb3NpdGlvbhgGIAEoEkgEUghwb3NpdGlvbogBAR'
    'IUCgVjbGVhchgHIAMoElIFY2xlYXJCBwoFX25hbWVCCQoHX3N0YXJ0c0IHCgVfZW5kc0IHCgVf'
    'a2luZEILCglfcG9zaXRpb24=');

@$core.Deprecated('Use periodsDeleteDescriptor instead')
const PeriodsDelete$json = {
  '1': 'PeriodsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PeriodsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List periodsDeleteDescriptor =
    $convert.base64Decode('Cg1QZXJpb2RzRGVsZXRlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use timetablesGenerateDescriptor instead')
const TimetablesGenerate$json = {
  '1': 'TimetablesGenerate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'term', '3': 2, '4': 1, '5': 12, '10': 'term'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'slots',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.TimetablesGenerate.SlotsItem',
      '10': 'slots'
    },
  ],
  '3': [TimetablesGenerate_SlotsItem$json],
};

@$core.Deprecated('Use timetablesGenerateDescriptor instead')
const TimetablesGenerate_SlotsItem$json = {
  '1': 'SlotsItem',
  '2': [
    {'1': 'day', '3': 1, '4': 1, '5': 18, '10': 'day'},
    {'1': 'period', '3': 2, '4': 1, '5': 12, '10': 'period'},
    {'1': 'span', '3': 3, '4': 1, '5': 18, '10': 'span'},
    {'1': 'week', '3': 4, '4': 1, '5': 18, '10': 'week'},
    {'1': 'allocation', '3': 5, '4': 1, '5': 12, '10': 'allocation'},
    {'1': 'room', '3': 6, '4': 1, '5': 9, '9': 0, '10': 'room', '17': true},
    {'1': 'id', '3': 7, '4': 1, '5': 12, '9': 1, '10': 'id', '17': true},
  ],
  '8': [
    {'1': '_room'},
    {'1': '_id'},
  ],
};

/// Descriptor for `TimetablesGenerate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List timetablesGenerateDescriptor = $convert.base64Decode(
    'ChJUaW1ldGFibGVzR2VuZXJhdGUSDgoCaWQYASABKAxSAmlkEhIKBHRlcm0YAiABKAxSBHRlcm'
    '0SEgoEbmFtZRgDIAEoCVIEbmFtZRJECgVzbG90cxgEIAMoCzIuLmVkdXhhbC5zY2hvb2wudjEu'
    'VGltZXRhYmxlc0dlbmVyYXRlLlNsb3RzSXRlbVIFc2xvdHMauwEKCVNsb3RzSXRlbRIQCgNkYX'
    'kYASABKBJSA2RheRIWCgZwZXJpb2QYAiABKAxSBnBlcmlvZBISCgRzcGFuGAMgASgSUgRzcGFu'
    'EhIKBHdlZWsYBCABKBJSBHdlZWsSHgoKYWxsb2NhdGlvbhgFIAEoDFIKYWxsb2NhdGlvbhIXCg'
    'Ryb29tGAYgASgJSABSBHJvb22IAQESEwoCaWQYByABKAxIAVICaWSIAQFCBwoFX3Jvb21CBQoD'
    'X2lk');

@$core.Deprecated('Use timetablesEditDescriptor instead')
const TimetablesEdit$json = {
  '1': 'TimetablesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `TimetablesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List timetablesEditDescriptor = $convert.base64Decode(
    'Cg5UaW1ldGFibGVzRWRpdBIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZQ==');

@$core.Deprecated('Use timetablesPublishDescriptor instead')
const TimetablesPublish$json = {
  '1': 'TimetablesPublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `TimetablesPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List timetablesPublishDescriptor =
    $convert.base64Decode('ChFUaW1ldGFibGVzUHVibGlzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use timetablesArchiveDescriptor instead')
const TimetablesArchive$json = {
  '1': 'TimetablesArchive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `TimetablesArchive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List timetablesArchiveDescriptor =
    $convert.base64Decode('ChFUaW1ldGFibGVzQXJjaGl2ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use timetablesCreateDescriptor instead')
const TimetablesCreate$json = {
  '1': 'TimetablesCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'term', '3': 2, '4': 1, '5': 12, '10': 'term'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `TimetablesCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List timetablesCreateDescriptor = $convert.base64Decode(
    'ChBUaW1ldGFibGVzQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBISCgR0ZXJtGAIgASgMUgR0ZXJtEh'
    'IKBG5hbWUYAyABKAlSBG5hbWU=');

@$core.Deprecated('Use timetablesDeleteDescriptor instead')
const TimetablesDelete$json = {
  '1': 'TimetablesDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `TimetablesDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List timetablesDeleteDescriptor =
    $convert.base64Decode('ChBUaW1ldGFibGVzRGVsZXRlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use slotsAddDescriptor instead')
const SlotsAdd$json = {
  '1': 'SlotsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'timetable', '3': 2, '4': 1, '5': 12, '10': 'timetable'},
    {'1': 'day', '3': 3, '4': 1, '5': 18, '10': 'day'},
    {'1': 'period', '3': 4, '4': 1, '5': 12, '10': 'period'},
    {'1': 'span', '3': 5, '4': 1, '5': 18, '10': 'span'},
    {'1': 'week', '3': 6, '4': 1, '5': 18, '10': 'week'},
    {'1': 'allocation', '3': 7, '4': 1, '5': 12, '10': 'allocation'},
    {'1': 'room', '3': 8, '4': 1, '5': 9, '9': 0, '10': 'room', '17': true},
  ],
  '8': [
    {'1': '_room'},
  ],
};

/// Descriptor for `SlotsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List slotsAddDescriptor = $convert.base64Decode(
    'CghTbG90c0FkZBIOCgJpZBgBIAEoDFICaWQSHAoJdGltZXRhYmxlGAIgASgMUgl0aW1ldGFibG'
    'USEAoDZGF5GAMgASgSUgNkYXkSFgoGcGVyaW9kGAQgASgMUgZwZXJpb2QSEgoEc3BhbhgFIAEo'
    'ElIEc3BhbhISCgR3ZWVrGAYgASgSUgR3ZWVrEh4KCmFsbG9jYXRpb24YByABKAxSCmFsbG9jYX'
    'Rpb24SFwoEcm9vbRgIIAEoCUgAUgRyb29tiAEBQgcKBV9yb29t');

@$core.Deprecated('Use slotsMoveDescriptor instead')
const SlotsMove$json = {
  '1': 'SlotsMove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'period', '3': 3, '4': 1, '5': 12, '10': 'period'},
    {'1': 'span', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'span', '17': true},
    {'1': 'week', '3': 5, '4': 1, '5': 18, '9': 1, '10': 'week', '17': true},
    {'1': 'room', '3': 6, '4': 1, '5': 9, '9': 2, '10': 'room', '17': true},
  ],
  '8': [
    {'1': '_span'},
    {'1': '_week'},
    {'1': '_room'},
  ],
};

/// Descriptor for `SlotsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List slotsMoveDescriptor = $convert.base64Decode(
    'CglTbG90c01vdmUSDgoCaWQYASABKAxSAmlkEhAKA2RheRgCIAEoElIDZGF5EhYKBnBlcmlvZB'
    'gDIAEoDFIGcGVyaW9kEhcKBHNwYW4YBCABKBJIAFIEc3BhbogBARIXCgR3ZWVrGAUgASgSSAFS'
    'BHdlZWuIAQESFwoEcm9vbRgGIAEoCUgCUgRyb29tiAEBQgcKBV9zcGFuQgcKBV93ZWVrQgcKBV'
    '9yb29t');

@$core.Deprecated('Use slotsRemoveDescriptor instead')
const SlotsRemove$json = {
  '1': 'SlotsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SlotsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List slotsRemoveDescriptor =
    $convert.base64Decode('CgtTbG90c1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use registersTakeDescriptor instead')
const RegistersTake$json = {
  '1': 'RegistersTake',
  '2': [
    {'1': 'stream', '3': 1, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'absent',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.RegistersTake.AbsentItem',
      '10': 'absent'
    },
  ],
  '3': [RegistersTake_AbsentItem$json],
};

@$core.Deprecated('Use registersTakeDescriptor instead')
const RegistersTake_AbsentItem$json = {
  '1': 'AbsentItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'status', '3': 2, '4': 1, '5': 18, '10': 'status'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `RegistersTake`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registersTakeDescriptor = $convert.base64Decode(
    'Cg1SZWdpc3RlcnNUYWtlEhYKBnN0cmVhbRgBIAEoDFIGc3RyZWFtEhAKA2RheRgCIAEoElIDZG'
    'F5EkIKBmFic2VudBgDIAMoCzIqLmVkdXhhbC5zY2hvb2wudjEuUmVnaXN0ZXJzVGFrZS5BYnNl'
    'bnRJdGVtUgZhYnNlbnQaZgoKQWJzZW50SXRlbRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50Eh'
    'YKBnN0YXR1cxgCIAEoElIGc3RhdHVzEhsKBnJlYXNvbhgDIAEoCUgAUgZyZWFzb26IAQFCCQoH'
    'X3JlYXNvbg==');

@$core.Deprecated('Use registersReopenDescriptor instead')
const RegistersReopen$json = {
  '1': 'RegistersReopen',
  '2': [
    {'1': 'stream', '3': 1, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
  ],
};

/// Descriptor for `RegistersReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List registersReopenDescriptor = $convert.base64Decode(
    'Cg9SZWdpc3RlcnNSZW9wZW4SFgoGc3RyZWFtGAEgASgMUgZzdHJlYW0SEAoDZGF5GAIgASgSUg'
    'NkYXk=');

@$core.Deprecated('Use attendanceMarkDescriptor instead')
const AttendanceMark$json = {
  '1': 'AttendanceMark',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'status', '3': 3, '4': 1, '5': 18, '10': 'status'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `AttendanceMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List attendanceMarkDescriptor = $convert.base64Decode(
    'Cg5BdHRlbmRhbmNlTWFyaxIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhAKA2RheRgCIAEoEl'
    'IDZGF5EhYKBnN0YXR1cxgDIAEoElIGc3RhdHVzEhsKBnJlYXNvbhgEIAEoCUgAUgZyZWFzb26I'
    'AQFCCQoHX3JlYXNvbg==');

@$core.Deprecated('Use attendanceExcuseDescriptor instead')
const AttendanceExcuse$json = {
  '1': 'AttendanceExcuse',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'status', '3': 3, '4': 1, '5': 18, '10': 'status'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `AttendanceExcuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List attendanceExcuseDescriptor = $convert.base64Decode(
    'ChBBdHRlbmRhbmNlRXhjdXNlEhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSEAoDZGF5GAIgAS'
    'gSUgNkYXkSFgoGc3RhdHVzGAMgASgSUgZzdGF0dXMSGwoGcmVhc29uGAQgASgJSABSBnJlYXNv'
    'bogBAUIJCgdfcmVhc29u');

@$core.Deprecated('Use attendanceReasonDescriptor instead')
const AttendanceReason$json = {
  '1': 'AttendanceReason',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `AttendanceReason`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List attendanceReasonDescriptor = $convert.base64Decode(
    'ChBBdHRlbmRhbmNlUmVhc29uEhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSEAoDZGF5GAIgAS'
    'gSUgNkYXkSFgoGcmVhc29uGAMgASgJUgZyZWFzb24=');

@$core.Deprecated('Use attendanceClearDescriptor instead')
const AttendanceClear$json = {
  '1': 'AttendanceClear',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
  ],
};

/// Descriptor for `AttendanceClear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List attendanceClearDescriptor = $convert.base64Decode(
    'Cg9BdHRlbmRhbmNlQ2xlYXISGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIQCgNkYXkYAiABKB'
    'JSA2RheQ==');

@$core.Deprecated('Use assessmentsCreateDescriptor instead')
const AssessmentsCreate$json = {
  '1': 'AssessmentsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'allocation', '3': 2, '4': 1, '5': 12, '10': 'allocation'},
    {'1': 'item', '3': 3, '4': 1, '5': 12, '10': 'item'},
    {'1': 'kind', '3': 4, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'title', '3': 5, '4': 1, '5': 9, '10': 'title'},
    {'1': 'marks', '3': 6, '4': 1, '5': 18, '10': 'marks'},
    {'1': 'due', '3': 7, '4': 1, '5': 18, '9': 0, '10': 'due', '17': true},
  ],
  '8': [
    {'1': '_due'},
  ],
};

/// Descriptor for `AssessmentsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assessmentsCreateDescriptor = $convert.base64Decode(
    'ChFBc3Nlc3NtZW50c0NyZWF0ZRIOCgJpZBgBIAEoDFICaWQSHgoKYWxsb2NhdGlvbhgCIAEoDF'
    'IKYWxsb2NhdGlvbhISCgRpdGVtGAMgASgMUgRpdGVtEhIKBGtpbmQYBCABKBJSBGtpbmQSFAoF'
    'dGl0bGUYBSABKAlSBXRpdGxlEhQKBW1hcmtzGAYgASgSUgVtYXJrcxIVCgNkdWUYByABKBJIAF'
    'IDZHVliAEBQgYKBF9kdWU=');

@$core.Deprecated('Use assessmentsEditDescriptor instead')
const AssessmentsEdit$json = {
  '1': 'AssessmentsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'marks', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'marks', '17': true},
    {'1': 'due', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'due', '17': true},
    {'1': 'clear', '3': 5, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_marks'},
    {'1': '_due'},
  ],
};

/// Descriptor for `AssessmentsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assessmentsEditDescriptor = $convert.base64Decode(
    'Cg9Bc3Nlc3NtZW50c0VkaXQSDgoCaWQYASABKAxSAmlkEhkKBXRpdGxlGAIgASgJSABSBXRpdG'
    'xliAEBEhkKBW1hcmtzGAMgASgSSAFSBW1hcmtziAEBEhUKA2R1ZRgEIAEoEkgCUgNkdWWIAQES'
    'FAoFY2xlYXIYBSADKBJSBWNsZWFyQggKBl90aXRsZUIICgZfbWFya3NCBgoEX2R1ZQ==');

@$core.Deprecated('Use assessmentsQuestionsDescriptor instead')
const AssessmentsQuestions$json = {
  '1': 'AssessmentsQuestions',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'content', '3': 2, '4': 1, '5': 12, '10': 'content'},
  ],
};

/// Descriptor for `AssessmentsQuestions`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assessmentsQuestionsDescriptor = $convert.base64Decode(
    'ChRBc3Nlc3NtZW50c1F1ZXN0aW9ucxIOCgJpZBgBIAEoDFICaWQSGAoHY29udGVudBgCIAEoDF'
    'IHY29udGVudA==');

@$core.Deprecated('Use assessmentsDeleteDescriptor instead')
const AssessmentsDelete$json = {
  '1': 'AssessmentsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AssessmentsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assessmentsDeleteDescriptor =
    $convert.base64Decode('ChFBc3Nlc3NtZW50c0RlbGV0ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use homeworksSetDescriptor instead')
const HomeworksSet$json = {
  '1': 'HomeworksSet',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'allocation', '3': 2, '4': 1, '5': 12, '10': 'allocation'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
    {'1': 'marks', '3': 4, '4': 1, '5': 18, '10': 'marks'},
    {'1': 'due', '3': 5, '4': 1, '5': 18, '9': 0, '10': 'due', '17': true},
    {
      '1': 'items',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.HomeworksSet.ItemsItem',
      '10': 'items'
    },
  ],
  '3': [HomeworksSet_ItemsItem$json],
  '8': [
    {'1': '_due'},
  ],
};

@$core.Deprecated('Use homeworksSetDescriptor instead')
const HomeworksSet_ItemsItem$json = {
  '1': 'ItemsItem',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `HomeworksSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List homeworksSetDescriptor = $convert.base64Decode(
    'CgxIb21ld29ya3NTZXQSDgoCaWQYASABKAxSAmlkEh4KCmFsbG9jYXRpb24YAiABKAxSCmFsbG'
    '9jYXRpb24SFAoFdGl0bGUYAyABKAlSBXRpdGxlEhQKBW1hcmtzGAQgASgSUgVtYXJrcxIVCgNk'
    'dWUYBSABKBJIAFIDZHVliAEBEj4KBWl0ZW1zGAYgAygLMiguZWR1eGFsLnNjaG9vbC52MS5Ib2'
    '1ld29ya3NTZXQuSXRlbXNJdGVtUgVpdGVtcxozCglJdGVtc0l0ZW0SEgoEaXRlbRgBIAEoDFIE'
    'aXRlbRISCgRraW5kGAIgASgSUgRraW5kQgYKBF9kdWU=');

@$core.Deprecated('Use homeworksEditDescriptor instead')
const HomeworksEdit$json = {
  '1': 'HomeworksEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'marks', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'marks', '17': true},
    {'1': 'due', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'due', '17': true},
    {
      '1': 'content',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'content',
      '17': true
    },
    {'1': 'clear', '3': 6, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_marks'},
    {'1': '_due'},
    {'1': '_content'},
  ],
};

/// Descriptor for `HomeworksEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List homeworksEditDescriptor = $convert.base64Decode(
    'Cg1Ib21ld29ya3NFZGl0Eg4KAmlkGAEgASgMUgJpZBIZCgV0aXRsZRgCIAEoCUgAUgV0aXRsZY'
    'gBARIZCgVtYXJrcxgDIAEoEkgBUgVtYXJrc4gBARIVCgNkdWUYBCABKBJIAlIDZHVliAEBEh0K'
    'B2NvbnRlbnQYBSABKAxIA1IHY29udGVudIgBARIUCgVjbGVhchgGIAMoElIFY2xlYXJCCAoGX3'
    'RpdGxlQggKBl9tYXJrc0IGCgRfZHVlQgoKCF9jb250ZW50');

@$core.Deprecated('Use homeworksDeleteDescriptor instead')
const HomeworksDelete$json = {
  '1': 'HomeworksDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `HomeworksDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List homeworksDeleteDescriptor =
    $convert.base64Decode('Cg9Ib21ld29ya3NEZWxldGUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use examsCreateDescriptor instead')
const ExamsCreate$json = {
  '1': 'ExamsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'term', '3': 3, '4': 1, '5': 12, '10': 'term'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 5, '4': 1, '5': 18, '10': 'ends'},
  ],
};

/// Descriptor for `ExamsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examsCreateDescriptor = $convert.base64Decode(
    'CgtFeGFtc0NyZWF0ZRIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRISCgR0ZX'
    'JtGAMgASgMUgR0ZXJtEhYKBnN0YXJ0cxgEIAEoElIGc3RhcnRzEhIKBGVuZHMYBSABKBJSBGVu'
    'ZHM=');

@$core.Deprecated('Use examsEditDescriptor instead')
const ExamsEdit$json = {
  '1': 'ExamsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'starts',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'starts',
      '17': true
    },
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'ends', '17': true},
    {'1': 'clear', '3': 5, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_starts'},
    {'1': '_ends'},
  ],
};

/// Descriptor for `ExamsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examsEditDescriptor = $convert.base64Decode(
    'CglFeGFtc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBARIbCg'
    'ZzdGFydHMYAyABKBJIAVIGc3RhcnRziAEBEhcKBGVuZHMYBCABKBJIAlIEZW5kc4gBARIUCgVj'
    'bGVhchgFIAMoElIFY2xlYXJCBwoFX25hbWVCCQoHX3N0YXJ0c0IHCgVfZW5kcw==');

@$core.Deprecated('Use examsScheduleDescriptor instead')
const ExamsSchedule$json = {
  '1': 'ExamsSchedule',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ExamsSchedule`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examsScheduleDescriptor =
    $convert.base64Decode('Cg1FeGFtc1NjaGVkdWxlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use examsMarkDescriptor instead')
const ExamsMark$json = {
  '1': 'ExamsMark',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ExamsMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examsMarkDescriptor =
    $convert.base64Decode('CglFeGFtc01hcmsSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use examsPublishDescriptor instead')
const ExamsPublish$json = {
  '1': 'ExamsPublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ExamsPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examsPublishDescriptor =
    $convert.base64Decode('CgxFeGFtc1B1Ymxpc2gSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use examsDeleteDescriptor instead')
const ExamsDelete$json = {
  '1': 'ExamsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ExamsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examsDeleteDescriptor =
    $convert.base64Decode('CgtFeGFtc0RlbGV0ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use papersAddDescriptor instead')
const PapersAdd$json = {
  '1': 'PapersAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'exam', '3': 2, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'grade', '3': 3, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'subject', '3': 4, '4': 1, '5': 12, '10': 'subject'},
    {
      '1': 'format',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'format',
      '17': true
    },
    {'1': 'marks', '3': 6, '4': 1, '5': 18, '10': 'marks'},
    {'1': 'date', '3': 7, '4': 1, '5': 18, '9': 1, '10': 'date', '17': true},
  ],
  '8': [
    {'1': '_format'},
    {'1': '_date'},
  ],
};

/// Descriptor for `PapersAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List papersAddDescriptor = $convert.base64Decode(
    'CglQYXBlcnNBZGQSDgoCaWQYASABKAxSAmlkEhIKBGV4YW0YAiABKAxSBGV4YW0SFAoFZ3JhZG'
    'UYAyABKAxSBWdyYWRlEhgKB3N1YmplY3QYBCABKAxSB3N1YmplY3QSGwoGZm9ybWF0GAUgASgM'
    'SABSBmZvcm1hdIgBARIUCgVtYXJrcxgGIAEoElIFbWFya3MSFwoEZGF0ZRgHIAEoEkgBUgRkYX'
    'RliAEBQgkKB19mb3JtYXRCBwoFX2RhdGU=');

@$core.Deprecated('Use papersEditDescriptor instead')
const PapersEdit$json = {
  '1': 'PapersEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'marks', '3': 2, '4': 1, '5': 18, '9': 0, '10': 'marks', '17': true},
    {'1': 'date', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'date', '17': true},
    {'1': 'clear', '3': 4, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_marks'},
    {'1': '_date'},
  ],
};

/// Descriptor for `PapersEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List papersEditDescriptor = $convert.base64Decode(
    'CgpQYXBlcnNFZGl0Eg4KAmlkGAEgASgMUgJpZBIZCgVtYXJrcxgCIAEoEkgAUgVtYXJrc4gBAR'
    'IXCgRkYXRlGAMgASgSSAFSBGRhdGWIAQESFAoFY2xlYXIYBCADKBJSBWNsZWFyQggKBl9tYXJr'
    'c0IHCgVfZGF0ZQ==');

@$core.Deprecated('Use papersContentDescriptor instead')
const PapersContent$json = {
  '1': 'PapersContent',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'content', '3': 2, '4': 1, '5': 12, '10': 'content'},
  ],
};

/// Descriptor for `PapersContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List papersContentDescriptor = $convert.base64Decode(
    'Cg1QYXBlcnNDb250ZW50Eg4KAmlkGAEgASgMUgJpZBIYCgdjb250ZW50GAIgASgMUgdjb250ZW'
    '50');

@$core.Deprecated('Use papersRemoveDescriptor instead')
const PapersRemove$json = {
  '1': 'PapersRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PapersRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List papersRemoveDescriptor =
    $convert.base64Decode('CgxQYXBlcnNSZW1vdmUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use resultsScanDescriptor instead')
const ResultsScan$json = {
  '1': 'ResultsScan',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'scan', '3': 3, '4': 1, '5': 12, '10': 'scan'},
  ],
};

/// Descriptor for `ResultsScan`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsScanDescriptor = $convert.base64Decode(
    'CgtSZXN1bHRzU2NhbhIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhIKBGl0ZW0YAiABKAxSBG'
    'l0ZW0SEgoEc2NhbhgDIAEoDFIEc2Nhbg==');

@$core.Deprecated('Use resultsScoreDescriptor instead')
const ResultsScore$json = {
  '1': 'ResultsScore',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'score', '3': 3, '4': 1, '5': 18, '10': 'score'},
  ],
};

/// Descriptor for `ResultsScore`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsScoreDescriptor = $convert.base64Decode(
    'CgxSZXN1bHRzU2NvcmUSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBISCgRpdGVtGAIgASgMUg'
    'RpdGVtEhQKBXNjb3JlGAMgASgSUgVzY29yZQ==');

@$core.Deprecated('Use resultsOverrideDescriptor instead')
const ResultsOverride$json = {
  '1': 'ResultsOverride',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'score', '3': 3, '4': 1, '5': 18, '10': 'score'},
  ],
};

/// Descriptor for `ResultsOverride`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsOverrideDescriptor = $convert.base64Decode(
    'Cg9SZXN1bHRzT3ZlcnJpZGUSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBISCgRpdGVtGAIgAS'
    'gMUgRpdGVtEhQKBXNjb3JlGAMgASgSUgVzY29yZQ==');

@$core.Deprecated('Use resultsReviewDescriptor instead')
const ResultsReview$json = {
  '1': 'ResultsReview',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
  ],
};

/// Descriptor for `ResultsReview`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsReviewDescriptor = $convert.base64Decode(
    'Cg1SZXN1bHRzUmV2aWV3EhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSEgoEaXRlbRgCIAEoDF'
    'IEaXRlbQ==');

@$core.Deprecated('Use resultsReleaseDescriptor instead')
const ResultsRelease$json = {
  '1': 'ResultsRelease',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'students', '3': 2, '4': 3, '5': 12, '10': 'students'},
  ],
};

/// Descriptor for `ResultsRelease`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsReleaseDescriptor = $convert.base64Decode(
    'Cg5SZXN1bHRzUmVsZWFzZRISCgRpdGVtGAEgASgMUgRpdGVtEhoKCHN0dWRlbnRzGAIgAygMUg'
    'hzdHVkZW50cw==');

@$core.Deprecated('Use resultsPlaceDescriptor instead')
const ResultsPlace$json = {
  '1': 'ResultsPlace',
  '2': [
    {'1': 'sheet', '3': 1, '4': 1, '5': 12, '10': 'sheet'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'page', '3': 3, '4': 1, '5': 18, '10': 'page'},
  ],
};

/// Descriptor for `ResultsPlace`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsPlaceDescriptor = $convert.base64Decode(
    'CgxSZXN1bHRzUGxhY2USFAoFc2hlZXQYASABKAxSBXNoZWV0EhgKB3N0dWRlbnQYAiABKAxSB3'
    'N0dWRlbnQSEgoEcGFnZRgDIAEoElIEcGFnZQ==');

@$core.Deprecated('Use resultsDiscardDescriptor instead')
const ResultsDiscard$json = {
  '1': 'ResultsDiscard',
  '2': [
    {'1': 'sheet', '3': 1, '4': 1, '5': 12, '10': 'sheet'},
  ],
};

/// Descriptor for `ResultsDiscard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsDiscardDescriptor = $convert
    .base64Decode('Cg5SZXN1bHRzRGlzY2FyZBIUCgVzaGVldBgBIAEoDFIFc2hlZXQ=');

@$core.Deprecated('Use resultsRemarkDescriptor instead')
const ResultsRemark$json = {
  '1': 'ResultsRemark',
  '2': [
    {'1': 'sheet', '3': 1, '4': 1, '5': 12, '10': 'sheet'},
  ],
};

/// Descriptor for `ResultsRemark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsRemarkDescriptor = $convert
    .base64Decode('Cg1SZXN1bHRzUmVtYXJrEhQKBXNoZWV0GAEgASgMUgVzaGVldA==');

@$core.Deprecated('Use answersMarkDescriptor instead')
const AnswersMark$json = {
  '1': 'AnswersMark',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'question', '3': 3, '4': 1, '5': 12, '10': 'question'},
    {'1': 'score', '3': 4, '4': 1, '5': 18, '10': 'score'},
    {'1': 'marks', '3': 5, '4': 1, '5': 18, '10': 'marks'},
  ],
};

/// Descriptor for `AnswersMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List answersMarkDescriptor = $convert.base64Decode(
    'CgtBbnN3ZXJzTWFyaxIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhIKBGl0ZW0YAiABKAxSBG'
    'l0ZW0SGgoIcXVlc3Rpb24YAyABKAxSCHF1ZXN0aW9uEhQKBXNjb3JlGAQgASgSUgVzY29yZRIU'
    'CgVtYXJrcxgFIAEoElIFbWFya3M=');

@$core.Deprecated('Use answersFeedbackDescriptor instead')
const AnswersFeedback$json = {
  '1': 'AnswersFeedback',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'question', '3': 3, '4': 1, '5': 12, '10': 'question'},
    {'1': 'feedback', '3': 4, '4': 1, '5': 9, '10': 'feedback'},
  ],
};

/// Descriptor for `AnswersFeedback`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List answersFeedbackDescriptor = $convert.base64Decode(
    'Cg9BbnN3ZXJzRmVlZGJhY2sSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBISCgRpdGVtGAIgAS'
    'gMUgRpdGVtEhoKCHF1ZXN0aW9uGAMgASgMUghxdWVzdGlvbhIaCghmZWVkYmFjaxgEIAEoCVII'
    'ZmVlZGJhY2s=');

@$core.Deprecated('Use reportsCommentDescriptor instead')
const ReportsComment$json = {
  '1': 'ReportsComment',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'comment', '3': 2, '4': 1, '5': 9, '10': 'comment'},
  ],
};

/// Descriptor for `ReportsComment`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportsCommentDescriptor = $convert.base64Decode(
    'Cg5SZXBvcnRzQ29tbWVudBIOCgJpZBgBIAEoDFICaWQSGAoHY29tbWVudBgCIAEoCVIHY29tbW'
    'VudA==');

@$core.Deprecated('Use reportsRemarkDescriptor instead')
const ReportsRemark$json = {
  '1': 'ReportsRemark',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'remark', '3': 2, '4': 1, '5': 9, '10': 'remark'},
  ],
};

/// Descriptor for `ReportsRemark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportsRemarkDescriptor = $convert.base64Decode(
    'Cg1SZXBvcnRzUmVtYXJrEg4KAmlkGAEgASgMUgJpZBIWCgZyZW1hcmsYAiABKAlSBnJlbWFyaw'
    '==');

@$core.Deprecated('Use reportsPublishDescriptor instead')
const ReportsPublish$json = {
  '1': 'ReportsPublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ReportsPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportsPublishDescriptor =
    $convert.base64Decode('Cg5SZXBvcnRzUHVibGlzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use reportsUnpublishDescriptor instead')
const ReportsUnpublish$json = {
  '1': 'ReportsUnpublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ReportsUnpublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportsUnpublishDescriptor =
    $convert.base64Decode('ChBSZXBvcnRzVW5wdWJsaXNoEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use reportsPublishAllDescriptor instead')
const ReportsPublishAll$json = {
  '1': 'ReportsPublishAll',
  '2': [
    {'1': 'term', '3': 1, '4': 1, '5': 12, '10': 'term'},
    {'1': 'exam', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'exam', '17': true},
    {'1': 'stream', '3': 3, '4': 1, '5': 12, '10': 'stream'},
  ],
  '8': [
    {'1': '_exam'},
  ],
};

/// Descriptor for `ReportsPublishAll`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportsPublishAllDescriptor = $convert.base64Decode(
    'ChFSZXBvcnRzUHVibGlzaEFsbBISCgR0ZXJtGAEgASgMUgR0ZXJtEhcKBGV4YW0YAiABKAxIAF'
    'IEZXhhbYgBARIWCgZzdHJlYW0YAyABKAxSBnN0cmVhbUIHCgVfZXhhbQ==');

@$core.Deprecated('Use linesCommentDescriptor instead')
const LinesComment$json = {
  '1': 'LinesComment',
  '2': [
    {'1': 'report', '3': 1, '4': 1, '5': 12, '10': 'report'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'comment', '3': 3, '4': 1, '5': 9, '10': 'comment'},
  ],
};

/// Descriptor for `LinesComment`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List linesCommentDescriptor = $convert.base64Decode(
    'CgxMaW5lc0NvbW1lbnQSFgoGcmVwb3J0GAEgASgMUgZyZXBvcnQSGAoHc3ViamVjdBgCIAEoDF'
    'IHc3ViamVjdBIYCgdjb21tZW50GAMgASgJUgdjb21tZW50');

@$core.Deprecated('Use structuresCreateDescriptor instead')
const StructuresCreate$json = {
  '1': 'StructuresCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'term', '3': 3, '4': 1, '5': 12, '10': 'term'},
    {'1': 'scope', '3': 4, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'object',
      '17': true
    },
    {'1': 'due', '3': 6, '4': 1, '5': 18, '10': 'due'},
  ],
  '8': [
    {'1': '_object'},
  ],
};

/// Descriptor for `StructuresCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresCreateDescriptor = $convert.base64Decode(
    'ChBTdHJ1Y3R1cmVzQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEh'
    'IKBHRlcm0YAyABKAxSBHRlcm0SFAoFc2NvcGUYBCABKBJSBXNjb3BlEhsKBm9iamVjdBgFIAEo'
    'DEgAUgZvYmplY3SIAQESEAoDZHVlGAYgASgSUgNkdWVCCQoHX29iamVjdA==');

@$core.Deprecated('Use structuresEditDescriptor instead')
const StructuresEdit$json = {
  '1': 'StructuresEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'due', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'due', '17': true},
    {'1': 'clear', '3': 4, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_due'},
  ],
};

/// Descriptor for `StructuresEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresEditDescriptor = $convert.base64Decode(
    'Cg5TdHJ1Y3R1cmVzRWRpdBIOCgJpZBgBIAEoDFICaWQSFwoEbmFtZRgCIAEoCUgAUgRuYW1liA'
    'EBEhUKA2R1ZRgDIAEoEkgBUgNkdWWIAQESFAoFY2xlYXIYBCADKBJSBWNsZWFyQgcKBV9uYW1l'
    'QgYKBF9kdWU=');

@$core.Deprecated('Use structuresPublishDescriptor instead')
const StructuresPublish$json = {
  '1': 'StructuresPublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StructuresPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresPublishDescriptor =
    $convert.base64Decode('ChFTdHJ1Y3R1cmVzUHVibGlzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use structuresCloseDescriptor instead')
const StructuresClose$json = {
  '1': 'StructuresClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StructuresClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresCloseDescriptor =
    $convert.base64Decode('Cg9TdHJ1Y3R1cmVzQ2xvc2USDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use structuresCopyDescriptor instead')
const StructuresCopy$json = {
  '1': 'StructuresCopy',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'source', '3': 2, '4': 1, '5': 12, '10': 'source'},
    {'1': 'term', '3': 3, '4': 1, '5': 12, '10': 'term'},
    {'1': 'due', '3': 4, '4': 1, '5': 18, '10': 'due'},
    {'1': 'fees', '3': 5, '4': 3, '5': 12, '10': 'fees'},
  ],
};

/// Descriptor for `StructuresCopy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresCopyDescriptor = $convert.base64Decode(
    'Cg5TdHJ1Y3R1cmVzQ29weRIOCgJpZBgBIAEoDFICaWQSFgoGc291cmNlGAIgASgMUgZzb3VyY2'
    'USEgoEdGVybRgDIAEoDFIEdGVybRIQCgNkdWUYBCABKBJSA2R1ZRISCgRmZWVzGAUgAygMUgRm'
    'ZWVz');

@$core.Deprecated('Use structuresRefreshDescriptor instead')
const StructuresRefresh$json = {
  '1': 'StructuresRefresh',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StructuresRefresh`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresRefreshDescriptor =
    $convert.base64Decode('ChFTdHJ1Y3R1cmVzUmVmcmVzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use structuresPlanDescriptor instead')
const StructuresPlan$json = {
  '1': 'StructuresPlan',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'term', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'term', '17': true},
    {'1': 'year', '3': 5, '4': 1, '5': 18, '9': 1, '10': 'year', '17': true},
    {'1': 'scope', '3': 6, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 7,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'object',
      '17': true
    },
    {'1': 'due', '3': 8, '4': 1, '5': 18, '10': 'due'},
  ],
  '8': [
    {'1': '_term'},
    {'1': '_year'},
    {'1': '_object'},
  ],
};

/// Descriptor for `StructuresPlan`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresPlanDescriptor = $convert.base64Decode(
    'Cg5TdHJ1Y3R1cmVzUGxhbhIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRISCg'
    'RraW5kGAMgASgSUgRraW5kEhcKBHRlcm0YBCABKAxIAFIEdGVybYgBARIXCgR5ZWFyGAUgASgS'
    'SAFSBHllYXKIAQESFAoFc2NvcGUYBiABKBJSBXNjb3BlEhsKBm9iamVjdBgHIAEoDEgCUgZvYm'
    'plY3SIAQESEAoDZHVlGAggASgSUgNkdWVCBwoFX3Rlcm1CBwoFX3llYXJCCQoHX29iamVjdA==');

@$core.Deprecated('Use structuresAssignDescriptor instead')
const StructuresAssign$json = {
  '1': 'StructuresAssign',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'term', '3': 2, '4': 1, '5': 12, '10': 'term'},
  ],
};

/// Descriptor for `StructuresAssign`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresAssignDescriptor = $convert.base64Decode(
    'ChBTdHJ1Y3R1cmVzQXNzaWduEg4KAmlkGAEgASgMUgJpZBISCgR0ZXJtGAIgASgMUgR0ZXJt');

@$core.Deprecated('Use feesAddDescriptor instead')
const FeesAdd$json = {
  '1': 'FeesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'structure', '3': 2, '4': 1, '5': 12, '10': 'structure'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'optional', '3': 5, '4': 1, '5': 8, '10': 'optional'},
    {'1': 'position', '3': 6, '4': 1, '5': 18, '10': 'position'},
  ],
};

/// Descriptor for `FeesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List feesAddDescriptor = $convert.base64Decode(
    'CgdGZWVzQWRkEg4KAmlkGAEgASgMUgJpZBIcCglzdHJ1Y3R1cmUYAiABKAxSCXN0cnVjdHVyZR'
    'ISCgRuYW1lGAMgASgJUgRuYW1lEhYKBmFtb3VudBgEIAEoElIGYW1vdW50EhoKCG9wdGlvbmFs'
    'GAUgASgIUghvcHRpb25hbBIaCghwb3NpdGlvbhgGIAEoElIIcG9zaXRpb24=');

@$core.Deprecated('Use feesEditDescriptor instead')
const FeesEdit$json = {
  '1': 'FeesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'amount',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'amount',
      '17': true
    },
    {
      '1': 'optional',
      '3': 4,
      '4': 1,
      '5': 8,
      '9': 2,
      '10': 'optional',
      '17': true
    },
    {
      '1': 'position',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'position',
      '17': true
    },
    {'1': 'clear', '3': 6, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_amount'},
    {'1': '_optional'},
    {'1': '_position'},
  ],
};

/// Descriptor for `FeesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List feesEditDescriptor = $convert.base64Decode(
    'CghGZWVzRWRpdBIOCgJpZBgBIAEoDFICaWQSFwoEbmFtZRgCIAEoCUgAUgRuYW1liAEBEhsKBm'
    'Ftb3VudBgDIAEoEkgBUgZhbW91bnSIAQESHwoIb3B0aW9uYWwYBCABKAhIAlIIb3B0aW9uYWyI'
    'AQESHwoIcG9zaXRpb24YBSABKBJIA1IIcG9zaXRpb26IAQESFAoFY2xlYXIYBiADKBJSBWNsZW'
    'FyQgcKBV9uYW1lQgkKB19hbW91bnRCCwoJX29wdGlvbmFsQgsKCV9wb3NpdGlvbg==');

@$core.Deprecated('Use feesRemoveDescriptor instead')
const FeesRemove$json = {
  '1': 'FeesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `FeesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List feesRemoveDescriptor =
    $convert.base64Decode('CgpGZWVzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use choicesInDescriptor instead')
const ChoicesIn$json = {
  '1': 'ChoicesIn',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'fee', '3': 2, '4': 1, '5': 12, '10': 'fee'},
  ],
};

/// Descriptor for `ChoicesIn`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List choicesInDescriptor = $convert.base64Decode(
    'CglDaG9pY2VzSW4SGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIQCgNmZWUYAiABKAxSA2ZlZQ'
    '==');

@$core.Deprecated('Use choicesOutDescriptor instead')
const ChoicesOut$json = {
  '1': 'ChoicesOut',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'fee', '3': 2, '4': 1, '5': 12, '10': 'fee'},
  ],
};

/// Descriptor for `ChoicesOut`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List choicesOutDescriptor = $convert.base64Decode(
    'CgpDaG9pY2VzT3V0EhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSEAoDZmVlGAIgASgMUgNmZW'
    'U=');

@$core.Deprecated('Use invoicesChargeDescriptor instead')
const InvoicesCharge$json = {
  '1': 'InvoicesCharge',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'due', '3': 5, '4': 1, '5': 18, '10': 'due'},
  ],
};

/// Descriptor for `InvoicesCharge`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invoicesChargeDescriptor = $convert.base64Decode(
    'Cg5JbnZvaWNlc0NoYXJnZRIOCgJpZBgBIAEoDFICaWQSGAoHc3R1ZGVudBgCIAEoDFIHc3R1ZG'
    'VudBISCgRuYW1lGAMgASgJUgRuYW1lEhYKBmFtb3VudBgEIAEoElIGYW1vdW50EhAKA2R1ZRgF'
    'IAEoElIDZHVl');

@$core.Deprecated('Use invoicesCancelDescriptor instead')
const InvoicesCancel$json = {
  '1': 'InvoicesCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `InvoicesCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invoicesCancelDescriptor =
    $convert.base64Decode('Cg5JbnZvaWNlc0NhbmNlbBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use invoicesSendDescriptor instead')
const InvoicesSend$json = {
  '1': 'InvoicesSend',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `InvoicesSend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invoicesSendDescriptor =
    $convert.base64Decode('CgxJbnZvaWNlc1NlbmQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use waiversCreateDescriptor instead')
const WaiversCreate$json = {
  '1': 'WaiversCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {
      '1': 'percent',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'percent',
      '17': true
    },
    {
      '1': 'amount',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'amount',
      '17': true
    },
    {'1': 'line', '3': 6, '4': 1, '5': 9, '9': 2, '10': 'line', '17': true},
    {
      '1': 'sponsor',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'sponsor',
      '17': true
    },
    {'1': 'starts', '3': 8, '4': 1, '5': 12, '10': 'starts'},
    {'1': 'ends', '3': 9, '4': 1, '5': 12, '9': 4, '10': 'ends', '17': true},
    {'1': 'reason', '3': 10, '4': 1, '5': 9, '10': 'reason'},
  ],
  '8': [
    {'1': '_percent'},
    {'1': '_amount'},
    {'1': '_line'},
    {'1': '_sponsor'},
    {'1': '_ends'},
  ],
};

/// Descriptor for `WaiversCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversCreateDescriptor = $convert.base64Decode(
    'Cg1XYWl2ZXJzQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBIYCgdzdHVkZW50GAIgASgMUgdzdHVkZW'
    '50EhIKBGtpbmQYAyABKBJSBGtpbmQSHQoHcGVyY2VudBgEIAEoEkgAUgdwZXJjZW50iAEBEhsK'
    'BmFtb3VudBgFIAEoEkgBUgZhbW91bnSIAQESFwoEbGluZRgGIAEoCUgCUgRsaW5liAEBEh0KB3'
    'Nwb25zb3IYByABKAlIA1IHc3BvbnNvcogBARIWCgZzdGFydHMYCCABKAxSBnN0YXJ0cxIXCgRl'
    'bmRzGAkgASgMSARSBGVuZHOIAQESFgoGcmVhc29uGAogASgJUgZyZWFzb25CCgoIX3BlcmNlbn'
    'RCCQoHX2Ftb3VudEIHCgVfbGluZUIKCghfc3BvbnNvckIHCgVfZW5kcw==');

@$core.Deprecated('Use waiversApproveDescriptor instead')
const WaiversApprove$json = {
  '1': 'WaiversApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `WaiversApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversApproveDescriptor =
    $convert.base64Decode('Cg5XYWl2ZXJzQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use waiversEndDescriptor instead')
const WaiversEnd$json = {
  '1': 'WaiversEnd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `WaiversEnd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversEndDescriptor =
    $convert.base64Decode('CgpXYWl2ZXJzRW5kEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use waiversDeleteDescriptor instead')
const WaiversDelete$json = {
  '1': 'WaiversDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `WaiversDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversDeleteDescriptor =
    $convert.base64Decode('Cg1XYWl2ZXJzRGVsZXRlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use paymentsCashDescriptor instead')
const PaymentsCash$json = {
  '1': 'PaymentsCash',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'payer', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'payer', '17': true},
    {'1': 'paid', '3': 5, '4': 1, '5': 18, '10': 'paid'},
    {
      '1': 'invoice',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'invoice',
      '17': true
    },
  ],
  '8': [
    {'1': '_payer'},
    {'1': '_invoice'},
  ],
};

/// Descriptor for `PaymentsCash`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsCashDescriptor = $convert.base64Decode(
    'CgxQYXltZW50c0Nhc2gSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbn'
    'QSFgoGYW1vdW50GAMgASgSUgZhbW91bnQSGQoFcGF5ZXIYBCABKAlIAFIFcGF5ZXKIAQESEgoE'
    'cGFpZBgFIAEoElIEcGFpZBIdCgdpbnZvaWNlGAYgASgMSAFSB2ludm9pY2WIAQFCCAoGX3BheW'
    'VyQgoKCF9pbnZvaWNl');

@$core.Deprecated('Use paymentsBankDescriptor instead')
const PaymentsBank$json = {
  '1': 'PaymentsBank',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'payer', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'payer', '17': true},
    {'1': 'paid', '3': 5, '4': 1, '5': 18, '10': 'paid'},
    {
      '1': 'invoice',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'invoice',
      '17': true
    },
    {'1': 'method', '3': 7, '4': 1, '5': 18, '10': 'method'},
    {'1': 'reference', '3': 8, '4': 1, '5': 9, '10': 'reference'},
  ],
  '8': [
    {'1': '_payer'},
    {'1': '_invoice'},
  ],
};

/// Descriptor for `PaymentsBank`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsBankDescriptor = $convert.base64Decode(
    'CgxQYXltZW50c0JhbmsSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbn'
    'QSFgoGYW1vdW50GAMgASgSUgZhbW91bnQSGQoFcGF5ZXIYBCABKAlIAFIFcGF5ZXKIAQESEgoE'
    'cGFpZBgFIAEoElIEcGFpZBIdCgdpbnZvaWNlGAYgASgMSAFSB2ludm9pY2WIAQESFgoGbWV0aG'
    '9kGAcgASgSUgZtZXRob2QSHAoJcmVmZXJlbmNlGAggASgJUglyZWZlcmVuY2VCCAoGX3BheWVy'
    'QgoKCF9pbnZvaWNl');

@$core.Deprecated('Use paymentsApplyDescriptor instead')
const PaymentsApply$json = {
  '1': 'PaymentsApply',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'invoice', '3': 2, '4': 1, '5': 12, '10': 'invoice'},
  ],
};

/// Descriptor for `PaymentsApply`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsApplyDescriptor = $convert.base64Decode(
    'Cg1QYXltZW50c0FwcGx5Eg4KAmlkGAEgASgMUgJpZBIYCgdpbnZvaWNlGAIgASgMUgdpbnZvaW'
    'Nl');

@$core.Deprecated('Use paymentsReverseDescriptor instead')
const PaymentsReverse$json = {
  '1': 'PaymentsReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PaymentsReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsReverseDescriptor =
    $convert.base64Decode('Cg9QYXltZW50c1JldmVyc2USDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use requestsPushDescriptor instead')
const RequestsPush$json = {
  '1': 'RequestsPush',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {
      '1': 'invoice',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'invoice',
      '17': true
    },
    {'1': 'phone', '3': 4, '4': 1, '5': 9, '10': 'phone'},
    {'1': 'amount', '3': 5, '4': 1, '5': 18, '10': 'amount'},
  ],
  '8': [
    {'1': '_invoice'},
  ],
};

/// Descriptor for `RequestsPush`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestsPushDescriptor = $convert.base64Decode(
    'CgxSZXF1ZXN0c1B1c2gSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbn'
    'QSHQoHaW52b2ljZRgDIAEoDEgAUgdpbnZvaWNliAEBEhQKBXBob25lGAQgASgJUgVwaG9uZRIW'
    'CgZhbW91bnQYBSABKBJSBmFtb3VudEIKCghfaW52b2ljZQ==');

@$core.Deprecated('Use requestsCancelDescriptor instead')
const RequestsCancel$json = {
  '1': 'RequestsCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RequestsCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestsCancelDescriptor =
    $convert.base64Decode('Cg5SZXF1ZXN0c0NhbmNlbBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use incidentsReportDescriptor instead')
const IncidentsReport$json = {
  '1': 'IncidentsReport',
  '2': [
    {'1': 'event', '3': 1, '4': 1, '5': 12, '10': 'event'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'ids', '3': 4, '4': 3, '5': 12, '10': 'ids'},
    {'1': 'students', '3': 5, '4': 3, '5': 12, '10': 'students'},
  ],
};

/// Descriptor for `IncidentsReport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsReportDescriptor = $convert.base64Decode(
    'Cg9JbmNpZGVudHNSZXBvcnQSFAoFZXZlbnQYASABKAxSBWV2ZW50EhIKBGtpbmQYAiABKBJSBG'
    'tpbmQSIAoLZGVzY3JpcHRpb24YAyABKAlSC2Rlc2NyaXB0aW9uEhAKA2lkcxgEIAMoDFIDaWRz'
    'EhoKCHN0dWRlbnRzGAUgAygMUghzdHVkZW50cw==');

@$core.Deprecated('Use incidentsEditDescriptor instead')
const IncidentsEdit$json = {
  '1': 'IncidentsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
    {
      '1': 'description',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'description',
      '17': true
    },
    {'1': 'clear', '3': 4, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_kind'},
    {'1': '_description'},
  ],
};

/// Descriptor for `IncidentsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsEditDescriptor = $convert.base64Decode(
    'Cg1JbmNpZGVudHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIXCgRraW5kGAIgASgSSABSBGtpbmSIAQ'
    'ESJQoLZGVzY3JpcHRpb24YAyABKAlIAVILZGVzY3JpcHRpb26IAQESFAoFY2xlYXIYBCADKBJS'
    'BWNsZWFyQgcKBV9raW5kQg4KDF9kZXNjcmlwdGlvbg==');

@$core.Deprecated('Use incidentsDecideDescriptor instead')
const IncidentsDecide$json = {
  '1': 'IncidentsDecide',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'action', '3': 2, '4': 1, '5': 18, '10': 'action'},
    {
      '1': 'starts',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'starts',
      '17': true
    },
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '9': 1, '10': 'ends', '17': true},
  ],
  '8': [
    {'1': '_starts'},
    {'1': '_ends'},
  ],
};

/// Descriptor for `IncidentsDecide`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsDecideDescriptor = $convert.base64Decode(
    'Cg9JbmNpZGVudHNEZWNpZGUSDgoCaWQYASABKAxSAmlkEhYKBmFjdGlvbhgCIAEoElIGYWN0aW'
    '9uEhsKBnN0YXJ0cxgDIAEoEkgAUgZzdGFydHOIAQESFwoEZW5kcxgEIAEoEkgBUgRlbmRziAEB'
    'QgkKB19zdGFydHNCBwoFX2VuZHM=');

@$core.Deprecated('Use incidentsNotifyDescriptor instead')
const IncidentsNotify$json = {
  '1': 'IncidentsNotify',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `IncidentsNotify`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsNotifyDescriptor =
    $convert.base64Decode('Cg9JbmNpZGVudHNOb3RpZnkSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use incidentsCloseDescriptor instead')
const IncidentsClose$json = {
  '1': 'IncidentsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `IncidentsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsCloseDescriptor =
    $convert.base64Decode('Cg5JbmNpZGVudHNDbG9zZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use incidentsPartDescriptor instead')
const IncidentsPart$json = {
  '1': 'IncidentsPart',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'part', '3': 2, '4': 1, '5': 18, '10': 'part'},
  ],
};

/// Descriptor for `IncidentsPart`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsPartDescriptor = $convert.base64Decode(
    'Cg1JbmNpZGVudHNQYXJ0Eg4KAmlkGAEgASgMUgJpZBISCgRwYXJ0GAIgASgSUgRwYXJ0');

@$core.Deprecated('Use incidentsLevelDescriptor instead')
const IncidentsLevel$json = {
  '1': 'IncidentsLevel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'level', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'level', '17': true},
  ],
  '8': [
    {'1': '_level'},
  ],
};

/// Descriptor for `IncidentsLevel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsLevelDescriptor = $convert.base64Decode(
    'Cg5JbmNpZGVudHNMZXZlbBIOCgJpZBgBIAEoDFICaWQSGQoFbGV2ZWwYAiABKAxIAFIFbGV2ZW'
    'yIAQFCCAoGX2xldmVs');

@$core.Deprecated('Use incidentsServedDescriptor instead')
const IncidentsServed$json = {
  '1': 'IncidentsServed',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'done', '3': 2, '4': 1, '5': 8, '10': 'done'},
  ],
};

/// Descriptor for `IncidentsServed`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsServedDescriptor = $convert.base64Decode(
    'Cg9JbmNpZGVudHNTZXJ2ZWQSDgoCaWQYASABKAxSAmlkEhIKBGRvbmUYAiABKAhSBGRvbmU=');

@$core.Deprecated('Use incidentsAppealDescriptor instead')
const IncidentsAppeal$json = {
  '1': 'IncidentsAppeal',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'appeal', '3': 2, '4': 1, '5': 9, '10': 'appeal'},
  ],
};

/// Descriptor for `IncidentsAppeal`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsAppealDescriptor = $convert.base64Decode(
    'Cg9JbmNpZGVudHNBcHBlYWwSDgoCaWQYASABKAxSAmlkEhYKBmFwcGVhbBgCIAEoCVIGYXBwZW'
    'Fs');

@$core.Deprecated('Use incidentsRuleDescriptor instead')
const IncidentsRule$json = {
  '1': 'IncidentsRule',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'ruling', '3': 2, '4': 1, '5': 18, '10': 'ruling'},
  ],
};

/// Descriptor for `IncidentsRule`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsRuleDescriptor = $convert.base64Decode(
    'Cg1JbmNpZGVudHNSdWxlEg4KAmlkGAEgASgMUgJpZBIWCgZydWxpbmcYAiABKBJSBnJ1bGluZw'
    '==');

@$core.Deprecated('Use incidentsFollowDescriptor instead')
const IncidentsFollow$json = {
  '1': 'IncidentsFollow',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'follow',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'follow',
      '17': true
    },
  ],
  '8': [
    {'1': '_follow'},
  ],
};

/// Descriptor for `IncidentsFollow`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List incidentsFollowDescriptor = $convert.base64Decode(
    'Cg9JbmNpZGVudHNGb2xsb3cSDgoCaWQYASABKAxSAmlkEhsKBmZvbGxvdxgCIAEoEkgAUgZmb2'
    'xsb3eIAQFCCQoHX2ZvbGxvdw==');

@$core.Deprecated('Use conditionsAddDescriptor instead')
const ConditionsAdd$json = {
  '1': 'ConditionsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'name', '3': 4, '4': 1, '5': 9, '10': 'name'},
    {'1': 'severity', '3': 5, '4': 1, '5': 18, '10': 'severity'},
    {'1': 'notes', '3': 6, '4': 1, '5': 9, '9': 0, '10': 'notes', '17': true},
  ],
  '8': [
    {'1': '_notes'},
  ],
};

/// Descriptor for `ConditionsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conditionsAddDescriptor = $convert.base64Decode(
    'Cg1Db25kaXRpb25zQWRkEg4KAmlkGAEgASgMUgJpZBIYCgdzdHVkZW50GAIgASgMUgdzdHVkZW'
    '50EhIKBGtpbmQYAyABKBJSBGtpbmQSEgoEbmFtZRgEIAEoCVIEbmFtZRIaCghzZXZlcml0eRgF'
    'IAEoElIIc2V2ZXJpdHkSGQoFbm90ZXMYBiABKAlIAFIFbm90ZXOIAQFCCAoGX25vdGVz');

@$core.Deprecated('Use conditionsEditDescriptor instead')
const ConditionsEdit$json = {
  '1': 'ConditionsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'name', '17': true},
    {
      '1': 'severity',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'severity',
      '17': true
    },
    {'1': 'notes', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'notes', '17': true},
    {'1': 'clear', '3': 6, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_kind'},
    {'1': '_name'},
    {'1': '_severity'},
    {'1': '_notes'},
  ],
};

/// Descriptor for `ConditionsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conditionsEditDescriptor = $convert.base64Decode(
    'Cg5Db25kaXRpb25zRWRpdBIOCgJpZBgBIAEoDFICaWQSFwoEa2luZBgCIAEoEkgAUgRraW5kiA'
    'EBEhcKBG5hbWUYAyABKAlIAVIEbmFtZYgBARIfCghzZXZlcml0eRgEIAEoEkgCUghzZXZlcml0'
    'eYgBARIZCgVub3RlcxgFIAEoCUgDUgVub3Rlc4gBARIUCgVjbGVhchgGIAMoElIFY2xlYXJCBw'
    'oFX2tpbmRCBwoFX25hbWVCCwoJX3NldmVyaXR5QggKBl9ub3Rlcw==');

@$core.Deprecated('Use conditionsRemoveDescriptor instead')
const ConditionsRemove$json = {
  '1': 'ConditionsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ConditionsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conditionsRemoveDescriptor =
    $convert.base64Decode('ChBDb25kaXRpb25zUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use visitsLogDescriptor instead')
const VisitsLog$json = {
  '1': 'VisitsLog',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'complaint', '3': 3, '4': 1, '5': 9, '10': 'complaint'},
    {
      '1': 'treatment',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'treatment',
      '17': true
    },
    {'1': 'outcome', '3': 5, '4': 1, '5': 18, '10': 'outcome'},
    {'1': 'time', '3': 6, '4': 1, '5': 18, '10': 'time'},
  ],
  '8': [
    {'1': '_treatment'},
  ],
};

/// Descriptor for `VisitsLog`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsLogDescriptor = $convert.base64Decode(
    'CglWaXNpdHNMb2cSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbnQSHA'
    'oJY29tcGxhaW50GAMgASgJUgljb21wbGFpbnQSIQoJdHJlYXRtZW50GAQgASgJSABSCXRyZWF0'
    'bWVudIgBARIYCgdvdXRjb21lGAUgASgSUgdvdXRjb21lEhIKBHRpbWUYBiABKBJSBHRpbWVCDA'
    'oKX3RyZWF0bWVudA==');

@$core.Deprecated('Use visitsEditDescriptor instead')
const VisitsEdit$json = {
  '1': 'VisitsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'complaint',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'complaint',
      '17': true
    },
    {
      '1': 'treatment',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'treatment',
      '17': true
    },
    {
      '1': 'outcome',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'outcome',
      '17': true
    },
    {'1': 'clear', '3': 5, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_complaint'},
    {'1': '_treatment'},
    {'1': '_outcome'},
  ],
};

/// Descriptor for `VisitsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsEditDescriptor = $convert.base64Decode(
    'CgpWaXNpdHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIhCgljb21wbGFpbnQYAiABKAlIAFIJY29tcG'
    'xhaW50iAEBEiEKCXRyZWF0bWVudBgDIAEoCUgBUgl0cmVhdG1lbnSIAQESHQoHb3V0Y29tZRgE'
    'IAEoEkgCUgdvdXRjb21liAEBEhQKBWNsZWFyGAUgAygSUgVjbGVhckIMCgpfY29tcGxhaW50Qg'
    'wKCl90cmVhdG1lbnRCCgoIX291dGNvbWU=');

@$core.Deprecated('Use visitsHomeDescriptor instead')
const VisitsHome$json = {
  '1': 'VisitsHome',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `VisitsHome`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsHomeDescriptor =
    $convert.base64Decode('CgpWaXNpdHNIb21lEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use visitsRecordDescriptor instead')
const VisitsRecord$json = {
  '1': 'VisitsRecord',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'complaint', '3': 3, '4': 1, '5': 9, '10': 'complaint'},
    {'1': 'obs', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'obs', '17': true},
    {'1': 'temp', '3': 5, '4': 1, '5': 18, '9': 1, '10': 'temp', '17': true},
    {
      '1': 'treatment',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'treatment',
      '17': true
    },
    {'1': 'outcome', '3': 7, '4': 1, '5': 18, '10': 'outcome'},
    {
      '1': 'follow',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'follow',
      '17': true
    },
    {'1': 'time', '3': 9, '4': 1, '5': 18, '10': 'time'},
  ],
  '8': [
    {'1': '_obs'},
    {'1': '_temp'},
    {'1': '_treatment'},
    {'1': '_follow'},
  ],
};

/// Descriptor for `VisitsRecord`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsRecordDescriptor = $convert.base64Decode(
    'CgxWaXNpdHNSZWNvcmQSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbn'
    'QSHAoJY29tcGxhaW50GAMgASgJUgljb21wbGFpbnQSFQoDb2JzGAQgASgJSABSA29ic4gBARIX'
    'CgR0ZW1wGAUgASgSSAFSBHRlbXCIAQESIQoJdHJlYXRtZW50GAYgASgJSAJSCXRyZWF0bWVudI'
    'gBARIYCgdvdXRjb21lGAcgASgSUgdvdXRjb21lEhsKBmZvbGxvdxgIIAEoEkgDUgZmb2xsb3eI'
    'AQESEgoEdGltZRgJIAEoElIEdGltZUIGCgRfb2JzQgcKBV90ZW1wQgwKCl90cmVhdG1lbnRCCQ'
    'oHX2ZvbGxvdw==');

@$core.Deprecated('Use visitsChangeDescriptor instead')
const VisitsChange$json = {
  '1': 'VisitsChange',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'obs', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'obs', '17': true},
    {'1': 'temp', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'temp', '17': true},
    {
      '1': 'treatment',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'treatment',
      '17': true
    },
    {
      '1': 'outcome',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'outcome',
      '17': true
    },
    {
      '1': 'follow',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'follow',
      '17': true
    },
    {'1': 'clear', '3': 7, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_obs'},
    {'1': '_temp'},
    {'1': '_treatment'},
    {'1': '_outcome'},
    {'1': '_follow'},
  ],
};

/// Descriptor for `VisitsChange`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsChangeDescriptor = $convert.base64Decode(
    'CgxWaXNpdHNDaGFuZ2USDgoCaWQYASABKAxSAmlkEhUKA29icxgCIAEoCUgAUgNvYnOIAQESFw'
    'oEdGVtcBgDIAEoEkgBUgR0ZW1wiAEBEiEKCXRyZWF0bWVudBgEIAEoCUgCUgl0cmVhdG1lbnSI'
    'AQESHQoHb3V0Y29tZRgFIAEoEkgDUgdvdXRjb21liAEBEhsKBmZvbGxvdxgGIAEoEkgEUgZmb2'
    'xsb3eIAQESFAoFY2xlYXIYByADKBJSBWNsZWFyQgYKBF9vYnNCBwoFX3RlbXBCDAoKX3RyZWF0'
    'bWVudEIKCghfb3V0Y29tZUIJCgdfZm9sbG93');

@$core.Deprecated('Use visitsLeaveDescriptor instead')
const VisitsLeave$json = {
  '1': 'VisitsLeave',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `VisitsLeave`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsLeaveDescriptor =
    $convert.base64Decode('CgtWaXNpdHNMZWF2ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use visitsToldDescriptor instead')
const VisitsTold$json = {
  '1': 'VisitsTold',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `VisitsTold`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List visitsToldDescriptor =
    $convert.base64Decode('CgpWaXNpdHNUb2xkEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use noticesDraftDescriptor instead')
const NoticesDraft$json = {
  '1': 'NoticesDraft',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'body', '3': 3, '4': 1, '5': 9, '10': 'body'},
    {'1': 'audience', '3': 4, '4': 1, '5': 18, '10': 'audience'},
    {
      '1': 'expires',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'expires',
      '17': true
    },
    {
      '1': 'targets',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.NoticesDraft.TargetsItem',
      '10': 'targets'
    },
  ],
  '3': [NoticesDraft_TargetsItem$json],
  '8': [
    {'1': '_expires'},
  ],
};

@$core.Deprecated('Use noticesDraftDescriptor instead')
const NoticesDraft_TargetsItem$json = {
  '1': 'TargetsItem',
  '2': [
    {'1': 'scope', '3': 1, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'object',
      '17': true
    },
  ],
  '8': [
    {'1': '_object'},
  ],
};

/// Descriptor for `NoticesDraft`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesDraftDescriptor = $convert.base64Decode(
    'CgxOb3RpY2VzRHJhZnQSDgoCaWQYASABKAxSAmlkEhQKBXRpdGxlGAIgASgJUgV0aXRsZRISCg'
    'Rib2R5GAMgASgJUgRib2R5EhoKCGF1ZGllbmNlGAQgASgSUghhdWRpZW5jZRIdCgdleHBpcmVz'
    'GAUgASgSSABSB2V4cGlyZXOIAQESRAoHdGFyZ2V0cxgGIAMoCzIqLmVkdXhhbC5zY2hvb2wudj'
    'EuTm90aWNlc0RyYWZ0LlRhcmdldHNJdGVtUgd0YXJnZXRzGksKC1RhcmdldHNJdGVtEhQKBXNj'
    'b3BlGAEgASgSUgVzY29wZRIbCgZvYmplY3QYAiABKAxIAFIGb2JqZWN0iAEBQgkKB19vYmplY3'
    'RCCgoIX2V4cGlyZXM=');

@$core.Deprecated('Use noticesEditDescriptor instead')
const NoticesEdit$json = {
  '1': 'NoticesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'body', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'body', '17': true},
    {
      '1': 'audience',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'audience',
      '17': true
    },
    {
      '1': 'expires',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'expires',
      '17': true
    },
    {'1': 'retarget', '3': 6, '4': 1, '5': 8, '10': 'retarget'},
    {
      '1': 'targets',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.NoticesEdit.TargetsItem',
      '10': 'targets'
    },
  ],
  '3': [NoticesEdit_TargetsItem$json],
  '8': [
    {'1': '_title'},
    {'1': '_body'},
    {'1': '_audience'},
    {'1': '_expires'},
  ],
};

@$core.Deprecated('Use noticesEditDescriptor instead')
const NoticesEdit_TargetsItem$json = {
  '1': 'TargetsItem',
  '2': [
    {'1': 'scope', '3': 1, '4': 1, '5': 18, '10': 'scope'},
    {
      '1': 'object',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'object',
      '17': true
    },
  ],
  '8': [
    {'1': '_object'},
  ],
};

/// Descriptor for `NoticesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesEditDescriptor = $convert.base64Decode(
    'CgtOb3RpY2VzRWRpdBIOCgJpZBgBIAEoDFICaWQSGQoFdGl0bGUYAiABKAlIAFIFdGl0bGWIAQ'
    'ESFwoEYm9keRgDIAEoCUgBUgRib2R5iAEBEh8KCGF1ZGllbmNlGAQgASgSSAJSCGF1ZGllbmNl'
    'iAEBEh0KB2V4cGlyZXMYBSABKBJIA1IHZXhwaXJlc4gBARIaCghyZXRhcmdldBgGIAEoCFIIcm'
    'V0YXJnZXQSQwoHdGFyZ2V0cxgHIAMoCzIpLmVkdXhhbC5zY2hvb2wudjEuTm90aWNlc0VkaXQu'
    'VGFyZ2V0c0l0ZW1SB3RhcmdldHMaSwoLVGFyZ2V0c0l0ZW0SFAoFc2NvcGUYASABKBJSBXNjb3'
    'BlEhsKBm9iamVjdBgCIAEoDEgAUgZvYmplY3SIAQFCCQoHX29iamVjdEIICgZfdGl0bGVCBwoF'
    'X2JvZHlCCwoJX2F1ZGllbmNlQgoKCF9leHBpcmVz');

@$core.Deprecated('Use noticesPublishDescriptor instead')
const NoticesPublish$json = {
  '1': 'NoticesPublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `NoticesPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesPublishDescriptor =
    $convert.base64Decode('Cg5Ob3RpY2VzUHVibGlzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use noticesPinDescriptor instead')
const NoticesPin$json = {
  '1': 'NoticesPin',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'pinned', '3': 2, '4': 1, '5': 8, '10': 'pinned'},
  ],
};

/// Descriptor for `NoticesPin`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesPinDescriptor = $convert.base64Decode(
    'CgpOb3RpY2VzUGluEg4KAmlkGAEgASgMUgJpZBIWCgZwaW5uZWQYAiABKAhSBnBpbm5lZA==');

@$core.Deprecated('Use noticesWithdrawDescriptor instead')
const NoticesWithdraw$json = {
  '1': 'NoticesWithdraw',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `NoticesWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesWithdrawDescriptor =
    $convert.base64Decode('Cg9Ob3RpY2VzV2l0aGRyYXcSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use noticesDeleteDescriptor instead')
const NoticesDelete$json = {
  '1': 'NoticesDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `NoticesDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesDeleteDescriptor =
    $convert.base64Decode('Cg1Ob3RpY2VzRGVsZXRlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use noticesRemindDescriptor instead')
const NoticesRemind$json = {
  '1': 'NoticesRemind',
  '2': [
    {'1': 'notice', '3': 1, '4': 1, '5': 12, '10': 'notice'},
  ],
};

/// Descriptor for `NoticesRemind`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List noticesRemindDescriptor = $convert
    .base64Decode('Cg1Ob3RpY2VzUmVtaW5kEhYKBm5vdGljZRgBIAEoDFIGbm90aWNl');

@$core.Deprecated('Use readsMarkDescriptor instead')
const ReadsMark$json = {
  '1': 'ReadsMark',
  '2': [
    {'1': 'notice', '3': 1, '4': 1, '5': 12, '10': 'notice'},
  ],
};

/// Descriptor for `ReadsMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List readsMarkDescriptor =
    $convert.base64Decode('CglSZWFkc01hcmsSFgoGbm90aWNlGAEgASgMUgZub3RpY2U=');

@$core.Deprecated('Use settingsDaysDescriptor instead')
const SettingsDays$json = {
  '1': 'SettingsDays',
  '2': [
    {'1': 'days', '3': 1, '4': 1, '5': 18, '10': 'days'},
  ],
};

/// Descriptor for `SettingsDays`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsDaysDescriptor =
    $convert.base64Decode('CgxTZXR0aW5nc0RheXMSEgoEZGF5cxgBIAEoElIEZGF5cw==');

@$core.Deprecated('Use settingsOnlineDescriptor instead')
const SettingsOnline$json = {
  '1': 'SettingsOnline',
  '2': [
    {'1': 'low', '3': 1, '4': 1, '5': 18, '10': 'low'},
    {'1': 'high', '3': 2, '4': 1, '5': 18, '10': 'high'},
    {'1': 'minutes', '3': 3, '4': 1, '5': 18, '10': 'minutes'},
    {'1': 'daily', '3': 4, '4': 1, '5': 8, '10': 'daily'},
    {'1': 'weekly', '3': 5, '4': 1, '5': 18, '10': 'weekly'},
    {'1': 'record', '3': 6, '4': 1, '5': 8, '9': 0, '10': 'record', '17': true},
  ],
  '8': [
    {'1': '_record'},
  ],
};

/// Descriptor for `SettingsOnline`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsOnlineDescriptor = $convert.base64Decode(
    'Cg5TZXR0aW5nc09ubGluZRIQCgNsb3cYASABKBJSA2xvdxISCgRoaWdoGAIgASgSUgRoaWdoEh'
    'gKB21pbnV0ZXMYAyABKBJSB21pbnV0ZXMSFAoFZGFpbHkYBCABKAhSBWRhaWx5EhYKBndlZWts'
    'eRgFIAEoElIGd2Vla2x5EhsKBnJlY29yZBgGIAEoCEgAUgZyZWNvcmSIAQFCCQoHX3JlY29yZA'
    '==');

@$core.Deprecated('Use settingsCapsDescriptor instead')
const SettingsCaps$json = {
  '1': 'SettingsCaps',
  '2': [
    {'1': 'load', '3': 1, '4': 1, '5': 18, '9': 0, '10': 'load', '17': true},
    {
      '1': 'lessons',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'lessons',
      '17': true
    },
  ],
  '8': [
    {'1': '_load'},
    {'1': '_lessons'},
  ],
};

/// Descriptor for `SettingsCaps`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsCapsDescriptor = $convert.base64Decode(
    'CgxTZXR0aW5nc0NhcHMSFwoEbG9hZBgBIAEoEkgAUgRsb2FkiAEBEh0KB2xlc3NvbnMYAiABKB'
    'JIAVIHbGVzc29uc4gBAUIHCgVfbG9hZEIKCghfbGVzc29ucw==');

@$core.Deprecated('Use settingsCurrencyDescriptor instead')
const SettingsCurrency$json = {
  '1': 'SettingsCurrency',
  '2': [
    {'1': 'currency', '3': 1, '4': 1, '5': 9, '10': 'currency'},
  ],
};

/// Descriptor for `SettingsCurrency`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsCurrencyDescriptor = $convert.base64Decode(
    'ChBTZXR0aW5nc0N1cnJlbmN5EhoKCGN1cnJlbmN5GAEgASgJUghjdXJyZW5jeQ==');

@$core.Deprecated('Use settingsRelaxDescriptor instead')
const SettingsRelax$json = {
  '1': 'SettingsRelax',
  '2': [
    {'1': 'relaxed', '3': 1, '4': 1, '5': 8, '10': 'relaxed'},
  ],
};

/// Descriptor for `SettingsRelax`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsRelaxDescriptor = $convert
    .base64Decode('Cg1TZXR0aW5nc1JlbGF4EhgKB3JlbGF4ZWQYASABKAhSB3JlbGF4ZWQ=');

@$core.Deprecated('Use settingsZoneDescriptor instead')
const SettingsZone$json = {
  '1': 'SettingsZone',
  '2': [
    {'1': 'zone', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'zone', '17': true},
  ],
  '8': [
    {'1': '_zone'},
  ],
};

/// Descriptor for `SettingsZone`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsZoneDescriptor = $convert.base64Decode(
    'CgxTZXR0aW5nc1pvbmUSFwoEem9uZRgBIAEoCUgAUgR6b25liAEBQgcKBV96b25l');

@$core.Deprecated('Use hoursSetDescriptor instead')
const HoursSet$json = {
  '1': 'HoursSet',
  '2': [
    {'1': 'holder', '3': 1, '4': 1, '5': 12, '10': 'holder'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'zone', '3': 3, '4': 1, '5': 9, '10': 'zone'},
    {
      '1': 'rows',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.HoursSet.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [HoursSet_RowsItem$json],
};

@$core.Deprecated('Use hoursSetDescriptor instead')
const HoursSet_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'day', '3': 1, '4': 1, '5': 18, '10': 'day'},
    {'1': 'starts', '3': 2, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 3, '4': 1, '5': 18, '10': 'ends'},
  ],
};

/// Descriptor for `HoursSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List hoursSetDescriptor = $convert.base64Decode(
    'CghIb3Vyc1NldBIWCgZob2xkZXIYASABKAxSBmhvbGRlchISCgRraW5kGAIgASgSUgRraW5kEh'
    'IKBHpvbmUYAyABKAlSBHpvbmUSNwoEcm93cxgEIAMoCzIjLmVkdXhhbC5zY2hvb2wudjEuSG91'
    'cnNTZXQuUm93c0l0ZW1SBHJvd3MaSAoIUm93c0l0ZW0SEAoDZGF5GAEgASgSUgNkYXkSFgoGc3'
    'RhcnRzGAIgASgSUgZzdGFydHMSEgoEZW5kcxgDIAEoElIEZW5kcw==');

@$core.Deprecated('Use enrolmentsJoinDescriptor instead')
const EnrolmentsJoin$json = {
  '1': 'EnrolmentsJoin',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `EnrolmentsJoin`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List enrolmentsJoinDescriptor = $convert.base64Decode(
    'Cg5FbnJvbG1lbnRzSm9pbhIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhgKB3N1YmplY3QYAi'
    'ABKAxSB3N1YmplY3QSEgoEa2luZBgDIAEoElIEa2luZA==');

@$core.Deprecated('Use enrolmentsPauseDescriptor instead')
const EnrolmentsPause$json = {
  '1': 'EnrolmentsPause',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
  ],
};

/// Descriptor for `EnrolmentsPause`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List enrolmentsPauseDescriptor = $convert.base64Decode(
    'Cg9FbnJvbG1lbnRzUGF1c2USGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIYCgdzdWJqZWN0GA'
    'IgASgMUgdzdWJqZWN0');

@$core.Deprecated('Use enrolmentsResumeDescriptor instead')
const EnrolmentsResume$json = {
  '1': 'EnrolmentsResume',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
  ],
};

/// Descriptor for `EnrolmentsResume`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List enrolmentsResumeDescriptor = $convert.base64Decode(
    'ChBFbnJvbG1lbnRzUmVzdW1lEhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSGAoHc3ViamVjdB'
    'gCIAEoDFIHc3ViamVjdA==');

@$core.Deprecated('Use enrolmentsStopDescriptor instead')
const EnrolmentsStop$json = {
  '1': 'EnrolmentsStop',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
  ],
};

/// Descriptor for `EnrolmentsStop`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List enrolmentsStopDescriptor = $convert.base64Decode(
    'Cg5FbnJvbG1lbnRzU3RvcBIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhgKB3N1YmplY3QYAi'
    'ABKAxSB3N1YmplY3Q=');

@$core.Deprecated('Use enrolmentsMoveDescriptor instead')
const EnrolmentsMove$json = {
  '1': 'EnrolmentsMove',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'stream', '3': 3, '4': 1, '5': 12, '10': 'stream'},
  ],
};

/// Descriptor for `EnrolmentsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List enrolmentsMoveDescriptor = $convert.base64Decode(
    'Cg5FbnJvbG1lbnRzTW92ZRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhgKB3N1YmplY3QYAi'
    'ABKAxSB3N1YmplY3QSFgoGc3RyZWFtGAMgASgMUgZzdHJlYW0=');

@$core.Deprecated('Use enrolmentsShareDescriptor instead')
const EnrolmentsShare$json = {
  '1': 'EnrolmentsShare',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {
      '1': 'rows',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.EnrolmentsShare.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [EnrolmentsShare_RowsItem$json],
};

@$core.Deprecated('Use enrolmentsShareDescriptor instead')
const EnrolmentsShare_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'mastery', '3': 3, '4': 1, '5': 18, '10': 'mastery'},
  ],
};

/// Descriptor for `EnrolmentsShare`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List enrolmentsShareDescriptor = $convert.base64Decode(
    'Cg9FbnJvbG1lbnRzU2hhcmUSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIYCgdzdWJqZWN0GA'
    'IgASgMUgdzdWJqZWN0Ej4KBHJvd3MYAyADKAsyKi5lZHV4YWwuc2Nob29sLnYxLkVucm9sbWVu'
    'dHNTaGFyZS5Sb3dzSXRlbVIEcm93cxpMCghSb3dzSXRlbRISCgRpdGVtGAEgASgMUgRpdGVtEh'
    'IKBGtpbmQYAiABKBJSBGtpbmQSGAoHbWFzdGVyeRgDIAEoElIHbWFzdGVyeQ==');

@$core.Deprecated('Use offersAcceptDescriptor instead')
const OffersAccept$json = {
  '1': 'OffersAccept',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `OffersAccept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List offersAcceptDescriptor =
    $convert.base64Decode('CgxPZmZlcnNBY2NlcHQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use offersDeclineDescriptor instead')
const OffersDecline$json = {
  '1': 'OffersDecline',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `OffersDecline`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List offersDeclineDescriptor =
    $convert.base64Decode('Cg1PZmZlcnNEZWNsaW5lEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use offersMakeDescriptor instead')
const OffersMake$json = {
  '1': 'OffersMake',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'teacher', '3': 3, '4': 1, '5': 12, '10': 'teacher'},
  ],
};

/// Descriptor for `OffersMake`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List offersMakeDescriptor = $convert.base64Decode(
    'CgpPZmZlcnNNYWtlEg4KAmlkGAEgASgMUgJpZBIWCgZzdHJlYW0YAiABKAxSBnN0cmVhbRIYCg'
    'd0ZWFjaGVyGAMgASgMUgd0ZWFjaGVy');

@$core.Deprecated('Use meetingsAbsentDescriptor instead')
const MeetingsAbsent$json = {
  '1': 'MeetingsAbsent',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `MeetingsAbsent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List meetingsAbsentDescriptor =
    $convert.base64Decode('Cg5NZWV0aW5nc0Fic2VudBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use meetingsAskDescriptor instead')
const MeetingsAsk$json = {
  '1': 'MeetingsAsk',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'offer', '3': 2, '4': 1, '5': 12, '10': 'offer'},
    {'1': 'teacher', '3': 3, '4': 1, '5': 12, '10': 'teacher'},
  ],
};

/// Descriptor for `MeetingsAsk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List meetingsAskDescriptor = $convert.base64Decode(
    'CgtNZWV0aW5nc0FzaxIOCgJpZBgBIAEoDFICaWQSFAoFb2ZmZXIYAiABKAxSBW9mZmVyEhgKB3'
    'RlYWNoZXIYAyABKAxSB3RlYWNoZXI=');

@$core.Deprecated('Use meetingsMoveDescriptor instead')
const MeetingsMove$json = {
  '1': 'MeetingsMove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'starts', '3': 2, '4': 1, '5': 18, '10': 'starts'},
  ],
};

/// Descriptor for `MeetingsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List meetingsMoveDescriptor = $convert.base64Decode(
    'CgxNZWV0aW5nc01vdmUSDgoCaWQYASABKAxSAmlkEhYKBnN0YXJ0cxgCIAEoElIGc3RhcnRz');

@$core.Deprecated('Use meetingsCancelDescriptor instead')
const MeetingsCancel$json = {
  '1': 'MeetingsCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `MeetingsCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List meetingsCancelDescriptor =
    $convert.base64Decode('Cg5NZWV0aW5nc0NhbmNlbBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use meetingsTopicDescriptor instead')
const MeetingsTopic$json = {
  '1': 'MeetingsTopic',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `MeetingsTopic`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List meetingsTopicDescriptor = $convert.base64Decode(
    'Cg1NZWV0aW5nc1RvcGljEg4KAmlkGAEgASgMUgJpZBISCgRpdGVtGAIgASgMUgRpdGVtEhIKBG'
    'tpbmQYAyABKBJSBGtpbmQ=');

@$core.Deprecated('Use pricesSetDescriptor instead')
const PricesSet$json = {
  '1': 'PricesSet',
  '2': [
    {'1': 'subject', '3': 1, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
  ],
};

/// Descriptor for `PricesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pricesSetDescriptor = $convert.base64Decode(
    'CglQcmljZXNTZXQSGAoHc3ViamVjdBgBIAEoDFIHc3ViamVjdBISCgRraW5kGAIgASgSUgRraW'
    '5kEhYKBmFtb3VudBgDIAEoElIGYW1vdW50');

@$core.Deprecated('Use pricesRemoveDescriptor instead')
const PricesRemove$json = {
  '1': 'PricesRemove',
  '2': [
    {'1': 'subject', '3': 1, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `PricesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pricesRemoveDescriptor = $convert.base64Decode(
    'CgxQcmljZXNSZW1vdmUSGAoHc3ViamVjdBgBIAEoDFIHc3ViamVjdBISCgRraW5kGAIgASgSUg'
    'RraW5k');

@$core.Deprecated('Use ratesSetDescriptor instead')
const RatesSet$json = {
  '1': 'RatesSet',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'subject',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'subject',
      '17': true
    },
    {
      '1': 'teacher',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'teacher',
      '17': true
    },
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
  ],
  '8': [
    {'1': '_subject'},
    {'1': '_teacher'},
  ],
};

/// Descriptor for `RatesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ratesSetDescriptor = $convert.base64Decode(
    'CghSYXRlc1NldBIOCgJpZBgBIAEoDFICaWQSHQoHc3ViamVjdBgCIAEoDEgAUgdzdWJqZWN0iA'
    'EBEh0KB3RlYWNoZXIYAyABKAxIAVIHdGVhY2hlcogBARIWCgZhbW91bnQYBCABKBJSBmFtb3Vu'
    'dEIKCghfc3ViamVjdEIKCghfdGVhY2hlcg==');

@$core.Deprecated('Use ratesRemoveDescriptor instead')
const RatesRemove$json = {
  '1': 'RatesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RatesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ratesRemoveDescriptor =
    $convert.base64Decode('CgtSYXRlc1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use skillsAddDescriptor instead')
const SkillsAdd$json = {
  '1': 'SkillsAdd',
  '2': [
    {'1': 'teacher', '3': 1, '4': 1, '5': 12, '10': 'teacher'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
  ],
};

/// Descriptor for `SkillsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List skillsAddDescriptor = $convert.base64Decode(
    'CglTa2lsbHNBZGQSGAoHdGVhY2hlchgBIAEoDFIHdGVhY2hlchIYCgdzdWJqZWN0GAIgASgMUg'
    'dzdWJqZWN0');

@$core.Deprecated('Use skillsRemoveDescriptor instead')
const SkillsRemove$json = {
  '1': 'SkillsRemove',
  '2': [
    {'1': 'teacher', '3': 1, '4': 1, '5': 12, '10': 'teacher'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
  ],
};

/// Descriptor for `SkillsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List skillsRemoveDescriptor = $convert.base64Decode(
    'CgxTa2lsbHNSZW1vdmUSGAoHdGVhY2hlchgBIAEoDFIHdGVhY2hlchIYCgdzdWJqZWN0GAIgAS'
    'gMUgdzdWJqZWN0');

@$core.Deprecated('Use payoutsPayDescriptor instead')
const PayoutsPay$json = {
  '1': 'PayoutsPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'teacher', '3': 2, '4': 1, '5': 12, '10': 'teacher'},
    {'1': 'until', '3': 3, '4': 1, '5': 18, '10': 'until'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'method', '3': 5, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `PayoutsPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List payoutsPayDescriptor = $convert.base64Decode(
    'CgpQYXlvdXRzUGF5Eg4KAmlkGAEgASgMUgJpZBIYCgd0ZWFjaGVyGAIgASgMUgd0ZWFjaGVyEh'
    'QKBXVudGlsGAMgASgSUgV1bnRpbBIWCgZhbW91bnQYBCABKBJSBmFtb3VudBIWCgZtZXRob2QY'
    'BSABKBJSBm1ldGhvZBIhCglyZWZlcmVuY2UYBiABKAlIAFIJcmVmZXJlbmNliAEBQgwKCl9yZW'
    'ZlcmVuY2U=');

@$core.Deprecated('Use payoutsUndoDescriptor instead')
const PayoutsUndo$json = {
  '1': 'PayoutsUndo',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PayoutsUndo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List payoutsUndoDescriptor =
    $convert.base64Decode('CgtQYXlvdXRzVW5kbxIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use tasksAnswerDescriptor instead')
const TasksAnswer$json = {
  '1': 'TasksAnswer',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'question', '3': 2, '4': 1, '5': 12, '10': 'question'},
    {
      '1': 'picks',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.TasksAnswer.PicksItem',
      '10': 'picks'
    },
  ],
  '3': [TasksAnswer_PicksItem$json],
};

@$core.Deprecated('Use tasksAnswerDescriptor instead')
const TasksAnswer_PicksItem$json = {
  '1': 'PicksItem',
  '2': [
    {'1': 'part', '3': 1, '4': 1, '5': 18, '10': 'part'},
    {'1': 'option', '3': 2, '4': 1, '5': 18, '10': 'option'},
  ],
};

/// Descriptor for `TasksAnswer`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List tasksAnswerDescriptor = $convert.base64Decode(
    'CgtUYXNrc0Fuc3dlchIOCgJpZBgBIAEoDFICaWQSGgoIcXVlc3Rpb24YAiABKAxSCHF1ZXN0aW'
    '9uEj0KBXBpY2tzGAMgAygLMicuZWR1eGFsLnNjaG9vbC52MS5UYXNrc0Fuc3dlci5QaWNrc0l0'
    'ZW1SBXBpY2tzGjcKCVBpY2tzSXRlbRISCgRwYXJ0GAEgASgSUgRwYXJ0EhYKBm9wdGlvbhgCIA'
    'EoElIGb3B0aW9u');

@$core.Deprecated('Use tasksHandDescriptor instead')
const TasksHand$json = {
  '1': 'TasksHand',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `TasksHand`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List tasksHandDescriptor =
    $convert.base64Decode('CglUYXNrc0hhbmQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use tasksMoreDescriptor instead')
const TasksMore$json = {
  '1': 'TasksMore',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'topic', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'topic', '17': true},
  ],
  '8': [
    {'1': '_topic'},
  ],
};

/// Descriptor for `TasksMore`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List tasksMoreDescriptor = $convert.base64Decode(
    'CglUYXNrc01vcmUSGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIYCgdzdWJqZWN0GAIgASgMUg'
    'dzdWJqZWN0EhkKBXRvcGljGAMgASgMSABSBXRvcGljiAEBQggKBl90b3BpYw==');

@$core.Deprecated('Use limitsAddDescriptor instead')
const LimitsAdd$json = {
  '1': 'LimitsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'teacher',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'teacher',
      '17': true
    },
    {
      '1': 'subject',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'subject',
      '17': true
    },
    {'1': 'grade', '3': 4, '4': 1, '5': 12, '9': 2, '10': 'grade', '17': true},
    {
      '1': 'stream',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'stream',
      '17': true
    },
    {'1': 'mode', '3': 6, '4': 1, '5': 18, '10': 'mode'},
    {'1': 'days', '3': 7, '4': 1, '5': 18, '10': 'days'},
    {
      '1': 'periods',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'periods',
      '17': true
    },
    {'1': 'strong', '3': 9, '4': 1, '5': 8, '10': 'strong'},
  ],
  '8': [
    {'1': '_teacher'},
    {'1': '_subject'},
    {'1': '_grade'},
    {'1': '_stream'},
    {'1': '_periods'},
  ],
};

/// Descriptor for `LimitsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List limitsAddDescriptor = $convert.base64Decode(
    'CglMaW1pdHNBZGQSDgoCaWQYASABKAxSAmlkEh0KB3RlYWNoZXIYAiABKAxIAFIHdGVhY2hlco'
    'gBARIdCgdzdWJqZWN0GAMgASgMSAFSB3N1YmplY3SIAQESGQoFZ3JhZGUYBCABKAxIAlIFZ3Jh'
    'ZGWIAQESGwoGc3RyZWFtGAUgASgMSANSBnN0cmVhbYgBARISCgRtb2RlGAYgASgSUgRtb2RlEh'
    'IKBGRheXMYByABKBJSBGRheXMSHQoHcGVyaW9kcxgIIAEoEkgEUgdwZXJpb2RziAEBEhYKBnN0'
    'cm9uZxgJIAEoCFIGc3Ryb25nQgoKCF90ZWFjaGVyQgoKCF9zdWJqZWN0QggKBl9ncmFkZUIJCg'
    'dfc3RyZWFtQgoKCF9wZXJpb2Rz');

@$core.Deprecated('Use limitsEditDescriptor instead')
const LimitsEdit$json = {
  '1': 'LimitsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'teacher',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'teacher',
      '17': true
    },
    {
      '1': 'subject',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'subject',
      '17': true
    },
    {'1': 'grade', '3': 4, '4': 1, '5': 12, '9': 2, '10': 'grade', '17': true},
    {
      '1': 'stream',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'stream',
      '17': true
    },
    {'1': 'mode', '3': 6, '4': 1, '5': 18, '10': 'mode'},
    {'1': 'days', '3': 7, '4': 1, '5': 18, '10': 'days'},
    {
      '1': 'periods',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'periods',
      '17': true
    },
    {'1': 'strong', '3': 9, '4': 1, '5': 8, '10': 'strong'},
  ],
  '8': [
    {'1': '_teacher'},
    {'1': '_subject'},
    {'1': '_grade'},
    {'1': '_stream'},
    {'1': '_periods'},
  ],
};

/// Descriptor for `LimitsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List limitsEditDescriptor = $convert.base64Decode(
    'CgpMaW1pdHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIdCgd0ZWFjaGVyGAIgASgMSABSB3RlYWNoZX'
    'KIAQESHQoHc3ViamVjdBgDIAEoDEgBUgdzdWJqZWN0iAEBEhkKBWdyYWRlGAQgASgMSAJSBWdy'
    'YWRliAEBEhsKBnN0cmVhbRgFIAEoDEgDUgZzdHJlYW2IAQESEgoEbW9kZRgGIAEoElIEbW9kZR'
    'ISCgRkYXlzGAcgASgSUgRkYXlzEh0KB3BlcmlvZHMYCCABKBJIBFIHcGVyaW9kc4gBARIWCgZz'
    'dHJvbmcYCSABKAhSBnN0cm9uZ0IKCghfdGVhY2hlckIKCghfc3ViamVjdEIICgZfZ3JhZGVCCQ'
    'oHX3N0cmVhbUIKCghfcGVyaW9kcw==');

@$core.Deprecated('Use limitsRemoveDescriptor instead')
const LimitsRemove$json = {
  '1': 'LimitsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `LimitsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List limitsRemoveDescriptor =
    $convert.base64Decode('CgxMaW1pdHNSZW1vdmUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use categoriesAddDescriptor instead')
const CategoriesAdd$json = {
  '1': 'CategoriesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `CategoriesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List categoriesAddDescriptor = $convert.base64Decode(
    'Cg1DYXRlZ29yaWVzQWRkEg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1l');

@$core.Deprecated('Use categoriesRenameDescriptor instead')
const CategoriesRename$json = {
  '1': 'CategoriesRename',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `CategoriesRename`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List categoriesRenameDescriptor = $convert.base64Decode(
    'ChBDYXRlZ29yaWVzUmVuYW1lEg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1l');

@$core.Deprecated('Use categoriesRemoveDescriptor instead')
const CategoriesRemove$json = {
  '1': 'CategoriesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `CategoriesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List categoriesRemoveDescriptor =
    $convert.base64Decode('ChBDYXRlZ29yaWVzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use expensesPostDescriptor instead')
const ExpensesPost$json = {
  '1': 'ExpensesPost',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'category', '3': 2, '4': 1, '5': 12, '10': 'category'},
    {'1': 'day', '3': 3, '4': 1, '5': 18, '10': 'day'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'payee', '3': 5, '4': 1, '5': 9, '10': 'payee'},
    {'1': 'method', '3': 6, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
    {
      '1': 'department',
      '3': 8,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'note', '3': 9, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_department'},
    {'1': '_note'},
  ],
};

/// Descriptor for `ExpensesPost`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List expensesPostDescriptor = $convert.base64Decode(
    'CgxFeHBlbnNlc1Bvc3QSDgoCaWQYASABKAxSAmlkEhoKCGNhdGVnb3J5GAIgASgMUghjYXRlZ2'
    '9yeRIQCgNkYXkYAyABKBJSA2RheRIWCgZhbW91bnQYBCABKBJSBmFtb3VudBIUCgVwYXllZRgF'
    'IAEoCVIFcGF5ZWUSFgoGbWV0aG9kGAYgASgSUgZtZXRob2QSIQoJcmVmZXJlbmNlGAcgASgJSA'
    'BSCXJlZmVyZW5jZYgBARIjCgpkZXBhcnRtZW50GAggASgMSAFSCmRlcGFydG1lbnSIAQESFwoE'
    'bm90ZRgJIAEoCUgCUgRub3RliAEBQgwKCl9yZWZlcmVuY2VCDQoLX2RlcGFydG1lbnRCBwoFX2'
    '5vdGU=');

@$core.Deprecated('Use expensesReverseDescriptor instead')
const ExpensesReverse$json = {
  '1': 'ExpensesReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'expense', '3': 2, '4': 1, '5': 12, '10': 'expense'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `ExpensesReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List expensesReverseDescriptor = $convert.base64Decode(
    'Cg9FeHBlbnNlc1JldmVyc2USDgoCaWQYASABKAxSAmlkEhgKB2V4cGVuc2UYAiABKAxSB2V4cG'
    'Vuc2USFgoGcmVhc29uGAMgASgJUgZyZWFzb24=');

@$core.Deprecated('Use purchasesCreateDescriptor instead')
const PurchasesCreate$json = {
  '1': 'PurchasesCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {
      '1': 'department',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'department',
      '17': true
    },
    {
      '1': 'category',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'category',
      '17': true
    },
    {'1': 'payee', '3': 5, '4': 1, '5': 9, '9': 2, '10': 'payee', '17': true},
  ],
  '8': [
    {'1': '_department'},
    {'1': '_category'},
    {'1': '_payee'},
  ],
};

/// Descriptor for `PurchasesCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesCreateDescriptor = $convert.base64Decode(
    'Cg9QdXJjaGFzZXNDcmVhdGUSDgoCaWQYASABKAxSAmlkEhQKBXRpdGxlGAIgASgJUgV0aXRsZR'
    'IjCgpkZXBhcnRtZW50GAMgASgMSABSCmRlcGFydG1lbnSIAQESHwoIY2F0ZWdvcnkYBCABKAxI'
    'AVIIY2F0ZWdvcnmIAQESGQoFcGF5ZWUYBSABKAlIAlIFcGF5ZWWIAQFCDQoLX2RlcGFydG1lbn'
    'RCCwoJX2NhdGVnb3J5QggKBl9wYXllZQ==');

@$core.Deprecated('Use purchasesEditDescriptor instead')
const PurchasesEdit$json = {
  '1': 'PurchasesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {
      '1': 'department',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {
      '1': 'category',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'category',
      '17': true
    },
    {'1': 'payee', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'payee', '17': true},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_department'},
    {'1': '_category'},
    {'1': '_payee'},
  ],
};

/// Descriptor for `PurchasesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesEditDescriptor = $convert.base64Decode(
    'Cg1QdXJjaGFzZXNFZGl0Eg4KAmlkGAEgASgMUgJpZBIZCgV0aXRsZRgCIAEoCUgAUgV0aXRsZY'
    'gBARIjCgpkZXBhcnRtZW50GAMgASgMSAFSCmRlcGFydG1lbnSIAQESHwoIY2F0ZWdvcnkYBCAB'
    'KAxIAlIIY2F0ZWdvcnmIAQESGQoFcGF5ZWUYBSABKAlIA1IFcGF5ZWWIAQFCCAoGX3RpdGxlQg'
    '0KC19kZXBhcnRtZW50QgsKCV9jYXRlZ29yeUIICgZfcGF5ZWU=');

@$core.Deprecated('Use purchasesSubmitDescriptor instead')
const PurchasesSubmit$json = {
  '1': 'PurchasesSubmit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PurchasesSubmit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesSubmitDescriptor =
    $convert.base64Decode('Cg9QdXJjaGFzZXNTdWJtaXQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use purchasesApproveDescriptor instead')
const PurchasesApprove$json = {
  '1': 'PurchasesApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PurchasesApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesApproveDescriptor =
    $convert.base64Decode('ChBQdXJjaGFzZXNBcHByb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use purchasesRejectDescriptor instead')
const PurchasesReject$json = {
  '1': 'PurchasesReject',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `PurchasesReject`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesRejectDescriptor = $convert.base64Decode(
    'Cg9QdXJjaGFzZXNSZWplY3QSDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcmVhc2'
    '9u');

@$core.Deprecated('Use purchasesReviseDescriptor instead')
const PurchasesRevise$json = {
  '1': 'PurchasesRevise',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PurchasesRevise`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesReviseDescriptor =
    $convert.base64Decode('Cg9QdXJjaGFzZXNSZXZpc2USDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use purchasesReleaseDescriptor instead')
const PurchasesRelease$json = {
  '1': 'PurchasesRelease',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'expense', '3': 2, '4': 1, '5': 12, '10': 'expense'},
    {'1': 'method', '3': 3, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `PurchasesRelease`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesReleaseDescriptor = $convert.base64Decode(
    'ChBQdXJjaGFzZXNSZWxlYXNlEg4KAmlkGAEgASgMUgJpZBIYCgdleHBlbnNlGAIgASgMUgdleH'
    'BlbnNlEhYKBm1ldGhvZBgDIAEoElIGbWV0aG9kEiEKCXJlZmVyZW5jZRgEIAEoCUgAUglyZWZl'
    'cmVuY2WIAQFCDAoKX3JlZmVyZW5jZQ==');

@$core.Deprecated('Use purchasesCloseDescriptor instead')
const PurchasesClose$json = {
  '1': 'PurchasesClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
    {
      '1': 'expense',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'expense',
      '17': true
    },
  ],
  '8': [
    {'1': '_note'},
    {'1': '_expense'},
  ],
};

/// Descriptor for `PurchasesClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesCloseDescriptor = $convert.base64Decode(
    'Cg5QdXJjaGFzZXNDbG9zZRIOCgJpZBgBIAEoDFICaWQSFwoEbm90ZRgCIAEoCUgAUgRub3RliA'
    'EBEh0KB2V4cGVuc2UYAyABKAxIAVIHZXhwZW5zZYgBAUIHCgVfbm90ZUIKCghfZXhwZW5zZQ==');

@$core.Deprecated('Use purchasesDiscardDescriptor instead')
const PurchasesDiscard$json = {
  '1': 'PurchasesDiscard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PurchasesDiscard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesDiscardDescriptor =
    $convert.base64Decode('ChBQdXJjaGFzZXNEaXNjYXJkEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use needsAddDescriptor instead')
const NeedsAdd$json = {
  '1': 'NeedsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'purchase', '3': 2, '4': 1, '5': 12, '10': 'purchase'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'quantity', '3': 4, '4': 1, '5': 18, '10': 'quantity'},
    {'1': 'unit', '3': 5, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'price', '3': 6, '4': 1, '5': 18, '10': 'price'},
    {'1': 'kind', '3': 7, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
    {'1': 'position', '3': 8, '4': 1, '5': 18, '10': 'position'},
  ],
  '8': [
    {'1': '_kind'},
  ],
};

/// Descriptor for `NeedsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List needsAddDescriptor = $convert.base64Decode(
    'CghOZWVkc0FkZBIOCgJpZBgBIAEoDFICaWQSGgoIcHVyY2hhc2UYAiABKAxSCHB1cmNoYXNlEh'
    'IKBG5hbWUYAyABKAlSBG5hbWUSGgoIcXVhbnRpdHkYBCABKBJSCHF1YW50aXR5EhIKBHVuaXQY'
    'BSABKAlSBHVuaXQSFAoFcHJpY2UYBiABKBJSBXByaWNlEhcKBGtpbmQYByABKBJIAFIEa2luZI'
    'gBARIaCghwb3NpdGlvbhgIIAEoElIIcG9zaXRpb25CBwoFX2tpbmQ=');

@$core.Deprecated('Use needsEditDescriptor instead')
const NeedsEdit$json = {
  '1': 'NeedsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'quantity', '3': 3, '4': 1, '5': 18, '10': 'quantity'},
    {'1': 'unit', '3': 4, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'price', '3': 5, '4': 1, '5': 18, '10': 'price'},
    {'1': 'kind', '3': 6, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
  ],
  '8': [
    {'1': '_kind'},
  ],
};

/// Descriptor for `NeedsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List needsEditDescriptor = $convert.base64Decode(
    'CglOZWVkc0VkaXQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSGgoIcXVhbn'
    'RpdHkYAyABKBJSCHF1YW50aXR5EhIKBHVuaXQYBCABKAlSBHVuaXQSFAoFcHJpY2UYBSABKBJS'
    'BXByaWNlEhcKBGtpbmQYBiABKBJIAFIEa2luZIgBAUIHCgVfa2luZA==');

@$core.Deprecated('Use needsRemoveDescriptor instead')
const NeedsRemove$json = {
  '1': 'NeedsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `NeedsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List needsRemoveDescriptor =
    $convert.base64Decode('CgtOZWVkc1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use needsLinkDescriptor instead')
const NeedsLink$json = {
  '1': 'NeedsLink',
  '2': [
    {'1': 'need', '3': 1, '4': 1, '5': 12, '10': 'need'},
    {'1': 'stock', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'stock', '17': true},
  ],
  '8': [
    {'1': '_stock'},
  ],
};

/// Descriptor for `NeedsLink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List needsLinkDescriptor = $convert.base64Decode(
    'CglOZWVkc0xpbmsSEgoEbmVlZBgBIAEoDFIEbmVlZBIZCgVzdG9jaxgCIAEoDEgAUgVzdG9ja4'
    'gBAUIICgZfc3RvY2s=');

@$core.Deprecated('Use deliveriesReceiveDescriptor instead')
const DeliveriesReceive$json = {
  '1': 'DeliveriesReceive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'need', '3': 2, '4': 1, '5': 12, '10': 'need'},
    {'1': 'quantity', '3': 3, '4': 1, '5': 18, '10': 'quantity'},
    {'1': 'price', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'price', '17': true},
    {'1': 'day', '3': 5, '4': 1, '5': 18, '10': 'day'},
    {'1': 'note', '3': 6, '4': 1, '5': 9, '9': 1, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_price'},
    {'1': '_note'},
  ],
};

/// Descriptor for `DeliveriesReceive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deliveriesReceiveDescriptor = $convert.base64Decode(
    'ChFEZWxpdmVyaWVzUmVjZWl2ZRIOCgJpZBgBIAEoDFICaWQSEgoEbmVlZBgCIAEoDFIEbmVlZB'
    'IaCghxdWFudGl0eRgDIAEoElIIcXVhbnRpdHkSGQoFcHJpY2UYBCABKBJIAFIFcHJpY2WIAQES'
    'EAoDZGF5GAUgASgSUgNkYXkSFwoEbm90ZRgGIAEoCUgBUgRub3RliAEBQggKBl9wcmljZUIHCg'
    'Vfbm90ZQ==');

@$core.Deprecated('Use paySetDescriptor instead')
const PaySet$json = {
  '1': 'PaySet',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {'1': 'basic', '3': 2, '4': 1, '5': 18, '10': 'basic'},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `PaySet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paySetDescriptor = $convert.base64Decode(
    'CgZQYXlTZXQSEgoEdXNlchgBIAEoDFIEdXNlchIUCgViYXNpYxgCIAEoElIFYmFzaWMSFwoEbm'
    '90ZRgDIAEoCUgAUgRub3RliAEBQgcKBV9ub3Rl');

@$core.Deprecated('Use paySaveDescriptor instead')
const PaySave$json = {
  '1': 'PaySave',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {'1': 'basic', '3': 2, '4': 1, '5': 18, '10': 'basic'},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
    {
      '1': 'lines',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.PaySave.LinesItem',
      '10': 'lines'
    },
  ],
  '3': [PaySave_LinesItem$json],
  '8': [
    {'1': '_note'},
  ],
};

@$core.Deprecated('Use paySaveDescriptor instead')
const PaySave_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
  ],
};

/// Descriptor for `PaySave`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paySaveDescriptor = $convert.base64Decode(
    'CgdQYXlTYXZlEhIKBHVzZXIYASABKAxSBHVzZXISFAoFYmFzaWMYAiABKBJSBWJhc2ljEhcKBG'
    '5vdGUYAyABKAlIAFIEbm90ZYgBARI5CgVsaW5lcxgEIAMoCzIjLmVkdXhhbC5zY2hvb2wudjEu'
    'UGF5U2F2ZS5MaW5lc0l0ZW1SBWxpbmVzGksKCUxpbmVzSXRlbRISCgRraW5kGAEgASgSUgRraW'
    '5kEhIKBG5hbWUYAiABKAlSBG5hbWUSFgoGYW1vdW50GAMgASgSUgZhbW91bnRCBwoFX25vdGU=');

@$core.Deprecated('Use payManyDescriptor instead')
const PayMany$json = {
  '1': 'PayMany',
  '2': [
    {'1': 'users', '3': 1, '4': 3, '5': 12, '10': 'users'},
    {'1': 'basic', '3': 2, '4': 1, '5': 18, '10': 'basic'},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `PayMany`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List payManyDescriptor = $convert.base64Decode(
    'CgdQYXlNYW55EhQKBXVzZXJzGAEgAygMUgV1c2VycxIUCgViYXNpYxgCIAEoElIFYmFzaWMSFw'
    'oEbm90ZRgDIAEoCUgAUgRub3RliAEBQgcKBV9ub3Rl');

@$core.Deprecated('Use adjustsAddDescriptor instead')
const AdjustsAdd$json = {
  '1': 'AdjustsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'name', '3': 4, '4': 1, '5': 9, '10': 'name'},
    {'1': 'amount', '3': 5, '4': 1, '5': 18, '10': 'amount'},
  ],
};

/// Descriptor for `AdjustsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adjustsAddDescriptor = $convert.base64Decode(
    'CgpBZGp1c3RzQWRkEg4KAmlkGAEgASgMUgJpZBISCgR1c2VyGAIgASgMUgR1c2VyEhIKBGtpbm'
    'QYAyABKBJSBGtpbmQSEgoEbmFtZRgEIAEoCVIEbmFtZRIWCgZhbW91bnQYBSABKBJSBmFtb3Vu'
    'dA==');

@$core.Deprecated('Use adjustsRemoveDescriptor instead')
const AdjustsRemove$json = {
  '1': 'AdjustsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AdjustsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adjustsRemoveDescriptor =
    $convert.base64Decode('Cg1BZGp1c3RzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use runsCreateDescriptor instead')
const RunsCreate$json = {
  '1': 'RunsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'month', '3': 2, '4': 1, '5': 18, '10': 'month'},
  ],
};

/// Descriptor for `RunsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsCreateDescriptor = $convert.base64Decode(
    'CgpSdW5zQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBIUCgVtb250aBgCIAEoElIFbW9udGg=');

@$core.Deprecated('Use runsRefreshDescriptor instead')
const RunsRefresh$json = {
  '1': 'RunsRefresh',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RunsRefresh`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsRefreshDescriptor =
    $convert.base64Decode('CgtSdW5zUmVmcmVzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use runsApproveDescriptor instead')
const RunsApprove$json = {
  '1': 'RunsApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RunsApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsApproveDescriptor =
    $convert.base64Decode('CgtSdW5zQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use runsPayDescriptor instead')
const RunsPay$json = {
  '1': 'RunsPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'method', '3': 2, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `RunsPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsPayDescriptor = $convert.base64Decode(
    'CgdSdW5zUGF5Eg4KAmlkGAEgASgMUgJpZBIWCgZtZXRob2QYAiABKBJSBm1ldGhvZBIhCglyZW'
    'ZlcmVuY2UYAyABKAlIAFIJcmVmZXJlbmNliAEBQgwKCl9yZWZlcmVuY2U=');

@$core.Deprecated('Use runsRepayDescriptor instead')
const RunsRepay$json = {
  '1': 'RunsRepay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'expense', '3': 3, '4': 1, '5': 12, '10': 'expense'},
    {'1': 'method', '3': 4, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `RunsRepay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsRepayDescriptor = $convert.base64Decode(
    'CglSdW5zUmVwYXkSDgoCaWQYASABKAxSAmlkEhIKBHVzZXIYAiABKAxSBHVzZXISGAoHZXhwZW'
    '5zZRgDIAEoDFIHZXhwZW5zZRIWCgZtZXRob2QYBCABKBJSBm1ldGhvZBIhCglyZWZlcmVuY2UY'
    'BSABKAlIAFIJcmVmZXJlbmNliAEBQgwKCl9yZWZlcmVuY2U=');

@$core.Deprecated('Use runsDiscardDescriptor instead')
const RunsDiscard$json = {
  '1': 'RunsDiscard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RunsDiscard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsDiscardDescriptor =
    $convert.base64Decode('CgtSdW5zRGlzY2FyZBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use runsRecoverDescriptor instead')
const RunsRecover$json = {
  '1': 'RunsRecover',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'advance', '3': 3, '4': 1, '5': 12, '10': 'advance'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
  ],
};

/// Descriptor for `RunsRecover`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsRecoverDescriptor = $convert.base64Decode(
    'CgtSdW5zUmVjb3ZlchIOCgJpZBgBIAEoDFICaWQSEgoEdXNlchgCIAEoDFIEdXNlchIYCgdhZH'
    'ZhbmNlGAMgASgMUgdhZHZhbmNlEhYKBmFtb3VudBgEIAEoElIGYW1vdW50');

@$core.Deprecated('Use runsBackDescriptor instead')
const RunsBack$json = {
  '1': 'RunsBack',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `RunsBack`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List runsBackDescriptor = $convert.base64Decode(
    'CghSdW5zQmFjaxIOCgJpZBgBIAEoDFICaWQSGwoGcmVhc29uGAIgASgJSABSBnJlYXNvbogBAU'
    'IJCgdfcmVhc29u');

@$core.Deprecated('Use closingsCloseDescriptor instead')
const ClosingsClose$json = {
  '1': 'ClosingsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'term', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'term', '17': true},
    {'1': 'month', '3': 4, '4': 1, '5': 18, '9': 1, '10': 'month', '17': true},
  ],
  '8': [
    {'1': '_term'},
    {'1': '_month'},
  ],
};

/// Descriptor for `ClosingsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List closingsCloseDescriptor = $convert.base64Decode(
    'Cg1DbG9zaW5nc0Nsb3NlEg4KAmlkGAEgASgMUgJpZBISCgRraW5kGAIgASgSUgRraW5kEhcKBH'
    'Rlcm0YAyABKAxIAFIEdGVybYgBARIZCgVtb250aBgEIAEoEkgBUgVtb250aIgBAUIHCgVfdGVy'
    'bUIICgZfbW9udGg=');

@$core.Deprecated('Use closingsReopenDescriptor instead')
const ClosingsReopen$json = {
  '1': 'ClosingsReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `ClosingsReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List closingsReopenDescriptor = $convert.base64Decode(
    'Cg5DbG9zaW5nc1Jlb3BlbhIOCgJpZBgBIAEoDFICaWQSFgoGcmVhc29uGAIgASgJUgZyZWFzb2'
    '4=');

@$core.Deprecated('Use advancesRequestDescriptor instead')
const AdvancesRequest$json = {
  '1': 'AdvancesRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'amount', '3': 2, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'months', '3': 3, '4': 1, '5': 18, '10': 'months'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `AdvancesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancesRequestDescriptor = $convert.base64Decode(
    'Cg9BZHZhbmNlc1JlcXVlc3QSDgoCaWQYASABKAxSAmlkEhYKBmFtb3VudBgCIAEoElIGYW1vdW'
    '50EhYKBm1vbnRocxgDIAEoElIGbW9udGhzEhYKBnJlYXNvbhgEIAEoCVIGcmVhc29u');

@$core.Deprecated('Use advancesWithdrawDescriptor instead')
const AdvancesWithdraw$json = {
  '1': 'AdvancesWithdraw',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AdvancesWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancesWithdrawDescriptor =
    $convert.base64Decode('ChBBZHZhbmNlc1dpdGhkcmF3Eg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use advancesApproveDescriptor instead')
const AdvancesApprove$json = {
  '1': 'AdvancesApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'amount',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'amount',
      '17': true
    },
    {
      '1': 'months',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'months',
      '17': true
    },
    {'1': 'note', '3': 4, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
    {'1': 'over', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'over', '17': true},
  ],
  '8': [
    {'1': '_amount'},
    {'1': '_months'},
    {'1': '_note'},
    {'1': '_over'},
  ],
};

/// Descriptor for `AdvancesApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancesApproveDescriptor = $convert.base64Decode(
    'Cg9BZHZhbmNlc0FwcHJvdmUSDgoCaWQYASABKAxSAmlkEhsKBmFtb3VudBgCIAEoEkgAUgZhbW'
    '91bnSIAQESGwoGbW9udGhzGAMgASgSSAFSBm1vbnRoc4gBARIXCgRub3RlGAQgASgJSAJSBG5v'
    'dGWIAQESFwoEb3ZlchgFIAEoCUgDUgRvdmVyiAEBQgkKB19hbW91bnRCCQoHX21vbnRoc0IHCg'
    'Vfbm90ZUIHCgVfb3Zlcg==');

@$core.Deprecated('Use advancesRefuseDescriptor instead')
const AdvancesRefuse$json = {
  '1': 'AdvancesRefuse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `AdvancesRefuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancesRefuseDescriptor = $convert.base64Decode(
    'Cg5BZHZhbmNlc1JlZnVzZRIOCgJpZBgBIAEoDFICaWQSFgoGcmVhc29uGAIgASgJUgZyZWFzb2'
    '4=');

@$core.Deprecated('Use advancesPayDescriptor instead')
const AdvancesPay$json = {
  '1': 'AdvancesPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'expense', '3': 2, '4': 1, '5': 12, '10': 'expense'},
    {'1': 'method', '3': 3, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `AdvancesPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancesPayDescriptor = $convert.base64Decode(
    'CgtBZHZhbmNlc1BheRIOCgJpZBgBIAEoDFICaWQSGAoHZXhwZW5zZRgCIAEoDFIHZXhwZW5zZR'
    'IWCgZtZXRob2QYAyABKBJSBm1ldGhvZBIhCglyZWZlcmVuY2UYBCABKAlIAFIJcmVmZXJlbmNl'
    'iAEBQgwKCl9yZWZlcmVuY2U=');

@$core.Deprecated('Use chargesAddDescriptor instead')
const ChargesAdd$json = {
  '1': 'ChargesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'run', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'run', '17': true},
    {'1': 'month', '3': 4, '4': 1, '5': 18, '9': 1, '10': 'month', '17': true},
    {'1': 'kind', '3': 5, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'reason', '3': 6, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'amount', '3': 7, '4': 1, '5': 18, '10': 'amount'},
  ],
  '8': [
    {'1': '_run'},
    {'1': '_month'},
  ],
};

/// Descriptor for `ChargesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chargesAddDescriptor = $convert.base64Decode(
    'CgpDaGFyZ2VzQWRkEg4KAmlkGAEgASgMUgJpZBISCgR1c2VyGAIgASgMUgR1c2VyEhUKA3J1bh'
    'gDIAEoDEgAUgNydW6IAQESGQoFbW9udGgYBCABKBJIAVIFbW9udGiIAQESEgoEa2luZBgFIAEo'
    'ElIEa2luZBIWCgZyZWFzb24YBiABKAlSBnJlYXNvbhIWCgZhbW91bnQYByABKBJSBmFtb3VudE'
    'IGCgRfcnVuQggKBl9tb250aA==');

@$core.Deprecated('Use chargesRemoveDescriptor instead')
const ChargesRemove$json = {
  '1': 'ChargesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ChargesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chargesRemoveDescriptor =
    $convert.base64Decode('Cg1DaGFyZ2VzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use payrulesSetDescriptor instead')
const PayrulesSet$json = {
  '1': 'PayrulesSet',
  '2': [
    {'1': 'cap', '3': 1, '4': 1, '5': 18, '10': 'cap'},
    {'1': 'open', '3': 2, '4': 1, '5': 18, '10': 'open'},
    {'1': 'months', '3': 3, '4': 1, '5': 18, '10': 'months'},
  ],
};

/// Descriptor for `PayrulesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List payrulesSetDescriptor = $convert.base64Decode(
    'CgtQYXlydWxlc1NldBIQCgNjYXAYASABKBJSA2NhcBISCgRvcGVuGAIgASgSUgRvcGVuEhYKBm'
    '1vbnRocxgDIAEoElIGbW9udGhz');

@$core.Deprecated('Use disputesOpenDescriptor instead')
const DisputesOpen$json = {
  '1': 'DisputesOpen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'receipt', '3': 2, '4': 1, '5': 12, '10': 'receipt'},
    {'1': 'claim', '3': 3, '4': 1, '5': 18, '10': 'claim'},
    {'1': 'got', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'got', '17': true},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_got'},
    {'1': '_note'},
  ],
};

/// Descriptor for `DisputesOpen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesOpenDescriptor = $convert.base64Decode(
    'CgxEaXNwdXRlc09wZW4SDgoCaWQYASABKAxSAmlkEhgKB3JlY2VpcHQYAiABKAxSB3JlY2VpcH'
    'QSFAoFY2xhaW0YAyABKBJSBWNsYWltEhUKA2dvdBgEIAEoEkgAUgNnb3SIAQESFwoEbm90ZRgF'
    'IAEoCUgBUgRub3RliAEBQgYKBF9nb3RCBwoFX25vdGU=');

@$core.Deprecated('Use disputesBehalfDescriptor instead')
const DisputesBehalf$json = {
  '1': 'DisputesBehalf',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'receipt', '3': 2, '4': 1, '5': 12, '10': 'receipt'},
    {'1': 'claim', '3': 3, '4': 1, '5': 18, '10': 'claim'},
    {'1': 'got', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'got', '17': true},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_got'},
    {'1': '_note'},
  ],
};

/// Descriptor for `DisputesBehalf`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesBehalfDescriptor = $convert.base64Decode(
    'Cg5EaXNwdXRlc0JlaGFsZhIOCgJpZBgBIAEoDFICaWQSGAoHcmVjZWlwdBgCIAEoDFIHcmVjZW'
    'lwdBIUCgVjbGFpbRgDIAEoElIFY2xhaW0SFQoDZ290GAQgASgSSABSA2dvdIgBARIXCgRub3Rl'
    'GAUgASgJSAFSBG5vdGWIAQFCBgoEX2dvdEIHCgVfbm90ZQ==');

@$core.Deprecated('Use disputesAnswerDescriptor instead')
const DisputesAnswer$json = {
  '1': 'DisputesAnswer',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'step', '3': 2, '4': 1, '5': 12, '10': 'step'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '10': 'text'},
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
    {
      '1': 'amount',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'amount',
      '17': true
    },
    {
      '1': 'picture',
      '3': 6,
      '4': 1,
      '5': 8,
      '9': 2,
      '10': 'picture',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_amount'},
    {'1': '_picture'},
  ],
};

/// Descriptor for `DisputesAnswer`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesAnswerDescriptor = $convert.base64Decode(
    'Cg5EaXNwdXRlc0Fuc3dlchIOCgJpZBgBIAEoDFICaWQSEgoEc3RlcBgCIAEoDFIEc3RlcBISCg'
    'R0ZXh0GAMgASgJUgR0ZXh0EiEKCXJlZmVyZW5jZRgEIAEoCUgAUglyZWZlcmVuY2WIAQESGwoG'
    'YW1vdW50GAUgASgSSAFSBmFtb3VudIgBARIdCgdwaWN0dXJlGAYgASgISAJSB3BpY3R1cmWIAQ'
    'FCDAoKX3JlZmVyZW5jZUIJCgdfYW1vdW50QgoKCF9waWN0dXJl');

@$core.Deprecated('Use disputesAgreeDescriptor instead')
const DisputesAgree$json = {
  '1': 'DisputesAgree',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '10': 'note'},
    {'1': 'got', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'got', '17': true},
  ],
  '8': [
    {'1': '_got'},
  ],
};

/// Descriptor for `DisputesAgree`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesAgreeDescriptor = $convert.base64Decode(
    'Cg1EaXNwdXRlc0FncmVlEg4KAmlkGAEgASgMUgJpZBISCgRub3RlGAIgASgJUgRub3RlEhUKA2'
    'dvdBgDIAEoEkgAUgNnb3SIAQFCBgoEX2dvdA==');

@$core.Deprecated('Use disputesGotDescriptor instead')
const DisputesGot$json = {
  '1': 'DisputesGot',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `DisputesGot`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesGotDescriptor = $convert.base64Decode(
    'CgtEaXNwdXRlc0dvdBIOCgJpZBgBIAEoDFICaWQSFwoEbm90ZRgCIAEoCUgAUgRub3RliAEBQg'
    'cKBV9ub3Rl');

@$core.Deprecated('Use disputesStillDescriptor instead')
const DisputesStill$json = {
  '1': 'DisputesStill',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `DisputesStill`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesStillDescriptor = $convert.base64Decode(
    'Cg1EaXNwdXRlc1N0aWxsEg4KAmlkGAEgASgMUgJpZBIXCgRub3RlGAIgASgJSABSBG5vdGWIAQ'
    'FCBwoFX25vdGU=');

@$core.Deprecated('Use disputesDecideDescriptor instead')
const DisputesDecide$json = {
  '1': 'DisputesDecide',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'step', '3': 2, '4': 1, '5': 12, '10': 'step'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'proof', '3': 4, '4': 1, '5': 9, '10': 'proof'},
    {
      '1': 'reference',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
    {
      '1': 'picture',
      '3': 6,
      '4': 1,
      '5': 8,
      '9': 1,
      '10': 'picture',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_picture'},
  ],
};

/// Descriptor for `DisputesDecide`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesDecideDescriptor = $convert.base64Decode(
    'Cg5EaXNwdXRlc0RlY2lkZRIOCgJpZBgBIAEoDFICaWQSEgoEc3RlcBgCIAEoDFIEc3RlcBIWCg'
    'ZyZWFzb24YAyABKAlSBnJlYXNvbhIUCgVwcm9vZhgEIAEoCVIFcHJvb2YSIQoJcmVmZXJlbmNl'
    'GAUgASgJSABSCXJlZmVyZW5jZYgBARIdCgdwaWN0dXJlGAYgASgISAFSB3BpY3R1cmWIAQFCDA'
    'oKX3JlZmVyZW5jZUIKCghfcGljdHVyZQ==');

@$core.Deprecated('Use disputesWithdrawDescriptor instead')
const DisputesWithdraw$json = {
  '1': 'DisputesWithdraw',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `DisputesWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesWithdrawDescriptor = $convert.base64Decode(
    'ChBEaXNwdXRlc1dpdGhkcmF3Eg4KAmlkGAEgASgMUgJpZBIXCgRub3RlGAIgASgJSABSBG5vdG'
    'WIAQFCBwoFX25vdGU=');

@$core.Deprecated('Use disputesReopenDescriptor instead')
const DisputesReopen$json = {
  '1': 'DisputesReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '10': 'note'},
  ],
};

/// Descriptor for `DisputesReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesReopenDescriptor = $convert.base64Decode(
    'Cg5EaXNwdXRlc1Jlb3BlbhIOCgJpZBgBIAEoDFICaWQSEgoEbm90ZRgCIAEoCVIEbm90ZQ==');

@$core.Deprecated('Use disputesNoteDescriptor instead')
const DisputesNote$json = {
  '1': 'DisputesNote',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'step', '3': 2, '4': 1, '5': 12, '10': 'step'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'text', '17': true},
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'reference',
      '17': true
    },
    {
      '1': 'picture',
      '3': 5,
      '4': 1,
      '5': 8,
      '9': 2,
      '10': 'picture',
      '17': true
    },
  ],
  '8': [
    {'1': '_text'},
    {'1': '_reference'},
    {'1': '_picture'},
  ],
};

/// Descriptor for `DisputesNote`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesNoteDescriptor = $convert.base64Decode(
    'CgxEaXNwdXRlc05vdGUSDgoCaWQYASABKAxSAmlkEhIKBHN0ZXAYAiABKAxSBHN0ZXASFwoEdG'
    'V4dBgDIAEoCUgAUgR0ZXh0iAEBEiEKCXJlZmVyZW5jZRgEIAEoCUgBUglyZWZlcmVuY2WIAQES'
    'HQoHcGljdHVyZRgFIAEoCEgCUgdwaWN0dXJliAEBQgcKBV90ZXh0QgwKCl9yZWZlcmVuY2VCCg'
    'oIX3BpY3R1cmU=');

@$core.Deprecated('Use disputesLateDescriptor instead')
const DisputesLate$json = {
  '1': 'DisputesLate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'how', '3': 2, '4': 1, '5': 18, '10': 'how'},
    {
      '1': 'reference',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
    {'1': 'note', '3': 4, '4': 1, '5': 9, '10': 'note'},
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `DisputesLate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disputesLateDescriptor = $convert.base64Decode(
    'CgxEaXNwdXRlc0xhdGUSDgoCaWQYASABKAxSAmlkEhAKA2hvdxgCIAEoElIDaG93EiEKCXJlZm'
    'VyZW5jZRgDIAEoCUgAUglyZWZlcmVuY2WIAQESEgoEbm90ZRgEIAEoCVIEbm90ZUIMCgpfcmVm'
    'ZXJlbmNl');

@$core.Deprecated('Use disbursementsPrepareDescriptor instead')
const DisbursementsPrepare$json = {
  '1': 'DisbursementsPrepare',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'purpose', '3': 2, '4': 1, '5': 18, '10': 'purpose'},
    {'1': 'user', '3': 3, '4': 1, '5': 12, '10': 'user'},
    {'1': 'run', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'run', '17': true},
    {'1': 'ref', '3': 5, '4': 1, '5': 12, '9': 1, '10': 'ref', '17': true},
    {
      '1': 'amount',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'amount',
      '17': true
    },
    {'1': 'provider', '3': 7, '4': 1, '5': 18, '10': 'provider'},
    {
      '1': 'method',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'method',
      '17': true
    },
    {'1': 'note', '3': 9, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_run'},
    {'1': '_ref'},
    {'1': '_amount'},
    {'1': '_method'},
    {'1': '_note'},
  ],
};

/// Descriptor for `DisbursementsPrepare`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsPrepareDescriptor = $convert.base64Decode(
    'ChREaXNidXJzZW1lbnRzUHJlcGFyZRIOCgJpZBgBIAEoDFICaWQSGAoHcHVycG9zZRgCIAEoEl'
    'IHcHVycG9zZRISCgR1c2VyGAMgASgMUgR1c2VyEhUKA3J1bhgEIAEoDEgAUgNydW6IAQESFQoD'
    'cmVmGAUgASgMSAFSA3JlZogBARIbCgZhbW91bnQYBiABKBJIAlIGYW1vdW50iAEBEhoKCHByb3'
    'ZpZGVyGAcgASgSUghwcm92aWRlchIbCgZtZXRob2QYCCABKBJIA1IGbWV0aG9kiAEBEhcKBG5v'
    'dGUYCSABKAlIBFIEbm90ZYgBAUIGCgRfcnVuQgYKBF9yZWZCCQoHX2Ftb3VudEIJCgdfbWV0aG'
    '9kQgcKBV9ub3Rl');

@$core.Deprecated('Use disbursementsApproveDescriptor instead')
const DisbursementsApprove$json = {
  '1': 'DisbursementsApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DisbursementsApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsApproveDescriptor = $convert
    .base64Decode('ChREaXNidXJzZW1lbnRzQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use disbursementsCancelDescriptor instead')
const DisbursementsCancel$json = {
  '1': 'DisbursementsCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `DisbursementsCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsCancelDescriptor = $convert.base64Decode(
    'ChNEaXNidXJzZW1lbnRzQ2FuY2VsEg4KAmlkGAEgASgMUgJpZBIbCgZyZWFzb24YAiABKAlIAF'
    'IGcmVhc29uiAEBQgkKB19yZWFzb24=');

@$core.Deprecated('Use disbursementsRetryDescriptor instead')
const DisbursementsRetry$json = {
  '1': 'DisbursementsRetry',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'previous', '3': 2, '4': 1, '5': 12, '10': 'previous'},
  ],
};

/// Descriptor for `DisbursementsRetry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsRetryDescriptor = $convert.base64Decode(
    'ChJEaXNidXJzZW1lbnRzUmV0cnkSDgoCaWQYASABKAxSAmlkEhoKCHByZXZpb3VzGAIgASgMUg'
    'hwcmV2aW91cw==');

@$core.Deprecated('Use disbursementsRecordDescriptor instead')
const DisbursementsRecord$json = {
  '1': 'DisbursementsRecord',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'receipt',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'receipt',
      '17': true
    },
  ],
  '8': [
    {'1': '_receipt'},
  ],
};

/// Descriptor for `DisbursementsRecord`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsRecordDescriptor = $convert.base64Decode(
    'ChNEaXNidXJzZW1lbnRzUmVjb3JkEg4KAmlkGAEgASgMUgJpZBIdCgdyZWNlaXB0GAIgASgJSA'
    'BSB3JlY2VpcHSIAQFCCgoIX3JlY2VpcHQ=');

@$core.Deprecated('Use disbursementsSettleDescriptor instead')
const DisbursementsSettle$json = {
  '1': 'DisbursementsSettle',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'paid', '3': 2, '4': 1, '5': 8, '10': 'paid'},
    {
      '1': 'receipt',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'receipt',
      '17': true
    },
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
  '8': [
    {'1': '_receipt'},
  ],
};

/// Descriptor for `DisbursementsSettle`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsSettleDescriptor = $convert.base64Decode(
    'ChNEaXNidXJzZW1lbnRzU2V0dGxlEg4KAmlkGAEgASgMUgJpZBISCgRwYWlkGAIgASgIUgRwYW'
    'lkEh0KB3JlY2VpcHQYAyABKAlIAFIHcmVjZWlwdIgBARIWCgZyZWFzb24YBCABKAlSBnJlYXNv'
    'bkIKCghfcmVjZWlwdA==');

@$core.Deprecated('Use disbursementsRecheckDescriptor instead')
const DisbursementsRecheck$json = {
  '1': 'DisbursementsRecheck',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DisbursementsRecheck`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsRecheckDescriptor = $convert
    .base64Decode('ChREaXNidXJzZW1lbnRzUmVjaGVjaxIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use disbursementsReverseDescriptor instead')
const DisbursementsReverse$json = {
  '1': 'DisbursementsReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `DisbursementsReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List disbursementsReverseDescriptor = $convert.base64Decode(
    'ChREaXNidXJzZW1lbnRzUmV2ZXJzZRIOCgJpZBgBIAEoDFICaWQSFgoGcmVhc29uGAIgASgJUg'
    'ZyZWFzb24=');

@$core.Deprecated('Use paysetLimitsDescriptor instead')
const PaysetLimits$json = {
  '1': 'PaysetLimits',
  '2': [
    {'1': 'per', '3': 1, '4': 1, '5': 18, '10': 'per'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
  ],
};

/// Descriptor for `PaysetLimits`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paysetLimitsDescriptor = $convert.base64Decode(
    'CgxQYXlzZXRMaW1pdHMSEAoDcGVyGAEgASgSUgNwZXISEAoDZGF5GAIgASgSUgNkYXk=');

@$core.Deprecated('Use paysetChannelDescriptor instead')
const PaysetChannel$json = {
  '1': 'PaysetChannel',
  '2': [
    {
      '1': 'channel',
      '3': 1,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'channel',
      '17': true
    },
  ],
  '8': [
    {'1': '_channel'},
  ],
};

/// Descriptor for `PaysetChannel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paysetChannelDescriptor = $convert.base64Decode(
    'Cg1QYXlzZXRDaGFubmVsEh0KB2NoYW5uZWwYASABKAxIAFIHY2hhbm5lbIgBAUIKCghfY2hhbm'
    '5lbA==');

@$core.Deprecated('Use paysetEnableDescriptor instead')
const PaysetEnable$json = {
  '1': 'PaysetEnable',
  '2': [
    {'1': 'enabled', '3': 1, '4': 1, '5': 8, '10': 'enabled'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `PaysetEnable`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paysetEnableDescriptor = $convert.base64Decode(
    'CgxQYXlzZXRFbmFibGUSGAoHZW5hYmxlZBgBIAEoCFIHZW5hYmxlZBIbCgZyZWFzb24YAiABKA'
    'lIAFIGcmVhc29uiAEBQgkKB19yZWFzb24=');

@$core.Deprecated('Use paysetPauseDescriptor instead')
const PaysetPause$json = {
  '1': 'PaysetPause',
  '2': [
    {'1': 'paused', '3': 1, '4': 1, '5': 8, '10': 'paused'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `PaysetPause`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paysetPauseDescriptor = $convert.base64Decode(
    'CgtQYXlzZXRQYXVzZRIWCgZwYXVzZWQYASABKAhSBnBhdXNlZBIbCgZyZWFzb24YAiABKAlIAF'
    'IGcmVhc29uiAEBQgkKB19yZWFzb24=');

@$core.Deprecated('Use reconResolveDescriptor instead')
const ReconResolve$json = {
  '1': 'ReconResolve',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '10': 'note'},
  ],
};

/// Descriptor for `ReconResolve`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconResolveDescriptor = $convert.base64Decode(
    'CgxSZWNvblJlc29sdmUSEAoDa2V5GAEgASgJUgNrZXkSEgoEbm90ZRgCIAEoCVIEbm90ZQ==');

@$core.Deprecated('Use staffloansRequestDescriptor instead')
const StaffloansRequest$json = {
  '1': 'StaffloansRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'amount', '3': 2, '4': 1, '5': 18, '10': 'amount'},
    {
      '1': 'monthly',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'monthly',
      '17': true
    },
    {
      '1': 'months',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'months',
      '17': true
    },
    {'1': 'first', '3': 5, '4': 1, '5': 18, '10': 'first'},
    {'1': 'reason', '3': 6, '4': 1, '5': 9, '10': 'reason'},
  ],
  '8': [
    {'1': '_monthly'},
    {'1': '_months'},
  ],
};

/// Descriptor for `StaffloansRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansRequestDescriptor = $convert.base64Decode(
    'ChFTdGFmZmxvYW5zUmVxdWVzdBIOCgJpZBgBIAEoDFICaWQSFgoGYW1vdW50GAIgASgSUgZhbW'
    '91bnQSHQoHbW9udGhseRgDIAEoEkgAUgdtb250aGx5iAEBEhsKBm1vbnRocxgEIAEoEkgBUgZt'
    'b250aHOIAQESFAoFZmlyc3QYBSABKBJSBWZpcnN0EhYKBnJlYXNvbhgGIAEoCVIGcmVhc29uQg'
    'oKCF9tb250aGx5QgkKB19tb250aHM=');

@$core.Deprecated('Use staffloansEnterDescriptor instead')
const StaffloansEnter$json = {
  '1': 'StaffloansEnter',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {
      '1': 'monthly',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'monthly',
      '17': true
    },
    {
      '1': 'months',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'months',
      '17': true
    },
    {'1': 'first', '3': 6, '4': 1, '5': 18, '10': 'first'},
    {'1': 'reason', '3': 7, '4': 1, '5': 9, '10': 'reason'},
  ],
  '8': [
    {'1': '_monthly'},
    {'1': '_months'},
  ],
};

/// Descriptor for `StaffloansEnter`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansEnterDescriptor = $convert.base64Decode(
    'Cg9TdGFmZmxvYW5zRW50ZXISDgoCaWQYASABKAxSAmlkEhIKBHVzZXIYAiABKAxSBHVzZXISFg'
    'oGYW1vdW50GAMgASgSUgZhbW91bnQSHQoHbW9udGhseRgEIAEoEkgAUgdtb250aGx5iAEBEhsK'
    'Bm1vbnRocxgFIAEoEkgBUgZtb250aHOIAQESFAoFZmlyc3QYBiABKBJSBWZpcnN0EhYKBnJlYX'
    'NvbhgHIAEoCVIGcmVhc29uQgoKCF9tb250aGx5QgkKB19tb250aHM=');

@$core.Deprecated('Use staffloansWithdrawDescriptor instead')
const StaffloansWithdraw$json = {
  '1': 'StaffloansWithdraw',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StaffloansWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansWithdrawDescriptor =
    $convert.base64Decode('ChJTdGFmZmxvYW5zV2l0aGRyYXcSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use staffloansApproveDescriptor instead')
const StaffloansApprove$json = {
  '1': 'StaffloansApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'amount',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'amount',
      '17': true
    },
    {
      '1': 'monthly',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'monthly',
      '17': true
    },
    {
      '1': 'months',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'months',
      '17': true
    },
    {'1': 'first', '3': 5, '4': 1, '5': 18, '9': 3, '10': 'first', '17': true},
    {'1': 'note', '3': 6, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_amount'},
    {'1': '_monthly'},
    {'1': '_months'},
    {'1': '_first'},
    {'1': '_note'},
  ],
};

/// Descriptor for `StaffloansApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansApproveDescriptor = $convert.base64Decode(
    'ChFTdGFmZmxvYW5zQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQSGwoGYW1vdW50GAIgASgSSABSBm'
    'Ftb3VudIgBARIdCgdtb250aGx5GAMgASgSSAFSB21vbnRobHmIAQESGwoGbW9udGhzGAQgASgS'
    'SAJSBm1vbnRoc4gBARIZCgVmaXJzdBgFIAEoEkgDUgVmaXJzdIgBARIXCgRub3RlGAYgASgJSA'
    'RSBG5vdGWIAQFCCQoHX2Ftb3VudEIKCghfbW9udGhseUIJCgdfbW9udGhzQggKBl9maXJzdEIH'
    'CgVfbm90ZQ==');

@$core.Deprecated('Use staffloansRefuseDescriptor instead')
const StaffloansRefuse$json = {
  '1': 'StaffloansRefuse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `StaffloansRefuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansRefuseDescriptor = $convert.base64Decode(
    'ChBTdGFmZmxvYW5zUmVmdXNlEg4KAmlkGAEgASgMUgJpZBIWCgZyZWFzb24YAiABKAlSBnJlYX'
    'Nvbg==');

@$core.Deprecated('Use staffloansAcceptDescriptor instead')
const StaffloansAccept$json = {
  '1': 'StaffloansAccept',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StaffloansAccept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansAcceptDescriptor =
    $convert.base64Decode('ChBTdGFmZmxvYW5zQWNjZXB0Eg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use staffloansPayDescriptor instead')
const StaffloansPay$json = {
  '1': 'StaffloansPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'expense', '3': 2, '4': 1, '5': 12, '10': 'expense'},
    {'1': 'method', '3': 3, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `StaffloansPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansPayDescriptor = $convert.base64Decode(
    'Cg1TdGFmZmxvYW5zUGF5Eg4KAmlkGAEgASgMUgJpZBIYCgdleHBlbnNlGAIgASgMUgdleHBlbn'
    'NlEhYKBm1ldGhvZBgDIAEoElIGbWV0aG9kEiEKCXJlZmVyZW5jZRgEIAEoCUgAUglyZWZlcmVu'
    'Y2WIAQFCDAoKX3JlZmVyZW5jZQ==');

@$core.Deprecated('Use staffloansChangeDescriptor instead')
const StaffloansChange$json = {
  '1': 'StaffloansChange',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'monthly', '3': 2, '4': 1, '5': 18, '10': 'monthly'},
    {'1': 'from', '3': 3, '4': 1, '5': 18, '10': 'from'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `StaffloansChange`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansChangeDescriptor = $convert.base64Decode(
    'ChBTdGFmZmxvYW5zQ2hhbmdlEg4KAmlkGAEgASgMUgJpZBIYCgdtb250aGx5GAIgASgSUgdtb2'
    '50aGx5EhIKBGZyb20YAyABKBJSBGZyb20SFgoGcmVhc29uGAQgASgJUgZyZWFzb24=');

@$core.Deprecated('Use staffloansSkipDescriptor instead')
const StaffloansSkip$json = {
  '1': 'StaffloansSkip',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'month', '3': 2, '4': 1, '5': 18, '10': 'month'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `StaffloansSkip`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansSkipDescriptor = $convert.base64Decode(
    'Cg5TdGFmZmxvYW5zU2tpcBIOCgJpZBgBIAEoDFICaWQSFAoFbW9udGgYAiABKBJSBW1vbnRoEh'
    'YKBnJlYXNvbhgDIAEoCVIGcmVhc29u');

@$core.Deprecated('Use staffloansRepayDescriptor instead')
const StaffloansRepay$json = {
  '1': 'StaffloansRepay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'amount', '3': 2, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'how', '3': 3, '4': 1, '5': 18, '10': 'how'},
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
  ],
};

/// Descriptor for `StaffloansRepay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansRepayDescriptor = $convert.base64Decode(
    'Cg9TdGFmZmxvYW5zUmVwYXkSDgoCaWQYASABKAxSAmlkEhYKBmFtb3VudBgCIAEoElIGYW1vdW'
    '50EhAKA2hvdxgDIAEoElIDaG93EiEKCXJlZmVyZW5jZRgEIAEoCUgAUglyZWZlcmVuY2WIAQFC'
    'DAoKX3JlZmVyZW5jZQ==');

@$core.Deprecated('Use staffloansTakeallDescriptor instead')
const StaffloansTakeall$json = {
  '1': 'StaffloansTakeall',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'from', '3': 2, '4': 1, '5': 18, '10': 'from'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `StaffloansTakeall`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansTakeallDescriptor = $convert.base64Decode(
    'ChFTdGFmZmxvYW5zVGFrZWFsbBIOCgJpZBgBIAEoDFICaWQSEgoEZnJvbRgCIAEoElIEZnJvbR'
    'IWCgZyZWFzb24YAyABKAlSBnJlYXNvbg==');

@$core.Deprecated('Use staffloansWriteoffDescriptor instead')
const StaffloansWriteoff$json = {
  '1': 'StaffloansWriteoff',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `StaffloansWriteoff`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffloansWriteoffDescriptor = $convert.base64Decode(
    'ChJTdGFmZmxvYW5zV3JpdGVvZmYSDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcm'
    'Vhc29u');

@$core.Deprecated('Use loanlimitsSetDescriptor instead')
const LoanlimitsSet$json = {
  '1': 'LoanlimitsSet',
  '2': [
    {'1': 'months', '3': 1, '4': 1, '5': 18, '10': 'months'},
  ],
};

/// Descriptor for `LoanlimitsSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loanlimitsSetDescriptor = $convert
    .base64Decode('Cg1Mb2FubGltaXRzU2V0EhYKBm1vbnRocxgBIAEoElIGbW9udGhz');

@$core.Deprecated('Use loanlimitsExceptDescriptor instead')
const LoanlimitsExcept$json = {
  '1': 'LoanlimitsExcept',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `LoanlimitsExcept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loanlimitsExceptDescriptor = $convert.base64Decode(
    'ChBMb2FubGltaXRzRXhjZXB0Eg4KAmlkGAEgASgMUgJpZBISCgR1c2VyGAIgASgMUgR1c2VyEh'
    'YKBmFtb3VudBgDIAEoElIGYW1vdW50EhYKBnJlYXNvbhgEIAEoCVIGcmVhc29u');

@$core.Deprecated('Use loanlimitsUnexceptDescriptor instead')
const LoanlimitsUnexcept$json = {
  '1': 'LoanlimitsUnexcept',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `LoanlimitsUnexcept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loanlimitsUnexceptDescriptor =
    $convert.base64Decode('ChJMb2FubGltaXRzVW5leGNlcHQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use payreceiptsConfirmDescriptor instead')
const PayreceiptsConfirm$json = {
  '1': 'PayreceiptsConfirm',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PayreceiptsConfirm`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List payreceiptsConfirmDescriptor =
    $convert.base64Decode('ChJQYXlyZWNlaXB0c0NvbmZpcm0SDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use storesAddDescriptor instead')
const StoresAdd$json = {
  '1': 'StoresAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `StoresAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List storesAddDescriptor = $convert.base64Decode(
    'CglTdG9yZXNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSEgoEa2luZB'
    'gDIAEoElIEa2luZA==');

@$core.Deprecated('Use storesRenameDescriptor instead')
const StoresRename$json = {
  '1': 'StoresRename',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `StoresRename`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List storesRenameDescriptor = $convert.base64Decode(
    'CgxTdG9yZXNSZW5hbWUSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWU=');

@$core.Deprecated('Use stockAddDescriptor instead')
const StockAdd$json = {
  '1': 'StockAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'store', '3': 2, '4': 1, '5': 12, '10': 'store'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'unit', '3': 4, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'low', '3': 5, '4': 1, '5': 18, '10': 'low'},
    {'1': 'hazard', '3': 6, '4': 1, '5': 9, '9': 0, '10': 'hazard', '17': true},
    {'1': 'note', '3': 7, '4': 1, '5': 9, '9': 1, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_hazard'},
    {'1': '_note'},
  ],
};

/// Descriptor for `StockAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stockAddDescriptor = $convert.base64Decode(
    'CghTdG9ja0FkZBIOCgJpZBgBIAEoDFICaWQSFAoFc3RvcmUYAiABKAxSBXN0b3JlEhIKBG5hbW'
    'UYAyABKAlSBG5hbWUSEgoEdW5pdBgEIAEoCVIEdW5pdBIQCgNsb3cYBSABKBJSA2xvdxIbCgZo'
    'YXphcmQYBiABKAlIAFIGaGF6YXJkiAEBEhcKBG5vdGUYByABKAlIAVIEbm90ZYgBAUIJCgdfaG'
    'F6YXJkQgcKBV9ub3Rl');

@$core.Deprecated('Use stockArchiveDescriptor instead')
const StockArchive$json = {
  '1': 'StockArchive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'archived', '3': 2, '4': 1, '5': 8, '10': 'archived'},
  ],
};

/// Descriptor for `StockArchive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stockArchiveDescriptor = $convert.base64Decode(
    'CgxTdG9ja0FyY2hpdmUSDgoCaWQYASABKAxSAmlkEhoKCGFyY2hpdmVkGAIgASgIUghhcmNoaX'
    'ZlZA==');

@$core.Deprecated('Use stockEditDescriptor instead')
const StockEdit$json = {
  '1': 'StockEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'unit', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'unit', '17': true},
    {'1': 'low', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'low', '17': true},
    {'1': 'hazard', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'hazard', '17': true},
    {'1': 'note', '3': 6, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_unit'},
    {'1': '_low'},
    {'1': '_hazard'},
    {'1': '_note'},
  ],
};

/// Descriptor for `StockEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stockEditDescriptor = $convert.base64Decode(
    'CglTdG9ja0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBARIXCg'
    'R1bml0GAMgASgJSAFSBHVuaXSIAQESFQoDbG93GAQgASgSSAJSA2xvd4gBARIbCgZoYXphcmQY'
    'BSABKAlIA1IGaGF6YXJkiAEBEhcKBG5vdGUYBiABKAlIBFIEbm90ZYgBAUIHCgVfbmFtZUIHCg'
    'VfdW5pdEIGCgRfbG93QgkKB19oYXphcmRCBwoFX25vdGU=');

@$core.Deprecated('Use movementsReceiveDescriptor instead')
const MovementsReceive$json = {
  '1': 'MovementsReceive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'qty', '3': 3, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'cost', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'cost', '17': true},
    {'1': 'code', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'code', '17': true},
    {
      '1': 'expiry',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'expiry',
      '17': true
    },
    {'1': 'reason', '3': 7, '4': 1, '5': 9, '9': 3, '10': 'reason', '17': true},
    {
      '1': 'refkind',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'refkind',
      '17': true
    },
    {'1': 'ref', '3': 9, '4': 1, '5': 12, '9': 5, '10': 'ref', '17': true},
  ],
  '8': [
    {'1': '_cost'},
    {'1': '_code'},
    {'1': '_expiry'},
    {'1': '_reason'},
    {'1': '_refkind'},
    {'1': '_ref'},
  ],
};

/// Descriptor for `MovementsReceive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movementsReceiveDescriptor = $convert.base64Decode(
    'ChBNb3ZlbWVudHNSZWNlaXZlEg4KAmlkGAEgASgMUgJpZBISCgRpdGVtGAIgASgMUgRpdGVtEh'
    'AKA3F0eRgDIAEoElIDcXR5EhcKBGNvc3QYBCABKBJIAFIEY29zdIgBARIXCgRjb2RlGAUgASgJ'
    'SAFSBGNvZGWIAQESGwoGZXhwaXJ5GAYgASgSSAJSBmV4cGlyeYgBARIbCgZyZWFzb24YByABKA'
    'lIA1IGcmVhc29uiAEBEh0KB3JlZmtpbmQYCCABKBJIBFIHcmVma2luZIgBARIVCgNyZWYYCSAB'
    'KAxIBVIDcmVmiAEBQgcKBV9jb3N0QgcKBV9jb2RlQgkKB19leHBpcnlCCQoHX3JlYXNvbkIKCg'
    'hfcmVma2luZEIGCgRfcmVm');

@$core.Deprecated('Use movementsOutDescriptor instead')
const MovementsOut$json = {
  '1': 'MovementsOut',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'qty', '3': 4, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'batch', '3': 5, '4': 1, '5': 12, '9': 0, '10': 'batch', '17': true},
    {'1': 'cost', '3': 6, '4': 1, '5': 18, '9': 1, '10': 'cost', '17': true},
    {'1': 'reason', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'reason', '17': true},
    {
      '1': 'refkind',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'refkind',
      '17': true
    },
    {'1': 'ref', '3': 9, '4': 1, '5': 12, '9': 4, '10': 'ref', '17': true},
  ],
  '8': [
    {'1': '_batch'},
    {'1': '_cost'},
    {'1': '_reason'},
    {'1': '_refkind'},
    {'1': '_ref'},
  ],
};

/// Descriptor for `MovementsOut`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movementsOutDescriptor = $convert.base64Decode(
    'CgxNb3ZlbWVudHNPdXQSDgoCaWQYASABKAxSAmlkEhIKBGl0ZW0YAiABKAxSBGl0ZW0SEgoEa2'
    'luZBgDIAEoElIEa2luZBIQCgNxdHkYBCABKBJSA3F0eRIZCgViYXRjaBgFIAEoDEgAUgViYXRj'
    'aIgBARIXCgRjb3N0GAYgASgSSAFSBGNvc3SIAQESGwoGcmVhc29uGAcgASgJSAJSBnJlYXNvbo'
    'gBARIdCgdyZWZraW5kGAggASgSSANSB3JlZmtpbmSIAQESFQoDcmVmGAkgASgMSARSA3JlZogB'
    'AUIICgZfYmF0Y2hCBwoFX2Nvc3RCCQoHX3JlYXNvbkIKCghfcmVma2luZEIGCgRfcmVm');

@$core.Deprecated('Use movementsBackDescriptor instead')
const MovementsBack$json = {
  '1': 'MovementsBack',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'qty', '3': 3, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'batch', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'batch', '17': true},
    {'1': 'reason', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'reason', '17': true},
    {
      '1': 'refkind',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'refkind',
      '17': true
    },
    {'1': 'ref', '3': 7, '4': 1, '5': 12, '9': 3, '10': 'ref', '17': true},
  ],
  '8': [
    {'1': '_batch'},
    {'1': '_reason'},
    {'1': '_refkind'},
    {'1': '_ref'},
  ],
};

/// Descriptor for `MovementsBack`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movementsBackDescriptor = $convert.base64Decode(
    'Cg1Nb3ZlbWVudHNCYWNrEg4KAmlkGAEgASgMUgJpZBISCgRpdGVtGAIgASgMUgRpdGVtEhAKA3'
    'F0eRgDIAEoElIDcXR5EhkKBWJhdGNoGAQgASgMSABSBWJhdGNoiAEBEhsKBnJlYXNvbhgFIAEo'
    'CUgBUgZyZWFzb26IAQESHQoHcmVma2luZBgGIAEoEkgCUgdyZWZraW5kiAEBEhUKA3JlZhgHIA'
    'EoDEgDUgNyZWaIAQFCCAoGX2JhdGNoQgkKB19yZWFzb25CCgoIX3JlZmtpbmRCBgoEX3JlZg==');

@$core.Deprecated('Use movementsMoveDescriptor instead')
const MovementsMove$json = {
  '1': 'MovementsMove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'into', '3': 2, '4': 1, '5': 12, '10': 'into'},
    {'1': 'item', '3': 3, '4': 1, '5': 12, '10': 'item'},
    {'1': 'to', '3': 4, '4': 1, '5': 12, '10': 'to'},
    {'1': 'qty', '3': 5, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'batch', '3': 6, '4': 1, '5': 12, '9': 0, '10': 'batch', '17': true},
    {'1': 'reason', '3': 7, '4': 1, '5': 9, '9': 1, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_batch'},
    {'1': '_reason'},
  ],
};

/// Descriptor for `MovementsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movementsMoveDescriptor = $convert.base64Decode(
    'Cg1Nb3ZlbWVudHNNb3ZlEg4KAmlkGAEgASgMUgJpZBISCgRpbnRvGAIgASgMUgRpbnRvEhIKBG'
    'l0ZW0YAyABKAxSBGl0ZW0SDgoCdG8YBCABKAxSAnRvEhAKA3F0eRgFIAEoElIDcXR5EhkKBWJh'
    'dGNoGAYgASgMSABSBWJhdGNoiAEBEhsKBnJlYXNvbhgHIAEoCUgBUgZyZWFzb26IAQFCCAoGX2'
    'JhdGNoQgkKB19yZWFzb24=');

@$core.Deprecated('Use movementsFixDescriptor instead')
const MovementsFix$json = {
  '1': 'MovementsFix',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'delta', '3': 3, '4': 1, '5': 18, '10': 'delta'},
    {'1': 'batch', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'batch', '17': true},
    {'1': 'reason', '3': 5, '4': 1, '5': 9, '10': 'reason'},
  ],
  '8': [
    {'1': '_batch'},
  ],
};

/// Descriptor for `MovementsFix`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movementsFixDescriptor = $convert.base64Decode(
    'CgxNb3ZlbWVudHNGaXgSDgoCaWQYASABKAxSAmlkEhIKBGl0ZW0YAiABKAxSBGl0ZW0SFAoFZG'
    'VsdGEYAyABKBJSBWRlbHRhEhkKBWJhdGNoGAQgASgMSABSBWJhdGNoiAEBEhYKBnJlYXNvbhgF'
    'IAEoCVIGcmVhc29uQggKBl9iYXRjaA==');

@$core.Deprecated('Use countsCountDescriptor instead')
const CountsCount$json = {
  '1': 'CountsCount',
  '2': [
    {'1': 'store', '3': 1, '4': 1, '5': 12, '10': 'store'},
    {
      '1': 'lines',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.CountsCount.LinesItem',
      '10': 'lines'
    },
  ],
  '3': [CountsCount_LinesItem$json],
};

@$core.Deprecated('Use countsCountDescriptor instead')
const CountsCount_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'counted', '3': 3, '4': 1, '5': 18, '10': 'counted'},
    {'1': 'note', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `CountsCount`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List countsCountDescriptor = $convert.base64Decode(
    'CgtDb3VudHNDb3VudBIUCgVzdG9yZRgBIAEoDFIFc3RvcmUSPQoFbGluZXMYAiADKAsyJy5lZH'
    'V4YWwuc2Nob29sLnYxLkNvdW50c0NvdW50LkxpbmVzSXRlbVIFbGluZXMaawoJTGluZXNJdGVt'
    'Eg4KAmlkGAEgASgMUgJpZBISCgRpdGVtGAIgASgMUgRpdGVtEhgKB2NvdW50ZWQYAyABKBJSB2'
    'NvdW50ZWQSFwoEbm90ZRgEIAEoCUgAUgRub3RliAEBQgcKBV9ub3Rl');

@$core.Deprecated('Use assetsAddDescriptor instead')
const AssetsAdd$json = {
  '1': 'AssetsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'tag', '3': 3, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'category', '3': 4, '4': 1, '5': 9, '10': 'category'},
    {'1': 'place', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'place', '17': true},
    {'1': 'condition', '3': 6, '4': 1, '5': 18, '10': 'condition'},
    {'1': 'cost', '3': 7, '4': 1, '5': 18, '9': 1, '10': 'cost', '17': true},
    {
      '1': 'purchase',
      '3': 8,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'purchase',
      '17': true
    },
    {
      '1': 'bought',
      '3': 9,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'bought',
      '17': true
    },
    {'1': 'note', '3': 10, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_place'},
    {'1': '_cost'},
    {'1': '_purchase'},
    {'1': '_bought'},
    {'1': '_note'},
  ],
};

/// Descriptor for `AssetsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetsAddDescriptor = $convert.base64Decode(
    'CglBc3NldHNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSEAoDdGFnGA'
    'MgASgJUgN0YWcSGgoIY2F0ZWdvcnkYBCABKAlSCGNhdGVnb3J5EhkKBXBsYWNlGAUgASgJSABS'
    'BXBsYWNliAEBEhwKCWNvbmRpdGlvbhgGIAEoElIJY29uZGl0aW9uEhcKBGNvc3QYByABKBJIAV'
    'IEY29zdIgBARIfCghwdXJjaGFzZRgIIAEoDEgCUghwdXJjaGFzZYgBARIbCgZib3VnaHQYCSAB'
    'KBJIA1IGYm91Z2h0iAEBEhcKBG5vdGUYCiABKAlIBFIEbm90ZYgBAUIICgZfcGxhY2VCBwoFX2'
    'Nvc3RCCwoJX3B1cmNoYXNlQgkKB19ib3VnaHRCBwoFX25vdGU=');

@$core.Deprecated('Use assetsEditDescriptor instead')
const AssetsEdit$json = {
  '1': 'AssetsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'category',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'category',
      '17': true
    },
    {'1': 'place', '3': 4, '4': 1, '5': 9, '9': 2, '10': 'place', '17': true},
    {
      '1': 'condition',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'condition',
      '17': true
    },
    {'1': 'note', '3': 6, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_category'},
    {'1': '_place'},
    {'1': '_condition'},
    {'1': '_note'},
  ],
};

/// Descriptor for `AssetsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetsEditDescriptor = $convert.base64Decode(
    'CgpBc3NldHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIXCgRuYW1lGAIgASgJSABSBG5hbWWIAQESHw'
    'oIY2F0ZWdvcnkYAyABKAlIAVIIY2F0ZWdvcnmIAQESGQoFcGxhY2UYBCABKAlIAlIFcGxhY2WI'
    'AQESIQoJY29uZGl0aW9uGAUgASgSSANSCWNvbmRpdGlvbogBARIXCgRub3RlGAYgASgJSARSBG'
    '5vdGWIAQFCBwoFX25hbWVCCwoJX2NhdGVnb3J5QggKBl9wbGFjZUIMCgpfY29uZGl0aW9uQgcK'
    'BV9ub3Rl');

@$core.Deprecated('Use assetsStatusDescriptor instead')
const AssetsStatus$json = {
  '1': 'AssetsStatus',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'status', '3': 2, '4': 1, '5': 18, '10': 'status'},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `AssetsStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetsStatusDescriptor = $convert.base64Decode(
    'CgxBc3NldHNTdGF0dXMSDgoCaWQYASABKAxSAmlkEhYKBnN0YXR1cxgCIAEoElIGc3RhdHVzEh'
    'cKBG5vdGUYAyABKAlIAFIEbm90ZYgBAUIHCgVfbm90ZQ==');

@$core.Deprecated('Use servicesLogDescriptor instead')
const ServicesLog$json = {
  '1': 'ServicesLog',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'asset', '3': 2, '4': 1, '5': 12, '10': 'asset'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'note', '3': 4, '4': 1, '5': 9, '10': 'note'},
    {'1': 'cost', '3': 5, '4': 1, '5': 18, '9': 0, '10': 'cost', '17': true},
    {'1': 'next', '3': 6, '4': 1, '5': 18, '9': 1, '10': 'next', '17': true},
    {'1': 'done', '3': 7, '4': 1, '5': 8, '10': 'done'},
  ],
  '8': [
    {'1': '_cost'},
    {'1': '_next'},
  ],
};

/// Descriptor for `ServicesLog`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List servicesLogDescriptor = $convert.base64Decode(
    'CgtTZXJ2aWNlc0xvZxIOCgJpZBgBIAEoDFICaWQSFAoFYXNzZXQYAiABKAxSBWFzc2V0EhIKBG'
    'tpbmQYAyABKBJSBGtpbmQSEgoEbm90ZRgEIAEoCVIEbm90ZRIXCgRjb3N0GAUgASgSSABSBGNv'
    'c3SIAQESFwoEbmV4dBgGIAEoEkgBUgRuZXh0iAEBEhIKBGRvbmUYByABKAhSBGRvbmVCBwoFX2'
    'Nvc3RCBwoFX25leHQ=');

@$core.Deprecated('Use booksAddDescriptor instead')
const BooksAdd$json = {
  '1': 'BooksAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'author', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'author', '17': true},
    {
      '1': 'subject',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'subject',
      '17': true
    },
    {
      '1': 'category',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'category',
      '17': true
    },
    {'1': 'shelf', '3': 6, '4': 1, '5': 9, '9': 3, '10': 'shelf', '17': true},
    {'1': 'isbn', '3': 7, '4': 1, '5': 9, '9': 4, '10': 'isbn', '17': true},
  ],
  '8': [
    {'1': '_author'},
    {'1': '_subject'},
    {'1': '_category'},
    {'1': '_shelf'},
    {'1': '_isbn'},
  ],
};

/// Descriptor for `BooksAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List booksAddDescriptor = $convert.base64Decode(
    'CghCb29rc0FkZBIOCgJpZBgBIAEoDFICaWQSFAoFdGl0bGUYAiABKAlSBXRpdGxlEhsKBmF1dG'
    'hvchgDIAEoCUgAUgZhdXRob3KIAQESHQoHc3ViamVjdBgEIAEoCUgBUgdzdWJqZWN0iAEBEh8K'
    'CGNhdGVnb3J5GAUgASgJSAJSCGNhdGVnb3J5iAEBEhkKBXNoZWxmGAYgASgJSANSBXNoZWxmiA'
    'EBEhcKBGlzYm4YByABKAlIBFIEaXNibogBAUIJCgdfYXV0aG9yQgoKCF9zdWJqZWN0QgsKCV9j'
    'YXRlZ29yeUIICgZfc2hlbGZCBwoFX2lzYm4=');

@$core.Deprecated('Use booksEditDescriptor instead')
const BooksEdit$json = {
  '1': 'BooksEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'author', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'author', '17': true},
    {
      '1': 'subject',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'subject',
      '17': true
    },
    {
      '1': 'category',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'category',
      '17': true
    },
    {'1': 'shelf', '3': 6, '4': 1, '5': 9, '9': 4, '10': 'shelf', '17': true},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_author'},
    {'1': '_subject'},
    {'1': '_category'},
    {'1': '_shelf'},
  ],
};

/// Descriptor for `BooksEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List booksEditDescriptor = $convert.base64Decode(
    'CglCb29rc0VkaXQSDgoCaWQYASABKAxSAmlkEhkKBXRpdGxlGAIgASgJSABSBXRpdGxliAEBEh'
    'sKBmF1dGhvchgDIAEoCUgBUgZhdXRob3KIAQESHQoHc3ViamVjdBgEIAEoCUgCUgdzdWJqZWN0'
    'iAEBEh8KCGNhdGVnb3J5GAUgASgJSANSCGNhdGVnb3J5iAEBEhkKBXNoZWxmGAYgASgJSARSBX'
    'NoZWxmiAEBQggKBl90aXRsZUIJCgdfYXV0aG9yQgoKCF9zdWJqZWN0QgsKCV9jYXRlZ29yeUII'
    'CgZfc2hlbGY=');

@$core.Deprecated('Use copiesAddDescriptor instead')
const CopiesAdd$json = {
  '1': 'CopiesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'book', '3': 2, '4': 1, '5': 12, '10': 'book'},
    {'1': 'code', '3': 3, '4': 1, '5': 9, '10': 'code'},
    {'1': 'shelf', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'shelf', '17': true},
  ],
  '8': [
    {'1': '_shelf'},
  ],
};

/// Descriptor for `CopiesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List copiesAddDescriptor = $convert.base64Decode(
    'CglDb3BpZXNBZGQSDgoCaWQYASABKAxSAmlkEhIKBGJvb2sYAiABKAxSBGJvb2sSEgoEY29kZR'
    'gDIAEoCVIEY29kZRIZCgVzaGVsZhgEIAEoCUgAUgVzaGVsZogBAUIICgZfc2hlbGY=');

@$core.Deprecated('Use copiesShelveDescriptor instead')
const CopiesShelve$json = {
  '1': 'CopiesShelve',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'shelf', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'shelf', '17': true},
  ],
  '8': [
    {'1': '_shelf'},
  ],
};

/// Descriptor for `CopiesShelve`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List copiesShelveDescriptor = $convert.base64Decode(
    'CgxDb3BpZXNTaGVsdmUSDgoCaWQYASABKAxSAmlkEhkKBXNoZWxmGAIgASgJSABSBXNoZWxmiA'
    'EBQggKBl9zaGVsZg==');

@$core.Deprecated('Use copiesMendDescriptor instead')
const CopiesMend$json = {
  '1': 'CopiesMend',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `CopiesMend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List copiesMendDescriptor =
    $convert.base64Decode('CgpDb3BpZXNNZW5kEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use loansLendDescriptor instead')
const LoansLend$json = {
  '1': 'LoansLend',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'copy', '3': 2, '4': 1, '5': 12, '10': 'copy'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'borrower', '3': 4, '4': 1, '5': 12, '10': 'borrower'},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `LoansLend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loansLendDescriptor = $convert.base64Decode(
    'CglMb2Fuc0xlbmQSDgoCaWQYASABKAxSAmlkEhIKBGNvcHkYAiABKAxSBGNvcHkSEgoEa2luZB'
    'gDIAEoElIEa2luZBIaCghib3Jyb3dlchgEIAEoDFIIYm9ycm93ZXISFwoEbm90ZRgFIAEoCUgA'
    'UgRub3RliAEBQgcKBV9ub3Rl');

@$core.Deprecated('Use loansRenewDescriptor instead')
const LoansRenew$json = {
  '1': 'LoansRenew',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `LoansRenew`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loansRenewDescriptor =
    $convert.base64Decode('CgpMb2Fuc1JlbmV3Eg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use loansReturnDescriptor instead')
const LoansReturn$json = {
  '1': 'LoansReturn',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `LoansReturn`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loansReturnDescriptor =
    $convert.base64Decode('CgtMb2Fuc1JldHVybhIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use loansLoseDescriptor instead')
const LoansLose$json = {
  '1': 'LoansLose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `LoansLose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loansLoseDescriptor = $convert.base64Decode(
    'CglMb2Fuc0xvc2USDgoCaWQYASABKAxSAmlkEhcKBG5vdGUYAiABKAlIAFIEbm90ZYgBAUIHCg'
    'Vfbm90ZQ==');

@$core.Deprecated('Use loansDamageDescriptor instead')
const LoansDamage$json = {
  '1': 'LoansDamage',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `LoansDamage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loansDamageDescriptor = $convert.base64Decode(
    'CgtMb2Fuc0RhbWFnZRIOCgJpZBgBIAEoDFICaWQSFwoEbm90ZRgCIAEoCUgAUgRub3RliAEBQg'
    'cKBV9ub3Rl');

@$core.Deprecated('Use housesAddDescriptor instead')
const HousesAdd$json = {
  '1': 'HousesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'gender', '3': 3, '4': 1, '5': 18, '10': 'gender'},
  ],
};

/// Descriptor for `HousesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List housesAddDescriptor = $convert.base64Decode(
    'CglIb3VzZXNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSFgoGZ2VuZG'
    'VyGAMgASgSUgZnZW5kZXI=');

@$core.Deprecated('Use housesEditDescriptor instead')
const HousesEdit$json = {
  '1': 'HousesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'gender',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'gender',
      '17': true
    },
  ],
  '8': [
    {'1': '_name'},
    {'1': '_gender'},
  ],
};

/// Descriptor for `HousesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List housesEditDescriptor = $convert.base64Decode(
    'CgpIb3VzZXNFZGl0Eg4KAmlkGAEgASgMUgJpZBIXCgRuYW1lGAIgASgJSABSBG5hbWWIAQESGw'
    'oGZ2VuZGVyGAMgASgSSAFSBmdlbmRlcogBAUIHCgVfbmFtZUIJCgdfZ2VuZGVy');

@$core.Deprecated('Use housestaffAssignDescriptor instead')
const HousestaffAssign$json = {
  '1': 'HousestaffAssign',
  '2': [
    {'1': 'house', '3': 1, '4': 1, '5': 12, '10': 'house'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
    {'1': 'role', '3': 3, '4': 1, '5': 18, '10': 'role'},
  ],
};

/// Descriptor for `HousestaffAssign`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List housestaffAssignDescriptor = $convert.base64Decode(
    'ChBIb3VzZXN0YWZmQXNzaWduEhQKBWhvdXNlGAEgASgMUgVob3VzZRISCgR1c2VyGAIgASgMUg'
    'R1c2VyEhIKBHJvbGUYAyABKBJSBHJvbGU=');

@$core.Deprecated('Use housestaffRemoveDescriptor instead')
const HousestaffRemove$json = {
  '1': 'HousestaffRemove',
  '2': [
    {'1': 'house', '3': 1, '4': 1, '5': 12, '10': 'house'},
    {'1': 'user', '3': 2, '4': 1, '5': 12, '10': 'user'},
  ],
};

/// Descriptor for `HousestaffRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List housestaffRemoveDescriptor = $convert.base64Decode(
    'ChBIb3VzZXN0YWZmUmVtb3ZlEhQKBWhvdXNlGAEgASgMUgVob3VzZRISCgR1c2VyGAIgASgMUg'
    'R1c2Vy');

@$core.Deprecated('Use cubesAddDescriptor instead')
const CubesAdd$json = {
  '1': 'CubesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'house', '3': 2, '4': 1, '5': 12, '10': 'house'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'capacity', '3': 4, '4': 1, '5': 18, '10': 'capacity'},
  ],
};

/// Descriptor for `CubesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cubesAddDescriptor = $convert.base64Decode(
    'CghDdWJlc0FkZBIOCgJpZBgBIAEoDFICaWQSFAoFaG91c2UYAiABKAxSBWhvdXNlEhIKBG5hbW'
    'UYAyABKAlSBG5hbWUSGgoIY2FwYWNpdHkYBCABKBJSCGNhcGFjaXR5');

@$core.Deprecated('Use cubesEditDescriptor instead')
const CubesEdit$json = {
  '1': 'CubesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'capacity',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'capacity',
      '17': true
    },
  ],
  '8': [
    {'1': '_name'},
    {'1': '_capacity'},
  ],
};

/// Descriptor for `CubesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cubesEditDescriptor = $convert.base64Decode(
    'CglDdWJlc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBARIfCg'
    'hjYXBhY2l0eRgDIAEoEkgBUghjYXBhY2l0eYgBAUIHCgVfbmFtZUILCglfY2FwYWNpdHk=');

@$core.Deprecated('Use bedsPlaceDescriptor instead')
const BedsPlace$json = {
  '1': 'BedsPlace',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'cube', '3': 3, '4': 1, '5': 12, '10': 'cube'},
    {'1': 'term', '3': 4, '4': 1, '5': 12, '10': 'term'},
  ],
};

/// Descriptor for `BedsPlace`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bedsPlaceDescriptor = $convert.base64Decode(
    'CglCZWRzUGxhY2USDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbnQSEg'
    'oEY3ViZRgDIAEoDFIEY3ViZRISCgR0ZXJtGAQgASgMUgR0ZXJt');

@$core.Deprecated('Use bedsMoveDescriptor instead')
const BedsMove$json = {
  '1': 'BedsMove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'cube', '3': 3, '4': 1, '5': 12, '10': 'cube'},
  ],
};

/// Descriptor for `BedsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bedsMoveDescriptor = $convert.base64Decode(
    'CghCZWRzTW92ZRIOCgJpZBgBIAEoDFICaWQSGAoHc3R1ZGVudBgCIAEoDFIHc3R1ZGVudBISCg'
    'RjdWJlGAMgASgMUgRjdWJl');

@$core.Deprecated('Use bedsEndDescriptor instead')
const BedsEnd$json = {
  '1': 'BedsEnd',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
  ],
};

/// Descriptor for `BedsEnd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bedsEndDescriptor =
    $convert.base64Decode('CgdCZWRzRW5kEhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQ=');

@$core.Deprecated('Use rollsMarkDescriptor instead')
const RollsMark$json = {
  '1': 'RollsMark',
  '2': [
    {'1': 'day', '3': 1, '4': 1, '5': 18, '10': 'day'},
    {'1': 'round', '3': 2, '4': 1, '5': 18, '10': 'round'},
    {
      '1': 'marks',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.RollsMark.MarksItem',
      '10': 'marks'
    },
  ],
  '3': [RollsMark_MarksItem$json],
};

@$core.Deprecated('Use rollsMarkDescriptor instead')
const RollsMark_MarksItem$json = {
  '1': 'MarksItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'present', '3': 2, '4': 1, '5': 8, '10': 'present'},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `RollsMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rollsMarkDescriptor = $convert.base64Decode(
    'CglSb2xsc01hcmsSEAoDZGF5GAEgASgSUgNkYXkSFAoFcm91bmQYAiABKBJSBXJvdW5kEjsKBW'
    '1hcmtzGAMgAygLMiUuZWR1eGFsLnNjaG9vbC52MS5Sb2xsc01hcmsuTWFya3NJdGVtUgVtYXJr'
    'cxphCglNYXJrc0l0ZW0SGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIYCgdwcmVzZW50GAIgAS'
    'gIUgdwcmVzZW50EhcKBG5vdGUYAyABKAlIAFIEbm90ZYgBAUIHCgVfbm90ZQ==');

@$core.Deprecated('Use leavesOutDescriptor instead')
const LeavesOut$json = {
  '1': 'LeavesOut',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {
      '1': 'expected',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'expected',
      '17': true
    },
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
    {
      '1': 'allowed',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'allowed',
      '17': true
    },
  ],
  '8': [
    {'1': '_expected'},
    {'1': '_allowed'},
  ],
};

/// Descriptor for `LeavesOut`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List leavesOutDescriptor = $convert.base64Decode(
    'CglMZWF2ZXNPdXQSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbnQSHw'
    'oIZXhwZWN0ZWQYAyABKBJIAFIIZXhwZWN0ZWSIAQESFgoGcmVhc29uGAQgASgJUgZyZWFzb24S'
    'HQoHYWxsb3dlZBgFIAEoDEgBUgdhbGxvd2VkiAEBQgsKCV9leHBlY3RlZEIKCghfYWxsb3dlZA'
    '==');

@$core.Deprecated('Use leavesBackDescriptor instead')
const LeavesBack$json = {
  '1': 'LeavesBack',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `LeavesBack`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List leavesBackDescriptor =
    $convert.base64Decode('CgpMZWF2ZXNCYWNrEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use menusSetDescriptor instead')
const MenusSet$json = {
  '1': 'MenusSet',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'meal', '3': 3, '4': 1, '5': 18, '10': 'meal'},
    {'1': 'dish', '3': 4, '4': 1, '5': 9, '10': 'dish'},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `MenusSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List menusSetDescriptor = $convert.base64Decode(
    'CghNZW51c1NldBIOCgJpZBgBIAEoDFICaWQSEAoDZGF5GAIgASgSUgNkYXkSEgoEbWVhbBgDIA'
    'EoElIEbWVhbBISCgRkaXNoGAQgASgJUgRkaXNoEhcKBG5vdGUYBSABKAlIAFIEbm90ZYgBAUIH'
    'CgVfbm90ZQ==');

@$core.Deprecated('Use menusClearDescriptor instead')
const MenusClear$json = {
  '1': 'MenusClear',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `MenusClear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List menusClearDescriptor =
    $convert.base64Decode('CgpNZW51c0NsZWFyEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use mealsServeDescriptor instead')
const MealsServe$json = {
  '1': 'MealsServe',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'meal', '3': 3, '4': 1, '5': 18, '10': 'meal'},
    {'1': 'served', '3': 4, '4': 1, '5': 18, '10': 'served'},
    {'1': 'wasted', '3': 5, '4': 1, '5': 18, '10': 'wasted'},
    {'1': 'note', '3': 6, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
    {
      '1': 'lines',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.MealsServe.LinesItem',
      '10': 'lines'
    },
  ],
  '3': [MealsServe_LinesItem$json],
  '8': [
    {'1': '_note'},
  ],
};

@$core.Deprecated('Use mealsServeDescriptor instead')
const MealsServe_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '10': 'item'},
    {'1': 'qty', '3': 3, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'batch', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'batch', '17': true},
    {'1': 'waste', '3': 5, '4': 1, '5': 8, '10': 'waste'},
  ],
  '8': [
    {'1': '_batch'},
  ],
};

/// Descriptor for `MealsServe`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mealsServeDescriptor = $convert.base64Decode(
    'CgpNZWFsc1NlcnZlEg4KAmlkGAEgASgMUgJpZBIQCgNkYXkYAiABKBJSA2RheRISCgRtZWFsGA'
    'MgASgSUgRtZWFsEhYKBnNlcnZlZBgEIAEoElIGc2VydmVkEhYKBndhc3RlZBgFIAEoElIGd2Fz'
    'dGVkEhcKBG5vdGUYBiABKAlIAFIEbm90ZYgBARI8CgVsaW5lcxgHIAMoCzImLmVkdXhhbC5zY2'
    'hvb2wudjEuTWVhbHNTZXJ2ZS5MaW5lc0l0ZW1SBWxpbmVzGnwKCUxpbmVzSXRlbRIOCgJpZBgB'
    'IAEoDFICaWQSEgoEaXRlbRgCIAEoDFIEaXRlbRIQCgNxdHkYAyABKBJSA3F0eRIZCgViYXRjaB'
    'gEIAEoDEgAUgViYXRjaIgBARIUCgV3YXN0ZRgFIAEoCFIFd2FzdGVCCAoGX2JhdGNoQgcKBV9u'
    'b3Rl');

@$core.Deprecated('Use labsAddDescriptor instead')
const LabsAdd$json = {
  '1': 'LabsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'store', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'store', '17': true},
    {'1': 'place', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'place', '17': true},
  ],
  '8': [
    {'1': '_store'},
    {'1': '_place'},
  ],
};

/// Descriptor for `LabsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List labsAddDescriptor = $convert.base64Decode(
    'CgdMYWJzQWRkEg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEhkKBXN0b3JlGA'
    'MgASgMSABSBXN0b3JliAEBEhkKBXBsYWNlGAQgASgJSAFSBXBsYWNliAEBQggKBl9zdG9yZUII'
    'CgZfcGxhY2U=');

@$core.Deprecated('Use labsEditDescriptor instead')
const LabsEdit$json = {
  '1': 'LabsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'place', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'place', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_place'},
  ],
};

/// Descriptor for `LabsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List labsEditDescriptor = $convert.base64Decode(
    'CghMYWJzRWRpdBIOCgJpZBgBIAEoDFICaWQSFwoEbmFtZRgCIAEoCUgAUgRuYW1liAEBEhkKBX'
    'BsYWNlGAMgASgJSAFSBXBsYWNliAEBQgcKBV9uYW1lQggKBl9wbGFjZQ==');

@$core.Deprecated('Use bookingsBookDescriptor instead')
const BookingsBook$json = {
  '1': 'BookingsBook',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'lab', '3': 2, '4': 1, '5': 12, '10': 'lab'},
    {'1': 'teacher', '3': 3, '4': 1, '5': 12, '10': 'teacher'},
    {
      '1': 'stream',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'stream',
      '17': true
    },
    {
      '1': 'subject',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'subject',
      '17': true
    },
    {'1': 'topic', '3': 6, '4': 1, '5': 9, '10': 'topic'},
    {'1': 'starts', '3': 7, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 8, '4': 1, '5': 18, '10': 'ends'},
  ],
  '8': [
    {'1': '_stream'},
    {'1': '_subject'},
  ],
};

/// Descriptor for `BookingsBook`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bookingsBookDescriptor = $convert.base64Decode(
    'CgxCb29raW5nc0Jvb2sSDgoCaWQYASABKAxSAmlkEhAKA2xhYhgCIAEoDFIDbGFiEhgKB3RlYW'
    'NoZXIYAyABKAxSB3RlYWNoZXISGwoGc3RyZWFtGAQgASgMSABSBnN0cmVhbYgBARIdCgdzdWJq'
    'ZWN0GAUgASgMSAFSB3N1YmplY3SIAQESFAoFdG9waWMYBiABKAlSBXRvcGljEhYKBnN0YXJ0cx'
    'gHIAEoElIGc3RhcnRzEhIKBGVuZHMYCCABKBJSBGVuZHNCCQoHX3N0cmVhbUIKCghfc3ViamVj'
    'dA==');

@$core.Deprecated('Use bookingsCancelDescriptor instead')
const BookingsCancel$json = {
  '1': 'BookingsCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BookingsCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bookingsCancelDescriptor =
    $convert.base64Decode('Cg5Cb29raW5nc0NhbmNlbBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use bookingsFinishDescriptor instead')
const BookingsFinish$json = {
  '1': 'BookingsFinish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BookingsFinish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bookingsFinishDescriptor =
    $convert.base64Decode('Cg5Cb29raW5nc0ZpbmlzaBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use keepingBoardingDescriptor instead')
const KeepingBoarding$json = {
  '1': 'KeepingBoarding',
  '2': [
    {'1': 'on', '3': 1, '4': 1, '5': 8, '10': 'on'},
  ],
};

/// Descriptor for `KeepingBoarding`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List keepingBoardingDescriptor =
    $convert.base64Decode('Cg9LZWVwaW5nQm9hcmRpbmcSDgoCb24YASABKAhSAm9u');

@$core.Deprecated('Use keepingLibraryDescriptor instead')
const KeepingLibrary$json = {
  '1': 'KeepingLibrary',
  '2': [
    {'1': 'max', '3': 1, '4': 1, '5': 18, '10': 'max'},
    {'1': 'days', '3': 2, '4': 1, '5': 18, '10': 'days'},
  ],
};

/// Descriptor for `KeepingLibrary`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List keepingLibraryDescriptor = $convert.base64Decode(
    'Cg5LZWVwaW5nTGlicmFyeRIQCgNtYXgYASABKBJSA21heBISCgRkYXlzGAIgASgSUgRkYXlz');

@$core.Deprecated('Use dosesGiveDescriptor instead')
const DosesGive$json = {
  '1': 'DosesGive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'visit', '3': 2, '4': 1, '5': 12, '10': 'visit'},
    {'1': 'item', '3': 3, '4': 1, '5': 12, '10': 'item'},
    {'1': 'name', '3': 4, '4': 1, '5': 9, '10': 'name'},
    {'1': 'qty', '3': 5, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'dose', '3': 6, '4': 1, '5': 9, '9': 0, '10': 'dose', '17': true},
    {
      '1': 'override',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'override',
      '17': true
    },
  ],
  '8': [
    {'1': '_dose'},
    {'1': '_override'},
  ],
};

/// Descriptor for `DosesGive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List dosesGiveDescriptor = $convert.base64Decode(
    'CglEb3Nlc0dpdmUSDgoCaWQYASABKAxSAmlkEhQKBXZpc2l0GAIgASgMUgV2aXNpdBISCgRpdG'
    'VtGAMgASgMUgRpdGVtEhIKBG5hbWUYBCABKAlSBG5hbWUSEAoDcXR5GAUgASgSUgNxdHkSFwoE'
    'ZG9zZRgGIAEoCUgAUgRkb3NliAEBEh8KCG92ZXJyaWRlGAcgASgJSAFSCG92ZXJyaWRliAEBQg'
    'cKBV9kb3NlQgsKCV9vdmVycmlkZQ==');

@$core.Deprecated('Use restocksAskDescriptor instead')
const RestocksAsk$json = {
  '1': 'RestocksAsk',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'item', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'item', '17': true},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'qty', '3': 4, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'price', '3': 5, '4': 1, '5': 18, '10': 'price'},
    {'1': 'why', '3': 6, '4': 1, '5': 9, '9': 1, '10': 'why', '17': true},
  ],
  '8': [
    {'1': '_item'},
    {'1': '_why'},
  ],
};

/// Descriptor for `RestocksAsk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List restocksAskDescriptor = $convert.base64Decode(
    'CgtSZXN0b2Nrc0FzaxIOCgJpZBgBIAEoDFICaWQSFwoEaXRlbRgCIAEoDEgAUgRpdGVtiAEBEh'
    'IKBG5hbWUYAyABKAlSBG5hbWUSEAoDcXR5GAQgASgSUgNxdHkSFAoFcHJpY2UYBSABKBJSBXBy'
    'aWNlEhUKA3doeRgGIAEoCUgBUgN3aHmIAQFCBwoFX2l0ZW1CBgoEX3doeQ==');

@$core.Deprecated('Use casesOpenDescriptor instead')
const CasesOpen$json = {
  '1': 'CasesOpen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'what', '3': 2, '4': 1, '5': 9, '10': 'what'},
    {'1': 'happened', '3': 3, '4': 1, '5': 18, '10': 'happened'},
    {'1': 'place', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'place', '17': true},
    {'1': 'category', '3': 5, '4': 1, '5': 18, '10': 'category'},
    {'1': 'severity', '3': 6, '4': 1, '5': 18, '10': 'severity'},
    {'1': 'ids', '3': 7, '4': 3, '5': 12, '10': 'ids'},
    {'1': 'students', '3': 8, '4': 3, '5': 12, '10': 'students'},
    {'1': 'parts', '3': 9, '4': 3, '5': 18, '10': 'parts'},
  ],
  '8': [
    {'1': '_place'},
  ],
};

/// Descriptor for `CasesOpen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesOpenDescriptor = $convert.base64Decode(
    'CglDYXNlc09wZW4SDgoCaWQYASABKAxSAmlkEhIKBHdoYXQYAiABKAlSBHdoYXQSGgoIaGFwcG'
    'VuZWQYAyABKBJSCGhhcHBlbmVkEhkKBXBsYWNlGAQgASgJSABSBXBsYWNliAEBEhoKCGNhdGVn'
    'b3J5GAUgASgSUghjYXRlZ29yeRIaCghzZXZlcml0eRgGIAEoElIIc2V2ZXJpdHkSEAoDaWRzGA'
    'cgAygMUgNpZHMSGgoIc3R1ZGVudHMYCCADKAxSCHN0dWRlbnRzEhQKBXBhcnRzGAkgAygSUgVw'
    'YXJ0c0IICgZfcGxhY2U=');

@$core.Deprecated('Use casesAddDescriptor instead')
const CasesAdd$json = {
  '1': 'CasesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'event', '3': 2, '4': 1, '5': 12, '10': 'event'},
    {'1': 'student', '3': 3, '4': 1, '5': 12, '10': 'student'},
    {'1': 'part', '3': 4, '4': 1, '5': 18, '10': 'part'},
  ],
};

/// Descriptor for `CasesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesAddDescriptor = $convert.base64Decode(
    'CghDYXNlc0FkZBIOCgJpZBgBIAEoDFICaWQSFAoFZXZlbnQYAiABKAxSBWV2ZW50EhgKB3N0dW'
    'RlbnQYAyABKAxSB3N0dWRlbnQSEgoEcGFydBgEIAEoElIEcGFydA==');

@$core.Deprecated('Use casesEditDescriptor instead')
const CasesEdit$json = {
  '1': 'CasesEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'what', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'what', '17': true},
    {
      '1': 'happened',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'happened',
      '17': true
    },
    {'1': 'place', '3': 4, '4': 1, '5': 9, '9': 2, '10': 'place', '17': true},
    {
      '1': 'category',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'category',
      '17': true
    },
    {
      '1': 'severity',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'severity',
      '17': true
    },
    {
      '1': 'follow',
      '3': 7,
      '4': 1,
      '5': 18,
      '9': 5,
      '10': 'follow',
      '17': true
    },
  ],
  '8': [
    {'1': '_what'},
    {'1': '_happened'},
    {'1': '_place'},
    {'1': '_category'},
    {'1': '_severity'},
    {'1': '_follow'},
  ],
};

/// Descriptor for `CasesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesEditDescriptor = $convert.base64Decode(
    'CglDYXNlc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBHdoYXQYAiABKAlIAFIEd2hhdIgBARIfCg'
    'hoYXBwZW5lZBgDIAEoEkgBUghoYXBwZW5lZIgBARIZCgVwbGFjZRgEIAEoCUgCUgVwbGFjZYgB'
    'ARIfCghjYXRlZ29yeRgFIAEoEkgDUghjYXRlZ29yeYgBARIfCghzZXZlcml0eRgGIAEoEkgEUg'
    'hzZXZlcml0eYgBARIbCgZmb2xsb3cYByABKBJIBVIGZm9sbG93iAEBQgcKBV93aGF0QgsKCV9o'
    'YXBwZW5lZEIICgZfcGxhY2VCCwoJX2NhdGVnb3J5QgsKCV9zZXZlcml0eUIJCgdfZm9sbG93');

@$core.Deprecated('Use casesHearingDescriptor instead')
const CasesHearing$json = {
  '1': 'CasesHearing',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'hearing', '3': 2, '4': 1, '5': 18, '10': 'hearing'},
    {'1': 'heard', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'heard', '17': true},
  ],
  '8': [
    {'1': '_heard'},
  ],
};

/// Descriptor for `CasesHearing`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesHearingDescriptor = $convert.base64Decode(
    'CgxDYXNlc0hlYXJpbmcSDgoCaWQYASABKAxSAmlkEhgKB2hlYXJpbmcYAiABKBJSB2hlYXJpbm'
    'cSGQoFaGVhcmQYAyABKAlIAFIFaGVhcmSIAQFCCAoGX2hlYXJk');

@$core.Deprecated('Use casesDecideDescriptor instead')
const CasesDecide$json = {
  '1': 'CasesDecide',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'decision', '3': 2, '4': 1, '5': 9, '10': 'decision'},
    {
      '1': 'follow',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'follow',
      '17': true
    },
  ],
  '8': [
    {'1': '_follow'},
  ],
};

/// Descriptor for `CasesDecide`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesDecideDescriptor = $convert.base64Decode(
    'CgtDYXNlc0RlY2lkZRIOCgJpZBgBIAEoDFICaWQSGgoIZGVjaXNpb24YAiABKAlSCGRlY2lzaW'
    '9uEhsKBmZvbGxvdxgDIAEoEkgAUgZmb2xsb3eIAQFCCQoHX2ZvbGxvdw==');

@$core.Deprecated('Use casesCloseDescriptor instead')
const CasesClose$json = {
  '1': 'CasesClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `CasesClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesCloseDescriptor =
    $convert.base64Decode('CgpDYXNlc0Nsb3NlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use casesReopenDescriptor instead')
const CasesReopen$json = {
  '1': 'CasesReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `CasesReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesReopenDescriptor =
    $convert.base64Decode('CgtDYXNlc1Jlb3BlbhIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use casesEvidenceDescriptor instead')
const CasesEvidence$json = {
  '1': 'CasesEvidence',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'files', '3': 2, '4': 1, '5': 9, '10': 'files'},
  ],
};

/// Descriptor for `CasesEvidence`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List casesEvidenceDescriptor = $convert.base64Decode(
    'Cg1DYXNlc0V2aWRlbmNlEg4KAmlkGAEgASgMUgJpZBIUCgVmaWxlcxgCIAEoCVIFZmlsZXM=');

@$core.Deprecated('Use statementsAddDescriptor instead')
const StatementsAdd$json = {
  '1': 'StatementsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'event', '3': 2, '4': 1, '5': 12, '10': 'event'},
    {
      '1': 'student',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'student',
      '17': true
    },
    {
      '1': 'speaker',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'speaker',
      '17': true
    },
    {'1': 'body', '3': 5, '4': 1, '5': 9, '10': 'body'},
  ],
  '8': [
    {'1': '_student'},
    {'1': '_speaker'},
  ],
};

/// Descriptor for `StatementsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statementsAddDescriptor = $convert.base64Decode(
    'Cg1TdGF0ZW1lbnRzQWRkEg4KAmlkGAEgASgMUgJpZBIUCgVldmVudBgCIAEoDFIFZXZlbnQSHQ'
    'oHc3R1ZGVudBgDIAEoDEgAUgdzdHVkZW50iAEBEh0KB3NwZWFrZXIYBCABKAlIAVIHc3BlYWtl'
    'cogBARISCgRib2R5GAUgASgJUgRib2R5QgoKCF9zdHVkZW50QgoKCF9zcGVha2Vy');

@$core.Deprecated('Use statementsRemoveDescriptor instead')
const StatementsRemove$json = {
  '1': 'StatementsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StatementsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statementsRemoveDescriptor =
    $convert.base64Decode('ChBTdGF0ZW1lbnRzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use levelsAddDescriptor instead')
const LevelsAdd$json = {
  '1': 'LevelsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'rank', '3': 3, '4': 1, '5': 18, '10': 'rank'},
    {
      '1': 'description',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'description',
      '17': true
    },
  ],
  '8': [
    {'1': '_description'},
  ],
};

/// Descriptor for `LevelsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List levelsAddDescriptor = $convert.base64Decode(
    'CglMZXZlbHNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSEgoEcmFuax'
    'gDIAEoElIEcmFuaxIlCgtkZXNjcmlwdGlvbhgEIAEoCUgAUgtkZXNjcmlwdGlvbogBAUIOCgxf'
    'ZGVzY3JpcHRpb24=');

@$core.Deprecated('Use levelsEditDescriptor instead')
const LevelsEdit$json = {
  '1': 'LevelsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'rank', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'rank', '17': true},
    {
      '1': 'description',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'description',
      '17': true
    },
  ],
  '8': [
    {'1': '_name'},
    {'1': '_rank'},
    {'1': '_description'},
  ],
};

/// Descriptor for `LevelsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List levelsEditDescriptor = $convert.base64Decode(
    'CgpMZXZlbHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIXCgRuYW1lGAIgASgJSABSBG5hbWWIAQESFw'
    'oEcmFuaxgDIAEoEkgBUgRyYW5riAEBEiUKC2Rlc2NyaXB0aW9uGAQgASgJSAJSC2Rlc2NyaXB0'
    'aW9uiAEBQgcKBV9uYW1lQgcKBV9yYW5rQg4KDF9kZXNjcmlwdGlvbg==');

@$core.Deprecated('Use levelsRemoveDescriptor instead')
const LevelsRemove$json = {
  '1': 'LevelsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `LevelsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List levelsRemoveDescriptor =
    $convert.base64Decode('CgxMZXZlbHNSZW1vdmUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use contactsLogDescriptor instead')
const ContactsLog$json = {
  '1': 'ContactsLog',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'event', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'event', '17': true},
    {'1': 'kind', '3': 4, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '10': 'note'},
    {'1': 'time', '3': 6, '4': 1, '5': 18, '10': 'time'},
  ],
  '8': [
    {'1': '_event'},
  ],
};

/// Descriptor for `ContactsLog`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List contactsLogDescriptor = $convert.base64Decode(
    'CgtDb250YWN0c0xvZxIOCgJpZBgBIAEoDFICaWQSGAoHc3R1ZGVudBgCIAEoDFIHc3R1ZGVudB'
    'IZCgVldmVudBgDIAEoDEgAUgVldmVudIgBARISCgRraW5kGAQgASgSUgRraW5kEhIKBG5vdGUY'
    'BSABKAlSBG5vdGUSEgoEdGltZRgGIAEoElIEdGltZUIICgZfZXZlbnQ=');

@$core.Deprecated('Use damagesReportDescriptor instead')
const DamagesReport$json = {
  '1': 'DamagesReport',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'event', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'event', '17': true},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'thing', '3': 4, '4': 1, '5': 12, '9': 1, '10': 'thing', '17': true},
    {'1': 'label', '3': 5, '4': 1, '5': 9, '10': 'label'},
    {'1': 'what', '3': 6, '4': 1, '5': 9, '10': 'what'},
    {'1': 'cost', '3': 7, '4': 1, '5': 18, '10': 'cost'},
    {'1': 'loss', '3': 8, '4': 1, '5': 18, '10': 'loss'},
    {'1': 'students', '3': 9, '4': 3, '5': 12, '10': 'students'},
    {'1': 'amounts', '3': 10, '4': 3, '5': 18, '10': 'amounts'},
  ],
  '8': [
    {'1': '_event'},
    {'1': '_thing'},
  ],
};

/// Descriptor for `DamagesReport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesReportDescriptor = $convert.base64Decode(
    'Cg1EYW1hZ2VzUmVwb3J0Eg4KAmlkGAEgASgMUgJpZBIZCgVldmVudBgCIAEoDEgAUgVldmVudI'
    'gBARISCgRraW5kGAMgASgSUgRraW5kEhkKBXRoaW5nGAQgASgMSAFSBXRoaW5niAEBEhQKBWxh'
    'YmVsGAUgASgJUgVsYWJlbBISCgR3aGF0GAYgASgJUgR3aGF0EhIKBGNvc3QYByABKBJSBGNvc3'
    'QSEgoEbG9zcxgIIAEoElIEbG9zcxIaCghzdHVkZW50cxgJIAMoDFIIc3R1ZGVudHMSGAoHYW1v'
    'dW50cxgKIAMoElIHYW1vdW50c0IICgZfZXZlbnRCCAoGX3RoaW5n');

@$core.Deprecated('Use damagesApproveDescriptor instead')
const DamagesApprove$json = {
  '1': 'DamagesApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DamagesApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesApproveDescriptor =
    $convert.base64Decode('Cg5EYW1hZ2VzQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use damagesWaiveDescriptor instead')
const DamagesWaive$json = {
  '1': 'DamagesWaive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `DamagesWaive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesWaiveDescriptor = $convert.base64Decode(
    'CgxEYW1hZ2VzV2FpdmUSDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbn'
    'QSFgoGcmVhc29uGAMgASgJUgZyZWFzb24=');

@$core.Deprecated('Use damagesReduceDescriptor instead')
const DamagesReduce$json = {
  '1': 'DamagesReduce',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `DamagesReduce`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesReduceDescriptor = $convert.base64Decode(
    'Cg1EYW1hZ2VzUmVkdWNlEg4KAmlkGAEgASgMUgJpZBIYCgdzdHVkZW50GAIgASgMUgdzdHVkZW'
    '50EhYKBmFtb3VudBgDIAEoElIGYW1vdW50EhYKBnJlYXNvbhgEIAEoCVIGcmVhc29u');

@$core.Deprecated('Use damagesCancelDescriptor instead')
const DamagesCancel$json = {
  '1': 'DamagesCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `DamagesCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesCancelDescriptor = $convert.base64Decode(
    'Cg1EYW1hZ2VzQ2FuY2VsEg4KAmlkGAEgASgMUgJpZBIWCgZyZWFzb24YAiABKAlSBnJlYXNvbg'
    '==');

@$core.Deprecated('Use damagesFixedDescriptor instead')
const DamagesFixed$json = {
  '1': 'DamagesFixed',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'fix', '3': 2, '4': 1, '5': 18, '10': 'fix'},
  ],
};

/// Descriptor for `DamagesFixed`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesFixedDescriptor = $convert.base64Decode(
    'CgxEYW1hZ2VzRml4ZWQSDgoCaWQYASABKAxSAmlkEhAKA2ZpeBgCIAEoElIDZml4');

@$core.Deprecated('Use damagesReplaceDescriptor instead')
const DamagesReplace$json = {
  '1': 'DamagesReplace',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'qty', '3': 2, '4': 1, '5': 18, '10': 'qty'},
    {'1': 'price', '3': 3, '4': 1, '5': 18, '10': 'price'},
  ],
};

/// Descriptor for `DamagesReplace`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List damagesReplaceDescriptor = $convert.base64Decode(
    'Cg5EYW1hZ2VzUmVwbGFjZRIOCgJpZBgBIAEoDFICaWQSEAoDcXR5GAIgASgSUgNxdHkSFAoFcH'
    'JpY2UYAyABKBJSBXByaWNl');
