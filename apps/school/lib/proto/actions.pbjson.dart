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
    {'1': 'RESOURCE_OWN_QUESTIONS', '2': 90},
    {'1': 'RESOURCE_OWN_VERSIONS', '2': 91},
    {'1': 'RESOURCE_COMMENTS', '2': 92},
    {'1': 'RESOURCE_QUESTION_FIXES', '2': 93},
    {'1': 'RESOURCE_QUESTION_VERSIONS', '2': 94},
    {'1': 'RESOURCE_QUESTION_NEWS', '2': 95},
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
    {'1': 'RESOURCE_PICKS', '2': 144},
    {'1': 'RESOURCE_ABSENCES', '2': 145},
    {'1': 'RESOURCE_IDCARD', '2': 147},
    {'1': 'RESOURCE_SPECIALTIES', '2': 150},
    {'1': 'RESOURCE_SUBJECT_GROUPS', '2': 200},
    {'1': 'RESOURCE_TAKES', '2': 201},
    {'1': 'RESOURCE_JOINTS', '2': 202},
    {'1': 'RESOURCE_JOINT_CLASSES', '2': 203},
    {'1': 'RESOURCE_JOINT_MEMBERS', '2': 204},
    {'1': 'RESOURCE_JOINT_STUDENTS', '2': 205},
    {'1': 'RESOURCE_LIMIT_TIMES', '2': 206},
    {'1': 'RESOURCE_DEPT_MEETINGS', '2': 207},
    {'1': 'RESOURCE_DEPT_INVITES', '2': 208},
    {'1': 'RESOURCE_DEPT_MINUTES', '2': 209},
    {'1': 'RESOURCE_DEPT_TASKS', '2': 210},
    {'1': 'RESOURCE_DEPT_RECORDS', '2': 211},
    {'1': 'RESOURCE_DEPT_ENTRIES', '2': 214},
    {'1': 'RESOURCE_ACCOUNTS', '2': 220},
    {'1': 'RESOURCE_JOURNALS', '2': 221},
    {'1': 'RESOURCE_JLINES', '2': 222},
    {'1': 'RESOURCE_MAPPING', '2': 223},
    {'1': 'RESOURCE_COUNTERS', '2': 224},
    {'1': 'RESOURCE_FINRULES', '2': 225},
    {'1': 'RESOURCE_FIN_LIMITS', '2': 226},
    {'1': 'RESOURCE_BANKACCTS', '2': 227},
    {'1': 'RESOURCE_MOVES', '2': 228},
    {'1': 'RESOURCE_RECONS', '2': 229},
    {'1': 'RESOURCE_RECON_LINES', '2': 230},
    {'1': 'RESOURCE_TICKS', '2': 231},
    {'1': 'RESOURCE_ASKS', '2': 232},
    {'1': 'RESOURCE_REPEATS', '2': 233},
    {'1': 'RESOURCE_BUDGETS', '2': 234},
    {'1': 'RESOURCE_BUDGET_LINES', '2': 235},
    {'1': 'RESOURCE_AMENDMENTS', '2': 236},
    {'1': 'RESOURCE_SUPPLIERS', '2': 237},
    {'1': 'RESOURCE_QUOTES', '2': 238},
    {'1': 'RESOURCE_QUOTE_LINES', '2': 239},
    {'1': 'RESOURCE_ORDERS', '2': 240},
    {'1': 'RESOURCE_SINVOICES', '2': 241},
    {'1': 'RESOURCE_SPAYS', '2': 242},
    {'1': 'RESOURCE_STAT_RATES', '2': 243},
    {'1': 'RESOURCE_SLIP_STAT', '2': 244},
    {'1': 'RESOURCE_REMITS', '2': 245},
    {'1': 'RESOURCE_SPONSORS', '2': 246},
    {'1': 'RESOURCE_UNMATCHED', '2': 247},
    {'1': 'RESOURCE_REFUNDS', '2': 248},
    {'1': 'RESOURCE_PRINTLOG', '2': 249},
    {'1': 'RESOURCE_FYEARS', '2': 250},
    {'1': 'RESOURCE_NUMBERS', '2': 251},
    {'1': 'RESOURCE_SPONSOR_PAYS', '2': 252},
    {'1': 'RESOURCE_STATEMENT_LOG', '2': 253},
    {'1': 'RESOURCE_LEDGER', '2': 254},
    {'1': 'RESOURCE_EXAM_WORK', '2': 255},
    {'1': 'RESOURCE_EXAM_SETUPS', '2': 270},
    {'1': 'RESOURCE_EXAM_ENTRIES', '2': 271},
    {'1': 'RESOURCE_EXAM_LOG', '2': 272},
    {'1': 'RESOURCE_EXAM_SITTINGS', '2': 273},
    {'1': 'RESOURCE_EXAM_DUTIES', '2': 274},
    {'1': 'RESOURCE_EXAM_RULES', '2': 275},
    {'1': 'RESOURCE_EXAM_SOURCES', '2': 276},
    {'1': 'RESOURCE_EXAM_TAKERS', '2': 277},
    {'1': 'RESOURCE_EXAM_MARKS', '2': 278},
    {'1': 'RESOURCE_EXAM_MARK_LOG', '2': 279},
    {'1': 'RESOURCE_YEARS', '2': 290},
    {'1': 'RESOURCE_CALENDAR', '2': 291},
    {'1': 'RESOURCE_TERM_PLANS', '2': 292},
    {'1': 'RESOURCE_PROMOTION', '2': 293},
    {'1': 'RESOURCE_PROMOTION_RULES', '2': 294},
    {'1': 'RESOURCE_PROMOTIONS', '2': 295},
    {'1': 'RESOURCE_PROMOTION_ITEMS', '2': 296},
    {'1': 'RESOURCE_SCHOOL_BANDS', '2': 297},
    {'1': 'RESOURCE_PAPER_LOG', '2': 300},
    {'1': 'RESOURCE_EXAM_FILLS', '2': 301},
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
    'VSSUVTEFUSFAoQUkVTT1VSQ0VfQ0hBUkdFUxBWEhUKEVJFU09VUkNFX1BBWVJVTEVTEFcSGgoW'
    'UkVTT1VSQ0VfT1dOX1FVRVNUSU9OUxBaEhkKFVJFU09VUkNFX09XTl9WRVJTSU9OUxBbEhUKEV'
    'JFU09VUkNFX0NPTU1FTlRTEFwSGwoXUkVTT1VSQ0VfUVVFU1RJT05fRklYRVMQXRIeChpSRVNP'
    'VVJDRV9RVUVTVElPTl9WRVJTSU9OUxBeEhoKFlJFU09VUkNFX1FVRVNUSU9OX05FV1MQXxITCg'
    '9SRVNPVVJDRV9TVE9SRVMQbhISCg5SRVNPVVJDRV9TVE9DSxBvEhQKEFJFU09VUkNFX0JBVENI'
    'RVMQcBIWChJSRVNPVVJDRV9NT1ZFTUVOVFMQcRITCg9SRVNPVVJDRV9DT1VOVFMQchITCg9SRV'
    'NPVVJDRV9BU1NFVFMQcxIVChFSRVNPVVJDRV9TRVJWSUNFUxB0EhIKDlJFU09VUkNFX0JPT0tT'
    'EHUSEwoPUkVTT1VSQ0VfQ09QSUVTEHYSEgoOUkVTT1VSQ0VfTE9BTlMQdxITCg9SRVNPVVJDRV'
    '9IT1VTRVMQeBIXChNSRVNPVVJDRV9IT1VTRVNUQUZGEHkSEgoOUkVTT1VSQ0VfQ1VCRVMQehIR'
    'Cg1SRVNPVVJDRV9CRURTEHsSEgoOUkVTT1VSQ0VfUk9MTFMQfBITCg9SRVNPVVJDRV9MRUFWRV'
    'MQfRISCg5SRVNPVVJDRV9NRU5VUxB+EhIKDlJFU09VUkNFX01FQUxTEH8SEgoNUkVTT1VSQ0Vf'
    'TEFCUxCAARIWChFSRVNPVVJDRV9CT09LSU5HUxCBARIVChBSRVNPVVJDRV9LRUVQSU5HEIIBEh'
    'MKDlJFU09VUkNFX0RPU0VTEIcBEhYKEVJFU09VUkNFX1JFU1RPQ0tTEIgBEhMKDlJFU09VUkNF'
    'X0NBU0VTEIkBEhgKE1JFU09VUkNFX1NUQVRFTUVOVFMQigESFAoPUkVTT1VSQ0VfTEVWRUxTEI'
    'sBEhYKEVJFU09VUkNFX0NPTlRBQ1RTEIwBEhUKEFJFU09VUkNFX0RBTUFHRVMQjQESFAoPUkVT'
    'T1VSQ0VfU0hBUkVTEI4BEhcKElJFU09VUkNFX1JFVkVSU0FMUxCPARITCg5SRVNPVVJDRV9QSU'
    'NLUxCQARIWChFSRVNPVVJDRV9BQlNFTkNFUxCRARIUCg9SRVNPVVJDRV9JRENBUkQQkwESGQoU'
    'UkVTT1VSQ0VfU1BFQ0lBTFRJRVMQlgESHAoXUkVTT1VSQ0VfU1VCSkVDVF9HUk9VUFMQyAESEw'
    'oOUkVTT1VSQ0VfVEFLRVMQyQESFAoPUkVTT1VSQ0VfSk9JTlRTEMoBEhsKFlJFU09VUkNFX0pP'
    'SU5UX0NMQVNTRVMQywESGwoWUkVTT1VSQ0VfSk9JTlRfTUVNQkVSUxDMARIcChdSRVNPVVJDRV'
    '9KT0lOVF9TVFVERU5UUxDNARIZChRSRVNPVVJDRV9MSU1JVF9USU1FUxDOARIbChZSRVNPVVJD'
    'RV9ERVBUX01FRVRJTkdTEM8BEhoKFVJFU09VUkNFX0RFUFRfSU5WSVRFUxDQARIaChVSRVNPVV'
    'JDRV9ERVBUX01JTlVURVMQ0QESGAoTUkVTT1VSQ0VfREVQVF9UQVNLUxDSARIaChVSRVNPVVJD'
    'RV9ERVBUX1JFQ09SRFMQ0wESGgoVUkVTT1VSQ0VfREVQVF9FTlRSSUVTENYBEhYKEVJFU09VUk'
    'NFX0FDQ09VTlRTENwBEhYKEVJFU09VUkNFX0pPVVJOQUxTEN0BEhQKD1JFU09VUkNFX0pMSU5F'
    'UxDeARIVChBSRVNPVVJDRV9NQVBQSU5HEN8BEhYKEVJFU09VUkNFX0NPVU5URVJTEOABEhYKEV'
    'JFU09VUkNFX0ZJTlJVTEVTEOEBEhgKE1JFU09VUkNFX0ZJTl9MSU1JVFMQ4gESFwoSUkVTT1VS'
    'Q0VfQkFOS0FDQ1RTEOMBEhMKDlJFU09VUkNFX01PVkVTEOQBEhQKD1JFU09VUkNFX1JFQ09OUx'
    'DlARIZChRSRVNPVVJDRV9SRUNPTl9MSU5FUxDmARITCg5SRVNPVVJDRV9USUNLUxDnARISCg1S'
    'RVNPVVJDRV9BU0tTEOgBEhUKEFJFU09VUkNFX1JFUEVBVFMQ6QESFQoQUkVTT1VSQ0VfQlVER0'
    'VUUxDqARIaChVSRVNPVVJDRV9CVURHRVRfTElORVMQ6wESGAoTUkVTT1VSQ0VfQU1FTkRNRU5U'
    'UxDsARIXChJSRVNPVVJDRV9TVVBQTElFUlMQ7QESFAoPUkVTT1VSQ0VfUVVPVEVTEO4BEhkKFF'
    'JFU09VUkNFX1FVT1RFX0xJTkVTEO8BEhQKD1JFU09VUkNFX09SREVSUxDwARIXChJSRVNPVVJD'
    'RV9TSU5WT0lDRVMQ8QESEwoOUkVTT1VSQ0VfU1BBWVMQ8gESGAoTUkVTT1VSQ0VfU1RBVF9SQV'
    'RFUxDzARIXChJSRVNPVVJDRV9TTElQX1NUQVQQ9AESFAoPUkVTT1VSQ0VfUkVNSVRTEPUBEhYK'
    'EVJFU09VUkNFX1NQT05TT1JTEPYBEhcKElJFU09VUkNFX1VOTUFUQ0hFRBD3ARIVChBSRVNPVV'
    'JDRV9SRUZVTkRTEPgBEhYKEVJFU09VUkNFX1BSSU5UTE9HEPkBEhQKD1JFU09VUkNFX0ZZRUFS'
    'UxD6ARIVChBSRVNPVVJDRV9OVU1CRVJTEPsBEhoKFVJFU09VUkNFX1NQT05TT1JfUEFZUxD8AR'
    'IbChZSRVNPVVJDRV9TVEFURU1FTlRfTE9HEP0BEhQKD1JFU09VUkNFX0xFREdFUhD+ARIXChJS'
    'RVNPVVJDRV9FWEFNX1dPUksQ/wESGQoUUkVTT1VSQ0VfRVhBTV9TRVRVUFMQjgISGgoVUkVTT1'
    'VSQ0VfRVhBTV9FTlRSSUVTEI8CEhYKEVJFU09VUkNFX0VYQU1fTE9HEJACEhsKFlJFU09VUkNF'
    'X0VYQU1fU0lUVElOR1MQkQISGQoUUkVTT1VSQ0VfRVhBTV9EVVRJRVMQkgISGAoTUkVTT1VSQ0'
    'VfRVhBTV9SVUxFUxCTAhIaChVSRVNPVVJDRV9FWEFNX1NPVVJDRVMQlAISGQoUUkVTT1VSQ0Vf'
    'RVhBTV9UQUtFUlMQlQISGAoTUkVTT1VSQ0VfRVhBTV9NQVJLUxCWAhIbChZSRVNPVVJDRV9FWE'
    'FNX01BUktfTE9HEJcCEhMKDlJFU09VUkNFX1lFQVJTEKICEhYKEVJFU09VUkNFX0NBTEVOREFS'
    'EKMCEhgKE1JFU09VUkNFX1RFUk1fUExBTlMQpAISFwoSUkVTT1VSQ0VfUFJPTU9USU9OEKUCEh'
    '0KGFJFU09VUkNFX1BST01PVElPTl9SVUxFUxCmAhIYChNSRVNPVVJDRV9QUk9NT1RJT05TEKcC'
    'Eh0KGFJFU09VUkNFX1BST01PVElPTl9JVEVNUxCoAhIaChVSRVNPVVJDRV9TQ0hPT0xfQkFORF'
    'MQqQISFwoSUkVTT1VSQ0VfUEFQRVJfTE9HEKwCEhgKE1JFU09VUkNFX0VYQU1fRklMTFMQrQI=');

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
    {'1': 'TEACHERS_COLOUR', '2': 5},
  ],
};

/// Descriptor for `TeachersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List teachersActionDescriptor = $convert.base64Decode(
    'Cg5UZWFjaGVyc0FjdGlvbhIRCg1URUFDSEVSU19MSVNUEAASEQoNVEVBQ0hFUlNfVklFVxABEh'
    'UKEVRFQUNIRVJTX1JFR0lTVEVSEAISFAoQVEVBQ0hFUlNfTElDRU5TRRADEhMKD1RFQUNIRVJT'
    'X1JFTU9WRRAEEhMKD1RFQUNIRVJTX0NPTE9VUhAF');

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
    {'1': 'ASSIGNMENTS_RANK', '2': 4},
  ],
};

/// Descriptor for `AssignmentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List assignmentsActionDescriptor = $convert.base64Decode(
    'ChFBc3NpZ25tZW50c0FjdGlvbhIUChBBU1NJR05NRU5UU19MSVNUEAASEwoPQVNTSUdOTUVOVF'
    'NfQUREEAESFgoSQVNTSUdOTUVOVFNfUkVNT1ZFEAISFAoQQVNTSUdOTUVOVFNfSEVBRBADEhQK'
    'EEFTU0lHTk1FTlRTX1JBTksQBA==');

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
    {'1': 'STUDENTS_LODGING', '2': 11},
  ],
};

/// Descriptor for `StudentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List studentsActionDescriptor = $convert.base64Decode(
    'Cg5TdHVkZW50c0FjdGlvbhIRCg1TVFVERU5UU19MSVNUEAASEQoNU1RVREVOVFNfVklFVxABEh'
    'IKDlNUVURFTlRTX0FETUlUEAISEQoNU1RVREVOVFNfRURJVBADEhMKD1NUVURFTlRTX1NUQVRV'
    'UxAEEhIKDlNUVURFTlRTX1BIT1RPEAUSEwoPU1RVREVOVFNfRVhQT1JUEAYSEwoPU1RVREVOVF'
    'NfREVMRVRFEAcSEwoPU1RVREVOVFNfSU1QT1JUEAgSFAoQU1RVREVOVFNfQUNDT1VOVBAJEhQK'
    'EFNUVURFTlRTX1JFTEVBU0UQChIUChBTVFVERU5UU19MT0RHSU5HEAs=');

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
    {'1': 'PLACEMENTS_PREPARE', '2': 5},
    {'1': 'PLACEMENTS_DECIDE', '2': 6},
    {'1': 'PLACEMENTS_CONFIRM', '2': 7},
    {'1': 'PLACEMENTS_UNDO', '2': 8},
    {'1': 'PLACEMENTS_ASIDE', '2': 9},
  ],
};

/// Descriptor for `PlacementsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List placementsActionDescriptor = $convert.base64Decode(
    'ChBQbGFjZW1lbnRzQWN0aW9uEhMKD1BMQUNFTUVOVFNfVklFVxAAEhQKEFBMQUNFTUVOVFNfUE'
    'xBQ0UQARITCg9QTEFDRU1FTlRTX01PVkUQAhISCg5QTEFDRU1FTlRTX0VORBADEhYKElBMQUNF'
    'TUVOVFNfUFJPTU9URRAEEhYKElBMQUNFTUVOVFNfUFJFUEFSRRAFEhUKEVBMQUNFTUVOVFNfRE'
    'VDSURFEAYSFgoSUExBQ0VNRU5UU19DT05GSVJNEAcSEwoPUExBQ0VNRU5UU19VTkRPEAgSFAoQ'
    'UExBQ0VNRU5UU19BU0lERRAJ');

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
    {'1': 'SUBJECTS_ADD', '2': 1},
    {'1': 'SUBJECTS_EDIT', '2': 2},
    {'1': 'SUBJECTS_REMOVE', '2': 3},
    {'1': 'SUBJECTS_SETUP', '2': 4},
    {'1': 'SUBJECTS_COPY', '2': 5},
    {'1': 'SUBJECTS_SPREAD', '2': 6},
  ],
};

/// Descriptor for `SubjectsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List subjectsActionDescriptor = $convert.base64Decode(
    'Cg5TdWJqZWN0c0FjdGlvbhIRCg1TVUJKRUNUU19WSUVXEAASEAoMU1VCSkVDVFNfQUREEAESEQ'
    'oNU1VCSkVDVFNfRURJVBACEhMKD1NVQkpFQ1RTX1JFTU9WRRADEhIKDlNVQkpFQ1RTX1NFVFVQ'
    'EAQSEQoNU1VCSkVDVFNfQ09QWRAFEhMKD1NVQkpFQ1RTX1NQUkVBRBAG');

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
    {'1': 'TERMS_YEAR', '2': 4},
    {'1': 'TERMS_YEAR_EDIT', '2': 5},
    {'1': 'TERMS_YEAR_DELETE', '2': 6},
    {'1': 'TERMS_ADD', '2': 7},
  ],
};

/// Descriptor for `TermsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List termsActionDescriptor = $convert.base64Decode(
    'CgtUZXJtc0FjdGlvbhIOCgpURVJNU19MSVNUEAASEAoMVEVSTVNfQ1JFQVRFEAESDgoKVEVSTV'
    'NfRURJVBACEhAKDFRFUk1TX0RFTEVURRADEg4KClRFUk1TX1lFQVIQBBITCg9URVJNU19ZRUFS'
    'X0VESVQQBRIVChFURVJNU19ZRUFSX0RFTEVURRAGEg0KCVRFUk1TX0FERBAH');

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
    {'1': 'STREAMS_COLOUR', '2': 6},
  ],
};

/// Descriptor for `StreamsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List streamsActionDescriptor = $convert.base64Decode(
    'Cg1TdHJlYW1zQWN0aW9uEhAKDFNUUkVBTVNfTElTVBAAEhAKDFNUUkVBTVNfVklFVxABEhIKDl'
    'NUUkVBTVNfQ1JFQVRFEAISEgoOU1RSRUFNU19SRU5BTUUQAxIUChBTVFJFQU1TX1NDSEVEVUxF'
    'EAQSEQoNU1RSRUFNU19DTE9TRRAFEhIKDlNUUkVBTVNfQ09MT1VSEAY=');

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
    {'1': 'SLOTS_MINE', '2': 5},
  ],
};

/// Descriptor for `SlotsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List slotsActionDescriptor = $convert.base64Decode(
    'CgtTbG90c0FjdGlvbhIOCgpTTE9UU19WSUVXEAASDQoJU0xPVFNfQUREEAESDgoKU0xPVFNfTU'
    '9WRRACEhAKDFNMT1RTX1JFTU9WRRADEhAKDFNMT1RTX0RSQUZUUxAEEg4KClNMT1RTX01JTkUQ'
    'BQ==');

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
    {'1': 'RESULTS_PIN', '2': 10},
    {'1': 'RESULTS_MARK', '2': 11},
    {'1': 'RESULTS_ACCEPT', '2': 12},
    {'1': 'RESULTS_LIST', '2': 13},
    {'1': 'RESULTS_REPIN', '2': 14},
    {'1': 'RESULTS_PAGES', '2': 15},
    {'1': 'RESULTS_ABSENT', '2': 16},
  ],
};

/// Descriptor for `ResultsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List resultsActionDescriptor = $convert.base64Decode(
    'Cg1SZXN1bHRzQWN0aW9uEhAKDFJFU1VMVFNfVklFVxAAEhAKDFJFU1VMVFNfU0NBThABEhEKDV'
    'JFU1VMVFNfU0NPUkUQAhIUChBSRVNVTFRTX09WRVJSSURFEAMSEgoOUkVTVUxUU19SRVZJRVcQ'
    'BBISCg5SRVNVTFRTX0VYUE9SVBAFEhMKD1JFU1VMVFNfUkVMRUFTRRAGEhEKDVJFU1VMVFNfUE'
    'xBQ0UQBxITCg9SRVNVTFRTX0RJU0NBUkQQCBISCg5SRVNVTFRTX1JFTUFSSxAJEg8KC1JFU1VM'
    'VFNfUElOEAoSEAoMUkVTVUxUU19NQVJLEAsSEgoOUkVTVUxUU19BQ0NFUFQQDBIQCgxSRVNVTF'
    'RTX0xJU1QQDRIRCg1SRVNVTFRTX1JFUElOEA4SEQoNUkVTVUxUU19QQUdFUxAPEhIKDlJFU1VM'
    'VFNfQUJTRU5UEBA=');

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
    {'1': 'INVOICES_STATEMENT', '2': 6},
  ],
};

/// Descriptor for `InvoicesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List invoicesActionDescriptor = $convert.base64Decode(
    'Cg5JbnZvaWNlc0FjdGlvbhIRCg1JTlZPSUNFU19MSVNUEAASEQoNSU5WT0lDRVNfVklFVxABEh'
    'MKD0lOVk9JQ0VTX0NIQVJHRRACEhMKD0lOVk9JQ0VTX0NBTkNFTBADEhEKDUlOVk9JQ0VTX1NF'
    'TkQQBBITCg9JTlZPSUNFU19FWFBPUlQQBRIWChJJTlZPSUNFU19TVEFURU1FTlQQBg==');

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
    {'1': 'WAIVERS_AWARD', '2': 6},
    {'1': 'WAIVERS_APPROVE_MANY', '2': 7},
  ],
};

/// Descriptor for `WaiversAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List waiversActionDescriptor = $convert.base64Decode(
    'Cg1XYWl2ZXJzQWN0aW9uEhAKDFdBSVZFUlNfTElTVBAAEhAKDFdBSVZFUlNfVklFVxABEhIKDl'
    'dBSVZFUlNfQ1JFQVRFEAISEwoPV0FJVkVSU19BUFBST1ZFEAMSDwoLV0FJVkVSU19FTkQQBBIS'
    'Cg5XQUlWRVJTX0RFTEVURRAFEhEKDVdBSVZFUlNfQVdBUkQQBhIYChRXQUlWRVJTX0FQUFJPVk'
    'VfTUFOWRAH');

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
    {'1': 'PAYMENTS_TAKE', '2': 8},
    {'1': 'PAYMENTS_MANY', '2': 9},
    {'1': 'PAYMENTS_CONFIRM', '2': 10},
    {'1': 'PAYMENTS_MOVE', '2': 11},
    {'1': 'PAYMENTS_PRINTED', '2': 12},
  ],
};

/// Descriptor for `PaymentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List paymentsActionDescriptor = $convert.base64Decode(
    'Cg5QYXltZW50c0FjdGlvbhIRCg1QQVlNRU5UU19MSVNUEAASEQoNUEFZTUVOVFNfVklFVxABEh'
    'EKDVBBWU1FTlRTX0NBU0gQAhIRCg1QQVlNRU5UU19CQU5LEAMSEgoOUEFZTUVOVFNfQVBQTFkQ'
    'BBIUChBQQVlNRU5UU19SRVZFUlNFEAUSFAoQUEFZTUVOVFNfUkVDRUlQVBAGEhYKElBBWU1FTl'
    'RTX1NUQVRFTUVOVBAHEhEKDVBBWU1FTlRTX1RBS0UQCBIRCg1QQVlNRU5UU19NQU5ZEAkSFAoQ'
    'UEFZTUVOVFNfQ09ORklSTRAKEhEKDVBBWU1FTlRTX01PVkUQCxIUChBQQVlNRU5UU19QUklOVE'
    'VEEAw=');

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
    {'1': 'SETTINGS_CALENDAR', '2': 7},
    {'1': 'SETTINGS_PROMOTION', '2': 8},
    {'1': 'SETTINGS_PROMOTION_GRADE', '2': 9},
    {'1': 'SETTINGS_GRADING', '2': 10},
    {'1': 'SETTINGS_GRADING_COPY', '2': 11},
    {'1': 'SETTINGS_GRADING_RESET', '2': 12},
  ],
};

/// Descriptor for `SettingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List settingsActionDescriptor = $convert.base64Decode(
    'Cg5TZXR0aW5nc0FjdGlvbhIRCg1TRVRUSU5HU19WSUVXEAASEQoNU0VUVElOR1NfREFZUxABEh'
    'MKD1NFVFRJTkdTX09OTElORRACEhEKDVNFVFRJTkdTX0NBUFMQAxIVChFTRVRUSU5HU19DVVJS'
    'RU5DWRAEEhIKDlNFVFRJTkdTX1JFTEFYEAUSEQoNU0VUVElOR1NfWk9ORRAGEhUKEVNFVFRJTk'
    'dTX0NBTEVOREFSEAcSFgoSU0VUVElOR1NfUFJPTU9USU9OEAgSHAoYU0VUVElOR1NfUFJPTU9U'
    'SU9OX0dSQURFEAkSFAoQU0VUVElOR1NfR1JBRElORxAKEhkKFVNFVFRJTkdTX0dSQURJTkdfQ0'
    '9QWRALEhoKFlNFVFRJTkdTX0dSQURJTkdfUkVTRVQQDA==');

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
  ],
};

/// Descriptor for `RunsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List runsActionDescriptor = $convert.base64Decode(
    'CgpSdW5zQWN0aW9uEg0KCVJVTlNfTElTVBAAEg0KCVJVTlNfVklFVxABEg0KCVJVTlNfUEFJRB'
    'ACEg8KC1JVTlNfQ1JFQVRFEAMSEAoMUlVOU19SRUZSRVNIEAQSEAoMUlVOU19BUFBST1ZFEAUS'
    'DAoIUlVOU19QQVkQBhIOCgpSVU5TX1JFUEFZEAcSEAoMUlVOU19ESVNDQVJEEAgSEAoMUlVOU1'
    '9SRUNPVkVSEAk=');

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

@$core.Deprecated('Use ownQuestionsActionDescriptor instead')
const OwnQuestionsAction$json = {
  '1': 'OwnQuestionsAction',
  '2': [
    {'1': 'OWN_QUESTIONS_LIST', '2': 0},
    {'1': 'OWN_QUESTIONS_VIEW', '2': 1},
    {'1': 'OWN_QUESTIONS_ADD', '2': 2},
    {'1': 'OWN_QUESTIONS_EDIT', '2': 3},
    {'1': 'OWN_QUESTIONS_ARCHIVE', '2': 4},
    {'1': 'OWN_QUESTIONS_RESTORE', '2': 5},
    {'1': 'OWN_QUESTIONS_DELETE', '2': 6},
    {'1': 'OWN_QUESTIONS_USE', '2': 7},
  ],
};

/// Descriptor for `OwnQuestionsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List ownQuestionsActionDescriptor = $convert.base64Decode(
    'ChJPd25RdWVzdGlvbnNBY3Rpb24SFgoST1dOX1FVRVNUSU9OU19MSVNUEAASFgoST1dOX1FVRV'
    'NUSU9OU19WSUVXEAESFQoRT1dOX1FVRVNUSU9OU19BREQQAhIWChJPV05fUVVFU1RJT05TX0VE'
    'SVQQAxIZChVPV05fUVVFU1RJT05TX0FSQ0hJVkUQBBIZChVPV05fUVVFU1RJT05TX1JFU1RPUk'
    'UQBRIYChRPV05fUVVFU1RJT05TX0RFTEVURRAGEhUKEU9XTl9RVUVTVElPTlNfVVNFEAc=');

@$core.Deprecated('Use commentsActionDescriptor instead')
const CommentsAction$json = {
  '1': 'CommentsAction',
  '2': [
    {'1': 'COMMENTS_LIST', '2': 0},
    {'1': 'COMMENTS_VIEW', '2': 1},
    {'1': 'COMMENTS_SEND', '2': 2},
  ],
};

/// Descriptor for `CommentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List commentsActionDescriptor = $convert.base64Decode(
    'Cg5Db21tZW50c0FjdGlvbhIRCg1DT01NRU5UU19MSVNUEAASEQoNQ09NTUVOVFNfVklFVxABEh'
    'EKDUNPTU1FTlRTX1NFTkQQAg==');

@$core.Deprecated('Use questionFixesActionDescriptor instead')
const QuestionFixesAction$json = {
  '1': 'QuestionFixesAction',
  '2': [
    {'1': 'QUESTION_FIXES_LIST', '2': 0},
    {'1': 'QUESTION_FIXES_VIEW', '2': 1},
    {'1': 'QUESTION_FIXES_CORRECT', '2': 2},
    {'1': 'QUESTION_FIXES_RESTORE', '2': 3},
    {'1': 'QUESTION_FIXES_USE_EDUXAL', '2': 4},
    {'1': 'QUESTION_FIXES_KEEP_OWN', '2': 5},
  ],
};

/// Descriptor for `QuestionFixesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List questionFixesActionDescriptor = $convert.base64Decode(
    'ChNRdWVzdGlvbkZpeGVzQWN0aW9uEhcKE1FVRVNUSU9OX0ZJWEVTX0xJU1QQABIXChNRVUVTVE'
    'lPTl9GSVhFU19WSUVXEAESGgoWUVVFU1RJT05fRklYRVNfQ09SUkVDVBACEhoKFlFVRVNUSU9O'
    'X0ZJWEVTX1JFU1RPUkUQAxIdChlRVUVTVElPTl9GSVhFU19VU0VfRURVWEFMEAQSGwoXUVVFU1'
    'RJT05fRklYRVNfS0VFUF9PV04QBQ==');

@$core.Deprecated('Use questionVersionsActionDescriptor instead')
const QuestionVersionsAction$json = {
  '1': 'QuestionVersionsAction',
  '2': [
    {'1': 'QUESTION_VERSIONS_LIST', '2': 0},
  ],
};

/// Descriptor for `QuestionVersionsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List questionVersionsActionDescriptor =
    $convert.base64Decode(
        'ChZRdWVzdGlvblZlcnNpb25zQWN0aW9uEhoKFlFVRVNUSU9OX1ZFUlNJT05TX0xJU1QQAA==');

@$core.Deprecated('Use questionNewsActionDescriptor instead')
const QuestionNewsAction$json = {
  '1': 'QuestionNewsAction',
  '2': [
    {'1': 'QUESTION_NEWS_LIST', '2': 0},
    {'1': 'QUESTION_NEWS_VIEW', '2': 1},
    {'1': 'QUESTION_NEWS_CHOOSE', '2': 2},
  ],
};

/// Descriptor for `QuestionNewsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List questionNewsActionDescriptor = $convert.base64Decode(
    'ChJRdWVzdGlvbk5ld3NBY3Rpb24SFgoSUVVFU1RJT05fTkVXU19MSVNUEAASFgoSUVVFU1RJT0'
    '5fTkVXU19WSUVXEAESGAoUUVVFU1RJT05fTkVXU19DSE9PU0UQAg==');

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
    {'1': 'ASSETS_MANY', '2': 4},
  ],
};

/// Descriptor for `AssetsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List assetsActionDescriptor = $convert.base64Decode(
    'CgxBc3NldHNBY3Rpb24SDwoLQVNTRVRTX0xJU1QQABIOCgpBU1NFVFNfQUREEAESDwoLQVNTRV'
    'RTX0VESVQQAhIRCg1BU1NFVFNfU1RBVFVTEAMSDwoLQVNTRVRTX01BTlkQBA==');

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
    {'1': 'COPIES_MAKE', '2': 4},
    {'1': 'COPIES_WITHDRAW', '2': 5},
  ],
};

/// Descriptor for `CopiesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List copiesActionDescriptor = $convert.base64Decode(
    'CgxDb3BpZXNBY3Rpb24SDwoLQ09QSUVTX0xJU1QQABIOCgpDT1BJRVNfQUREEAESEQoNQ09QSU'
    'VTX1NIRUxWRRACEg8KC0NPUElFU19NRU5EEAMSDwoLQ09QSUVTX01BS0UQBBITCg9DT1BJRVNf'
    'V0lUSERSQVcQBQ==');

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
    {'1': 'BEDS_FILL', '2': 4},
  ],
};

/// Descriptor for `BedsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List bedsActionDescriptor = $convert.base64Decode(
    'CgpCZWRzQWN0aW9uEg0KCUJFRFNfTElTVBAAEg4KCkJFRFNfUExBQ0UQARINCglCRURTX01PVk'
    'UQAhIMCghCRURTX0VORBADEg0KCUJFRFNfRklMTBAE');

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

@$core.Deprecated('Use idcardActionDescriptor instead')
const IdcardAction$json = {
  '1': 'IdcardAction',
  '2': [
    {'1': 'IDCARD_VIEW', '2': 0},
    {'1': 'IDCARD_SET', '2': 1},
    {'1': 'IDCARD_RESET', '2': 2},
  ],
};

/// Descriptor for `IdcardAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List idcardActionDescriptor = $convert.base64Decode(
    'CgxJZGNhcmRBY3Rpb24SDwoLSURDQVJEX1ZJRVcQABIOCgpJRENBUkRfU0VUEAESEAoMSURDQV'
    'JEX1JFU0VUEAI=');

@$core.Deprecated('Use specialtiesActionDescriptor instead')
const SpecialtiesAction$json = {
  '1': 'SpecialtiesAction',
  '2': [
    {'1': 'SPECIALTIES_SET', '2': 0},
  ],
};

/// Descriptor for `SpecialtiesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List specialtiesActionDescriptor = $convert
    .base64Decode('ChFTcGVjaWFsdGllc0FjdGlvbhITCg9TUEVDSUFMVElFU19TRVQQAA==');

@$core.Deprecated('Use subjectGroupsActionDescriptor instead')
const SubjectGroupsAction$json = {
  '1': 'SubjectGroupsAction',
  '2': [
    {'1': 'SUBJECT_GROUPS_LIST', '2': 0},
    {'1': 'SUBJECT_GROUPS_ADD', '2': 1},
    {'1': 'SUBJECT_GROUPS_EDIT', '2': 2},
    {'1': 'SUBJECT_GROUPS_REMOVE', '2': 3},
  ],
};

/// Descriptor for `SubjectGroupsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List subjectGroupsActionDescriptor = $convert.base64Decode(
    'ChNTdWJqZWN0R3JvdXBzQWN0aW9uEhcKE1NVQkpFQ1RfR1JPVVBTX0xJU1QQABIWChJTVUJKRU'
    'NUX0dST1VQU19BREQQARIXChNTVUJKRUNUX0dST1VQU19FRElUEAISGQoVU1VCSkVDVF9HUk9V'
    'UFNfUkVNT1ZFEAM=');

@$core.Deprecated('Use takesActionDescriptor instead')
const TakesAction$json = {
  '1': 'TakesAction',
  '2': [
    {'1': 'TAKES_VIEW', '2': 0},
    {'1': 'TAKES_CHOOSE', '2': 1},
  ],
};

/// Descriptor for `TakesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List takesActionDescriptor = $convert.base64Decode(
    'CgtUYWtlc0FjdGlvbhIOCgpUQUtFU19WSUVXEAASEAoMVEFLRVNfQ0hPT1NFEAE=');

@$core.Deprecated('Use jointsActionDescriptor instead')
const JointsAction$json = {
  '1': 'JointsAction',
  '2': [
    {'1': 'JOINTS_LIST', '2': 0},
    {'1': 'JOINTS_VIEW', '2': 1},
    {'1': 'JOINTS_MAKE', '2': 2},
    {'1': 'JOINTS_EDIT', '2': 3},
    {'1': 'JOINTS_CLASSES', '2': 4},
    {'1': 'JOINTS_MEMBER', '2': 5},
    {'1': 'JOINTS_UNMEMBER', '2': 6},
    {'1': 'JOINTS_ASSIGN', '2': 7},
    {'1': 'JOINTS_REMOVE', '2': 8},
    {'1': 'JOINTS_PLACE', '2': 9},
  ],
};

/// Descriptor for `JointsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List jointsActionDescriptor = $convert.base64Decode(
    'CgxKb2ludHNBY3Rpb24SDwoLSk9JTlRTX0xJU1QQABIPCgtKT0lOVFNfVklFVxABEg8KC0pPSU'
    '5UU19NQUtFEAISDwoLSk9JTlRTX0VESVQQAxISCg5KT0lOVFNfQ0xBU1NFUxAEEhEKDUpPSU5U'
    'U19NRU1CRVIQBRITCg9KT0lOVFNfVU5NRU1CRVIQBhIRCg1KT0lOVFNfQVNTSUdOEAcSEQoNSk'
    '9JTlRTX1JFTU9WRRAIEhAKDEpPSU5UU19QTEFDRRAJ');

@$core.Deprecated('Use jointClassesActionDescriptor instead')
const JointClassesAction$json = {
  '1': 'JointClassesAction',
  '2': [
    {'1': 'JOINT_CLASSES_VIEW', '2': 0},
  ],
};

/// Descriptor for `JointClassesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List jointClassesActionDescriptor =
    $convert.base64Decode(
        'ChJKb2ludENsYXNzZXNBY3Rpb24SFgoSSk9JTlRfQ0xBU1NFU19WSUVXEAA=');

@$core.Deprecated('Use jointMembersActionDescriptor instead')
const JointMembersAction$json = {
  '1': 'JointMembersAction',
  '2': [
    {'1': 'JOINT_MEMBERS_VIEW', '2': 0},
  ],
};

/// Descriptor for `JointMembersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List jointMembersActionDescriptor =
    $convert.base64Decode(
        'ChJKb2ludE1lbWJlcnNBY3Rpb24SFgoSSk9JTlRfTUVNQkVSU19WSUVXEAA=');

@$core.Deprecated('Use jointStudentsActionDescriptor instead')
const JointStudentsAction$json = {
  '1': 'JointStudentsAction',
  '2': [
    {'1': 'JOINT_STUDENTS_VIEW', '2': 0},
  ],
};

/// Descriptor for `JointStudentsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List jointStudentsActionDescriptor =
    $convert.base64Decode(
        'ChNKb2ludFN0dWRlbnRzQWN0aW9uEhcKE0pPSU5UX1NUVURFTlRTX1ZJRVcQAA==');

@$core.Deprecated('Use limitTimesActionDescriptor instead')
const LimitTimesAction$json = {
  '1': 'LimitTimesAction',
  '2': [
    {'1': 'LIMIT_TIMES_VIEW', '2': 0},
    {'1': 'LIMIT_TIMES_SET', '2': 1},
    {'1': 'LIMIT_TIMES_CLEAR', '2': 2},
  ],
};

/// Descriptor for `LimitTimesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List limitTimesActionDescriptor = $convert.base64Decode(
    'ChBMaW1pdFRpbWVzQWN0aW9uEhQKEExJTUlUX1RJTUVTX1ZJRVcQABITCg9MSU1JVF9USU1FU1'
    '9TRVQQARIVChFMSU1JVF9USU1FU19DTEVBUhAC');

@$core.Deprecated('Use deptMeetingsActionDescriptor instead')
const DeptMeetingsAction$json = {
  '1': 'DeptMeetingsAction',
  '2': [
    {'1': 'DEPT_MEETINGS_LIST', '2': 0},
    {'1': 'DEPT_MEETINGS_VIEW', '2': 1},
    {'1': 'DEPT_MEETINGS_PLAN', '2': 2},
    {'1': 'DEPT_MEETINGS_EDIT', '2': 3},
    {'1': 'DEPT_MEETINGS_INVITE', '2': 4},
    {'1': 'DEPT_MEETINGS_CANCEL', '2': 5},
    {'1': 'DEPT_MEETINGS_HOLD', '2': 6},
    {'1': 'DEPT_MEETINGS_DELETE', '2': 7},
  ],
};

/// Descriptor for `DeptMeetingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deptMeetingsActionDescriptor = $convert.base64Decode(
    'ChJEZXB0TWVldGluZ3NBY3Rpb24SFgoSREVQVF9NRUVUSU5HU19MSVNUEAASFgoSREVQVF9NRU'
    'VUSU5HU19WSUVXEAESFgoSREVQVF9NRUVUSU5HU19QTEFOEAISFgoSREVQVF9NRUVUSU5HU19F'
    'RElUEAMSGAoUREVQVF9NRUVUSU5HU19JTlZJVEUQBBIYChRERVBUX01FRVRJTkdTX0NBTkNFTB'
    'AFEhYKEkRFUFRfTUVFVElOR1NfSE9MRBAGEhgKFERFUFRfTUVFVElOR1NfREVMRVRFEAc=');

@$core.Deprecated('Use deptInvitesActionDescriptor instead')
const DeptInvitesAction$json = {
  '1': 'DeptInvitesAction',
  '2': [
    {'1': 'DEPT_INVITES_LIST', '2': 0},
    {'1': 'DEPT_INVITES_MARK', '2': 1},
    {'1': 'DEPT_INVITES_APOLOGY', '2': 2},
  ],
};

/// Descriptor for `DeptInvitesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deptInvitesActionDescriptor = $convert.base64Decode(
    'ChFEZXB0SW52aXRlc0FjdGlvbhIVChFERVBUX0lOVklURVNfTElTVBAAEhUKEURFUFRfSU5WSV'
    'RFU19NQVJLEAESGAoUREVQVF9JTlZJVEVTX0FQT0xPR1kQAg==');

@$core.Deprecated('Use deptMinutesActionDescriptor instead')
const DeptMinutesAction$json = {
  '1': 'DeptMinutesAction',
  '2': [
    {'1': 'DEPT_MINUTES_LIST', '2': 0},
    {'1': 'DEPT_MINUTES_DRAFTS', '2': 1},
    {'1': 'DEPT_MINUTES_SAVE', '2': 2},
    {'1': 'DEPT_MINUTES_PUBLISH', '2': 3},
    {'1': 'DEPT_MINUTES_DISCARD', '2': 4},
    {'1': 'DEPT_MINUTES_WRITE', '2': 5},
  ],
};

/// Descriptor for `DeptMinutesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deptMinutesActionDescriptor = $convert.base64Decode(
    'ChFEZXB0TWludXRlc0FjdGlvbhIVChFERVBUX01JTlVURVNfTElTVBAAEhcKE0RFUFRfTUlOVV'
    'RFU19EUkFGVFMQARIVChFERVBUX01JTlVURVNfU0FWRRACEhgKFERFUFRfTUlOVVRFU19QVUJM'
    'SVNIEAMSGAoUREVQVF9NSU5VVEVTX0RJU0NBUkQQBBIWChJERVBUX01JTlVURVNfV1JJVEUQBQ'
    '==');

@$core.Deprecated('Use deptTasksActionDescriptor instead')
const DeptTasksAction$json = {
  '1': 'DeptTasksAction',
  '2': [
    {'1': 'DEPT_TASKS_LIST', '2': 0},
    {'1': 'DEPT_TASKS_DRAFTS', '2': 1},
    {'1': 'DEPT_TASKS_DONE', '2': 2},
  ],
};

/// Descriptor for `DeptTasksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deptTasksActionDescriptor = $convert.base64Decode(
    'Cg9EZXB0VGFza3NBY3Rpb24SEwoPREVQVF9UQVNLU19MSVNUEAASFQoRREVQVF9UQVNLU19EUk'
    'FGVFMQARITCg9ERVBUX1RBU0tTX0RPTkUQAg==');

@$core.Deprecated('Use deptRecordsActionDescriptor instead')
const DeptRecordsAction$json = {
  '1': 'DeptRecordsAction',
  '2': [
    {'1': 'DEPT_RECORDS_LIST', '2': 0},
    {'1': 'DEPT_RECORDS_ALL', '2': 1},
    {'1': 'DEPT_RECORDS_ADD', '2': 2},
    {'1': 'DEPT_RECORDS_EDIT', '2': 3},
    {'1': 'DEPT_RECORDS_REMOVE', '2': 4},
  ],
};

/// Descriptor for `DeptRecordsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deptRecordsActionDescriptor = $convert.base64Decode(
    'ChFEZXB0UmVjb3Jkc0FjdGlvbhIVChFERVBUX1JFQ09SRFNfTElTVBAAEhQKEERFUFRfUkVDT1'
    'JEU19BTEwQARIUChBERVBUX1JFQ09SRFNfQUREEAISFQoRREVQVF9SRUNPUkRTX0VESVQQAxIX'
    'ChNERVBUX1JFQ09SRFNfUkVNT1ZFEAQ=');

@$core.Deprecated('Use deptEntriesActionDescriptor instead')
const DeptEntriesAction$json = {
  '1': 'DeptEntriesAction',
  '2': [
    {'1': 'DEPT_ENTRIES_LIST', '2': 0},
    {'1': 'DEPT_ENTRIES_DRAFTS', '2': 1},
  ],
};

/// Descriptor for `DeptEntriesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List deptEntriesActionDescriptor = $convert.base64Decode(
    'ChFEZXB0RW50cmllc0FjdGlvbhIVChFERVBUX0VOVFJJRVNfTElTVBAAEhcKE0RFUFRfRU5UUk'
    'lFU19EUkFGVFMQAQ==');

@$core.Deprecated('Use accountsActionDescriptor instead')
const AccountsAction$json = {
  '1': 'AccountsAction',
  '2': [
    {'1': 'ACCOUNTS_LIST', '2': 0},
    {'1': 'ACCOUNTS_VIEW', '2': 1},
    {'1': 'ACCOUNTS_ADD', '2': 2},
    {'1': 'ACCOUNTS_EDIT', '2': 3},
    {'1': 'ACCOUNTS_CLOSE', '2': 4},
    {'1': 'ACCOUNTS_REOPEN', '2': 5},
  ],
};

/// Descriptor for `AccountsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List accountsActionDescriptor = $convert.base64Decode(
    'Cg5BY2NvdW50c0FjdGlvbhIRCg1BQ0NPVU5UU19MSVNUEAASEQoNQUNDT1VOVFNfVklFVxABEh'
    'AKDEFDQ09VTlRTX0FERBACEhEKDUFDQ09VTlRTX0VESVQQAxISCg5BQ0NPVU5UU19DTE9TRRAE'
    'EhMKD0FDQ09VTlRTX1JFT1BFThAF');

@$core.Deprecated('Use journalsActionDescriptor instead')
const JournalsAction$json = {
  '1': 'JournalsAction',
  '2': [
    {'1': 'JOURNALS_VIEW', '2': 0},
    {'1': 'JOURNALS_MANUAL', '2': 1},
    {'1': 'JOURNALS_APPROVE', '2': 2},
    {'1': 'JOURNALS_REFUSE', '2': 3},
    {'1': 'JOURNALS_REVERSE', '2': 4},
    {'1': 'JOURNALS_OPENING', '2': 5},
  ],
};

/// Descriptor for `JournalsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List journalsActionDescriptor = $convert.base64Decode(
    'Cg5Kb3VybmFsc0FjdGlvbhIRCg1KT1VSTkFMU19WSUVXEAASEwoPSk9VUk5BTFNfTUFOVUFMEA'
    'ESFAoQSk9VUk5BTFNfQVBQUk9WRRACEhMKD0pPVVJOQUxTX1JFRlVTRRADEhQKEEpPVVJOQUxT'
    'X1JFVkVSU0UQBBIUChBKT1VSTkFMU19PUEVOSU5HEAU=');

@$core.Deprecated('Use mappingActionDescriptor instead')
const MappingAction$json = {
  '1': 'MappingAction',
  '2': [
    {'1': 'MAPPING_LIST', '2': 0},
    {'1': 'MAPPING_SET', '2': 1},
    {'1': 'MAPPING_CLEAR', '2': 2},
  ],
};

/// Descriptor for `MappingAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List mappingActionDescriptor = $convert.base64Decode(
    'Cg1NYXBwaW5nQWN0aW9uEhAKDE1BUFBJTkdfTElTVBAAEg8KC01BUFBJTkdfU0VUEAESEQoNTU'
    'FQUElOR19DTEVBUhAC');

@$core.Deprecated('Use countersActionDescriptor instead')
const CountersAction$json = {
  '1': 'CountersAction',
  '2': [
    {'1': 'COUNTERS_LIST', '2': 0},
    {'1': 'COUNTERS_SET', '2': 1},
  ],
};

/// Descriptor for `CountersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List countersActionDescriptor = $convert.base64Decode(
    'Cg5Db3VudGVyc0FjdGlvbhIRCg1DT1VOVEVSU19MSVNUEAASEAoMQ09VTlRFUlNfU0VUEAE=');

@$core.Deprecated('Use finrulesActionDescriptor instead')
const FinrulesAction$json = {
  '1': 'FinrulesAction',
  '2': [
    {'1': 'FINRULES_VIEW', '2': 0},
    {'1': 'FINRULES_SET', '2': 1},
  ],
};

/// Descriptor for `FinrulesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List finrulesActionDescriptor = $convert.base64Decode(
    'Cg5GaW5ydWxlc0FjdGlvbhIRCg1GSU5SVUxFU19WSUVXEAASEAoMRklOUlVMRVNfU0VUEAE=');

@$core.Deprecated('Use finLimitsActionDescriptor instead')
const FinLimitsAction$json = {
  '1': 'FinLimitsAction',
  '2': [
    {'1': 'FIN_LIMITS_LIST', '2': 0},
    {'1': 'FIN_LIMITS_SET', '2': 1},
    {'1': 'FIN_LIMITS_CLEAR', '2': 2},
  ],
};

/// Descriptor for `FinLimitsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List finLimitsActionDescriptor = $convert.base64Decode(
    'Cg9GaW5MaW1pdHNBY3Rpb24SEwoPRklOX0xJTUlUU19MSVNUEAASEgoORklOX0xJTUlUU19TRV'
    'QQARIUChBGSU5fTElNSVRTX0NMRUFSEAI=');

@$core.Deprecated('Use bankacctsActionDescriptor instead')
const BankacctsAction$json = {
  '1': 'BankacctsAction',
  '2': [
    {'1': 'BANKACCTS_LIST', '2': 0},
    {'1': 'BANKACCTS_VIEW', '2': 1},
    {'1': 'BANKACCTS_ADD', '2': 2},
    {'1': 'BANKACCTS_EDIT', '2': 3},
    {'1': 'BANKACCTS_CLOSE', '2': 4},
    {'1': 'BANKACCTS_REOPEN', '2': 5},
  ],
};

/// Descriptor for `BankacctsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List bankacctsActionDescriptor = $convert.base64Decode(
    'Cg9CYW5rYWNjdHNBY3Rpb24SEgoOQkFOS0FDQ1RTX0xJU1QQABISCg5CQU5LQUNDVFNfVklFVx'
    'ABEhEKDUJBTktBQ0NUU19BREQQAhISCg5CQU5LQUNDVFNfRURJVBADEhMKD0JBTktBQ0NUU19D'
    'TE9TRRAEEhQKEEJBTktBQ0NUU19SRU9QRU4QBQ==');

@$core.Deprecated('Use movesActionDescriptor instead')
const MovesAction$json = {
  '1': 'MovesAction',
  '2': [
    {'1': 'MOVES_LIST', '2': 0},
    {'1': 'MOVES_VIEW', '2': 1},
    {'1': 'MOVES_POST', '2': 2},
    {'1': 'MOVES_REVERSE', '2': 3},
  ],
};

/// Descriptor for `MovesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List movesActionDescriptor = $convert.base64Decode(
    'CgtNb3Zlc0FjdGlvbhIOCgpNT1ZFU19MSVNUEAASDgoKTU9WRVNfVklFVxABEg4KCk1PVkVTX1'
    'BPU1QQAhIRCg1NT1ZFU19SRVZFUlNFEAM=');

@$core.Deprecated('Use reconsActionDescriptor instead')
const ReconsAction$json = {
  '1': 'ReconsAction',
  '2': [
    {'1': 'RECONS_LIST', '2': 0},
    {'1': 'RECONS_VIEW', '2': 1},
    {'1': 'RECONS_START', '2': 2},
    {'1': 'RECONS_IMPORT', '2': 3},
    {'1': 'RECONS_FINISH', '2': 4},
    {'1': 'RECONS_DISCARD', '2': 5},
  ],
};

/// Descriptor for `ReconsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List reconsActionDescriptor = $convert.base64Decode(
    'CgxSZWNvbnNBY3Rpb24SDwoLUkVDT05TX0xJU1QQABIPCgtSRUNPTlNfVklFVxABEhAKDFJFQ0'
    '9OU19TVEFSVBACEhEKDVJFQ09OU19JTVBPUlQQAxIRCg1SRUNPTlNfRklOSVNIEAQSEgoOUkVD'
    'T05TX0RJU0NBUkQQBQ==');

@$core.Deprecated('Use reconLinesActionDescriptor instead')
const ReconLinesAction$json = {
  '1': 'ReconLinesAction',
  '2': [
    {'1': 'RECON_LINES_LIST', '2': 0},
    {'1': 'RECON_LINES_TICK', '2': 1},
    {'1': 'RECON_LINES_UNTICK', '2': 2},
    {'1': 'RECON_LINES_CHARGE', '2': 3},
    {'1': 'RECON_LINES_REMOVE', '2': 4},
  ],
};

/// Descriptor for `ReconLinesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List reconLinesActionDescriptor = $convert.base64Decode(
    'ChBSZWNvbkxpbmVzQWN0aW9uEhQKEFJFQ09OX0xJTkVTX0xJU1QQABIUChBSRUNPTl9MSU5FU1'
    '9USUNLEAESFgoSUkVDT05fTElORVNfVU5USUNLEAISFgoSUkVDT05fTElORVNfQ0hBUkdFEAMS'
    'FgoSUkVDT05fTElORVNfUkVNT1ZFEAQ=');

@$core.Deprecated('Use asksActionDescriptor instead')
const AsksAction$json = {
  '1': 'AsksAction',
  '2': [
    {'1': 'ASKS_LIST', '2': 0},
    {'1': 'ASKS_VIEW', '2': 1},
    {'1': 'ASKS_ASK', '2': 2},
    {'1': 'ASKS_APPROVE', '2': 3},
    {'1': 'ASKS_REFUSE', '2': 4},
    {'1': 'ASKS_WITHDRAW', '2': 5},
  ],
};

/// Descriptor for `AsksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List asksActionDescriptor = $convert.base64Decode(
    'CgpBc2tzQWN0aW9uEg0KCUFTS1NfTElTVBAAEg0KCUFTS1NfVklFVxABEgwKCEFTS1NfQVNLEA'
    'ISEAoMQVNLU19BUFBST1ZFEAMSDwoLQVNLU19SRUZVU0UQBBIRCg1BU0tTX1dJVEhEUkFXEAU=');

@$core.Deprecated('Use repeatsActionDescriptor instead')
const RepeatsAction$json = {
  '1': 'RepeatsAction',
  '2': [
    {'1': 'REPEATS_LIST', '2': 0},
    {'1': 'REPEATS_ADD', '2': 1},
    {'1': 'REPEATS_EDIT', '2': 2},
    {'1': 'REPEATS_STOP', '2': 3},
    {'1': 'REPEATS_START', '2': 4},
    {'1': 'REPEATS_POST', '2': 5},
  ],
};

/// Descriptor for `RepeatsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List repeatsActionDescriptor = $convert.base64Decode(
    'Cg1SZXBlYXRzQWN0aW9uEhAKDFJFUEVBVFNfTElTVBAAEg8KC1JFUEVBVFNfQUREEAESEAoMUk'
    'VQRUFUU19FRElUEAISEAoMUkVQRUFUU19TVE9QEAMSEQoNUkVQRUFUU19TVEFSVBAEEhAKDFJF'
    'UEVBVFNfUE9TVBAF');

@$core.Deprecated('Use budgetsActionDescriptor instead')
const BudgetsAction$json = {
  '1': 'BudgetsAction',
  '2': [
    {'1': 'BUDGETS_LIST', '2': 0},
    {'1': 'BUDGETS_VIEW', '2': 1},
    {'1': 'BUDGETS_CREATE', '2': 2},
    {'1': 'BUDGETS_EDIT', '2': 3},
    {'1': 'BUDGETS_SUBMIT', '2': 4},
    {'1': 'BUDGETS_WITHDRAW', '2': 5},
    {'1': 'BUDGETS_APPROVE', '2': 6},
    {'1': 'BUDGETS_DISCARD', '2': 7},
    {'1': 'BUDGETS_COPY', '2': 8},
  ],
};

/// Descriptor for `BudgetsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List budgetsActionDescriptor = $convert.base64Decode(
    'Cg1CdWRnZXRzQWN0aW9uEhAKDEJVREdFVFNfTElTVBAAEhAKDEJVREdFVFNfVklFVxABEhIKDk'
    'JVREdFVFNfQ1JFQVRFEAISEAoMQlVER0VUU19FRElUEAMSEgoOQlVER0VUU19TVUJNSVQQBBIU'
    'ChBCVURHRVRTX1dJVEhEUkFXEAUSEwoPQlVER0VUU19BUFBST1ZFEAYSEwoPQlVER0VUU19ESV'
    'NDQVJEEAcSEAoMQlVER0VUU19DT1BZEAg=');

@$core.Deprecated('Use budgetLinesActionDescriptor instead')
const BudgetLinesAction$json = {
  '1': 'BudgetLinesAction',
  '2': [
    {'1': 'BUDGET_LINES_LIST', '2': 0},
    {'1': 'BUDGET_LINES_SET', '2': 1},
    {'1': 'BUDGET_LINES_REMOVE', '2': 2},
    {'1': 'BUDGET_LINES_AMEND', '2': 3},
  ],
};

/// Descriptor for `BudgetLinesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List budgetLinesActionDescriptor = $convert.base64Decode(
    'ChFCdWRnZXRMaW5lc0FjdGlvbhIVChFCVURHRVRfTElORVNfTElTVBAAEhQKEEJVREdFVF9MSU'
    '5FU19TRVQQARIXChNCVURHRVRfTElORVNfUkVNT1ZFEAISFgoSQlVER0VUX0xJTkVTX0FNRU5E'
    'EAM=');

@$core.Deprecated('Use suppliersActionDescriptor instead')
const SuppliersAction$json = {
  '1': 'SuppliersAction',
  '2': [
    {'1': 'SUPPLIERS_LIST', '2': 0},
    {'1': 'SUPPLIERS_VIEW', '2': 1},
    {'1': 'SUPPLIERS_ADD', '2': 2},
    {'1': 'SUPPLIERS_EDIT', '2': 3},
    {'1': 'SUPPLIERS_CLOSE', '2': 4},
    {'1': 'SUPPLIERS_REOPEN', '2': 5},
  ],
};

/// Descriptor for `SuppliersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List suppliersActionDescriptor = $convert.base64Decode(
    'Cg9TdXBwbGllcnNBY3Rpb24SEgoOU1VQUExJRVJTX0xJU1QQABISCg5TVVBQTElFUlNfVklFVx'
    'ABEhEKDVNVUFBMSUVSU19BREQQAhISCg5TVVBQTElFUlNfRURJVBADEhMKD1NVUFBMSUVSU19D'
    'TE9TRRAEEhQKEFNVUFBMSUVSU19SRU9QRU4QBQ==');

@$core.Deprecated('Use quotesActionDescriptor instead')
const QuotesAction$json = {
  '1': 'QuotesAction',
  '2': [
    {'1': 'QUOTES_LIST', '2': 0},
    {'1': 'QUOTES_VIEW', '2': 1},
    {'1': 'QUOTES_ASK', '2': 2},
    {'1': 'QUOTES_RECEIVE', '2': 3},
    {'1': 'QUOTES_CHOOSE', '2': 4},
    {'1': 'QUOTES_REMOVE', '2': 5},
  ],
};

/// Descriptor for `QuotesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List quotesActionDescriptor = $convert.base64Decode(
    'CgxRdW90ZXNBY3Rpb24SDwoLUVVPVEVTX0xJU1QQABIPCgtRVU9URVNfVklFVxABEg4KClFVT1'
    'RFU19BU0sQAhISCg5RVU9URVNfUkVDRUlWRRADEhEKDVFVT1RFU19DSE9PU0UQBBIRCg1RVU9U'
    'RVNfUkVNT1ZFEAU=');

@$core.Deprecated('Use ordersActionDescriptor instead')
const OrdersAction$json = {
  '1': 'OrdersAction',
  '2': [
    {'1': 'ORDERS_LIST', '2': 0},
    {'1': 'ORDERS_VIEW', '2': 1},
    {'1': 'ORDERS_ISSUE', '2': 2},
    {'1': 'ORDERS_SEND', '2': 3},
    {'1': 'ORDERS_CANCEL', '2': 4},
  ],
};

/// Descriptor for `OrdersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List ordersActionDescriptor = $convert.base64Decode(
    'CgxPcmRlcnNBY3Rpb24SDwoLT1JERVJTX0xJU1QQABIPCgtPUkRFUlNfVklFVxABEhAKDE9SRE'
    'VSU19JU1NVRRACEg8KC09SREVSU19TRU5EEAMSEQoNT1JERVJTX0NBTkNFTBAE');

@$core.Deprecated('Use sinvoicesActionDescriptor instead')
const SinvoicesAction$json = {
  '1': 'SinvoicesAction',
  '2': [
    {'1': 'SINVOICES_LIST', '2': 0},
    {'1': 'SINVOICES_VIEW', '2': 1},
    {'1': 'SINVOICES_ENTER', '2': 2},
    {'1': 'SINVOICES_APPROVE', '2': 3},
    {'1': 'SINVOICES_REFUSE', '2': 4},
    {'1': 'SINVOICES_REVERSE', '2': 5},
  ],
};

/// Descriptor for `SinvoicesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List sinvoicesActionDescriptor = $convert.base64Decode(
    'Cg9TaW52b2ljZXNBY3Rpb24SEgoOU0lOVk9JQ0VTX0xJU1QQABISCg5TSU5WT0lDRVNfVklFVx'
    'ABEhMKD1NJTlZPSUNFU19FTlRFUhACEhUKEVNJTlZPSUNFU19BUFBST1ZFEAMSFAoQU0lOVk9J'
    'Q0VTX1JFRlVTRRAEEhUKEVNJTlZPSUNFU19SRVZFUlNFEAU=');

@$core.Deprecated('Use spaysActionDescriptor instead')
const SpaysAction$json = {
  '1': 'SpaysAction',
  '2': [
    {'1': 'SPAYS_LIST', '2': 0},
    {'1': 'SPAYS_VIEW', '2': 1},
    {'1': 'SPAYS_PAY', '2': 2},
    {'1': 'SPAYS_REVERSE', '2': 3},
  ],
};

/// Descriptor for `SpaysAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List spaysActionDescriptor = $convert.base64Decode(
    'CgtTcGF5c0FjdGlvbhIOCgpTUEFZU19MSVNUEAASDgoKU1BBWVNfVklFVxABEg0KCVNQQVlTX1'
    'BBWRACEhEKDVNQQVlTX1JFVkVSU0UQAw==');

@$core.Deprecated('Use statRatesActionDescriptor instead')
const StatRatesAction$json = {
  '1': 'StatRatesAction',
  '2': [
    {'1': 'STAT_RATES_LIST', '2': 0},
    {'1': 'STAT_RATES_ADD', '2': 1},
    {'1': 'STAT_RATES_KENYA', '2': 2},
  ],
};

/// Descriptor for `StatRatesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List statRatesActionDescriptor = $convert.base64Decode(
    'Cg9TdGF0UmF0ZXNBY3Rpb24SEwoPU1RBVF9SQVRFU19MSVNUEAASEgoOU1RBVF9SQVRFU19BRE'
    'QQARIUChBTVEFUX1JBVEVTX0tFTllBEAI=');

@$core.Deprecated('Use slipStatActionDescriptor instead')
const SlipStatAction$json = {
  '1': 'SlipStatAction',
  '2': [
    {'1': 'SLIP_STAT_LIST', '2': 0},
  ],
};

/// Descriptor for `SlipStatAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List slipStatActionDescriptor =
    $convert.base64Decode('Cg5TbGlwU3RhdEFjdGlvbhISCg5TTElQX1NUQVRfTElTVBAA');

@$core.Deprecated('Use remitsActionDescriptor instead')
const RemitsAction$json = {
  '1': 'RemitsAction',
  '2': [
    {'1': 'REMITS_LIST', '2': 0},
    {'1': 'REMITS_VIEW', '2': 1},
    {'1': 'REMITS_PAY', '2': 2},
    {'1': 'REMITS_REVERSE', '2': 3},
  ],
};

/// Descriptor for `RemitsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List remitsActionDescriptor = $convert.base64Decode(
    'CgxSZW1pdHNBY3Rpb24SDwoLUkVNSVRTX0xJU1QQABIPCgtSRU1JVFNfVklFVxABEg4KClJFTU'
    'lUU19QQVkQAhISCg5SRU1JVFNfUkVWRVJTRRAD');

@$core.Deprecated('Use sponsorsActionDescriptor instead')
const SponsorsAction$json = {
  '1': 'SponsorsAction',
  '2': [
    {'1': 'SPONSORS_LIST', '2': 0},
    {'1': 'SPONSORS_VIEW', '2': 1},
    {'1': 'SPONSORS_ADD', '2': 2},
    {'1': 'SPONSORS_EDIT', '2': 3},
    {'1': 'SPONSORS_CLOSE', '2': 4},
    {'1': 'SPONSORS_REOPEN', '2': 5},
  ],
};

/// Descriptor for `SponsorsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List sponsorsActionDescriptor = $convert.base64Decode(
    'Cg5TcG9uc29yc0FjdGlvbhIRCg1TUE9OU09SU19MSVNUEAASEQoNU1BPTlNPUlNfVklFVxABEh'
    'AKDFNQT05TT1JTX0FERBACEhEKDVNQT05TT1JTX0VESVQQAxISCg5TUE9OU09SU19DTE9TRRAE'
    'EhMKD1NQT05TT1JTX1JFT1BFThAF');

@$core.Deprecated('Use unmatchedActionDescriptor instead')
const UnmatchedAction$json = {
  '1': 'UnmatchedAction',
  '2': [
    {'1': 'UNMATCHED_LIST', '2': 0},
    {'1': 'UNMATCHED_VIEW', '2': 1},
    {'1': 'UNMATCHED_ADD', '2': 2},
    {'1': 'UNMATCHED_GIVE', '2': 3},
    {'1': 'UNMATCHED_RETURN', '2': 4},
  ],
};

/// Descriptor for `UnmatchedAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List unmatchedActionDescriptor = $convert.base64Decode(
    'Cg9Vbm1hdGNoZWRBY3Rpb24SEgoOVU5NQVRDSEVEX0xJU1QQABISCg5VTk1BVENIRURfVklFVx'
    'ABEhEKDVVOTUFUQ0hFRF9BREQQAhISCg5VTk1BVENIRURfR0lWRRADEhQKEFVOTUFUQ0hFRF9S'
    'RVRVUk4QBA==');

@$core.Deprecated('Use refundsActionDescriptor instead')
const RefundsAction$json = {
  '1': 'RefundsAction',
  '2': [
    {'1': 'REFUNDS_LIST', '2': 0},
    {'1': 'REFUNDS_VIEW', '2': 1},
    {'1': 'REFUNDS_ASK', '2': 2},
    {'1': 'REFUNDS_APPROVE', '2': 3},
    {'1': 'REFUNDS_REFUSE', '2': 4},
    {'1': 'REFUNDS_PAY', '2': 5},
  ],
};

/// Descriptor for `RefundsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List refundsActionDescriptor = $convert.base64Decode(
    'Cg1SZWZ1bmRzQWN0aW9uEhAKDFJFRlVORFNfTElTVBAAEhAKDFJFRlVORFNfVklFVxABEg8KC1'
    'JFRlVORFNfQVNLEAISEwoPUkVGVU5EU19BUFBST1ZFEAMSEgoOUkVGVU5EU19SRUZVU0UQBBIP'
    'CgtSRUZVTkRTX1BBWRAF');

@$core.Deprecated('Use printlogActionDescriptor instead')
const PrintlogAction$json = {
  '1': 'PrintlogAction',
  '2': [
    {'1': 'PRINTLOG_LIST', '2': 0},
  ],
};

/// Descriptor for `PrintlogAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List printlogActionDescriptor =
    $convert.base64Decode('Cg5QcmludGxvZ0FjdGlvbhIRCg1QUklOVExPR19MSVNUEAA=');

@$core.Deprecated('Use fyearsActionDescriptor instead')
const FyearsAction$json = {
  '1': 'FyearsAction',
  '2': [
    {'1': 'FYEARS_LIST', '2': 0},
    {'1': 'FYEARS_ADD', '2': 1},
    {'1': 'FYEARS_CLOSE', '2': 2},
    {'1': 'FYEARS_REOPEN', '2': 3},
  ],
};

/// Descriptor for `FyearsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List fyearsActionDescriptor = $convert.base64Decode(
    'CgxGeWVhcnNBY3Rpb24SDwoLRllFQVJTX0xJU1QQABIOCgpGWUVBUlNfQUREEAESEAoMRllFQV'
    'JTX0NMT1NFEAISEQoNRllFQVJTX1JFT1BFThAD');

@$core.Deprecated('Use numbersActionDescriptor instead')
const NumbersAction$json = {
  '1': 'NumbersAction',
  '2': [
    {'1': 'NUMBERS_LIST', '2': 0},
  ],
};

/// Descriptor for `NumbersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List numbersActionDescriptor =
    $convert.base64Decode('Cg1OdW1iZXJzQWN0aW9uEhAKDE5VTUJFUlNfTElTVBAA');

@$core.Deprecated('Use sponsorPaysActionDescriptor instead')
const SponsorPaysAction$json = {
  '1': 'SponsorPaysAction',
  '2': [
    {'1': 'SPONSOR_PAYS_LIST', '2': 0},
    {'1': 'SPONSOR_PAYS_SPLIT', '2': 1},
  ],
};

/// Descriptor for `SponsorPaysAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List sponsorPaysActionDescriptor = $convert.base64Decode(
    'ChFTcG9uc29yUGF5c0FjdGlvbhIVChFTUE9OU09SX1BBWVNfTElTVBAAEhYKElNQT05TT1JfUE'
    'FZU19TUExJVBAB');

@$core.Deprecated('Use statementLogActionDescriptor instead')
const StatementLogAction$json = {
  '1': 'StatementLogAction',
  '2': [
    {'1': 'STATEMENT_LOG_LIST', '2': 0},
  ],
};

/// Descriptor for `StatementLogAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List statementLogActionDescriptor =
    $convert.base64Decode(
        'ChJTdGF0ZW1lbnRMb2dBY3Rpb24SFgoSU1RBVEVNRU5UX0xPR19MSVNUEAA=');

@$core.Deprecated('Use ledgerActionDescriptor instead')
const LedgerAction$json = {
  '1': 'LedgerAction',
  '2': [
    {'1': 'LEDGER_VIEW', '2': 0},
    {'1': 'LEDGER_REPORTS', '2': 1},
    {'1': 'LEDGER_DASHBOARD', '2': 2},
  ],
};

/// Descriptor for `LedgerAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List ledgerActionDescriptor = $convert.base64Decode(
    'CgxMZWRnZXJBY3Rpb24SDwoLTEVER0VSX1ZJRVcQABISCg5MRURHRVJfUkVQT1JUUxABEhQKEE'
    'xFREdFUl9EQVNIQk9BUkQQAg==');

@$core.Deprecated('Use examWorkActionDescriptor instead')
const ExamWorkAction$json = {
  '1': 'ExamWorkAction',
  '2': [
    {'1': 'EXAM_WORK_START', '2': 0},
    {'1': 'EXAM_WORK_SAVE', '2': 1},
    {'1': 'EXAM_WORK_SWITCH', '2': 2},
    {'1': 'EXAM_WORK_PAPERS', '2': 3},
    {'1': 'EXAM_WORK_ENTER', '2': 4},
    {'1': 'EXAM_WORK_TIMETABLE', '2': 5},
    {'1': 'EXAM_WORK_MOVE', '2': 6},
    {'1': 'EXAM_WORK_INVIGILATE', '2': 7},
    {'1': 'EXAM_WORK_SWAP', '2': 8},
    {'1': 'EXAM_WORK_PUBLISH', '2': 9},
    {'1': 'EXAM_WORK_UNPUBLISH', '2': 10},
    {'1': 'EXAM_WORK_ACCEPT', '2': 11},
    {'1': 'EXAM_WORK_COMPOSE', '2': 12},
    {'1': 'EXAM_WORK_SOURCES', '2': 13},
    {'1': 'EXAM_WORK_EXTRA', '2': 14},
    {'1': 'EXAM_WORK_MARK', '2': 15},
    {'1': 'EXAM_WORK_REWORK', '2': 16},
    {'1': 'EXAM_WORK_MAXMARK', '2': 17},
    {'1': 'EXAM_WORK_FILL', '2': 18},
    {'1': 'EXAM_WORK_CLEAR', '2': 19},
  ],
};

/// Descriptor for `ExamWorkAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examWorkActionDescriptor = $convert.base64Decode(
    'Cg5FeGFtV29ya0FjdGlvbhITCg9FWEFNX1dPUktfU1RBUlQQABISCg5FWEFNX1dPUktfU0FWRR'
    'ABEhQKEEVYQU1fV09SS19TV0lUQ0gQAhIUChBFWEFNX1dPUktfUEFQRVJTEAMSEwoPRVhBTV9X'
    'T1JLX0VOVEVSEAQSFwoTRVhBTV9XT1JLX1RJTUVUQUJMRRAFEhIKDkVYQU1fV09SS19NT1ZFEA'
    'YSGAoURVhBTV9XT1JLX0lOVklHSUxBVEUQBxISCg5FWEFNX1dPUktfU1dBUBAIEhUKEUVYQU1f'
    'V09SS19QVUJMSVNIEAkSFwoTRVhBTV9XT1JLX1VOUFVCTElTSBAKEhQKEEVYQU1fV09SS19BQ0'
    'NFUFQQCxIVChFFWEFNX1dPUktfQ09NUE9TRRAMEhUKEUVYQU1fV09SS19TT1VSQ0VTEA0SEwoP'
    'RVhBTV9XT1JLX0VYVFJBEA4SEgoORVhBTV9XT1JLX01BUksQDxIUChBFWEFNX1dPUktfUkVXT1'
    'JLEBASFQoRRVhBTV9XT1JLX01BWE1BUksQERISCg5FWEFNX1dPUktfRklMTBASEhMKD0VYQU1f'
    'V09SS19DTEVBUhAT');

@$core.Deprecated('Use examSetupsActionDescriptor instead')
const ExamSetupsAction$json = {
  '1': 'ExamSetupsAction',
  '2': [
    {'1': 'EXAM_SETUPS_LIST', '2': 0},
    {'1': 'EXAM_SETUPS_VIEW', '2': 1},
  ],
};

/// Descriptor for `ExamSetupsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examSetupsActionDescriptor = $convert.base64Decode(
    'ChBFeGFtU2V0dXBzQWN0aW9uEhQKEEVYQU1fU0VUVVBTX0xJU1QQABIUChBFWEFNX1NFVFVQU1'
    '9WSUVXEAE=');

@$core.Deprecated('Use examEntriesActionDescriptor instead')
const ExamEntriesAction$json = {
  '1': 'ExamEntriesAction',
  '2': [
    {'1': 'EXAM_ENTRIES_VIEW', '2': 0},
  ],
};

/// Descriptor for `ExamEntriesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examEntriesActionDescriptor = $convert
    .base64Decode('ChFFeGFtRW50cmllc0FjdGlvbhIVChFFWEFNX0VOVFJJRVNfVklFVxAA');

@$core.Deprecated('Use examLogActionDescriptor instead')
const ExamLogAction$json = {
  '1': 'ExamLogAction',
  '2': [
    {'1': 'EXAM_LOG_VIEW', '2': 0},
  ],
};

/// Descriptor for `ExamLogAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examLogActionDescriptor =
    $convert.base64Decode('Cg1FeGFtTG9nQWN0aW9uEhEKDUVYQU1fTE9HX1ZJRVcQAA==');

@$core.Deprecated('Use examSittingsActionDescriptor instead')
const ExamSittingsAction$json = {
  '1': 'ExamSittingsAction',
  '2': [
    {'1': 'EXAM_SITTINGS_LIST', '2': 0},
    {'1': 'EXAM_SITTINGS_VIEW', '2': 1},
  ],
};

/// Descriptor for `ExamSittingsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examSittingsActionDescriptor = $convert.base64Decode(
    'ChJFeGFtU2l0dGluZ3NBY3Rpb24SFgoSRVhBTV9TSVRUSU5HU19MSVNUEAASFgoSRVhBTV9TSV'
    'RUSU5HU19WSUVXEAE=');

@$core.Deprecated('Use examDutiesActionDescriptor instead')
const ExamDutiesAction$json = {
  '1': 'ExamDutiesAction',
  '2': [
    {'1': 'EXAM_DUTIES_LIST', '2': 0},
    {'1': 'EXAM_DUTIES_MINE', '2': 1},
    {'1': 'EXAM_DUTIES_VIEW', '2': 2},
  ],
};

/// Descriptor for `ExamDutiesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examDutiesActionDescriptor = $convert.base64Decode(
    'ChBFeGFtRHV0aWVzQWN0aW9uEhQKEEVYQU1fRFVUSUVTX0xJU1QQABIUChBFWEFNX0RVVElFU1'
    '9NSU5FEAESFAoQRVhBTV9EVVRJRVNfVklFVxAC');

@$core.Deprecated('Use examRulesActionDescriptor instead')
const ExamRulesAction$json = {
  '1': 'ExamRulesAction',
  '2': [
    {'1': 'EXAM_RULES_LIST', '2': 0},
    {'1': 'EXAM_RULES_VIEW', '2': 1},
  ],
};

/// Descriptor for `ExamRulesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examRulesActionDescriptor = $convert.base64Decode(
    'Cg9FeGFtUnVsZXNBY3Rpb24SEwoPRVhBTV9SVUxFU19MSVNUEAASEwoPRVhBTV9SVUxFU19WSU'
    'VXEAE=');

@$core.Deprecated('Use examSourcesActionDescriptor instead')
const ExamSourcesAction$json = {
  '1': 'ExamSourcesAction',
  '2': [
    {'1': 'EXAM_SOURCES_LIST', '2': 0},
    {'1': 'EXAM_SOURCES_VIEW', '2': 1},
  ],
};

/// Descriptor for `ExamSourcesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examSourcesActionDescriptor = $convert.base64Decode(
    'ChFFeGFtU291cmNlc0FjdGlvbhIVChFFWEFNX1NPVVJDRVNfTElTVBAAEhUKEUVYQU1fU09VUk'
    'NFU19WSUVXEAE=');

@$core.Deprecated('Use examTakersActionDescriptor instead')
const ExamTakersAction$json = {
  '1': 'ExamTakersAction',
  '2': [
    {'1': 'EXAM_TAKERS_LIST', '2': 0},
    {'1': 'EXAM_TAKERS_VIEW', '2': 1},
  ],
};

/// Descriptor for `ExamTakersAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examTakersActionDescriptor = $convert.base64Decode(
    'ChBFeGFtVGFrZXJzQWN0aW9uEhQKEEVYQU1fVEFLRVJTX0xJU1QQABIUChBFWEFNX1RBS0VSU1'
    '9WSUVXEAE=');

@$core.Deprecated('Use examMarksActionDescriptor instead')
const ExamMarksAction$json = {
  '1': 'ExamMarksAction',
  '2': [
    {'1': 'EXAM_MARKS_LIST', '2': 0},
    {'1': 'EXAM_MARKS_VIEW', '2': 1},
  ],
};

/// Descriptor for `ExamMarksAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examMarksActionDescriptor = $convert.base64Decode(
    'Cg9FeGFtTWFya3NBY3Rpb24SEwoPRVhBTV9NQVJLU19MSVNUEAASEwoPRVhBTV9NQVJLU19WSU'
    'VXEAE=');

@$core.Deprecated('Use examMarkLogActionDescriptor instead')
const ExamMarkLogAction$json = {
  '1': 'ExamMarkLogAction',
  '2': [
    {'1': 'EXAM_MARK_LOG_VIEW', '2': 0},
  ],
};

/// Descriptor for `ExamMarkLogAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examMarkLogActionDescriptor = $convert.base64Decode(
    'ChFFeGFtTWFya0xvZ0FjdGlvbhIWChJFWEFNX01BUktfTE9HX1ZJRVcQAA==');

@$core.Deprecated('Use yearsActionDescriptor instead')
const YearsAction$json = {
  '1': 'YearsAction',
  '2': [
    {'1': 'YEARS_LIST', '2': 0},
  ],
};

/// Descriptor for `YearsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List yearsActionDescriptor =
    $convert.base64Decode('CgtZZWFyc0FjdGlvbhIOCgpZRUFSU19MSVNUEAA=');

@$core.Deprecated('Use calendarActionDescriptor instead')
const CalendarAction$json = {
  '1': 'CalendarAction',
  '2': [
    {'1': 'CALENDAR_VIEW', '2': 0},
  ],
};

/// Descriptor for `CalendarAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List calendarActionDescriptor =
    $convert.base64Decode('Cg5DYWxlbmRhckFjdGlvbhIRCg1DQUxFTkRBUl9WSUVXEAA=');

@$core.Deprecated('Use termPlansActionDescriptor instead')
const TermPlansAction$json = {
  '1': 'TermPlansAction',
  '2': [
    {'1': 'TERM_PLANS_VIEW', '2': 0},
  ],
};

/// Descriptor for `TermPlansAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List termPlansActionDescriptor = $convert
    .base64Decode('Cg9UZXJtUGxhbnNBY3Rpb24SEwoPVEVSTV9QTEFOU19WSUVXEAA=');

@$core.Deprecated('Use promotionActionDescriptor instead')
const PromotionAction$json = {
  '1': 'PromotionAction',
  '2': [
    {'1': 'PROMOTION_VIEW', '2': 0},
  ],
};

/// Descriptor for `PromotionAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List promotionActionDescriptor = $convert
    .base64Decode('Cg9Qcm9tb3Rpb25BY3Rpb24SEgoOUFJPTU9USU9OX1ZJRVcQAA==');

@$core.Deprecated('Use promotionRulesActionDescriptor instead')
const PromotionRulesAction$json = {
  '1': 'PromotionRulesAction',
  '2': [
    {'1': 'PROMOTION_RULES_VIEW', '2': 0},
  ],
};

/// Descriptor for `PromotionRulesAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List promotionRulesActionDescriptor =
    $convert.base64Decode(
        'ChRQcm9tb3Rpb25SdWxlc0FjdGlvbhIYChRQUk9NT1RJT05fUlVMRVNfVklFVxAA');

@$core.Deprecated('Use promotionsActionDescriptor instead')
const PromotionsAction$json = {
  '1': 'PromotionsAction',
  '2': [
    {'1': 'PROMOTIONS_LIST', '2': 0},
  ],
};

/// Descriptor for `PromotionsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List promotionsActionDescriptor = $convert
    .base64Decode('ChBQcm9tb3Rpb25zQWN0aW9uEhMKD1BST01PVElPTlNfTElTVBAA');

@$core.Deprecated('Use promotionItemsActionDescriptor instead')
const PromotionItemsAction$json = {
  '1': 'PromotionItemsAction',
  '2': [
    {'1': 'PROMOTION_ITEMS_LIST', '2': 0},
  ],
};

/// Descriptor for `PromotionItemsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List promotionItemsActionDescriptor =
    $convert.base64Decode(
        'ChRQcm9tb3Rpb25JdGVtc0FjdGlvbhIYChRQUk9NT1RJT05fSVRFTVNfTElTVBAA');

@$core.Deprecated('Use schoolBandsActionDescriptor instead')
const SchoolBandsAction$json = {
  '1': 'SchoolBandsAction',
  '2': [
    {'1': 'SCHOOL_BANDS_LIST', '2': 0},
  ],
};

/// Descriptor for `SchoolBandsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List schoolBandsActionDescriptor = $convert
    .base64Decode('ChFTY2hvb2xCYW5kc0FjdGlvbhIVChFTQ0hPT0xfQkFORFNfTElTVBAA');

@$core.Deprecated('Use paperLogActionDescriptor instead')
const PaperLogAction$json = {
  '1': 'PaperLogAction',
  '2': [
    {'1': 'PAPER_LOG_LIST', '2': 0},
    {'1': 'PAPER_LOG_VIEW', '2': 1},
  ],
};

/// Descriptor for `PaperLogAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List paperLogActionDescriptor = $convert.base64Decode(
    'Cg5QYXBlckxvZ0FjdGlvbhISCg5QQVBFUl9MT0dfTElTVBAAEhIKDlBBUEVSX0xPR19WSUVXEA'
    'E=');

@$core.Deprecated('Use examFillsActionDescriptor instead')
const ExamFillsAction$json = {
  '1': 'ExamFillsAction',
  '2': [
    {'1': 'EXAM_FILLS_LIST', '2': 0},
  ],
};

/// Descriptor for `ExamFillsAction`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List examFillsActionDescriptor = $convert
    .base64Decode('Cg9FeGFtRmlsbHNBY3Rpb24SEwoPRVhBTV9GSUxMU19MSVNUEAA=');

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
    {
      '1': 'colour',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_email'},
    {'1': '_license'},
    {'1': '_issuer'},
    {'1': '_colour'},
  ],
};

/// Descriptor for `StaffAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffAddDescriptor = $convert.base64Decode(
    'CghTdGFmZkFkZBIUCgVwaG9uZRgBIAEoCVIFcGhvbmUSEgoEbmFtZRgCIAEoCVIEbmFtZRIZCg'
    'VlbWFpbBgDIAEoCUgAUgVlbWFpbIgBARIUCgV0aXRsZRgEIAEoCVIFdGl0bGUSGAoHdGVhY2hl'
    'chgFIAEoCFIHdGVhY2hlchIdCgdsaWNlbnNlGAYgASgJSAFSB2xpY2Vuc2WIAQESGwoGaXNzdW'
    'VyGAcgASgJSAJSBmlzc3VlcogBARIbCgZjb2xvdXIYCCABKBJIA1IGY29sb3VyiAEBQggKBl9l'
    'bWFpbEIKCghfbGljZW5zZUIJCgdfaXNzdWVyQgkKB19jb2xvdXI=');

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
    {
      '1': 'colour',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_email'},
    {'1': '_license'},
    {'1': '_issuer'},
    {'1': '_colour'},
  ],
};

/// Descriptor for `StaffImport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List staffImportDescriptor = $convert.base64Decode(
    'CgtTdGFmZkltcG9ydBI6CgRyb3dzGAEgAygLMiYuZWR1eGFsLnNjaG9vbC52MS5TdGFmZkltcG'
    '9ydC5Sb3dzSXRlbVIEcm93cxqEAgoIUm93c0l0ZW0SFAoFcGhvbmUYASABKAlSBXBob25lEhIK'
    'BG5hbWUYAiABKAlSBG5hbWUSGQoFZW1haWwYAyABKAlIAFIFZW1haWyIAQESFAoFdGl0bGUYBC'
    'ABKAlSBXRpdGxlEhgKB3RlYWNoZXIYBSABKAhSB3RlYWNoZXISHQoHbGljZW5zZRgGIAEoCUgB'
    'UgdsaWNlbnNliAEBEhsKBmlzc3VlchgHIAEoCUgCUgZpc3N1ZXKIAQESGwoGY29sb3VyGAggAS'
    'gSSANSBmNvbG91cogBAUIICgZfZW1haWxCCgoIX2xpY2Vuc2VCCQoHX2lzc3VlckIJCgdfY29s'
    'b3Vy');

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
    {
      '1': 'colour',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_license'},
    {'1': '_issuer'},
    {'1': '_title'},
    {'1': '_colour'},
  ],
};

/// Descriptor for `TeachersRegister`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List teachersRegisterDescriptor = $convert.base64Decode(
    'ChBUZWFjaGVyc1JlZ2lzdGVyEhIKBHVzZXIYASABKAxSBHVzZXISHQoHbGljZW5zZRgCIAEoCU'
    'gAUgdsaWNlbnNliAEBEhsKBmlzc3VlchgDIAEoCUgBUgZpc3N1ZXKIAQESGQoFdGl0bGUYBCAB'
    'KAlIAlIFdGl0bGWIAQESGwoGY29sb3VyGAUgASgSSANSBmNvbG91cogBAUIKCghfbGljZW5zZU'
    'IJCgdfaXNzdWVyQggKBl90aXRsZUIJCgdfY29sb3Vy');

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

@$core.Deprecated('Use teachersColourDescriptor instead')
const TeachersColour$json = {
  '1': 'TeachersColour',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {
      '1': 'colour',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_colour'},
  ],
};

/// Descriptor for `TeachersColour`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List teachersColourDescriptor = $convert.base64Decode(
    'Cg5UZWFjaGVyc0NvbG91chISCgR1c2VyGAEgASgMUgR1c2VyEhsKBmNvbG91chgCIAEoEkgAUg'
    'Zjb2xvdXKIAQFCCQoHX2NvbG91cg==');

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
    {'1': 'rank', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'rank', '17': true},
    {
      '1': 'demote',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'demote',
      '17': true
    },
  ],
  '8': [
    {'1': '_rank'},
    {'1': '_demote'},
  ],
};

/// Descriptor for `AssignmentsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assignmentsAddDescriptor = $convert.base64Decode(
    'Cg5Bc3NpZ25tZW50c0FkZBIUCgVzdGFmZhgBIAEoDFIFc3RhZmYSHgoKZGVwYXJ0bWVudBgCIA'
    'EoDFIKZGVwYXJ0bWVudBIXCgRyYW5rGAMgASgSSABSBHJhbmuIAQESGwoGZGVtb3RlGAQgASgS'
    'SAFSBmRlbW90ZYgBAUIHCgVfcmFua0IJCgdfZGVtb3Rl');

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

@$core.Deprecated('Use assignmentsRankDescriptor instead')
const AssignmentsRank$json = {
  '1': 'AssignmentsRank',
  '2': [
    {'1': 'staff', '3': 1, '4': 1, '5': 12, '10': 'staff'},
    {'1': 'department', '3': 2, '4': 1, '5': 12, '10': 'department'},
    {'1': 'rank', '3': 3, '4': 1, '5': 18, '10': 'rank'},
    {
      '1': 'demote',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'demote',
      '17': true
    },
  ],
  '8': [
    {'1': '_demote'},
  ],
};

/// Descriptor for `AssignmentsRank`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assignmentsRankDescriptor = $convert.base64Decode(
    'Cg9Bc3NpZ25tZW50c1JhbmsSFAoFc3RhZmYYASABKAxSBXN0YWZmEh4KCmRlcGFydG1lbnQYAi'
    'ABKAxSCmRlcGFydG1lbnQSEgoEcmFuaxgDIAEoElIEcmFuaxIbCgZkZW1vdGUYBCABKBJIAFIG'
    'ZGVtb3RliAEBQgkKB19kZW1vdGU=');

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
    {
      '1': 'lodging',
      '3': 9,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'lodging',
      '17': true
    },
  ],
  '8': [
    {'1': '_born'},
    {'1': '_stream'},
    {'1': '_phone'},
    {'1': '_identifier'},
    {'1': '_lodging'},
  ],
};

/// Descriptor for `StudentsAdmit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsAdmitDescriptor = $convert.base64Decode(
    'Cg1TdHVkZW50c0FkbWl0Eg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEhYKBm'
    '51bWJlchgDIAEoElIGbnVtYmVyEhYKBmdlbmRlchgEIAEoElIGZ2VuZGVyEhcKBGJvcm4YBSAB'
    'KBJIAFIEYm9ybogBARIbCgZzdHJlYW0YBiABKAxIAVIGc3RyZWFtiAEBEhkKBXBob25lGAcgAS'
    'gJSAJSBXBob25liAEBEiMKCmlkZW50aWZpZXIYCCABKAlIA1IKaWRlbnRpZmllcogBARIdCgds'
    'b2RnaW5nGAkgASgSSARSB2xvZGdpbmeIAQFCBwoFX2Jvcm5CCQoHX3N0cmVhbUIICgZfcGhvbm'
    'VCDQoLX2lkZW50aWZpZXJCCgoIX2xvZGdpbmc=');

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
    {
      '1': 'lodging',
      '3': 9,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'lodging',
      '17': true
    },
  ],
  '8': [
    {'1': '_born'},
    {'1': '_stream'},
    {'1': '_phone'},
    {'1': '_identifier'},
    {'1': '_lodging'},
  ],
};

/// Descriptor for `StudentsImport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsImportDescriptor = $convert.base64Decode(
    'Cg5TdHVkZW50c0ltcG9ydBI9CgRyb3dzGAEgAygLMikuZWR1eGFsLnNjaG9vbC52MS5TdHVkZW'
    '50c0ltcG9ydC5Sb3dzSXRlbVIEcm93cxqsAgoIUm93c0l0ZW0SDgoCaWQYASABKAxSAmlkEhIK'
    'BG5hbWUYAiABKAlSBG5hbWUSFgoGbnVtYmVyGAMgASgSUgZudW1iZXISFgoGZ2VuZGVyGAQgAS'
    'gSUgZnZW5kZXISFwoEYm9ybhgFIAEoEkgAUgRib3JuiAEBEhsKBnN0cmVhbRgGIAEoDEgBUgZz'
    'dHJlYW2IAQESGQoFcGhvbmUYByABKAlIAlIFcGhvbmWIAQESIwoKaWRlbnRpZmllchgIIAEoCU'
    'gDUgppZGVudGlmaWVyiAEBEh0KB2xvZGdpbmcYCSABKBJIBFIHbG9kZ2luZ4gBAUIHCgVfYm9y'
    'bkIJCgdfc3RyZWFtQggKBl9waG9uZUINCgtfaWRlbnRpZmllckIKCghfbG9kZ2luZw==');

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

@$core.Deprecated('Use studentsLodgingDescriptor instead')
const StudentsLodging$json = {
  '1': 'StudentsLodging',
  '2': [
    {
      '1': 'students',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.StudentsLodging.StudentsItem',
      '10': 'students'
    },
    {'1': 'lodging', '3': 2, '4': 1, '5': 18, '10': 'lodging'},
    {'1': 'free', '3': 3, '4': 1, '5': 8, '10': 'free'},
  ],
  '3': [StudentsLodging_StudentsItem$json],
};

@$core.Deprecated('Use studentsLodgingDescriptor instead')
const StudentsLodging_StudentsItem$json = {
  '1': 'StudentsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `StudentsLodging`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List studentsLodgingDescriptor = $convert.base64Decode(
    'Cg9TdHVkZW50c0xvZGdpbmcSSgoIc3R1ZGVudHMYASADKAsyLi5lZHV4YWwuc2Nob29sLnYxLl'
    'N0dWRlbnRzTG9kZ2luZy5TdHVkZW50c0l0ZW1SCHN0dWRlbnRzEhgKB2xvZGdpbmcYAiABKBJS'
    'B2xvZGdpbmcSEgoEZnJlZRgDIAEoCFIEZnJlZRoeCgxTdHVkZW50c0l0ZW0SDgoCaWQYASABKA'
    'xSAmlk');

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

@$core.Deprecated('Use placementsPrepareDescriptor instead')
const PlacementsPrepare$json = {
  '1': 'PlacementsPrepare',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'period', '3': 2, '4': 1, '5': 12, '10': 'period'},
  ],
};

/// Descriptor for `PlacementsPrepare`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsPrepareDescriptor = $convert.base64Decode(
    'ChFQbGFjZW1lbnRzUHJlcGFyZRISCgRraW5kGAEgASgSUgRraW5kEhYKBnBlcmlvZBgCIAEoDF'
    'IGcGVyaW9k');

@$core.Deprecated('Use placementsDecideDescriptor instead')
const PlacementsDecide$json = {
  '1': 'PlacementsDecide',
  '2': [
    {'1': 'run', '3': 1, '4': 1, '5': 12, '10': 'run'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'name', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
  ],
  '8': [
    {'1': '_name'},
  ],
};

/// Descriptor for `PlacementsDecide`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsDecideDescriptor = $convert.base64Decode(
    'ChBQbGFjZW1lbnRzRGVjaWRlEhAKA3J1bhgBIAEoDFIDcnVuEhgKB3N0dWRlbnQYAiABKAxSB3'
    'N0dWRlbnQSEgoEa2luZBgDIAEoElIEa2luZBIXCgRuYW1lGAQgASgJSABSBG5hbWWIAQFCBwoF'
    'X25hbWU=');

@$core.Deprecated('Use placementsConfirmDescriptor instead')
const PlacementsConfirm$json = {
  '1': 'PlacementsConfirm',
  '2': [
    {'1': 'run', '3': 1, '4': 1, '5': 12, '10': 'run'},
  ],
};

/// Descriptor for `PlacementsConfirm`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsConfirmDescriptor = $convert
    .base64Decode('ChFQbGFjZW1lbnRzQ29uZmlybRIQCgNydW4YASABKAxSA3J1bg==');

@$core.Deprecated('Use placementsUndoDescriptor instead')
const PlacementsUndo$json = {
  '1': 'PlacementsUndo',
  '2': [
    {'1': 'run', '3': 1, '4': 1, '5': 12, '10': 'run'},
  ],
};

/// Descriptor for `PlacementsUndo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsUndoDescriptor =
    $convert.base64Decode('Cg5QbGFjZW1lbnRzVW5kbxIQCgNydW4YASABKAxSA3J1bg==');

@$core.Deprecated('Use placementsAsideDescriptor instead')
const PlacementsAside$json = {
  '1': 'PlacementsAside',
  '2': [
    {'1': 'run', '3': 1, '4': 1, '5': 12, '10': 'run'},
  ],
};

/// Descriptor for `PlacementsAside`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List placementsAsideDescriptor =
    $convert.base64Decode('Cg9QbGFjZW1lbnRzQXNpZGUSEAoDcnVuGAEgASgMUgNydW4=');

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

@$core.Deprecated('Use subjectsAddDescriptor instead')
const SubjectsAdd$json = {
  '1': 'SubjectsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'colour',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'colour',
      '17': true
    },
    {'1': 'exams', '3': 5, '4': 1, '5': 8, '10': 'exams'},
  ],
  '8': [
    {'1': '_colour'},
  ],
};

/// Descriptor for `SubjectsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectsAddDescriptor = $convert.base64Decode(
    'CgtTdWJqZWN0c0FkZBIOCgJpZBgBIAEoDFICaWQSFAoFZ3JhZGUYAiABKAxSBWdyYWRlEhIKBG'
    '5hbWUYAyABKAlSBG5hbWUSGwoGY29sb3VyGAQgASgSSABSBmNvbG91cogBARIUCgVleGFtcxgF'
    'IAEoCFIFZXhhbXNCCQoHX2NvbG91cg==');

@$core.Deprecated('Use subjectsEditDescriptor instead')
const SubjectsEdit$json = {
  '1': 'SubjectsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'colour',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'colour',
      '17': true
    },
    {'1': 'exams', '3': 4, '4': 1, '5': 8, '9': 2, '10': 'exams', '17': true},
    {'1': 'clear', '3': 5, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_colour'},
    {'1': '_exams'},
  ],
};

/// Descriptor for `SubjectsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectsEditDescriptor = $convert.base64Decode(
    'CgxTdWJqZWN0c0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBAR'
    'IbCgZjb2xvdXIYAyABKBJIAVIGY29sb3VyiAEBEhkKBWV4YW1zGAQgASgISAJSBWV4YW1ziAEB'
    'EhQKBWNsZWFyGAUgAygSUgVjbGVhckIHCgVfbmFtZUIJCgdfY29sb3VyQggKBl9leGFtcw==');

@$core.Deprecated('Use subjectsRemoveDescriptor instead')
const SubjectsRemove$json = {
  '1': 'SubjectsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SubjectsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectsRemoveDescriptor =
    $convert.base64Decode('Cg5TdWJqZWN0c1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use subjectsSetupDescriptor instead')
const SubjectsSetup$json = {
  '1': 'SubjectsSetup',
  '2': [
    {
      '1': 'subjects',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.SubjectsSetup.SubjectsItem',
      '10': 'subjects'
    },
  ],
  '3': [SubjectsSetup_SubjectsItem$json],
};

@$core.Deprecated('Use subjectsSetupDescriptor instead')
const SubjectsSetup_SubjectsItem$json = {
  '1': 'SubjectsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'optional', '3': 2, '4': 1, '5': 8, '10': 'optional'},
    {'1': 'pick', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'pick', '17': true},
  ],
  '8': [
    {'1': '_pick'},
  ],
};

/// Descriptor for `SubjectsSetup`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectsSetupDescriptor = $convert.base64Decode(
    'Cg1TdWJqZWN0c1NldHVwEkgKCHN1YmplY3RzGAEgAygLMiwuZWR1eGFsLnNjaG9vbC52MS5TdW'
    'JqZWN0c1NldHVwLlN1YmplY3RzSXRlbVIIc3ViamVjdHMaXAoMU3ViamVjdHNJdGVtEg4KAmlk'
    'GAEgASgMUgJpZBIaCghvcHRpb25hbBgCIAEoCFIIb3B0aW9uYWwSFwoEcGljaxgDIAEoDEgAUg'
    'RwaWNriAEBQgcKBV9waWNr');

@$core.Deprecated('Use subjectsCopyDescriptor instead')
const SubjectsCopy$json = {
  '1': 'SubjectsCopy',
  '2': [
    {'1': 'from', '3': 1, '4': 1, '5': 12, '10': 'from'},
    {'1': 'to', '3': 2, '4': 3, '5': 12, '10': 'to'},
  ],
};

/// Descriptor for `SubjectsCopy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectsCopyDescriptor = $convert.base64Decode(
    'CgxTdWJqZWN0c0NvcHkSEgoEZnJvbRgBIAEoDFIEZnJvbRIOCgJ0bxgCIAMoDFICdG8=');

@$core.Deprecated('Use subjectsSpreadDescriptor instead')
const SubjectsSpread$json = {
  '1': 'SubjectsSpread',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'to', '3': 2, '4': 3, '5': 12, '10': 'to'},
  ],
};

/// Descriptor for `SubjectsSpread`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectsSpreadDescriptor = $convert.base64Decode(
    'Cg5TdWJqZWN0c1NwcmVhZBIOCgJpZBgBIAEoDFICaWQSDgoCdG8YAiADKAxSAnRv');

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

@$core.Deprecated('Use termsYearDescriptor instead')
const TermsYear$json = {
  '1': 'TermsYear',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'number', '3': 3, '4': 1, '5': 18, '10': 'number'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {
      '1': 'terms',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.TermsYear.TermsItem',
      '10': 'terms'
    },
  ],
  '3': [TermsYear_TermsItem$json],
};

@$core.Deprecated('Use termsYearDescriptor instead')
const TermsYear_TermsItem$json = {
  '1': 'TermsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'number', '3': 2, '4': 1, '5': 18, '10': 'number'},
    {'1': 'starts', '3': 3, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '10': 'ends'},
  ],
};

/// Descriptor for `TermsYear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsYearDescriptor = $convert.base64Decode(
    'CglUZXJtc1llYXISDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSFgoGbnVtYm'
    'VyGAMgASgSUgZudW1iZXISFgoGc3RhcnRzGAQgASgSUgZzdGFydHMSOwoFdGVybXMYBSADKAsy'
    'JS5lZHV4YWwuc2Nob29sLnYxLlRlcm1zWWVhci5UZXJtc0l0ZW1SBXRlcm1zGl8KCVRlcm1zSX'
    'RlbRIOCgJpZBgBIAEoDFICaWQSFgoGbnVtYmVyGAIgASgSUgZudW1iZXISFgoGc3RhcnRzGAMg'
    'ASgSUgZzdGFydHMSEgoEZW5kcxgEIAEoElIEZW5kcw==');

@$core.Deprecated('Use termsYearEditDescriptor instead')
const TermsYearEdit$json = {
  '1': 'TermsYearEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `TermsYearEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsYearEditDescriptor = $convert.base64Decode(
    'Cg1UZXJtc1llYXJFZGl0Eg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1l');

@$core.Deprecated('Use termsYearDeleteDescriptor instead')
const TermsYearDelete$json = {
  '1': 'TermsYearDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `TermsYearDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsYearDeleteDescriptor =
    $convert.base64Decode('Cg9UZXJtc1llYXJEZWxldGUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use termsAddDescriptor instead')
const TermsAdd$json = {
  '1': 'TermsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'year', '3': 2, '4': 1, '5': 12, '10': 'year'},
    {'1': 'number', '3': 3, '4': 1, '5': 18, '10': 'number'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 5, '4': 1, '5': 18, '10': 'ends'},
  ],
};

/// Descriptor for `TermsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List termsAddDescriptor = $convert.base64Decode(
    'CghUZXJtc0FkZBIOCgJpZBgBIAEoDFICaWQSEgoEeWVhchgCIAEoDFIEeWVhchIWCgZudW1iZX'
    'IYAyABKBJSBm51bWJlchIWCgZzdGFydHMYBCABKBJSBnN0YXJ0cxISCgRlbmRzGAUgASgSUgRl'
    'bmRz');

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
    {
      '1': 'colour',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_schedule'},
    {'1': '_colour'},
  ],
};

/// Descriptor for `StreamsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamsCreateDescriptor = $convert.base64Decode(
    'Cg1TdHJlYW1zQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBIUCgVncmFkZRgCIAEoDFIFZ3JhZGUSEg'
    'oEbmFtZRgDIAEoCVIEbmFtZRISCgR5ZWFyGAQgASgSUgR5ZWFyEh8KCHNjaGVkdWxlGAUgASgM'
    'SABSCHNjaGVkdWxliAEBEhsKBmNvbG91chgGIAEoEkgBUgZjb2xvdXKIAQFCCwoJX3NjaGVkdW'
    'xlQgkKB19jb2xvdXI=');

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

@$core.Deprecated('Use streamsColourDescriptor instead')
const StreamsColour$json = {
  '1': 'StreamsColour',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'colour',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_colour'},
  ],
};

/// Descriptor for `StreamsColour`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamsColourDescriptor = $convert.base64Decode(
    'Cg1TdHJlYW1zQ29sb3VyEg4KAmlkGAEgASgMUgJpZBIbCgZjb2xvdXIYAiABKBJIAFIGY29sb3'
    'VyiAEBQgkKB19jb2xvdXI=');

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
    {'1': 'other', '3': 7, '4': 1, '5': 12, '9': 3, '10': 'other', '17': true},
  ],
  '8': [
    {'1': '_span'},
    {'1': '_week'},
    {'1': '_room'},
    {'1': '_other'},
  ],
};

/// Descriptor for `SlotsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List slotsMoveDescriptor = $convert.base64Decode(
    'CglTbG90c01vdmUSDgoCaWQYASABKAxSAmlkEhAKA2RheRgCIAEoElIDZGF5EhYKBnBlcmlvZB'
    'gDIAEoDFIGcGVyaW9kEhcKBHNwYW4YBCABKBJIAFIEc3BhbogBARIXCgR3ZWVrGAUgASgSSAFS'
    'BHdlZWuIAQESFwoEcm9vbRgGIAEoCUgCUgRyb29tiAEBEhkKBW90aGVyGAcgASgMSANSBW90aG'
    'VyiAEBQgcKBV9zcGFuQgcKBV93ZWVrQgcKBV9yb29tQggKBl9vdGhlcg==');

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
    {
      '1': 'minutes',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'minutes',
      '17': true
    },
    {'1': 'shared', '3': 9, '4': 1, '5': 8, '9': 2, '10': 'shared', '17': true},
    {'1': 'draft', '3': 10, '4': 1, '5': 8, '9': 3, '10': 'draft', '17': true},
  ],
  '8': [
    {'1': '_due'},
    {'1': '_minutes'},
    {'1': '_shared'},
    {'1': '_draft'},
  ],
};

/// Descriptor for `AssessmentsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assessmentsCreateDescriptor = $convert.base64Decode(
    'ChFBc3Nlc3NtZW50c0NyZWF0ZRIOCgJpZBgBIAEoDFICaWQSHgoKYWxsb2NhdGlvbhgCIAEoDF'
    'IKYWxsb2NhdGlvbhISCgRpdGVtGAMgASgMUgRpdGVtEhIKBGtpbmQYBCABKBJSBGtpbmQSFAoF'
    'dGl0bGUYBSABKAlSBXRpdGxlEhQKBW1hcmtzGAYgASgSUgVtYXJrcxIVCgNkdWUYByABKBJIAF'
    'IDZHVliAEBEh0KB21pbnV0ZXMYCCABKBJIAVIHbWludXRlc4gBARIbCgZzaGFyZWQYCSABKAhI'
    'AlIGc2hhcmVkiAEBEhkKBWRyYWZ0GAogASgISANSBWRyYWZ0iAEBQgYKBF9kdWVCCgoIX21pbn'
    'V0ZXNCCQoHX3NoYXJlZEIICgZfZHJhZnQ=');

@$core.Deprecated('Use assessmentsEditDescriptor instead')
const AssessmentsEdit$json = {
  '1': 'AssessmentsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'marks', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'marks', '17': true},
    {'1': 'due', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'due', '17': true},
    {'1': 'clear', '3': 5, '4': 3, '5': 18, '10': 'clear'},
    {
      '1': 'minutes',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'minutes',
      '17': true
    },
    {'1': 'shared', '3': 7, '4': 1, '5': 8, '9': 4, '10': 'shared', '17': true},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_marks'},
    {'1': '_due'},
    {'1': '_minutes'},
    {'1': '_shared'},
  ],
};

/// Descriptor for `AssessmentsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assessmentsEditDescriptor = $convert.base64Decode(
    'Cg9Bc3Nlc3NtZW50c0VkaXQSDgoCaWQYASABKAxSAmlkEhkKBXRpdGxlGAIgASgJSABSBXRpdG'
    'xliAEBEhkKBW1hcmtzGAMgASgSSAFSBW1hcmtziAEBEhUKA2R1ZRgEIAEoEkgCUgNkdWWIAQES'
    'FAoFY2xlYXIYBSADKBJSBWNsZWFyEh0KB21pbnV0ZXMYBiABKBJIA1IHbWludXRlc4gBARIbCg'
    'ZzaGFyZWQYByABKAhIBFIGc2hhcmVkiAEBQggKBl90aXRsZUIICgZfbWFya3NCBgoEX2R1ZUIK'
    'CghfbWludXRlc0IJCgdfc2hhcmVk');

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
    {
      '1': 'minutes',
      '3': 7,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'minutes',
      '17': true
    },
    {'1': 'shared', '3': 8, '4': 1, '5': 8, '9': 2, '10': 'shared', '17': true},
    {'1': 'draft', '3': 9, '4': 1, '5': 8, '9': 3, '10': 'draft', '17': true},
  ],
  '3': [HomeworksSet_ItemsItem$json],
  '8': [
    {'1': '_due'},
    {'1': '_minutes'},
    {'1': '_shared'},
    {'1': '_draft'},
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
    '1ld29ya3NTZXQuSXRlbXNJdGVtUgVpdGVtcxIdCgdtaW51dGVzGAcgASgSSAFSB21pbnV0ZXOI'
    'AQESGwoGc2hhcmVkGAggASgISAJSBnNoYXJlZIgBARIZCgVkcmFmdBgJIAEoCEgDUgVkcmFmdI'
    'gBARozCglJdGVtc0l0ZW0SEgoEaXRlbRgBIAEoDFIEaXRlbRISCgRraW5kGAIgASgSUgRraW5k'
    'QgYKBF9kdWVCCgoIX21pbnV0ZXNCCQoHX3NoYXJlZEIICgZfZHJhZnQ=');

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
    {
      '1': 'minutes',
      '3': 7,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'minutes',
      '17': true
    },
    {'1': 'shared', '3': 8, '4': 1, '5': 8, '9': 5, '10': 'shared', '17': true},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_marks'},
    {'1': '_due'},
    {'1': '_content'},
    {'1': '_minutes'},
    {'1': '_shared'},
  ],
};

/// Descriptor for `HomeworksEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List homeworksEditDescriptor = $convert.base64Decode(
    'Cg1Ib21ld29ya3NFZGl0Eg4KAmlkGAEgASgMUgJpZBIZCgV0aXRsZRgCIAEoCUgAUgV0aXRsZY'
    'gBARIZCgVtYXJrcxgDIAEoEkgBUgVtYXJrc4gBARIVCgNkdWUYBCABKBJIAlIDZHVliAEBEh0K'
    'B2NvbnRlbnQYBSABKAxIA1IHY29udGVudIgBARIUCgVjbGVhchgGIAMoElIFY2xlYXISHQoHbW'
    'ludXRlcxgHIAEoEkgEUgdtaW51dGVziAEBEhsKBnNoYXJlZBgIIAEoCEgFUgZzaGFyZWSIAQFC'
    'CAoGX3RpdGxlQggKBl9tYXJrc0IGCgRfZHVlQgoKCF9jb250ZW50QgoKCF9taW51dGVzQgkKB1'
    '9zaGFyZWQ=');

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

@$core.Deprecated('Use resultsPinDescriptor instead')
const ResultsPin$json = {
  '1': 'ResultsPin',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {
      '1': 'picks',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ResultsPin.PicksItem',
      '10': 'picks'
    },
  ],
  '3': [ResultsPin_PicksItem$json],
};

@$core.Deprecated('Use resultsPinDescriptor instead')
const ResultsPin_PicksItem$json = {
  '1': 'PicksItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'list', '3': 2, '4': 1, '5': 9, '10': 'list'},
    {'1': 'pages', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'pages', '17': true},
  ],
  '8': [
    {'1': '_pages'},
  ],
};

/// Descriptor for `ResultsPin`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsPinDescriptor = $convert.base64Decode(
    'CgpSZXN1bHRzUGluEhIKBGl0ZW0YASABKAxSBGl0ZW0SPAoFcGlja3MYAiADKAsyJi5lZHV4YW'
    'wuc2Nob29sLnYxLlJlc3VsdHNQaW4uUGlja3NJdGVtUgVwaWNrcxpeCglQaWNrc0l0ZW0SGAoH'
    'c3R1ZGVudBgBIAEoDFIHc3R1ZGVudBISCgRsaXN0GAIgASgJUgRsaXN0EhkKBXBhZ2VzGAMgAS'
    'gSSABSBXBhZ2VziAEBQggKBl9wYWdlcw==');

@$core.Deprecated('Use resultsMarkDescriptor instead')
const ResultsMark$json = {
  '1': 'ResultsMark',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
  ],
};

/// Descriptor for `ResultsMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsMarkDescriptor =
    $convert.base64Decode('CgtSZXN1bHRzTWFyaxISCgRpdGVtGAEgASgMUgRpdGVt');

@$core.Deprecated('Use resultsAcceptDescriptor instead')
const ResultsAccept$json = {
  '1': 'ResultsAccept',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'students', '3': 2, '4': 3, '5': 12, '10': 'students'},
  ],
};

/// Descriptor for `ResultsAccept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsAcceptDescriptor = $convert.base64Decode(
    'Cg1SZXN1bHRzQWNjZXB0EhIKBGl0ZW0YASABKAxSBGl0ZW0SGgoIc3R1ZGVudHMYAiADKAxSCH'
    'N0dWRlbnRz');

@$core.Deprecated('Use resultsListDescriptor instead')
const ResultsList$json = {
  '1': 'ResultsList',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'list', '3': 2, '4': 1, '5': 9, '10': 'list'},
    {'1': 'locked', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'locked', '17': true},
    {'1': 'pages', '3': 4, '4': 1, '5': 18, '9': 1, '10': 'pages', '17': true},
  ],
  '8': [
    {'1': '_locked'},
    {'1': '_pages'},
  ],
};

/// Descriptor for `ResultsList`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsListDescriptor = $convert.base64Decode(
    'CgtSZXN1bHRzTGlzdBISCgRpdGVtGAEgASgMUgRpdGVtEhIKBGxpc3QYAiABKAlSBGxpc3QSGw'
    'oGbG9ja2VkGAMgASgJSABSBmxvY2tlZIgBARIZCgVwYWdlcxgEIAEoEkgBUgVwYWdlc4gBAUIJ'
    'CgdfbG9ja2VkQggKBl9wYWdlcw==');

@$core.Deprecated('Use resultsRepinDescriptor instead')
const ResultsRepin$json = {
  '1': 'ResultsRepin',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {
      '1': 'picks',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ResultsRepin.PicksItem',
      '10': 'picks'
    },
  ],
  '3': [ResultsRepin_PicksItem$json],
};

@$core.Deprecated('Use resultsRepinDescriptor instead')
const ResultsRepin_PicksItem$json = {
  '1': 'PicksItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'list', '3': 2, '4': 1, '5': 9, '10': 'list'},
    {'1': 'pages', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'pages', '17': true},
    {'1': 'locked', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'locked', '17': true},
  ],
  '8': [
    {'1': '_pages'},
    {'1': '_locked'},
  ],
};

/// Descriptor for `ResultsRepin`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsRepinDescriptor = $convert.base64Decode(
    'CgxSZXN1bHRzUmVwaW4SEgoEaXRlbRgBIAEoDFIEaXRlbRI+CgVwaWNrcxgCIAMoCzIoLmVkdX'
    'hhbC5zY2hvb2wudjEuUmVzdWx0c1JlcGluLlBpY2tzSXRlbVIFcGlja3MahgEKCVBpY2tzSXRl'
    'bRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhIKBGxpc3QYAiABKAlSBGxpc3QSGQoFcGFnZX'
    'MYAyABKBJIAFIFcGFnZXOIAQESGwoGbG9ja2VkGAQgASgJSAFSBmxvY2tlZIgBAUIICgZfcGFn'
    'ZXNCCQoHX2xvY2tlZA==');

@$core.Deprecated('Use resultsPagesDescriptor instead')
const ResultsPages$json = {
  '1': 'ResultsPages',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {
      '1': 'pages',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ResultsPages.PagesItem',
      '10': 'pages'
    },
  ],
  '3': [ResultsPages_PagesItem$json],
};

@$core.Deprecated('Use resultsPagesDescriptor instead')
const ResultsPages_PagesItem$json = {
  '1': 'PagesItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'pages', '3': 2, '4': 1, '5': 18, '10': 'pages'},
  ],
};

/// Descriptor for `ResultsPages`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsPagesDescriptor = $convert.base64Decode(
    'CgxSZXN1bHRzUGFnZXMSEgoEaXRlbRgBIAEoDFIEaXRlbRI+CgVwYWdlcxgCIAMoCzIoLmVkdX'
    'hhbC5zY2hvb2wudjEuUmVzdWx0c1BhZ2VzLlBhZ2VzSXRlbVIFcGFnZXMaOwoJUGFnZXNJdGVt'
    'EhgKB3N0dWRlbnQYASABKAxSB3N0dWRlbnQSFAoFcGFnZXMYAiABKBJSBXBhZ2Vz');

@$core.Deprecated('Use resultsAbsentDescriptor instead')
const ResultsAbsent$json = {
  '1': 'ResultsAbsent',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'students', '3': 2, '4': 3, '5': 12, '10': 'students'},
    {'1': 'on', '3': 3, '4': 1, '5': 8, '10': 'on'},
  ],
};

/// Descriptor for `ResultsAbsent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resultsAbsentDescriptor = $convert.base64Decode(
    'Cg1SZXN1bHRzQWJzZW50EhIKBGl0ZW0YASABKAxSBGl0ZW0SGgoIc3R1ZGVudHMYAiADKAxSCH'
    'N0dWRlbnRzEg4KAm9uGAMgASgIUgJvbg==');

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
    {'1': 'students', '3': 2, '4': 3, '5': 12, '10': 'students'},
  ],
};

/// Descriptor for `StructuresPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresPublishDescriptor = $convert.base64Decode(
    'ChFTdHJ1Y3R1cmVzUHVibGlzaBIOCgJpZBgBIAEoDFICaWQSGgoIc3R1ZGVudHMYAiADKAxSCH'
    'N0dWRlbnRz');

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
    {'1': 'grades', '3': 6, '4': 3, '5': 12, '10': 'grades'},
  ],
};

/// Descriptor for `StructuresCopy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresCopyDescriptor = $convert.base64Decode(
    'Cg5TdHJ1Y3R1cmVzQ29weRIOCgJpZBgBIAEoDFICaWQSFgoGc291cmNlGAIgASgMUgZzb3VyY2'
    'USEgoEdGVybRgDIAEoDFIEdGVybRIQCgNkdWUYBCABKBJSA2R1ZRISCgRmZWVzGAUgAygMUgRm'
    'ZWVzEhYKBmdyYWRlcxgGIAMoDFIGZ3JhZGVz');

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
    {'1': 'grades', '3': 9, '4': 3, '5': 12, '10': 'grades'},
    {
      '1': 'amount',
      '3': 10,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'amount',
      '17': true
    },
    {
      '1': 'required',
      '3': 11,
      '4': 1,
      '5': 8,
      '9': 4,
      '10': 'required',
      '17': true
    },
    {'1': 'fee', '3': 12, '4': 1, '5': 12, '9': 5, '10': 'fee', '17': true},
  ],
  '8': [
    {'1': '_term'},
    {'1': '_year'},
    {'1': '_object'},
    {'1': '_amount'},
    {'1': '_required'},
    {'1': '_fee'},
  ],
};

/// Descriptor for `StructuresPlan`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List structuresPlanDescriptor = $convert.base64Decode(
    'Cg5TdHJ1Y3R1cmVzUGxhbhIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRISCg'
    'RraW5kGAMgASgSUgRraW5kEhcKBHRlcm0YBCABKAxIAFIEdGVybYgBARIXCgR5ZWFyGAUgASgS'
    'SAFSBHllYXKIAQESFAoFc2NvcGUYBiABKBJSBXNjb3BlEhsKBm9iamVjdBgHIAEoDEgCUgZvYm'
    'plY3SIAQESEAoDZHVlGAggASgSUgNkdWUSFgoGZ3JhZGVzGAkgAygMUgZncmFkZXMSGwoGYW1v'
    'dW50GAogASgSSANSBmFtb3VudIgBARIfCghyZXF1aXJlZBgLIAEoCEgEUghyZXF1aXJlZIgBAR'
    'IVCgNmZWUYDCABKAxIBVIDZmVliAEBQgcKBV90ZXJtQgcKBV95ZWFyQgkKB19vYmplY3RCCQoH'
    'X2Ftb3VudEILCglfcmVxdWlyZWRCBgoEX2ZlZQ==');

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

@$core.Deprecated('Use invoicesStatementDescriptor instead')
const InvoicesStatement$json = {
  '1': 'InvoicesStatement',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'balance', '3': 3, '4': 1, '5': 18, '10': 'balance'},
  ],
};

/// Descriptor for `InvoicesStatement`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List invoicesStatementDescriptor = $convert.base64Decode(
    'ChFJbnZvaWNlc1N0YXRlbWVudBIOCgJpZBgBIAEoDFICaWQSGAoHc3R1ZGVudBgCIAEoDFIHc3'
    'R1ZGVudBIYCgdiYWxhbmNlGAMgASgSUgdiYWxhbmNl');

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
    {
      '1': 'reason',
      '3': 10,
      '4': 1,
      '5': 9,
      '9': 5,
      '10': 'reason',
      '17': true
    },
    {'1': 'last', '3': 11, '4': 1, '5': 18, '9': 6, '10': 'last', '17': true},
    {
      '1': 'backer',
      '3': 12,
      '4': 1,
      '5': 12,
      '9': 7,
      '10': 'backer',
      '17': true
    },
  ],
  '8': [
    {'1': '_percent'},
    {'1': '_amount'},
    {'1': '_line'},
    {'1': '_sponsor'},
    {'1': '_ends'},
    {'1': '_reason'},
    {'1': '_last'},
    {'1': '_backer'},
  ],
};

/// Descriptor for `WaiversCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversCreateDescriptor = $convert.base64Decode(
    'Cg1XYWl2ZXJzQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBIYCgdzdHVkZW50GAIgASgMUgdzdHVkZW'
    '50EhIKBGtpbmQYAyABKBJSBGtpbmQSHQoHcGVyY2VudBgEIAEoEkgAUgdwZXJjZW50iAEBEhsK'
    'BmFtb3VudBgFIAEoEkgBUgZhbW91bnSIAQESFwoEbGluZRgGIAEoCUgCUgRsaW5liAEBEh0KB3'
    'Nwb25zb3IYByABKAlIA1IHc3BvbnNvcogBARIWCgZzdGFydHMYCCABKAxSBnN0YXJ0cxIXCgRl'
    'bmRzGAkgASgMSARSBGVuZHOIAQESGwoGcmVhc29uGAogASgJSAVSBnJlYXNvbogBARIXCgRsYX'
    'N0GAsgASgSSAZSBGxhc3SIAQESGwoGYmFja2VyGAwgASgMSAdSBmJhY2tlcogBAUIKCghfcGVy'
    'Y2VudEIJCgdfYW1vdW50QgcKBV9saW5lQgoKCF9zcG9uc29yQgcKBV9lbmRzQgkKB19yZWFzb2'
    '5CBwoFX2xhc3RCCQoHX2JhY2tlcg==');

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

@$core.Deprecated('Use waiversAwardDescriptor instead')
const WaiversAward$json = {
  '1': 'WaiversAward',
  '2': [
    {'1': 'batch', '3': 1, '4': 1, '5': 12, '10': 'batch'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {
      '1': 'percent',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'percent',
      '17': true
    },
    {
      '1': 'amount',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'amount',
      '17': true
    },
    {'1': 'line', '3': 5, '4': 1, '5': 9, '9': 2, '10': 'line', '17': true},
    {
      '1': 'backer',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'backer',
      '17': true
    },
    {'1': 'starts', '3': 7, '4': 1, '5': 12, '10': 'starts'},
    {'1': 'ends', '3': 8, '4': 1, '5': 12, '9': 4, '10': 'ends', '17': true},
    {'1': 'last', '3': 9, '4': 1, '5': 18, '9': 5, '10': 'last', '17': true},
    {
      '1': 'reason',
      '3': 10,
      '4': 1,
      '5': 9,
      '9': 6,
      '10': 'reason',
      '17': true
    },
    {
      '1': 'entries',
      '3': 11,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.WaiversAward.EntriesItem',
      '10': 'entries'
    },
  ],
  '3': [WaiversAward_EntriesItem$json],
  '8': [
    {'1': '_percent'},
    {'1': '_amount'},
    {'1': '_line'},
    {'1': '_backer'},
    {'1': '_ends'},
    {'1': '_last'},
    {'1': '_reason'},
  ],
};

@$core.Deprecated('Use waiversAwardDescriptor instead')
const WaiversAward_EntriesItem$json = {
  '1': 'EntriesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
  ],
};

/// Descriptor for `WaiversAward`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversAwardDescriptor = $convert.base64Decode(
    'CgxXYWl2ZXJzQXdhcmQSFAoFYmF0Y2gYASABKAxSBWJhdGNoEhIKBGtpbmQYAiABKBJSBGtpbm'
    'QSHQoHcGVyY2VudBgDIAEoEkgAUgdwZXJjZW50iAEBEhsKBmFtb3VudBgEIAEoEkgBUgZhbW91'
    'bnSIAQESFwoEbGluZRgFIAEoCUgCUgRsaW5liAEBEhsKBmJhY2tlchgGIAEoDEgDUgZiYWNrZX'
    'KIAQESFgoGc3RhcnRzGAcgASgMUgZzdGFydHMSFwoEZW5kcxgIIAEoDEgEUgRlbmRziAEBEhcK'
    'BGxhc3QYCSABKBJIBVIEbGFzdIgBARIbCgZyZWFzb24YCiABKAlIBlIGcmVhc29uiAEBEkQKB2'
    'VudHJpZXMYCyADKAsyKi5lZHV4YWwuc2Nob29sLnYxLldhaXZlcnNBd2FyZC5FbnRyaWVzSXRl'
    'bVIHZW50cmllcxo3CgtFbnRyaWVzSXRlbRIOCgJpZBgBIAEoDFICaWQSGAoHc3R1ZGVudBgCIA'
    'EoDFIHc3R1ZGVudEIKCghfcGVyY2VudEIJCgdfYW1vdW50QgcKBV9saW5lQgkKB19iYWNrZXJC'
    'BwoFX2VuZHNCBwoFX2xhc3RCCQoHX3JlYXNvbg==');

@$core.Deprecated('Use waiversApproveManyDescriptor instead')
const WaiversApproveMany$json = {
  '1': 'WaiversApproveMany',
  '2': [
    {'1': 'ids', '3': 1, '4': 3, '5': 12, '10': 'ids'},
  ],
};

/// Descriptor for `WaiversApproveMany`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List waiversApproveManyDescriptor = $convert
    .base64Decode('ChJXYWl2ZXJzQXBwcm92ZU1hbnkSEAoDaWRzGAEgAygMUgNpZHM=');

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
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'reason', '17': true},
  ],
  '8': [
    {'1': '_reason'},
  ],
};

/// Descriptor for `PaymentsReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsReverseDescriptor = $convert.base64Decode(
    'Cg9QYXltZW50c1JldmVyc2USDgoCaWQYASABKAxSAmlkEhsKBnJlYXNvbhgCIAEoCUgAUgZyZW'
    'Fzb26IAQFCCQoHX3JlYXNvbg==');

@$core.Deprecated('Use paymentsTakeDescriptor instead')
const PaymentsTake$json = {
  '1': 'PaymentsTake',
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
    {
      '1': 'reference',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'reference',
      '17': true
    },
    {
      '1': 'account',
      '3': 9,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'account',
      '17': true
    },
  ],
  '8': [
    {'1': '_payer'},
    {'1': '_invoice'},
    {'1': '_reference'},
    {'1': '_account'},
  ],
};

/// Descriptor for `PaymentsTake`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsTakeDescriptor = $convert.base64Decode(
    'CgxQYXltZW50c1Rha2USDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbn'
    'QSFgoGYW1vdW50GAMgASgSUgZhbW91bnQSGQoFcGF5ZXIYBCABKAlIAFIFcGF5ZXKIAQESEgoE'
    'cGFpZBgFIAEoElIEcGFpZBIdCgdpbnZvaWNlGAYgASgMSAFSB2ludm9pY2WIAQESFgoGbWV0aG'
    '9kGAcgASgSUgZtZXRob2QSIQoJcmVmZXJlbmNlGAggASgJSAJSCXJlZmVyZW5jZYgBARIdCgdh'
    'Y2NvdW50GAkgASgMSANSB2FjY291bnSIAQFCCAoGX3BheWVyQgoKCF9pbnZvaWNlQgwKCl9yZW'
    'ZlcmVuY2VCCgoIX2FjY291bnQ=');

@$core.Deprecated('Use paymentsManyDescriptor instead')
const PaymentsMany$json = {
  '1': 'PaymentsMany',
  '2': [
    {'1': 'method', '3': 1, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'account',
      '17': true
    },
    {'1': 'paid', '3': 3, '4': 1, '5': 18, '10': 'paid'},
    {
      '1': 'entries',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.PaymentsMany.EntriesItem',
      '10': 'entries'
    },
  ],
  '3': [PaymentsMany_EntriesItem$json],
  '8': [
    {'1': '_account'},
  ],
};

@$core.Deprecated('Use paymentsManyDescriptor instead')
const PaymentsMany_EntriesItem$json = {
  '1': 'EntriesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'payer', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'payer', '17': true},
    {
      '1': 'reference',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'reference',
      '17': true
    },
    {
      '1': 'invoice',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'invoice',
      '17': true
    },
  ],
  '8': [
    {'1': '_payer'},
    {'1': '_reference'},
    {'1': '_invoice'},
  ],
};

/// Descriptor for `PaymentsMany`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsManyDescriptor = $convert.base64Decode(
    'CgxQYXltZW50c01hbnkSFgoGbWV0aG9kGAEgASgSUgZtZXRob2QSHQoHYWNjb3VudBgCIAEoDE'
    'gAUgdhY2NvdW50iAEBEhIKBHBhaWQYAyABKBJSBHBhaWQSRAoHZW50cmllcxgEIAMoCzIqLmVk'
    'dXhhbC5zY2hvb2wudjEuUGF5bWVudHNNYW55LkVudHJpZXNJdGVtUgdlbnRyaWVzGtABCgtFbn'
    'RyaWVzSXRlbRIOCgJpZBgBIAEoDFICaWQSGAoHc3R1ZGVudBgCIAEoDFIHc3R1ZGVudBIWCgZh'
    'bW91bnQYAyABKBJSBmFtb3VudBIZCgVwYXllchgEIAEoCUgAUgVwYXllcogBARIhCglyZWZlcm'
    'VuY2UYBSABKAlIAVIJcmVmZXJlbmNliAEBEh0KB2ludm9pY2UYBiABKAxIAlIHaW52b2ljZYgB'
    'AUIICgZfcGF5ZXJCDAoKX3JlZmVyZW5jZUIKCghfaW52b2ljZUIKCghfYWNjb3VudA==');

@$core.Deprecated('Use paymentsConfirmDescriptor instead')
const PaymentsConfirm$json = {
  '1': 'PaymentsConfirm',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `PaymentsConfirm`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsConfirmDescriptor =
    $convert.base64Decode('Cg9QYXltZW50c0NvbmZpcm0SDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use paymentsMoveDescriptor instead')
const PaymentsMove$json = {
  '1': 'PaymentsMove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'to', '3': 2, '4': 1, '5': 12, '10': 'to'},
    {'1': 'student', '3': 3, '4': 1, '5': 12, '10': 'student'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `PaymentsMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsMoveDescriptor = $convert.base64Decode(
    'CgxQYXltZW50c01vdmUSDgoCaWQYASABKAxSAmlkEg4KAnRvGAIgASgMUgJ0bxIYCgdzdHVkZW'
    '50GAMgASgMUgdzdHVkZW50EhYKBnJlYXNvbhgEIAEoCVIGcmVhc29u');

@$core.Deprecated('Use paymentsPrintedDescriptor instead')
const PaymentsPrinted$json = {
  '1': 'PaymentsPrinted',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'log', '3': 2, '4': 1, '5': 12, '10': 'log'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'copy', '3': 4, '4': 1, '5': 8, '10': 'copy'},
  ],
};

/// Descriptor for `PaymentsPrinted`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List paymentsPrintedDescriptor = $convert.base64Decode(
    'Cg9QYXltZW50c1ByaW50ZWQSDgoCaWQYASABKAxSAmlkEhAKA2xvZxgCIAEoDFIDbG9nEhIKBG'
    'tpbmQYAyABKBJSBGtpbmQSEgoEY29weRgEIAEoCFIEY29weQ==');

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

@$core.Deprecated('Use settingsCalendarDescriptor instead')
const SettingsCalendar$json = {
  '1': 'SettingsCalendar',
  '2': [
    {'1': 'terms', '3': 1, '4': 1, '5': 18, '10': 'terms'},
    {'1': 'month', '3': 2, '4': 1, '5': 18, '10': 'month'},
    {'1': 'day', '3': 3, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'plan',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.SettingsCalendar.PlanItem',
      '10': 'plan'
    },
  ],
  '3': [SettingsCalendar_PlanItem$json],
};

@$core.Deprecated('Use settingsCalendarDescriptor instead')
const SettingsCalendar_PlanItem$json = {
  '1': 'PlanItem',
  '2': [
    {'1': 'number', '3': 1, '4': 1, '5': 18, '10': 'number'},
    {'1': 'length', '3': 2, '4': 1, '5': 18, '10': 'length'},
    {'1': 'unit', '3': 3, '4': 1, '5': 18, '10': 'unit'},
    {'1': 'gap', '3': 4, '4': 1, '5': 18, '10': 'gap'},
    {'1': 'gapunit', '3': 5, '4': 1, '5': 18, '10': 'gapunit'},
  ],
};

/// Descriptor for `SettingsCalendar`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsCalendarDescriptor = $convert.base64Decode(
    'ChBTZXR0aW5nc0NhbGVuZGFyEhQKBXRlcm1zGAEgASgSUgV0ZXJtcxIUCgVtb250aBgCIAEoEl'
    'IFbW9udGgSEAoDZGF5GAMgASgSUgNkYXkSPwoEcGxhbhgEIAMoCzIrLmVkdXhhbC5zY2hvb2wu'
    'djEuU2V0dGluZ3NDYWxlbmRhci5QbGFuSXRlbVIEcGxhbhp6CghQbGFuSXRlbRIWCgZudW1iZX'
    'IYASABKBJSBm51bWJlchIWCgZsZW5ndGgYAiABKBJSBmxlbmd0aBISCgR1bml0GAMgASgSUgR1'
    'bml0EhAKA2dhcBgEIAEoElIDZ2FwEhgKB2dhcHVuaXQYBSABKBJSB2dhcHVuaXQ=');

@$core.Deprecated('Use settingsPromotionDescriptor instead')
const SettingsPromotion$json = {
  '1': 'SettingsPromotion',
  '2': [
    {'1': 'enabled', '3': 1, '4': 1, '5': 8, '10': 'enabled'},
    {'1': 'each', '3': 2, '4': 1, '5': 18, '10': 'each'},
    {'1': 'timing', '3': 3, '4': 1, '5': 18, '10': 'timing'},
    {'1': 'after', '3': 4, '4': 1, '5': 18, '10': 'after'},
    {'1': 'month', '3': 5, '4': 1, '5': 18, '10': 'month'},
    {'1': 'day', '3': 6, '4': 1, '5': 18, '10': 'day'},
    {'1': 'basis', '3': 7, '4': 1, '5': 18, '10': 'basis'},
    {'1': 'etype', '3': 8, '4': 1, '5': 18, '9': 0, '10': 'etype', '17': true},
    {'1': 'rule', '3': 9, '4': 1, '5': 18, '10': 'rule'},
    {'1': 'pass', '3': 10, '4': 1, '5': 18, '10': 'pass'},
    {
      '1': 'points',
      '3': 11,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'points',
      '17': true
    },
    {'1': 'enough', '3': 12, '4': 1, '5': 18, '10': 'enough'},
    {'1': 'auto', '3': 13, '4': 1, '5': 8, '10': 'auto'},
  ],
  '8': [
    {'1': '_etype'},
    {'1': '_points'},
  ],
};

/// Descriptor for `SettingsPromotion`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsPromotionDescriptor = $convert.base64Decode(
    'ChFTZXR0aW5nc1Byb21vdGlvbhIYCgdlbmFibGVkGAEgASgIUgdlbmFibGVkEhIKBGVhY2gYAi'
    'ABKBJSBGVhY2gSFgoGdGltaW5nGAMgASgSUgZ0aW1pbmcSFAoFYWZ0ZXIYBCABKBJSBWFmdGVy'
    'EhQKBW1vbnRoGAUgASgSUgVtb250aBIQCgNkYXkYBiABKBJSA2RheRIUCgViYXNpcxgHIAEoEl'
    'IFYmFzaXMSGQoFZXR5cGUYCCABKBJIAFIFZXR5cGWIAQESEgoEcnVsZRgJIAEoElIEcnVsZRIS'
    'CgRwYXNzGAogASgSUgRwYXNzEhsKBnBvaW50cxgLIAEoEkgBUgZwb2ludHOIAQESFgoGZW5vdW'
    'doGAwgASgSUgZlbm91Z2gSEgoEYXV0bxgNIAEoCFIEYXV0b0IICgZfZXR5cGVCCQoHX3BvaW50'
    'cw==');

@$core.Deprecated('Use settingsPromotionGradeDescriptor instead')
const SettingsPromotionGrade$json = {
  '1': 'SettingsPromotionGrade',
  '2': [
    {'1': 'grade', '3': 1, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'rule', '3': 2, '4': 1, '5': 18, '9': 0, '10': 'rule', '17': true},
    {'1': 'pass', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'pass', '17': true},
    {
      '1': 'points',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'points',
      '17': true
    },
    {'1': 'skip', '3': 5, '4': 1, '5': 8, '9': 3, '10': 'skip', '17': true},
    {'1': 'clear', '3': 6, '4': 1, '5': 8, '9': 4, '10': 'clear', '17': true},
  ],
  '8': [
    {'1': '_rule'},
    {'1': '_pass'},
    {'1': '_points'},
    {'1': '_skip'},
    {'1': '_clear'},
  ],
};

/// Descriptor for `SettingsPromotionGrade`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsPromotionGradeDescriptor = $convert.base64Decode(
    'ChZTZXR0aW5nc1Byb21vdGlvbkdyYWRlEhQKBWdyYWRlGAEgASgMUgVncmFkZRIXCgRydWxlGA'
    'IgASgSSABSBHJ1bGWIAQESFwoEcGFzcxgDIAEoEkgBUgRwYXNziAEBEhsKBnBvaW50cxgEIAEo'
    'EkgCUgZwb2ludHOIAQESFwoEc2tpcBgFIAEoCEgDUgRza2lwiAEBEhkKBWNsZWFyGAYgASgISA'
    'RSBWNsZWFyiAEBQgcKBV9ydWxlQgcKBV9wYXNzQgkKB19wb2ludHNCBwoFX3NraXBCCAoGX2Ns'
    'ZWFy');

@$core.Deprecated('Use settingsGradingDescriptor instead')
const SettingsGrading$json = {
  '1': 'SettingsGrading',
  '2': [
    {'1': 'grade', '3': 1, '4': 1, '5': 12, '10': 'grade'},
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
      '1': 'rows',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.SettingsGrading.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [SettingsGrading_RowsItem$json],
  '8': [
    {'1': '_subject'},
  ],
};

@$core.Deprecated('Use settingsGradingDescriptor instead')
const SettingsGrading_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'label', '3': 1, '4': 1, '5': 9, '10': 'label'},
    {'1': 'min', '3': 2, '4': 1, '5': 18, '10': 'min'},
    {'1': 'max', '3': 3, '4': 1, '5': 18, '10': 'max'},
    {'1': 'points', '3': 4, '4': 1, '5': 18, '10': 'points'},
    {
      '1': 'colour',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'colour',
      '17': true
    },
  ],
  '8': [
    {'1': '_colour'},
  ],
};

/// Descriptor for `SettingsGrading`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsGradingDescriptor = $convert.base64Decode(
    'Cg9TZXR0aW5nc0dyYWRpbmcSFAoFZ3JhZGUYASABKAxSBWdyYWRlEh0KB3N1YmplY3QYAiABKA'
    'xIAFIHc3ViamVjdIgBARI+CgRyb3dzGAMgAygLMiouZWR1eGFsLnNjaG9vbC52MS5TZXR0aW5n'
    'c0dyYWRpbmcuUm93c0l0ZW1SBHJvd3MahAEKCFJvd3NJdGVtEhQKBWxhYmVsGAEgASgJUgVsYW'
    'JlbBIQCgNtaW4YAiABKBJSA21pbhIQCgNtYXgYAyABKBJSA21heBIWCgZwb2ludHMYBCABKBJS'
    'BnBvaW50cxIbCgZjb2xvdXIYBSABKBJIAFIGY29sb3VyiAEBQgkKB19jb2xvdXJCCgoIX3N1Ym'
    'plY3Q=');

@$core.Deprecated('Use settingsGradingCopyDescriptor instead')
const SettingsGradingCopy$json = {
  '1': 'SettingsGradingCopy',
  '2': [
    {'1': 'grade', '3': 1, '4': 1, '5': 12, '10': 'grade'},
    {
      '1': 'subject',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'subject',
      '17': true
    },
    {'1': 'to', '3': 3, '4': 3, '5': 12, '10': 'to'},
    {'1': 'all', '3': 4, '4': 1, '5': 8, '9': 1, '10': 'all', '17': true},
  ],
  '8': [
    {'1': '_subject'},
    {'1': '_all'},
  ],
};

/// Descriptor for `SettingsGradingCopy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsGradingCopyDescriptor = $convert.base64Decode(
    'ChNTZXR0aW5nc0dyYWRpbmdDb3B5EhQKBWdyYWRlGAEgASgMUgVncmFkZRIdCgdzdWJqZWN0GA'
    'IgASgMSABSB3N1YmplY3SIAQESDgoCdG8YAyADKAxSAnRvEhUKA2FsbBgEIAEoCEgBUgNhbGyI'
    'AQFCCgoIX3N1YmplY3RCBgoEX2FsbA==');

@$core.Deprecated('Use settingsGradingResetDescriptor instead')
const SettingsGradingReset$json = {
  '1': 'SettingsGradingReset',
  '2': [
    {'1': 'grade', '3': 1, '4': 1, '5': 12, '10': 'grade'},
    {
      '1': 'subject',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'subject',
      '17': true
    },
    {'1': 'all', '3': 3, '4': 1, '5': 8, '9': 1, '10': 'all', '17': true},
  ],
  '8': [
    {'1': '_subject'},
    {'1': '_all'},
  ],
};

/// Descriptor for `SettingsGradingReset`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List settingsGradingResetDescriptor = $convert.base64Decode(
    'ChRTZXR0aW5nc0dyYWRpbmdSZXNldBIUCgVncmFkZRgBIAEoDFIFZ3JhZGUSHQoHc3ViamVjdB'
    'gCIAEoDEgAUgdzdWJqZWN0iAEBEhUKA2FsbBgDIAEoCEgBUgNhbGyIAQFCCgoIX3N1YmplY3RC'
    'BgoEX2FsbA==');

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
    {
      '1': 'account',
      '3': 10,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'account',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_department'},
    {'1': '_note'},
    {'1': '_account'},
  ],
};

/// Descriptor for `ExpensesPost`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List expensesPostDescriptor = $convert.base64Decode(
    'CgxFeHBlbnNlc1Bvc3QSDgoCaWQYASABKAxSAmlkEhoKCGNhdGVnb3J5GAIgASgMUghjYXRlZ2'
    '9yeRIQCgNkYXkYAyABKBJSA2RheRIWCgZhbW91bnQYBCABKBJSBmFtb3VudBIUCgVwYXllZRgF'
    'IAEoCVIFcGF5ZWUSFgoGbWV0aG9kGAYgASgSUgZtZXRob2QSIQoJcmVmZXJlbmNlGAcgASgJSA'
    'BSCXJlZmVyZW5jZYgBARIjCgpkZXBhcnRtZW50GAggASgMSAFSCmRlcGFydG1lbnSIAQESFwoE'
    'bm90ZRgJIAEoCUgCUgRub3RliAEBEh0KB2FjY291bnQYCiABKAxIA1IHYWNjb3VudIgBAUIMCg'
    'pfcmVmZXJlbmNlQg0KC19kZXBhcnRtZW50QgcKBV9ub3RlQgoKCF9hY2NvdW50');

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
    {'1': 'area', '3': 6, '4': 1, '5': 9, '9': 3, '10': 'area', '17': true},
  ],
  '8': [
    {'1': '_department'},
    {'1': '_category'},
    {'1': '_payee'},
    {'1': '_area'},
  ],
};

/// Descriptor for `PurchasesCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List purchasesCreateDescriptor = $convert.base64Decode(
    'Cg9QdXJjaGFzZXNDcmVhdGUSDgoCaWQYASABKAxSAmlkEhQKBXRpdGxlGAIgASgJUgV0aXRsZR'
    'IjCgpkZXBhcnRtZW50GAMgASgMSABSCmRlcGFydG1lbnSIAQESHwoIY2F0ZWdvcnkYBCABKAxI'
    'AVIIY2F0ZWdvcnmIAQESGQoFcGF5ZWUYBSABKAlIAlIFcGF5ZWWIAQESFwoEYXJlYRgGIAEoCU'
    'gDUgRhcmVhiAEBQg0KC19kZXBhcnRtZW50QgsKCV9jYXRlZ29yeUIICgZfcGF5ZWVCBwoFX2Fy'
    'ZWE=');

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
  ],
  '8': [
    {'1': '_amount'},
    {'1': '_months'},
    {'1': '_note'},
  ],
};

/// Descriptor for `AdvancesApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancesApproveDescriptor = $convert.base64Decode(
    'Cg9BZHZhbmNlc0FwcHJvdmUSDgoCaWQYASABKAxSAmlkEhsKBmFtb3VudBgCIAEoEkgAUgZhbW'
    '91bnSIAQESGwoGbW9udGhzGAMgASgSSAFSBm1vbnRoc4gBARIXCgRub3RlGAQgASgJSAJSBG5v'
    'dGWIAQFCCQoHX2Ftb3VudEIJCgdfbW9udGhzQgcKBV9ub3Rl');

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

@$core.Deprecated('Use ownQuestionsAddDescriptor instead')
const OwnQuestionsAdd$json = {
  '1': 'OwnQuestionsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'lesson', '3': 2, '4': 1, '5': 12, '10': 'lesson'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'difficulty', '3': 4, '4': 1, '5': 18, '10': 'difficulty'},
    {'1': 'version', '3': 5, '4': 1, '5': 12, '10': 'version'},
    {'1': 'body', '3': 6, '4': 1, '5': 9, '10': 'body'},
  ],
};

/// Descriptor for `OwnQuestionsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ownQuestionsAddDescriptor = $convert.base64Decode(
    'Cg9Pd25RdWVzdGlvbnNBZGQSDgoCaWQYASABKAxSAmlkEhYKBmxlc3NvbhgCIAEoDFIGbGVzc2'
    '9uEhIKBGtpbmQYAyABKBJSBGtpbmQSHgoKZGlmZmljdWx0eRgEIAEoElIKZGlmZmljdWx0eRIY'
    'Cgd2ZXJzaW9uGAUgASgMUgd2ZXJzaW9uEhIKBGJvZHkYBiABKAlSBGJvZHk=');

@$core.Deprecated('Use ownQuestionsEditDescriptor instead')
const OwnQuestionsEdit$json = {
  '1': 'OwnQuestionsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'version', '3': 2, '4': 1, '5': 12, '10': 'version'},
    {'1': 'body', '3': 3, '4': 1, '5': 9, '10': 'body'},
    {'1': 'kind', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'kind', '17': true},
    {
      '1': 'difficulty',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'difficulty',
      '17': true
    },
  ],
  '8': [
    {'1': '_kind'},
    {'1': '_difficulty'},
  ],
};

/// Descriptor for `OwnQuestionsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ownQuestionsEditDescriptor = $convert.base64Decode(
    'ChBPd25RdWVzdGlvbnNFZGl0Eg4KAmlkGAEgASgMUgJpZBIYCgd2ZXJzaW9uGAIgASgMUgd2ZX'
    'JzaW9uEhIKBGJvZHkYAyABKAlSBGJvZHkSFwoEa2luZBgEIAEoEkgAUgRraW5kiAEBEiMKCmRp'
    'ZmZpY3VsdHkYBSABKBJIAVIKZGlmZmljdWx0eYgBAUIHCgVfa2luZEINCgtfZGlmZmljdWx0eQ'
    '==');

@$core.Deprecated('Use ownQuestionsArchiveDescriptor instead')
const OwnQuestionsArchive$json = {
  '1': 'OwnQuestionsArchive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `OwnQuestionsArchive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ownQuestionsArchiveDescriptor = $convert
    .base64Decode('ChNPd25RdWVzdGlvbnNBcmNoaXZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use ownQuestionsRestoreDescriptor instead')
const OwnQuestionsRestore$json = {
  '1': 'OwnQuestionsRestore',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `OwnQuestionsRestore`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ownQuestionsRestoreDescriptor = $convert
    .base64Decode('ChNPd25RdWVzdGlvbnNSZXN0b3JlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use ownQuestionsDeleteDescriptor instead')
const OwnQuestionsDelete$json = {
  '1': 'OwnQuestionsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `OwnQuestionsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ownQuestionsDeleteDescriptor =
    $convert.base64Decode('ChJPd25RdWVzdGlvbnNEZWxldGUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use ownQuestionsUseDescriptor instead')
const OwnQuestionsUse$json = {
  '1': 'OwnQuestionsUse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'version', '3': 2, '4': 1, '5': 12, '10': 'version'},
  ],
};

/// Descriptor for `OwnQuestionsUse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ownQuestionsUseDescriptor = $convert.base64Decode(
    'Cg9Pd25RdWVzdGlvbnNVc2USDgoCaWQYASABKAxSAmlkEhgKB3ZlcnNpb24YAiABKAxSB3Zlcn'
    'Npb24=');

@$core.Deprecated('Use commentsSendDescriptor instead')
const CommentsSend$json = {
  '1': 'CommentsSend',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'lesson', '3': 3, '4': 1, '5': 12, '10': 'lesson'},
    {'1': 'item', '3': 4, '4': 1, '5': 12, '10': 'item'},
    {'1': 'version', '3': 5, '4': 1, '5': 12, '10': 'version'},
    {'1': 'part', '3': 6, '4': 1, '5': 9, '9': 0, '10': 'part', '17': true},
    {'1': 'reason', '3': 7, '4': 1, '5': 18, '10': 'reason'},
    {'1': 'body', '3': 8, '4': 1, '5': 9, '10': 'body'},
  ],
  '8': [
    {'1': '_part'},
  ],
};

/// Descriptor for `CommentsSend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List commentsSendDescriptor = $convert.base64Decode(
    'CgxDb21tZW50c1NlbmQSDgoCaWQYASABKAxSAmlkEhIKBGtpbmQYAiABKBJSBGtpbmQSFgoGbG'
    'Vzc29uGAMgASgMUgZsZXNzb24SEgoEaXRlbRgEIAEoDFIEaXRlbRIYCgd2ZXJzaW9uGAUgASgM'
    'Ugd2ZXJzaW9uEhcKBHBhcnQYBiABKAlIAFIEcGFydIgBARIWCgZyZWFzb24YByABKBJSBnJlYX'
    'NvbhISCgRib2R5GAggASgJUgRib2R5QgcKBV9wYXJ0');

@$core.Deprecated('Use questionFixesCorrectDescriptor instead')
const QuestionFixesCorrect$json = {
  '1': 'QuestionFixesCorrect',
  '2': [
    {'1': 'question', '3': 1, '4': 1, '5': 12, '10': 'question'},
    {'1': 'version', '3': 2, '4': 1, '5': 12, '10': 'version'},
    {'1': 'lesson', '3': 3, '4': 1, '5': 12, '10': 'lesson'},
    {
      '1': 'parent',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'parent',
      '17': true
    },
    {'1': 'body', '3': 5, '4': 1, '5': 9, '10': 'body'},
  ],
  '8': [
    {'1': '_parent'},
  ],
};

/// Descriptor for `QuestionFixesCorrect`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List questionFixesCorrectDescriptor = $convert.base64Decode(
    'ChRRdWVzdGlvbkZpeGVzQ29ycmVjdBIaCghxdWVzdGlvbhgBIAEoDFIIcXVlc3Rpb24SGAoHdm'
    'Vyc2lvbhgCIAEoDFIHdmVyc2lvbhIWCgZsZXNzb24YAyABKAxSBmxlc3NvbhIbCgZwYXJlbnQY'
    'BCABKAxIAFIGcGFyZW50iAEBEhIKBGJvZHkYBSABKAlSBGJvZHlCCQoHX3BhcmVudA==');

@$core.Deprecated('Use questionFixesRestoreDescriptor instead')
const QuestionFixesRestore$json = {
  '1': 'QuestionFixesRestore',
  '2': [
    {'1': 'question', '3': 1, '4': 1, '5': 12, '10': 'question'},
    {'1': 'version', '3': 2, '4': 1, '5': 12, '10': 'version'},
    {'1': 'lesson', '3': 3, '4': 1, '5': 12, '10': 'lesson'},
    {'1': 'old', '3': 4, '4': 1, '5': 12, '10': 'old'},
  ],
};

/// Descriptor for `QuestionFixesRestore`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List questionFixesRestoreDescriptor = $convert.base64Decode(
    'ChRRdWVzdGlvbkZpeGVzUmVzdG9yZRIaCghxdWVzdGlvbhgBIAEoDFIIcXVlc3Rpb24SGAoHdm'
    'Vyc2lvbhgCIAEoDFIHdmVyc2lvbhIWCgZsZXNzb24YAyABKAxSBmxlc3NvbhIQCgNvbGQYBCAB'
    'KAxSA29sZA==');

@$core.Deprecated('Use questionFixesUseEduxalDescriptor instead')
const QuestionFixesUseEduxal$json = {
  '1': 'QuestionFixesUseEduxal',
  '2': [
    {'1': 'question', '3': 1, '4': 1, '5': 12, '10': 'question'},
    {'1': 'lesson', '3': 2, '4': 1, '5': 12, '10': 'lesson'},
  ],
};

/// Descriptor for `QuestionFixesUseEduxal`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List questionFixesUseEduxalDescriptor =
    $convert.base64Decode(
        'ChZRdWVzdGlvbkZpeGVzVXNlRWR1eGFsEhoKCHF1ZXN0aW9uGAEgASgMUghxdWVzdGlvbhIWCg'
        'ZsZXNzb24YAiABKAxSBmxlc3Nvbg==');

@$core.Deprecated('Use questionFixesKeepOwnDescriptor instead')
const QuestionFixesKeepOwn$json = {
  '1': 'QuestionFixesKeepOwn',
  '2': [
    {'1': 'question', '3': 1, '4': 1, '5': 12, '10': 'question'},
    {'1': 'lesson', '3': 2, '4': 1, '5': 12, '10': 'lesson'},
  ],
};

/// Descriptor for `QuestionFixesKeepOwn`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List questionFixesKeepOwnDescriptor = $convert.base64Decode(
    'ChRRdWVzdGlvbkZpeGVzS2VlcE93bhIaCghxdWVzdGlvbhgBIAEoDFIIcXVlc3Rpb24SFgoGbG'
    'Vzc29uGAIgASgMUgZsZXNzb24=');

@$core.Deprecated('Use questionNewsChooseDescriptor instead')
const QuestionNewsChoose$json = {
  '1': 'QuestionNewsChoose',
  '2': [
    {'1': 'item', '3': 1, '4': 1, '5': 12, '10': 'item'},
    {'1': 'question', '3': 2, '4': 1, '5': 12, '10': 'question'},
    {'1': 'version', '3': 3, '4': 1, '5': 12, '10': 'version'},
    {'1': 'choice', '3': 4, '4': 1, '5': 18, '10': 'choice'},
  ],
};

/// Descriptor for `QuestionNewsChoose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List questionNewsChooseDescriptor = $convert.base64Decode(
    'ChJRdWVzdGlvbk5ld3NDaG9vc2USEgoEaXRlbRgBIAEoDFIEaXRlbRIaCghxdWVzdGlvbhgCIA'
    'EoDFIIcXVlc3Rpb24SGAoHdmVyc2lvbhgDIAEoDFIHdmVyc2lvbhIWCgZjaG9pY2UYBCABKBJS'
    'BmNob2ljZQ==');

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

@$core.Deprecated('Use assetsManyDescriptor instead')
const AssetsMany$json = {
  '1': 'AssetsMany',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'prefix', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'prefix', '17': true},
    {'1': 'count', '3': 3, '4': 1, '5': 18, '10': 'count'},
    {'1': 'category', '3': 4, '4': 1, '5': 9, '10': 'category'},
    {'1': 'place', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'place', '17': true},
    {'1': 'condition', '3': 6, '4': 1, '5': 18, '10': 'condition'},
    {'1': 'cost', '3': 7, '4': 1, '5': 18, '9': 2, '10': 'cost', '17': true},
    {
      '1': 'bought',
      '3': 8,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'bought',
      '17': true
    },
    {'1': 'note', '3': 9, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_prefix'},
    {'1': '_place'},
    {'1': '_cost'},
    {'1': '_bought'},
    {'1': '_note'},
  ],
};

/// Descriptor for `AssetsMany`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List assetsManyDescriptor = $convert.base64Decode(
    'CgpBc3NldHNNYW55EhIKBG5hbWUYASABKAlSBG5hbWUSGwoGcHJlZml4GAIgASgJSABSBnByZW'
    'ZpeIgBARIUCgVjb3VudBgDIAEoElIFY291bnQSGgoIY2F0ZWdvcnkYBCABKAlSCGNhdGVnb3J5'
    'EhkKBXBsYWNlGAUgASgJSAFSBXBsYWNliAEBEhwKCWNvbmRpdGlvbhgGIAEoElIJY29uZGl0aW'
    '9uEhcKBGNvc3QYByABKBJIAlIEY29zdIgBARIbCgZib3VnaHQYCCABKBJIA1IGYm91Z2h0iAEB'
    'EhcKBG5vdGUYCSABKAlIBFIEbm90ZYgBAUIJCgdfcHJlZml4QggKBl9wbGFjZUIHCgVfY29zdE'
    'IJCgdfYm91Z2h0QgcKBV9ub3Rl');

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
    {'1': 'isbn', '3': 7, '4': 1, '5': 9, '9': 5, '10': 'isbn', '17': true},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_author'},
    {'1': '_subject'},
    {'1': '_category'},
    {'1': '_shelf'},
    {'1': '_isbn'},
  ],
};

/// Descriptor for `BooksEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List booksEditDescriptor = $convert.base64Decode(
    'CglCb29rc0VkaXQSDgoCaWQYASABKAxSAmlkEhkKBXRpdGxlGAIgASgJSABSBXRpdGxliAEBEh'
    'sKBmF1dGhvchgDIAEoCUgBUgZhdXRob3KIAQESHQoHc3ViamVjdBgEIAEoCUgCUgdzdWJqZWN0'
    'iAEBEh8KCGNhdGVnb3J5GAUgASgJSANSCGNhdGVnb3J5iAEBEhkKBXNoZWxmGAYgASgJSARSBX'
    'NoZWxmiAEBEhcKBGlzYm4YByABKAlIBVIEaXNibogBAUIICgZfdGl0bGVCCQoHX2F1dGhvckIK'
    'Cghfc3ViamVjdEILCglfY2F0ZWdvcnlCCAoGX3NoZWxmQgcKBV9pc2Ju');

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

@$core.Deprecated('Use copiesMakeDescriptor instead')
const CopiesMake$json = {
  '1': 'CopiesMake',
  '2': [
    {'1': 'book', '3': 1, '4': 1, '5': 12, '10': 'book'},
    {'1': 'count', '3': 2, '4': 1, '5': 18, '10': 'count'},
    {'1': 'prefix', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'prefix', '17': true},
    {'1': 'shelf', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'shelf', '17': true},
  ],
  '8': [
    {'1': '_prefix'},
    {'1': '_shelf'},
  ],
};

/// Descriptor for `CopiesMake`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List copiesMakeDescriptor = $convert.base64Decode(
    'CgpDb3BpZXNNYWtlEhIKBGJvb2sYASABKAxSBGJvb2sSFAoFY291bnQYAiABKBJSBWNvdW50Eh'
    'sKBnByZWZpeBgDIAEoCUgAUgZwcmVmaXiIAQESGQoFc2hlbGYYBCABKAlIAVIFc2hlbGaIAQFC'
    'CQoHX3ByZWZpeEIICgZfc2hlbGY=');

@$core.Deprecated('Use copiesWithdrawDescriptor instead')
const CopiesWithdraw$json = {
  '1': 'CopiesWithdraw',
  '2': [
    {'1': 'book', '3': 1, '4': 1, '5': 12, '10': 'book'},
    {'1': 'count', '3': 2, '4': 1, '5': 18, '10': 'count'},
  ],
};

/// Descriptor for `CopiesWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List copiesWithdrawDescriptor = $convert.base64Decode(
    'Cg5Db3BpZXNXaXRoZHJhdxISCgRib29rGAEgASgMUgRib29rEhQKBWNvdW50GAIgASgSUgVjb3'
    'VudA==');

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
    {
      '1': 'cubes',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.HousesAdd.CubesItem',
      '10': 'cubes'
    },
  ],
  '3': [HousesAdd_CubesItem$json],
};

@$core.Deprecated('Use housesAddDescriptor instead')
const HousesAdd_CubesItem$json = {
  '1': 'CubesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'capacity', '3': 3, '4': 1, '5': 18, '10': 'capacity'},
    {
      '1': 'gender',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'gender',
      '17': true
    },
  ],
  '8': [
    {'1': '_gender'},
  ],
};

/// Descriptor for `HousesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List housesAddDescriptor = $convert.base64Decode(
    'CglIb3VzZXNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSFgoGZ2VuZG'
    'VyGAMgASgSUgZnZW5kZXISOwoFY3ViZXMYBCADKAsyJS5lZHV4YWwuc2Nob29sLnYxLkhvdXNl'
    'c0FkZC5DdWJlc0l0ZW1SBWN1YmVzGnMKCUN1YmVzSXRlbRIOCgJpZBgBIAEoDFICaWQSEgoEbm'
    'FtZRgCIAEoCVIEbmFtZRIaCghjYXBhY2l0eRgDIAEoElIIY2FwYWNpdHkSGwoGZ2VuZGVyGAQg'
    'ASgSSABSBmdlbmRlcogBAUIJCgdfZ2VuZGVy');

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
    {
      '1': 'gender',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'gender',
      '17': true
    },
  ],
  '8': [
    {'1': '_gender'},
  ],
};

/// Descriptor for `CubesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cubesAddDescriptor = $convert.base64Decode(
    'CghDdWJlc0FkZBIOCgJpZBgBIAEoDFICaWQSFAoFaG91c2UYAiABKAxSBWhvdXNlEhIKBG5hbW'
    'UYAyABKAlSBG5hbWUSGgoIY2FwYWNpdHkYBCABKBJSCGNhcGFjaXR5EhsKBmdlbmRlchgFIAEo'
    'EkgAUgZnZW5kZXKIAQFCCQoHX2dlbmRlcg==');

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
    {
      '1': 'gender',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'gender',
      '17': true
    },
  ],
  '8': [
    {'1': '_name'},
    {'1': '_capacity'},
    {'1': '_gender'},
  ],
};

/// Descriptor for `CubesEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cubesEditDescriptor = $convert.base64Decode(
    'CglDdWJlc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBARIfCg'
    'hjYXBhY2l0eRgDIAEoEkgBUghjYXBhY2l0eYgBARIbCgZnZW5kZXIYBCABKBJIAlIGZ2VuZGVy'
    'iAEBQgcKBV9uYW1lQgsKCV9jYXBhY2l0eUIJCgdfZ2VuZGVy');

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

@$core.Deprecated('Use bedsFillDescriptor instead')
const BedsFill$json = {
  '1': 'BedsFill',
  '2': [
    {'1': 'cube', '3': 1, '4': 1, '5': 12, '10': 'cube'},
    {'1': 'term', '3': 2, '4': 1, '5': 12, '10': 'term'},
    {'1': 'move', '3': 3, '4': 1, '5': 8, '10': 'move'},
    {
      '1': 'students',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.BedsFill.StudentsItem',
      '10': 'students'
    },
  ],
  '3': [BedsFill_StudentsItem$json],
};

@$core.Deprecated('Use bedsFillDescriptor instead')
const BedsFill_StudentsItem$json = {
  '1': 'StudentsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
  ],
};

/// Descriptor for `BedsFill`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bedsFillDescriptor = $convert.base64Decode(
    'CghCZWRzRmlsbBISCgRjdWJlGAEgASgMUgRjdWJlEhIKBHRlcm0YAiABKAxSBHRlcm0SEgoEbW'
    '92ZRgDIAEoCFIEbW92ZRJDCghzdHVkZW50cxgEIAMoCzInLmVkdXhhbC5zY2hvb2wudjEuQmVk'
    'c0ZpbGwuU3R1ZGVudHNJdGVtUghzdHVkZW50cxo4CgxTdHVkZW50c0l0ZW0SDgoCaWQYASABKA'
    'xSAmlkEhgKB3N0dWRlbnQYAiABKAxSB3N0dWRlbnQ=');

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

@$core.Deprecated('Use idcardSetDescriptor instead')
const IdcardSet$json = {
  '1': 'IdcardSet',
  '2': [
    {'1': 'design', '3': 1, '4': 1, '5': 18, '10': 'design'},
    {'1': 'colors', '3': 2, '4': 1, '5': 9, '10': 'colors'},
    {
      '1': 'contact',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'contact',
      '17': true
    },
  ],
  '8': [
    {'1': '_contact'},
  ],
};

/// Descriptor for `IdcardSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List idcardSetDescriptor = $convert.base64Decode(
    'CglJZGNhcmRTZXQSFgoGZGVzaWduGAEgASgSUgZkZXNpZ24SFgoGY29sb3JzGAIgASgJUgZjb2'
    'xvcnMSHQoHY29udGFjdBgDIAEoCUgAUgdjb250YWN0iAEBQgoKCF9jb250YWN0');

@$core.Deprecated('Use idcardResetDescriptor instead')
const IdcardReset$json = {
  '1': 'IdcardReset',
};

/// Descriptor for `IdcardReset`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List idcardResetDescriptor =
    $convert.base64Decode('CgtJZGNhcmRSZXNldA==');

@$core.Deprecated('Use specialtiesSetDescriptor instead')
const SpecialtiesSet$json = {
  '1': 'SpecialtiesSet',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {
      '1': 'names',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.SpecialtiesSet.NamesItem',
      '10': 'names'
    },
  ],
  '3': [SpecialtiesSet_NamesItem$json],
};

@$core.Deprecated('Use specialtiesSetDescriptor instead')
const SpecialtiesSet_NamesItem$json = {
  '1': 'NamesItem',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `SpecialtiesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List specialtiesSetDescriptor = $convert.base64Decode(
    'Cg5TcGVjaWFsdGllc1NldBISCgR1c2VyGAEgASgMUgR1c2VyEkAKBW5hbWVzGAIgAygLMiouZW'
    'R1eGFsLnNjaG9vbC52MS5TcGVjaWFsdGllc1NldC5OYW1lc0l0ZW1SBW5hbWVzGh8KCU5hbWVz'
    'SXRlbRISCgRuYW1lGAEgASgJUgRuYW1l');

@$core.Deprecated('Use subjectGroupsAddDescriptor instead')
const SubjectGroupsAdd$json = {
  '1': 'SubjectGroupsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'count', '3': 4, '4': 1, '5': 18, '10': 'count'},
  ],
};

/// Descriptor for `SubjectGroupsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectGroupsAddDescriptor = $convert.base64Decode(
    'ChBTdWJqZWN0R3JvdXBzQWRkEg4KAmlkGAEgASgMUgJpZBIUCgVncmFkZRgCIAEoDFIFZ3JhZG'
    'USEgoEbmFtZRgDIAEoCVIEbmFtZRIUCgVjb3VudBgEIAEoElIFY291bnQ=');

@$core.Deprecated('Use subjectGroupsEditDescriptor instead')
const SubjectGroupsEdit$json = {
  '1': 'SubjectGroupsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'count', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'count', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_count'},
  ],
};

/// Descriptor for `SubjectGroupsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectGroupsEditDescriptor = $convert.base64Decode(
    'ChFTdWJqZWN0R3JvdXBzRWRpdBIOCgJpZBgBIAEoDFICaWQSFwoEbmFtZRgCIAEoCUgAUgRuYW'
    '1liAEBEhkKBWNvdW50GAMgASgSSAFSBWNvdW50iAEBQgcKBV9uYW1lQggKBl9jb3VudA==');

@$core.Deprecated('Use subjectGroupsRemoveDescriptor instead')
const SubjectGroupsRemove$json = {
  '1': 'SubjectGroupsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SubjectGroupsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List subjectGroupsRemoveDescriptor = $convert
    .base64Decode('ChNTdWJqZWN0R3JvdXBzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use takesChooseDescriptor instead')
const TakesChoose$json = {
  '1': 'TakesChoose',
  '2': [
    {'1': 'students', '3': 1, '4': 3, '5': 12, '10': 'students'},
    {'1': 'add', '3': 2, '4': 3, '5': 12, '10': 'add'},
    {'1': 'remove', '3': 3, '4': 3, '5': 12, '10': 'remove'},
  ],
};

/// Descriptor for `TakesChoose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List takesChooseDescriptor = $convert.base64Decode(
    'CgtUYWtlc0Nob29zZRIaCghzdHVkZW50cxgBIAMoDFIIc3R1ZGVudHMSEAoDYWRkGAIgAygMUg'
    'NhZGQSFgoGcmVtb3ZlGAMgAygMUgZyZW1vdmU=');

@$core.Deprecated('Use jointsMakeDescriptor instead')
const JointsMake$json = {
  '1': 'JointsMake',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'colour',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'colour',
      '17': true
    },
    {'1': 'weekly', '3': 5, '4': 1, '5': 18, '10': 'weekly'},
    {'1': 'doubles', '3': 6, '4': 1, '5': 18, '10': 'doubles'},
    {'1': 'classes', '3': 7, '4': 3, '5': 12, '10': 'classes'},
    {
      '1': 'members',
      '3': 8,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JointsMake.MembersItem',
      '10': 'members'
    },
    {
      '1': 'allocs',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JointsMake.AllocsItem',
      '10': 'allocs'
    },
  ],
  '3': [JointsMake_MembersItem$json, JointsMake_AllocsItem$json],
  '8': [
    {'1': '_colour'},
  ],
};

@$core.Deprecated('Use jointsMakeDescriptor instead')
const JointsMake_MembersItem$json = {
  '1': 'MembersItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'teacher', '3': 3, '4': 1, '5': 12, '10': 'teacher'},
    {'1': 'room', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'room', '17': true},
  ],
  '8': [
    {'1': '_room'},
  ],
};

@$core.Deprecated('Use jointsMakeDescriptor instead')
const JointsMake_AllocsItem$json = {
  '1': 'AllocsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'member', '3': 3, '4': 1, '5': 12, '10': 'member'},
  ],
};

/// Descriptor for `JointsMake`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsMakeDescriptor = $convert.base64Decode(
    'CgpKb2ludHNNYWtlEg4KAmlkGAEgASgMUgJpZBIUCgVncmFkZRgCIAEoDFIFZ3JhZGUSEgoEbm'
    'FtZRgDIAEoCVIEbmFtZRIbCgZjb2xvdXIYBCABKBJIAFIGY29sb3VyiAEBEhYKBndlZWtseRgF'
    'IAEoElIGd2Vla2x5EhgKB2RvdWJsZXMYBiABKBJSB2RvdWJsZXMSGAoHY2xhc3NlcxgHIAMoDF'
    'IHY2xhc3NlcxJCCgdtZW1iZXJzGAggAygLMiguZWR1eGFsLnNjaG9vbC52MS5Kb2ludHNNYWtl'
    'Lk1lbWJlcnNJdGVtUgdtZW1iZXJzEj8KBmFsbG9jcxgJIAMoCzInLmVkdXhhbC5zY2hvb2wudj'
    'EuSm9pbnRzTWFrZS5BbGxvY3NJdGVtUgZhbGxvY3MacwoLTWVtYmVyc0l0ZW0SDgoCaWQYASAB'
    'KAxSAmlkEhgKB3N1YmplY3QYAiABKAxSB3N1YmplY3QSGAoHdGVhY2hlchgDIAEoDFIHdGVhY2'
    'hlchIXCgRyb29tGAQgASgJSABSBHJvb22IAQFCBwoFX3Jvb20aTAoKQWxsb2NzSXRlbRIOCgJp'
    'ZBgBIAEoDFICaWQSFgoGc3RyZWFtGAIgASgMUgZzdHJlYW0SFgoGbWVtYmVyGAMgASgMUgZtZW'
    '1iZXJCCQoHX2NvbG91cg==');

@$core.Deprecated('Use jointsEditDescriptor instead')
const JointsEdit$json = {
  '1': 'JointsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'colour',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'colour',
      '17': true
    },
    {
      '1': 'weekly',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'weekly',
      '17': true
    },
    {
      '1': 'doubles',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'doubles',
      '17': true
    },
    {'1': 'clear', '3': 6, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_colour'},
    {'1': '_weekly'},
    {'1': '_doubles'},
  ],
};

/// Descriptor for `JointsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsEditDescriptor = $convert.base64Decode(
    'CgpKb2ludHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIXCgRuYW1lGAIgASgJSABSBG5hbWWIAQESGw'
    'oGY29sb3VyGAMgASgSSAFSBmNvbG91cogBARIbCgZ3ZWVrbHkYBCABKBJIAlIGd2Vla2x5iAEB'
    'Eh0KB2RvdWJsZXMYBSABKBJIA1IHZG91Ymxlc4gBARIUCgVjbGVhchgGIAMoElIFY2xlYXJCBw'
    'oFX25hbWVCCQoHX2NvbG91ckIJCgdfd2Vla2x5QgoKCF9kb3VibGVz');

@$core.Deprecated('Use jointsClassesDescriptor instead')
const JointsClasses$json = {
  '1': 'JointsClasses',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'classes', '3': 2, '4': 3, '5': 12, '10': 'classes'},
    {
      '1': 'allocs',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JointsClasses.AllocsItem',
      '10': 'allocs'
    },
  ],
  '3': [JointsClasses_AllocsItem$json],
};

@$core.Deprecated('Use jointsClassesDescriptor instead')
const JointsClasses_AllocsItem$json = {
  '1': 'AllocsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'member', '3': 3, '4': 1, '5': 12, '10': 'member'},
  ],
};

/// Descriptor for `JointsClasses`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsClassesDescriptor = $convert.base64Decode(
    'Cg1Kb2ludHNDbGFzc2VzEg4KAmlkGAEgASgMUgJpZBIYCgdjbGFzc2VzGAIgAygMUgdjbGFzc2'
    'VzEkIKBmFsbG9jcxgDIAMoCzIqLmVkdXhhbC5zY2hvb2wudjEuSm9pbnRzQ2xhc3Nlcy5BbGxv'
    'Y3NJdGVtUgZhbGxvY3MaTAoKQWxsb2NzSXRlbRIOCgJpZBgBIAEoDFICaWQSFgoGc3RyZWFtGA'
    'IgASgMUgZzdHJlYW0SFgoGbWVtYmVyGAMgASgMUgZtZW1iZXI=');

@$core.Deprecated('Use jointsMemberDescriptor instead')
const JointsMember$json = {
  '1': 'JointsMember',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'member', '3': 2, '4': 1, '5': 12, '10': 'member'},
    {'1': 'subject', '3': 3, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'teacher', '3': 4, '4': 1, '5': 12, '10': 'teacher'},
    {'1': 'room', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'room', '17': true},
    {
      '1': 'allocs',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JointsMember.AllocsItem',
      '10': 'allocs'
    },
  ],
  '3': [JointsMember_AllocsItem$json],
  '8': [
    {'1': '_room'},
  ],
};

@$core.Deprecated('Use jointsMemberDescriptor instead')
const JointsMember_AllocsItem$json = {
  '1': 'AllocsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'member', '3': 3, '4': 1, '5': 12, '10': 'member'},
  ],
};

/// Descriptor for `JointsMember`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsMemberDescriptor = $convert.base64Decode(
    'CgxKb2ludHNNZW1iZXISDgoCaWQYASABKAxSAmlkEhYKBm1lbWJlchgCIAEoDFIGbWVtYmVyEh'
    'gKB3N1YmplY3QYAyABKAxSB3N1YmplY3QSGAoHdGVhY2hlchgEIAEoDFIHdGVhY2hlchIXCgRy'
    'b29tGAUgASgJSABSBHJvb22IAQESQQoGYWxsb2NzGAYgAygLMikuZWR1eGFsLnNjaG9vbC52MS'
    '5Kb2ludHNNZW1iZXIuQWxsb2NzSXRlbVIGYWxsb2NzGkwKCkFsbG9jc0l0ZW0SDgoCaWQYASAB'
    'KAxSAmlkEhYKBnN0cmVhbRgCIAEoDFIGc3RyZWFtEhYKBm1lbWJlchgDIAEoDFIGbWVtYmVyQg'
    'cKBV9yb29t');

@$core.Deprecated('Use jointsUnmemberDescriptor instead')
const JointsUnmember$json = {
  '1': 'JointsUnmember',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'member', '3': 2, '4': 1, '5': 12, '10': 'member'},
  ],
};

/// Descriptor for `JointsUnmember`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsUnmemberDescriptor = $convert.base64Decode(
    'Cg5Kb2ludHNVbm1lbWJlchIOCgJpZBgBIAEoDFICaWQSFgoGbWVtYmVyGAIgASgMUgZtZW1iZX'
    'I=');

@$core.Deprecated('Use jointsAssignDescriptor instead')
const JointsAssign$json = {
  '1': 'JointsAssign',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'rows',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JointsAssign.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [JointsAssign_RowsItem$json],
};

@$core.Deprecated('Use jointsAssignDescriptor instead')
const JointsAssign_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {
      '1': 'member',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'member',
      '17': true
    },
  ],
  '8': [
    {'1': '_member'},
  ],
};

/// Descriptor for `JointsAssign`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsAssignDescriptor = $convert.base64Decode(
    'CgxKb2ludHNBc3NpZ24SDgoCaWQYASABKAxSAmlkEjsKBHJvd3MYAiADKAsyJy5lZHV4YWwuc2'
    'Nob29sLnYxLkpvaW50c0Fzc2lnbi5Sb3dzSXRlbVIEcm93cxpMCghSb3dzSXRlbRIYCgdzdHVk'
    'ZW50GAEgASgMUgdzdHVkZW50EhsKBm1lbWJlchgCIAEoDEgAUgZtZW1iZXKIAQFCCQoHX21lbW'
    'Jlcg==');

@$core.Deprecated('Use jointsRemoveDescriptor instead')
const JointsRemove$json = {
  '1': 'JointsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `JointsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsRemoveDescriptor =
    $convert.base64Decode('CgxKb2ludHNSZW1vdmUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use jointsPlaceDescriptor instead')
const JointsPlace$json = {
  '1': 'JointsPlace',
  '2': [
    {'1': 'timetable', '3': 1, '4': 1, '5': 12, '10': 'timetable'},
    {'1': 'joint', '3': 2, '4': 1, '5': 12, '10': 'joint'},
    {'1': 'day', '3': 3, '4': 1, '5': 18, '10': 'day'},
    {'1': 'period', '3': 4, '4': 1, '5': 12, '10': 'period'},
    {'1': 'span', '3': 5, '4': 1, '5': 18, '10': 'span'},
    {'1': 'week', '3': 6, '4': 1, '5': 18, '10': 'week'},
    {
      '1': 'slots',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JointsPlace.SlotsItem',
      '10': 'slots'
    },
  ],
  '3': [JointsPlace_SlotsItem$json],
};

@$core.Deprecated('Use jointsPlaceDescriptor instead')
const JointsPlace_SlotsItem$json = {
  '1': 'SlotsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'allocation', '3': 2, '4': 1, '5': 12, '10': 'allocation'},
    {'1': 'room', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'room', '17': true},
  ],
  '8': [
    {'1': '_room'},
  ],
};

/// Descriptor for `JointsPlace`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List jointsPlaceDescriptor = $convert.base64Decode(
    'CgtKb2ludHNQbGFjZRIcCgl0aW1ldGFibGUYASABKAxSCXRpbWV0YWJsZRIUCgVqb2ludBgCIA'
    'EoDFIFam9pbnQSEAoDZGF5GAMgASgSUgNkYXkSFgoGcGVyaW9kGAQgASgMUgZwZXJpb2QSEgoE'
    'c3BhbhgFIAEoElIEc3BhbhISCgR3ZWVrGAYgASgSUgR3ZWVrEj0KBXNsb3RzGAcgAygLMicuZW'
    'R1eGFsLnNjaG9vbC52MS5Kb2ludHNQbGFjZS5TbG90c0l0ZW1SBXNsb3RzGl0KCVNsb3RzSXRl'
    'bRIOCgJpZBgBIAEoDFICaWQSHgoKYWxsb2NhdGlvbhgCIAEoDFIKYWxsb2NhdGlvbhIXCgRyb2'
    '9tGAMgASgJSABSBHJvb22IAQFCBwoFX3Jvb20=');

@$core.Deprecated('Use limitTimesSetDescriptor instead')
const LimitTimesSet$json = {
  '1': 'LimitTimesSet',
  '2': [
    {'1': 'rule', '3': 1, '4': 1, '5': 12, '10': 'rule'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'periods',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'periods',
      '17': true
    },
  ],
  '8': [
    {'1': '_periods'},
  ],
};

/// Descriptor for `LimitTimesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List limitTimesSetDescriptor = $convert.base64Decode(
    'Cg1MaW1pdFRpbWVzU2V0EhIKBHJ1bGUYASABKAxSBHJ1bGUSEAoDZGF5GAIgASgSUgNkYXkSHQ'
    'oHcGVyaW9kcxgDIAEoEkgAUgdwZXJpb2RziAEBQgoKCF9wZXJpb2Rz');

@$core.Deprecated('Use limitTimesClearDescriptor instead')
const LimitTimesClear$json = {
  '1': 'LimitTimesClear',
  '2': [
    {'1': 'rule', '3': 1, '4': 1, '5': 12, '10': 'rule'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
  ],
};

/// Descriptor for `LimitTimesClear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List limitTimesClearDescriptor = $convert.base64Decode(
    'Cg9MaW1pdFRpbWVzQ2xlYXISEgoEcnVsZRgBIAEoDFIEcnVsZRIQCgNkYXkYAiABKBJSA2RheQ'
    '==');

@$core.Deprecated('Use deptMeetingsPlanDescriptor instead')
const DeptMeetingsPlan$json = {
  '1': 'DeptMeetingsPlan',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'department', '3': 2, '4': 1, '5': 12, '10': 'department'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 5, '4': 1, '5': 18, '9': 0, '10': 'ends', '17': true},
    {'1': 'place', '3': 6, '4': 1, '5': 9, '9': 1, '10': 'place', '17': true},
    {'1': 'agenda', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'agenda', '17': true},
    {
      '1': 'scribe',
      '3': 8,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'scribe',
      '17': true
    },
    {'1': 'extra', '3': 9, '4': 3, '5': 12, '10': 'extra'},
  ],
  '8': [
    {'1': '_ends'},
    {'1': '_place'},
    {'1': '_agenda'},
    {'1': '_scribe'},
  ],
};

/// Descriptor for `DeptMeetingsPlan`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMeetingsPlanDescriptor = $convert.base64Decode(
    'ChBEZXB0TWVldGluZ3NQbGFuEg4KAmlkGAEgASgMUgJpZBIeCgpkZXBhcnRtZW50GAIgASgMUg'
    'pkZXBhcnRtZW50EhQKBXRpdGxlGAMgASgJUgV0aXRsZRIWCgZzdGFydHMYBCABKBJSBnN0YXJ0'
    'cxIXCgRlbmRzGAUgASgSSABSBGVuZHOIAQESGQoFcGxhY2UYBiABKAlIAVIFcGxhY2WIAQESGw'
    'oGYWdlbmRhGAcgASgJSAJSBmFnZW5kYYgBARIbCgZzY3JpYmUYCCABKAxIA1IGc2NyaWJliAEB'
    'EhQKBWV4dHJhGAkgAygMUgVleHRyYUIHCgVfZW5kc0IICgZfcGxhY2VCCQoHX2FnZW5kYUIJCg'
    'dfc2NyaWJl');

@$core.Deprecated('Use deptMeetingsEditDescriptor instead')
const DeptMeetingsEdit$json = {
  '1': 'DeptMeetingsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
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
    {'1': 'place', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'place', '17': true},
    {'1': 'agenda', '3': 6, '4': 1, '5': 9, '9': 4, '10': 'agenda', '17': true},
    {
      '1': 'scribe',
      '3': 7,
      '4': 1,
      '5': 12,
      '9': 5,
      '10': 'scribe',
      '17': true
    },
    {'1': 'clear', '3': 8, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_starts'},
    {'1': '_ends'},
    {'1': '_place'},
    {'1': '_agenda'},
    {'1': '_scribe'},
  ],
};

/// Descriptor for `DeptMeetingsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMeetingsEditDescriptor = $convert.base64Decode(
    'ChBEZXB0TWVldGluZ3NFZGl0Eg4KAmlkGAEgASgMUgJpZBIZCgV0aXRsZRgCIAEoCUgAUgV0aX'
    'RsZYgBARIbCgZzdGFydHMYAyABKBJIAVIGc3RhcnRziAEBEhcKBGVuZHMYBCABKBJIAlIEZW5k'
    'c4gBARIZCgVwbGFjZRgFIAEoCUgDUgVwbGFjZYgBARIbCgZhZ2VuZGEYBiABKAlIBFIGYWdlbm'
    'RhiAEBEhsKBnNjcmliZRgHIAEoDEgFUgZzY3JpYmWIAQESFAoFY2xlYXIYCCADKBJSBWNsZWFy'
    'QggKBl90aXRsZUIJCgdfc3RhcnRzQgcKBV9lbmRzQggKBl9wbGFjZUIJCgdfYWdlbmRhQgkKB1'
    '9zY3JpYmU=');

@$core.Deprecated('Use deptMeetingsInviteDescriptor instead')
const DeptMeetingsInvite$json = {
  '1': 'DeptMeetingsInvite',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'add', '3': 2, '4': 3, '5': 12, '10': 'add'},
    {'1': 'remove', '3': 3, '4': 3, '5': 12, '10': 'remove'},
  ],
};

/// Descriptor for `DeptMeetingsInvite`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMeetingsInviteDescriptor = $convert.base64Decode(
    'ChJEZXB0TWVldGluZ3NJbnZpdGUSDgoCaWQYASABKAxSAmlkEhAKA2FkZBgCIAMoDFIDYWRkEh'
    'YKBnJlbW92ZRgDIAMoDFIGcmVtb3Zl');

@$core.Deprecated('Use deptMeetingsCancelDescriptor instead')
const DeptMeetingsCancel$json = {
  '1': 'DeptMeetingsCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DeptMeetingsCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMeetingsCancelDescriptor =
    $convert.base64Decode('ChJEZXB0TWVldGluZ3NDYW5jZWwSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use deptMeetingsHoldDescriptor instead')
const DeptMeetingsHold$json = {
  '1': 'DeptMeetingsHold',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DeptMeetingsHold`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMeetingsHoldDescriptor =
    $convert.base64Decode('ChBEZXB0TWVldGluZ3NIb2xkEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use deptMeetingsDeleteDescriptor instead')
const DeptMeetingsDelete$json = {
  '1': 'DeptMeetingsDelete',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DeptMeetingsDelete`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMeetingsDeleteDescriptor =
    $convert.base64Decode('ChJEZXB0TWVldGluZ3NEZWxldGUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use deptInvitesMarkDescriptor instead')
const DeptInvitesMark$json = {
  '1': 'DeptInvitesMark',
  '2': [
    {'1': 'meeting', '3': 1, '4': 1, '5': 12, '10': 'meeting'},
    {
      '1': 'rows',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.DeptInvitesMark.RowsItem',
      '10': 'rows'
    },
  ],
  '3': [DeptInvitesMark_RowsItem$json],
};

@$core.Deprecated('Use deptInvitesMarkDescriptor instead')
const DeptInvitesMark_RowsItem$json = {
  '1': 'RowsItem',
  '2': [
    {'1': 'user', '3': 1, '4': 1, '5': 12, '10': 'user'},
    {'1': 'attendance', '3': 2, '4': 1, '5': 18, '10': 'attendance'},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `DeptInvitesMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptInvitesMarkDescriptor = $convert.base64Decode(
    'Cg9EZXB0SW52aXRlc01hcmsSGAoHbWVldGluZxgBIAEoDFIHbWVldGluZxI+CgRyb3dzGAIgAy'
    'gLMiouZWR1eGFsLnNjaG9vbC52MS5EZXB0SW52aXRlc01hcmsuUm93c0l0ZW1SBHJvd3MaYAoI'
    'Um93c0l0ZW0SEgoEdXNlchgBIAEoDFIEdXNlchIeCgphdHRlbmRhbmNlGAIgASgSUgphdHRlbm'
    'RhbmNlEhcKBG5vdGUYAyABKAlIAFIEbm90ZYgBAUIHCgVfbm90ZQ==');

@$core.Deprecated('Use deptInvitesApologyDescriptor instead')
const DeptInvitesApology$json = {
  '1': 'DeptInvitesApology',
  '2': [
    {'1': 'meeting', '3': 1, '4': 1, '5': 12, '10': 'meeting'},
    {'1': 'note', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `DeptInvitesApology`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptInvitesApologyDescriptor = $convert.base64Decode(
    'ChJEZXB0SW52aXRlc0Fwb2xvZ3kSGAoHbWVldGluZxgBIAEoDFIHbWVldGluZxIXCgRub3RlGA'
    'IgASgJSABSBG5vdGWIAQFCBwoFX25vdGU=');

@$core.Deprecated('Use deptMinutesSaveDescriptor instead')
const DeptMinutesSave$json = {
  '1': 'DeptMinutesSave',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'meeting', '3': 2, '4': 1, '5': 12, '10': 'meeting'},
    {'1': 'body', '3': 3, '4': 1, '5': 9, '10': 'body'},
    {
      '1': 'decisions',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'decisions',
      '17': true
    },
    {
      '1': 'tasks',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.DeptMinutesSave.TasksItem',
      '10': 'tasks'
    },
  ],
  '3': [DeptMinutesSave_TasksItem$json],
  '8': [
    {'1': '_decisions'},
  ],
};

@$core.Deprecated('Use deptMinutesSaveDescriptor instead')
const DeptMinutesSave_TasksItem$json = {
  '1': 'TasksItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'what', '3': 2, '4': 1, '5': 9, '10': 'what'},
    {'1': 'who', '3': 3, '4': 1, '5': 12, '10': 'who'},
    {'1': 'due', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'due', '17': true},
  ],
  '8': [
    {'1': '_due'},
  ],
};

/// Descriptor for `DeptMinutesSave`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMinutesSaveDescriptor = $convert.base64Decode(
    'Cg9EZXB0TWludXRlc1NhdmUSDgoCaWQYASABKAxSAmlkEhgKB21lZXRpbmcYAiABKAxSB21lZX'
    'RpbmcSEgoEYm9keRgDIAEoCVIEYm9keRIhCglkZWNpc2lvbnMYBCABKAlIAFIJZGVjaXNpb25z'
    'iAEBEkEKBXRhc2tzGAUgAygLMisuZWR1eGFsLnNjaG9vbC52MS5EZXB0TWludXRlc1NhdmUuVG'
    'Fza3NJdGVtUgV0YXNrcxpgCglUYXNrc0l0ZW0SDgoCaWQYASABKAxSAmlkEhIKBHdoYXQYAiAB'
    'KAlSBHdoYXQSEAoDd2hvGAMgASgMUgN3aG8SFQoDZHVlGAQgASgSSABSA2R1ZYgBAUIGCgRfZH'
    'VlQgwKCl9kZWNpc2lvbnM=');

@$core.Deprecated('Use deptMinutesPublishDescriptor instead')
const DeptMinutesPublish$json = {
  '1': 'DeptMinutesPublish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DeptMinutesPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMinutesPublishDescriptor =
    $convert.base64Decode('ChJEZXB0TWludXRlc1B1Ymxpc2gSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use deptMinutesDiscardDescriptor instead')
const DeptMinutesDiscard$json = {
  '1': 'DeptMinutesDiscard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DeptMinutesDiscard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMinutesDiscardDescriptor =
    $convert.base64Decode('ChJEZXB0TWludXRlc0Rpc2NhcmQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use deptMinutesWriteDescriptor instead')
const DeptMinutesWrite$json = {
  '1': 'DeptMinutesWrite',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'meeting', '3': 2, '4': 1, '5': 12, '10': 'meeting'},
    {
      '1': 'entries',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.DeptMinutesWrite.EntriesItem',
      '10': 'entries'
    },
    {'1': 'removed', '3': 4, '4': 3, '5': 12, '10': 'removed'},
  ],
  '3': [DeptMinutesWrite_EntriesItem$json],
};

@$core.Deprecated('Use deptMinutesWriteDescriptor instead')
const DeptMinutesWrite_EntriesItem$json = {
  '1': 'EntriesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'pos', '3': 2, '4': 1, '5': 18, '10': 'pos'},
    {
      '1': 'person',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'person',
      '17': true
    },
    {'1': 'said', '3': 4, '4': 1, '5': 9, '10': 'said'},
    {'1': 'kind', '3': 5, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'who', '3': 6, '4': 1, '5': 12, '9': 1, '10': 'who', '17': true},
    {'1': 'due', '3': 7, '4': 1, '5': 18, '9': 2, '10': 'due', '17': true},
    {'1': 'at', '3': 8, '4': 1, '5': 18, '10': 'at'},
  ],
  '8': [
    {'1': '_person'},
    {'1': '_who'},
    {'1': '_due'},
  ],
};

/// Descriptor for `DeptMinutesWrite`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptMinutesWriteDescriptor = $convert.base64Decode(
    'ChBEZXB0TWludXRlc1dyaXRlEg4KAmlkGAEgASgMUgJpZBIYCgdtZWV0aW5nGAIgASgMUgdtZW'
    'V0aW5nEkgKB2VudHJpZXMYAyADKAsyLi5lZHV4YWwuc2Nob29sLnYxLkRlcHRNaW51dGVzV3Jp'
    'dGUuRW50cmllc0l0ZW1SB2VudHJpZXMSGAoHcmVtb3ZlZBgEIAMoDFIHcmVtb3ZlZBrNAQoLRW'
    '50cmllc0l0ZW0SDgoCaWQYASABKAxSAmlkEhAKA3BvcxgCIAEoElIDcG9zEhsKBnBlcnNvbhgD'
    'IAEoDEgAUgZwZXJzb26IAQESEgoEc2FpZBgEIAEoCVIEc2FpZBISCgRraW5kGAUgASgSUgRraW'
    '5kEhUKA3dobxgGIAEoDEgBUgN3aG+IAQESFQoDZHVlGAcgASgSSAJSA2R1ZYgBARIOCgJhdBgI'
    'IAEoElICYXRCCQoHX3BlcnNvbkIGCgRfd2hvQgYKBF9kdWU=');

@$core.Deprecated('Use deptTasksDoneDescriptor instead')
const DeptTasksDone$json = {
  '1': 'DeptTasksDone',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'done', '3': 2, '4': 1, '5': 8, '10': 'done'},
  ],
};

/// Descriptor for `DeptTasksDone`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptTasksDoneDescriptor = $convert.base64Decode(
    'Cg1EZXB0VGFza3NEb25lEg4KAmlkGAEgASgMUgJpZBISCgRkb25lGAIgASgIUgRkb25l');

@$core.Deprecated('Use deptRecordsAddDescriptor instead')
const DeptRecordsAdd$json = {
  '1': 'DeptRecordsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'department', '3': 2, '4': 1, '5': 12, '10': 'department'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
    {'1': 'body', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'body', '17': true},
    {'1': 'day', '3': 5, '4': 1, '5': 18, '10': 'day'},
    {'1': 'open', '3': 6, '4': 1, '5': 8, '10': 'open'},
  ],
  '8': [
    {'1': '_body'},
  ],
};

/// Descriptor for `DeptRecordsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptRecordsAddDescriptor = $convert.base64Decode(
    'Cg5EZXB0UmVjb3Jkc0FkZBIOCgJpZBgBIAEoDFICaWQSHgoKZGVwYXJ0bWVudBgCIAEoDFIKZG'
    'VwYXJ0bWVudBIUCgV0aXRsZRgDIAEoCVIFdGl0bGUSFwoEYm9keRgEIAEoCUgAUgRib2R5iAEB'
    'EhAKA2RheRgFIAEoElIDZGF5EhIKBG9wZW4YBiABKAhSBG9wZW5CBwoFX2JvZHk=');

@$core.Deprecated('Use deptRecordsEditDescriptor instead')
const DeptRecordsEdit$json = {
  '1': 'DeptRecordsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'body', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'body', '17': true},
    {'1': 'day', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'day', '17': true},
    {'1': 'open', '3': 5, '4': 1, '5': 8, '9': 3, '10': 'open', '17': true},
    {'1': 'clear', '3': 6, '4': 3, '5': 18, '10': 'clear'},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_body'},
    {'1': '_day'},
    {'1': '_open'},
  ],
};

/// Descriptor for `DeptRecordsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptRecordsEditDescriptor = $convert.base64Decode(
    'Cg9EZXB0UmVjb3Jkc0VkaXQSDgoCaWQYASABKAxSAmlkEhkKBXRpdGxlGAIgASgJSABSBXRpdG'
    'xliAEBEhcKBGJvZHkYAyABKAlIAVIEYm9keYgBARIVCgNkYXkYBCABKBJIAlIDZGF5iAEBEhcK'
    'BG9wZW4YBSABKAhIA1IEb3BlbogBARIUCgVjbGVhchgGIAMoElIFY2xlYXJCCAoGX3RpdGxlQg'
    'cKBV9ib2R5QgYKBF9kYXlCBwoFX29wZW4=');

@$core.Deprecated('Use deptRecordsRemoveDescriptor instead')
const DeptRecordsRemove$json = {
  '1': 'DeptRecordsRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `DeptRecordsRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deptRecordsRemoveDescriptor =
    $convert.base64Decode('ChFEZXB0UmVjb3Jkc1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use accountsAddDescriptor instead')
const AccountsAdd$json = {
  '1': 'AccountsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'code', '3': 2, '4': 1, '5': 9, '10': 'code'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'type', '3': 4, '4': 1, '5': 18, '10': 'type'},
    {
      '1': 'parent',
      '3': 5,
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

/// Descriptor for `AccountsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List accountsAddDescriptor = $convert.base64Decode(
    'CgtBY2NvdW50c0FkZBIOCgJpZBgBIAEoDFICaWQSEgoEY29kZRgCIAEoCVIEY29kZRISCgRuYW'
    '1lGAMgASgJUgRuYW1lEhIKBHR5cGUYBCABKBJSBHR5cGUSGwoGcGFyZW50GAUgASgMSABSBnBh'
    'cmVudIgBAUIJCgdfcGFyZW50');

@$core.Deprecated('Use accountsEditDescriptor instead')
const AccountsEdit$json = {
  '1': 'AccountsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'code', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'code', '17': true},
    {
      '1': 'parent',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'parent',
      '17': true
    },
  ],
  '8': [
    {'1': '_name'},
    {'1': '_code'},
    {'1': '_parent'},
  ],
};

/// Descriptor for `AccountsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List accountsEditDescriptor = $convert.base64Decode(
    'CgxBY2NvdW50c0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBAR'
    'IXCgRjb2RlGAMgASgJSAFSBGNvZGWIAQESGwoGcGFyZW50GAQgASgMSAJSBnBhcmVudIgBAUIH'
    'CgVfbmFtZUIHCgVfY29kZUIJCgdfcGFyZW50');

@$core.Deprecated('Use accountsCloseDescriptor instead')
const AccountsClose$json = {
  '1': 'AccountsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AccountsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List accountsCloseDescriptor =
    $convert.base64Decode('Cg1BY2NvdW50c0Nsb3NlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use accountsReopenDescriptor instead')
const AccountsReopen$json = {
  '1': 'AccountsReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AccountsReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List accountsReopenDescriptor =
    $convert.base64Decode('Cg5BY2NvdW50c1Jlb3BlbhIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use journalsManualDescriptor instead')
const JournalsManual$json = {
  '1': 'JournalsManual',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'memo', '3': 3, '4': 1, '5': 9, '10': 'memo'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
    {
      '1': 'lines',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JournalsManual.LinesItem',
      '10': 'lines'
    },
  ],
  '3': [JournalsManual_LinesItem$json],
};

@$core.Deprecated('Use journalsManualDescriptor instead')
const JournalsManual_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 12, '10': 'account'},
    {'1': 'party', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'party', '17': true},
    {
      '1': 'department',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'debit', '3': 4, '4': 1, '5': 18, '10': 'debit'},
    {'1': 'credit', '3': 5, '4': 1, '5': 18, '10': 'credit'},
    {'1': 'memo', '3': 6, '4': 1, '5': 9, '9': 2, '10': 'memo', '17': true},
  ],
  '8': [
    {'1': '_party'},
    {'1': '_department'},
    {'1': '_memo'},
  ],
};

/// Descriptor for `JournalsManual`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List journalsManualDescriptor = $convert.base64Decode(
    'Cg5Kb3VybmFsc01hbnVhbBIOCgJpZBgBIAEoDFICaWQSEAoDZGF5GAIgASgSUgNkYXkSEgoEbW'
    'VtbxgDIAEoCVIEbWVtbxIWCgZyZWFzb24YBCABKAlSBnJlYXNvbhJACgVsaW5lcxgFIAMoCzIq'
    'LmVkdXhhbC5zY2hvb2wudjEuSm91cm5hbHNNYW51YWwuTGluZXNJdGVtUgVsaW5lcxrOAQoJTG'
    'luZXNJdGVtEhgKB2FjY291bnQYASABKAxSB2FjY291bnQSGQoFcGFydHkYAiABKAxIAFIFcGFy'
    'dHmIAQESIwoKZGVwYXJ0bWVudBgDIAEoDEgBUgpkZXBhcnRtZW50iAEBEhQKBWRlYml0GAQgAS'
    'gSUgVkZWJpdBIWCgZjcmVkaXQYBSABKBJSBmNyZWRpdBIXCgRtZW1vGAYgASgJSAJSBG1lbW+I'
    'AQFCCAoGX3BhcnR5Qg0KC19kZXBhcnRtZW50QgcKBV9tZW1v');

@$core.Deprecated('Use journalsApproveDescriptor instead')
const JournalsApprove$json = {
  '1': 'JournalsApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `JournalsApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List journalsApproveDescriptor =
    $convert.base64Decode('Cg9Kb3VybmFsc0FwcHJvdmUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use journalsRefuseDescriptor instead')
const JournalsRefuse$json = {
  '1': 'JournalsRefuse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `JournalsRefuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List journalsRefuseDescriptor = $convert.base64Decode(
    'Cg5Kb3VybmFsc1JlZnVzZRIOCgJpZBgBIAEoDFICaWQSFgoGcmVhc29uGAIgASgJUgZyZWFzb2'
    '4=');

@$core.Deprecated('Use journalsReverseDescriptor instead')
const JournalsReverse$json = {
  '1': 'JournalsReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reversal', '3': 2, '4': 1, '5': 12, '10': 'reversal'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `JournalsReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List journalsReverseDescriptor = $convert.base64Decode(
    'Cg9Kb3VybmFsc1JldmVyc2USDgoCaWQYASABKAxSAmlkEhoKCHJldmVyc2FsGAIgASgMUghyZX'
    'ZlcnNhbBIWCgZyZWFzb24YAyABKAlSBnJlYXNvbg==');

@$core.Deprecated('Use journalsOpeningDescriptor instead')
const JournalsOpening$json = {
  '1': 'JournalsOpening',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'lines',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.JournalsOpening.LinesItem',
      '10': 'lines'
    },
    {'1': 'balance', '3': 4, '4': 1, '5': 8, '10': 'balance'},
  ],
  '3': [JournalsOpening_LinesItem$json],
};

@$core.Deprecated('Use journalsOpeningDescriptor instead')
const JournalsOpening_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'account', '3': 1, '4': 1, '5': 12, '10': 'account'},
    {'1': 'party', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'party', '17': true},
    {
      '1': 'department',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'debit', '3': 4, '4': 1, '5': 18, '10': 'debit'},
    {'1': 'credit', '3': 5, '4': 1, '5': 18, '10': 'credit'},
    {'1': 'memo', '3': 6, '4': 1, '5': 9, '9': 2, '10': 'memo', '17': true},
  ],
  '8': [
    {'1': '_party'},
    {'1': '_department'},
    {'1': '_memo'},
  ],
};

/// Descriptor for `JournalsOpening`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List journalsOpeningDescriptor = $convert.base64Decode(
    'Cg9Kb3VybmFsc09wZW5pbmcSDgoCaWQYASABKAxSAmlkEhAKA2RheRgCIAEoElIDZGF5EkEKBW'
    'xpbmVzGAMgAygLMisuZWR1eGFsLnNjaG9vbC52MS5Kb3VybmFsc09wZW5pbmcuTGluZXNJdGVt'
    'UgVsaW5lcxIYCgdiYWxhbmNlGAQgASgIUgdiYWxhbmNlGs4BCglMaW5lc0l0ZW0SGAoHYWNjb3'
    'VudBgBIAEoDFIHYWNjb3VudBIZCgVwYXJ0eRgCIAEoDEgAUgVwYXJ0eYgBARIjCgpkZXBhcnRt'
    'ZW50GAMgASgMSAFSCmRlcGFydG1lbnSIAQESFAoFZGViaXQYBCABKBJSBWRlYml0EhYKBmNyZW'
    'RpdBgFIAEoElIGY3JlZGl0EhcKBG1lbW8YBiABKAlIAlIEbWVtb4gBAUIICgZfcGFydHlCDQoL'
    'X2RlcGFydG1lbnRCBwoFX21lbW8=');

@$core.Deprecated('Use mappingSetDescriptor instead')
const MappingSet$json = {
  '1': 'MappingSet',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'key', '3': 2, '4': 1, '5': 9, '10': 'key'},
    {'1': 'target', '3': 3, '4': 1, '5': 12, '10': 'target'},
  ],
};

/// Descriptor for `MappingSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mappingSetDescriptor = $convert.base64Decode(
    'CgpNYXBwaW5nU2V0EhIKBGtpbmQYASABKBJSBGtpbmQSEAoDa2V5GAIgASgJUgNrZXkSFgoGdG'
    'FyZ2V0GAMgASgMUgZ0YXJnZXQ=');

@$core.Deprecated('Use mappingClearDescriptor instead')
const MappingClear$json = {
  '1': 'MappingClear',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'key', '3': 2, '4': 1, '5': 9, '10': 'key'},
  ],
};

/// Descriptor for `MappingClear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mappingClearDescriptor = $convert.base64Decode(
    'CgxNYXBwaW5nQ2xlYXISEgoEa2luZBgBIAEoElIEa2luZBIQCgNrZXkYAiABKAlSA2tleQ==');

@$core.Deprecated('Use countersSetDescriptor instead')
const CountersSet$json = {
  '1': 'CountersSet',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'prefix', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'prefix', '17': true},
    {'1': 'next', '3': 3, '4': 1, '5': 18, '9': 1, '10': 'next', '17': true},
  ],
  '8': [
    {'1': '_prefix'},
    {'1': '_next'},
  ],
};

/// Descriptor for `CountersSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List countersSetDescriptor = $convert.base64Decode(
    'CgtDb3VudGVyc1NldBISCgRraW5kGAEgASgSUgRraW5kEhsKBnByZWZpeBgCIAEoCUgAUgZwcm'
    'VmaXiIAQESFwoEbmV4dBgDIAEoEkgBUgRuZXh0iAEBQgkKB19wcmVmaXhCBwoFX25leHQ=');

@$core.Deprecated('Use finrulesSetDescriptor instead')
const FinrulesSet$json = {
  '1': 'FinrulesSet',
  '2': [
    {'1': 'verify', '3': 1, '4': 1, '5': 8, '9': 0, '10': 'verify', '17': true},
    {
      '1': 'budget',
      '3': 2,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'budget',
      '17': true
    },
    {
      '1': 'statutory',
      '3': 3,
      '4': 1,
      '5': 8,
      '9': 2,
      '10': 'statutory',
      '17': true
    },
    {'1': 'small', '3': 4, '4': 1, '5': 18, '9': 3, '10': 'small', '17': true},
    {
      '1': 'quotes',
      '3': 5,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'quotes',
      '17': true
    },
    {
      '1': 'yearstart',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 5,
      '10': 'yearstart',
      '17': true
    },
  ],
  '8': [
    {'1': '_verify'},
    {'1': '_budget'},
    {'1': '_statutory'},
    {'1': '_small'},
    {'1': '_quotes'},
    {'1': '_yearstart'},
  ],
};

/// Descriptor for `FinrulesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List finrulesSetDescriptor = $convert.base64Decode(
    'CgtGaW5ydWxlc1NldBIbCgZ2ZXJpZnkYASABKAhIAFIGdmVyaWZ5iAEBEhsKBmJ1ZGdldBgCIA'
    'EoEkgBUgZidWRnZXSIAQESIQoJc3RhdHV0b3J5GAMgASgISAJSCXN0YXR1dG9yeYgBARIZCgVz'
    'bWFsbBgEIAEoEkgDUgVzbWFsbIgBARIbCgZxdW90ZXMYBSABKBJIBFIGcXVvdGVziAEBEiEKCX'
    'llYXJzdGFydBgGIAEoEkgFUgl5ZWFyc3RhcnSIAQFCCQoHX3ZlcmlmeUIJCgdfYnVkZ2V0QgwK'
    'Cl9zdGF0dXRvcnlCCAoGX3NtYWxsQgkKB19xdW90ZXNCDAoKX3llYXJzdGFydA==');

@$core.Deprecated('Use finLimitsSetDescriptor instead')
const FinLimitsSet$json = {
  '1': 'FinLimitsSet',
  '2': [
    {'1': 'role', '3': 1, '4': 1, '5': 12, '10': 'role'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
  ],
};

/// Descriptor for `FinLimitsSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List finLimitsSetDescriptor = $convert.base64Decode(
    'CgxGaW5MaW1pdHNTZXQSEgoEcm9sZRgBIAEoDFIEcm9sZRISCgRraW5kGAIgASgSUgRraW5kEh'
    'YKBmFtb3VudBgDIAEoElIGYW1vdW50');

@$core.Deprecated('Use finLimitsClearDescriptor instead')
const FinLimitsClear$json = {
  '1': 'FinLimitsClear',
  '2': [
    {'1': 'role', '3': 1, '4': 1, '5': 12, '10': 'role'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `FinLimitsClear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List finLimitsClearDescriptor = $convert.base64Decode(
    'Cg5GaW5MaW1pdHNDbGVhchISCgRyb2xlGAEgASgMUgRyb2xlEhIKBGtpbmQYAiABKBJSBGtpbm'
    'Q=');

@$core.Deprecated('Use bankacctsAddDescriptor instead')
const BankacctsAdd$json = {
  '1': 'BankacctsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'number', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'number', '17': true},
    {
      '1': 'holder',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'holder',
      '17': true
    },
    {'1': 'float', '3': 6, '4': 1, '5': 18, '9': 2, '10': 'float', '17': true},
  ],
  '8': [
    {'1': '_number'},
    {'1': '_holder'},
    {'1': '_float'},
  ],
};

/// Descriptor for `BankacctsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bankacctsAddDescriptor = $convert.base64Decode(
    'CgxCYW5rYWNjdHNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSEgoEa2'
    'luZBgDIAEoElIEa2luZBIbCgZudW1iZXIYBCABKAlIAFIGbnVtYmVyiAEBEhsKBmhvbGRlchgF'
    'IAEoDEgBUgZob2xkZXKIAQESGQoFZmxvYXQYBiABKBJIAlIFZmxvYXSIAQFCCQoHX251bWJlck'
    'IJCgdfaG9sZGVyQggKBl9mbG9hdA==');

@$core.Deprecated('Use bankacctsEditDescriptor instead')
const BankacctsEdit$json = {
  '1': 'BankacctsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'number', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'number', '17': true},
    {
      '1': 'holder',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'holder',
      '17': true
    },
    {'1': 'float', '3': 5, '4': 1, '5': 18, '9': 3, '10': 'float', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_number'},
    {'1': '_holder'},
    {'1': '_float'},
  ],
};

/// Descriptor for `BankacctsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bankacctsEditDescriptor = $convert.base64Decode(
    'Cg1CYW5rYWNjdHNFZGl0Eg4KAmlkGAEgASgMUgJpZBIXCgRuYW1lGAIgASgJSABSBG5hbWWIAQ'
    'ESGwoGbnVtYmVyGAMgASgJSAFSBm51bWJlcogBARIbCgZob2xkZXIYBCABKAxIAlIGaG9sZGVy'
    'iAEBEhkKBWZsb2F0GAUgASgSSANSBWZsb2F0iAEBQgcKBV9uYW1lQgkKB19udW1iZXJCCQoHX2'
    'hvbGRlckIICgZfZmxvYXQ=');

@$core.Deprecated('Use bankacctsCloseDescriptor instead')
const BankacctsClose$json = {
  '1': 'BankacctsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BankacctsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bankacctsCloseDescriptor =
    $convert.base64Decode('Cg5CYW5rYWNjdHNDbG9zZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use bankacctsReopenDescriptor instead')
const BankacctsReopen$json = {
  '1': 'BankacctsReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BankacctsReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bankacctsReopenDescriptor =
    $convert.base64Decode('Cg9CYW5rYWNjdHNSZW9wZW4SDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use movesPostDescriptor instead')
const MovesPost$json = {
  '1': 'MovesPost',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'src', '3': 3, '4': 1, '5': 12, '10': 'src'},
    {'1': 'dst', '3': 4, '4': 1, '5': 12, '10': 'dst'},
    {'1': 'amount', '3': 5, '4': 1, '5': 18, '10': 'amount'},
    {
      '1': 'reference',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'reference',
      '17': true
    },
    {'1': 'note', '3': 7, '4': 1, '5': 9, '9': 1, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_note'},
  ],
};

/// Descriptor for `MovesPost`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movesPostDescriptor = $convert.base64Decode(
    'CglNb3Zlc1Bvc3QSDgoCaWQYASABKAxSAmlkEhAKA2RheRgCIAEoElIDZGF5EhAKA3NyYxgDIA'
    'EoDFIDc3JjEhAKA2RzdBgEIAEoDFIDZHN0EhYKBmFtb3VudBgFIAEoElIGYW1vdW50EiEKCXJl'
    'ZmVyZW5jZRgGIAEoCUgAUglyZWZlcmVuY2WIAQESFwoEbm90ZRgHIAEoCUgBUgRub3RliAEBQg'
    'wKCl9yZWZlcmVuY2VCBwoFX25vdGU=');

@$core.Deprecated('Use movesReverseDescriptor instead')
const MovesReverse$json = {
  '1': 'MovesReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reversal', '3': 2, '4': 1, '5': 12, '10': 'reversal'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `MovesReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List movesReverseDescriptor = $convert.base64Decode(
    'CgxNb3Zlc1JldmVyc2USDgoCaWQYASABKAxSAmlkEhoKCHJldmVyc2FsGAIgASgMUghyZXZlcn'
    'NhbBIWCgZyZWFzb24YAyABKAlSBnJlYXNvbg==');

@$core.Deprecated('Use reconsStartDescriptor instead')
const ReconsStart$json = {
  '1': 'ReconsStart',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'bank', '3': 2, '4': 1, '5': 12, '10': 'bank'},
    {'1': 'starts', '3': 3, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '10': 'ends'},
    {'1': 'opening', '3': 5, '4': 1, '5': 18, '10': 'opening'},
    {'1': 'closing', '3': 6, '4': 1, '5': 18, '10': 'closing'},
  ],
};

/// Descriptor for `ReconsStart`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconsStartDescriptor = $convert.base64Decode(
    'CgtSZWNvbnNTdGFydBIOCgJpZBgBIAEoDFICaWQSEgoEYmFuaxgCIAEoDFIEYmFuaxIWCgZzdG'
    'FydHMYAyABKBJSBnN0YXJ0cxISCgRlbmRzGAQgASgSUgRlbmRzEhgKB29wZW5pbmcYBSABKBJS'
    'B29wZW5pbmcSGAoHY2xvc2luZxgGIAEoElIHY2xvc2luZw==');

@$core.Deprecated('Use reconsImportDescriptor instead')
const ReconsImport$json = {
  '1': 'ReconsImport',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {
      '1': 'lines',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ReconsImport.LinesItem',
      '10': 'lines'
    },
  ],
  '3': [ReconsImport_LinesItem$json],
};

@$core.Deprecated('Use reconsImportDescriptor instead')
const ReconsImport_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '10': 'text'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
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

/// Descriptor for `ReconsImport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconsImportDescriptor = $convert.base64Decode(
    'CgxSZWNvbnNJbXBvcnQSDgoCaWQYASABKAxSAmlkEj4KBWxpbmVzGAIgAygLMiguZWR1eGFsLn'
    'NjaG9vbC52MS5SZWNvbnNJbXBvcnQuTGluZXNJdGVtUgVsaW5lcxqKAQoJTGluZXNJdGVtEg4K'
    'AmlkGAEgASgMUgJpZBIQCgNkYXkYAiABKBJSA2RheRISCgR0ZXh0GAMgASgJUgR0ZXh0EhYKBm'
    'Ftb3VudBgEIAEoElIGYW1vdW50EiEKCXJlZmVyZW5jZRgFIAEoCUgAUglyZWZlcmVuY2WIAQFC'
    'DAoKX3JlZmVyZW5jZQ==');

@$core.Deprecated('Use reconsFinishDescriptor instead')
const ReconsFinish$json = {
  '1': 'ReconsFinish',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ReconsFinish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconsFinishDescriptor =
    $convert.base64Decode('CgxSZWNvbnNGaW5pc2gSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use reconsDiscardDescriptor instead')
const ReconsDiscard$json = {
  '1': 'ReconsDiscard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ReconsDiscard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconsDiscardDescriptor =
    $convert.base64Decode('Cg1SZWNvbnNEaXNjYXJkEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use reconLinesTickDescriptor instead')
const ReconLinesTick$json = {
  '1': 'ReconLinesTick',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'journal', '3': 2, '4': 1, '5': 12, '10': 'journal'},
    {'1': 'position', '3': 3, '4': 1, '5': 18, '10': 'position'},
  ],
};

/// Descriptor for `ReconLinesTick`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconLinesTickDescriptor = $convert.base64Decode(
    'Cg5SZWNvbkxpbmVzVGljaxIOCgJpZBgBIAEoDFICaWQSGAoHam91cm5hbBgCIAEoDFIHam91cm'
    '5hbBIaCghwb3NpdGlvbhgDIAEoElIIcG9zaXRpb24=');

@$core.Deprecated('Use reconLinesUntickDescriptor instead')
const ReconLinesUntick$json = {
  '1': 'ReconLinesUntick',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ReconLinesUntick`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconLinesUntickDescriptor =
    $convert.base64Decode('ChBSZWNvbkxpbmVzVW50aWNrEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use reconLinesChargeDescriptor instead')
const ReconLinesCharge$json = {
  '1': 'ReconLinesCharge',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'expense', '3': 2, '4': 1, '5': 12, '10': 'expense'},
    {
      '1': 'category',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'category',
      '17': true
    },
    {'1': 'payee', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'payee', '17': true},
  ],
  '8': [
    {'1': '_category'},
    {'1': '_payee'},
  ],
};

/// Descriptor for `ReconLinesCharge`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconLinesChargeDescriptor = $convert.base64Decode(
    'ChBSZWNvbkxpbmVzQ2hhcmdlEg4KAmlkGAEgASgMUgJpZBIYCgdleHBlbnNlGAIgASgMUgdleH'
    'BlbnNlEh8KCGNhdGVnb3J5GAMgASgMSABSCGNhdGVnb3J5iAEBEhkKBXBheWVlGAQgASgJSAFS'
    'BXBheWVliAEBQgsKCV9jYXRlZ29yeUIICgZfcGF5ZWU=');

@$core.Deprecated('Use reconLinesRemoveDescriptor instead')
const ReconLinesRemove$json = {
  '1': 'ReconLinesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `ReconLinesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reconLinesRemoveDescriptor =
    $convert.base64Decode('ChBSZWNvbkxpbmVzUmVtb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use asksAskDescriptor instead')
const AsksAsk$json = {
  '1': 'AsksAsk',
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
    {
      '1': 'account',
      '3': 10,
      '4': 1,
      '5': 12,
      '9': 3,
      '10': 'account',
      '17': true
    },
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_department'},
    {'1': '_note'},
    {'1': '_account'},
  ],
};

/// Descriptor for `AsksAsk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List asksAskDescriptor = $convert.base64Decode(
    'CgdBc2tzQXNrEg4KAmlkGAEgASgMUgJpZBIaCghjYXRlZ29yeRgCIAEoDFIIY2F0ZWdvcnkSEA'
    'oDZGF5GAMgASgSUgNkYXkSFgoGYW1vdW50GAQgASgSUgZhbW91bnQSFAoFcGF5ZWUYBSABKAlS'
    'BXBheWVlEhYKBm1ldGhvZBgGIAEoElIGbWV0aG9kEiEKCXJlZmVyZW5jZRgHIAEoCUgAUglyZW'
    'ZlcmVuY2WIAQESIwoKZGVwYXJ0bWVudBgIIAEoDEgBUgpkZXBhcnRtZW50iAEBEhcKBG5vdGUY'
    'CSABKAlIAlIEbm90ZYgBARIdCgdhY2NvdW50GAogASgMSANSB2FjY291bnSIAQFCDAoKX3JlZm'
    'VyZW5jZUINCgtfZGVwYXJ0bWVudEIHCgVfbm90ZUIKCghfYWNjb3VudA==');

@$core.Deprecated('Use asksApproveDescriptor instead')
const AsksApprove$json = {
  '1': 'AsksApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'expense', '3': 2, '4': 1, '5': 12, '10': 'expense'},
  ],
};

/// Descriptor for `AsksApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List asksApproveDescriptor = $convert.base64Decode(
    'CgtBc2tzQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQSGAoHZXhwZW5zZRgCIAEoDFIHZXhwZW5zZQ'
    '==');

@$core.Deprecated('Use asksRefuseDescriptor instead')
const AsksRefuse$json = {
  '1': 'AsksRefuse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `AsksRefuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List asksRefuseDescriptor = $convert.base64Decode(
    'CgpBc2tzUmVmdXNlEg4KAmlkGAEgASgMUgJpZBIWCgZyZWFzb24YAiABKAlSBnJlYXNvbg==');

@$core.Deprecated('Use asksWithdrawDescriptor instead')
const AsksWithdraw$json = {
  '1': 'AsksWithdraw',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `AsksWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List asksWithdrawDescriptor =
    $convert.base64Decode('CgxBc2tzV2l0aGRyYXcSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use repeatsAddDescriptor instead')
const RepeatsAdd$json = {
  '1': 'RepeatsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'category', '3': 2, '4': 1, '5': 12, '10': 'category'},
    {'1': 'payee', '3': 3, '4': 1, '5': 9, '10': 'payee'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'method', '3': 5, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'account',
      '17': true
    },
    {
      '1': 'department',
      '3': 7,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'note', '3': 8, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
    {'1': 'every', '3': 9, '4': 1, '5': 18, '10': 'every'},
    {'1': 'day', '3': 10, '4': 1, '5': 18, '10': 'day'},
  ],
  '8': [
    {'1': '_account'},
    {'1': '_department'},
    {'1': '_note'},
  ],
};

/// Descriptor for `RepeatsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List repeatsAddDescriptor = $convert.base64Decode(
    'CgpSZXBlYXRzQWRkEg4KAmlkGAEgASgMUgJpZBIaCghjYXRlZ29yeRgCIAEoDFIIY2F0ZWdvcn'
    'kSFAoFcGF5ZWUYAyABKAlSBXBheWVlEhYKBmFtb3VudBgEIAEoElIGYW1vdW50EhYKBm1ldGhv'
    'ZBgFIAEoElIGbWV0aG9kEh0KB2FjY291bnQYBiABKAxIAFIHYWNjb3VudIgBARIjCgpkZXBhcn'
    'RtZW50GAcgASgMSAFSCmRlcGFydG1lbnSIAQESFwoEbm90ZRgIIAEoCUgCUgRub3RliAEBEhQK'
    'BWV2ZXJ5GAkgASgSUgVldmVyeRIQCgNkYXkYCiABKBJSA2RheUIKCghfYWNjb3VudEINCgtfZG'
    'VwYXJ0bWVudEIHCgVfbm90ZQ==');

@$core.Deprecated('Use repeatsEditDescriptor instead')
const RepeatsEdit$json = {
  '1': 'RepeatsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'category', '3': 2, '4': 1, '5': 12, '10': 'category'},
    {'1': 'payee', '3': 3, '4': 1, '5': 9, '10': 'payee'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'method', '3': 5, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'account',
      '17': true
    },
    {
      '1': 'department',
      '3': 7,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'note', '3': 8, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
    {'1': 'every', '3': 9, '4': 1, '5': 18, '10': 'every'},
    {'1': 'day', '3': 10, '4': 1, '5': 18, '10': 'day'},
  ],
  '8': [
    {'1': '_account'},
    {'1': '_department'},
    {'1': '_note'},
  ],
};

/// Descriptor for `RepeatsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List repeatsEditDescriptor = $convert.base64Decode(
    'CgtSZXBlYXRzRWRpdBIOCgJpZBgBIAEoDFICaWQSGgoIY2F0ZWdvcnkYAiABKAxSCGNhdGVnb3'
    'J5EhQKBXBheWVlGAMgASgJUgVwYXllZRIWCgZhbW91bnQYBCABKBJSBmFtb3VudBIWCgZtZXRo'
    'b2QYBSABKBJSBm1ldGhvZBIdCgdhY2NvdW50GAYgASgMSABSB2FjY291bnSIAQESIwoKZGVwYX'
    'J0bWVudBgHIAEoDEgBUgpkZXBhcnRtZW50iAEBEhcKBG5vdGUYCCABKAlIAlIEbm90ZYgBARIU'
    'CgVldmVyeRgJIAEoElIFZXZlcnkSEAoDZGF5GAogASgSUgNkYXlCCgoIX2FjY291bnRCDQoLX2'
    'RlcGFydG1lbnRCBwoFX25vdGU=');

@$core.Deprecated('Use repeatsStopDescriptor instead')
const RepeatsStop$json = {
  '1': 'RepeatsStop',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RepeatsStop`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List repeatsStopDescriptor =
    $convert.base64Decode('CgtSZXBlYXRzU3RvcBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use repeatsStartDescriptor instead')
const RepeatsStart$json = {
  '1': 'RepeatsStart',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RepeatsStart`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List repeatsStartDescriptor =
    $convert.base64Decode('CgxSZXBlYXRzU3RhcnQSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use repeatsPostDescriptor instead')
const RepeatsPost$json = {
  '1': 'RepeatsPost',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'month', '3': 2, '4': 1, '5': 18, '10': 'month'},
    {'1': 'expense', '3': 3, '4': 1, '5': 12, '10': 'expense'},
    {
      '1': 'amount',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'amount',
      '17': true
    },
  ],
  '8': [
    {'1': '_amount'},
  ],
};

/// Descriptor for `RepeatsPost`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List repeatsPostDescriptor = $convert.base64Decode(
    'CgtSZXBlYXRzUG9zdBIOCgJpZBgBIAEoDFICaWQSFAoFbW9udGgYAiABKBJSBW1vbnRoEhgKB2'
    'V4cGVuc2UYAyABKAxSB2V4cGVuc2USGwoGYW1vdW50GAQgASgSSABSBmFtb3VudIgBAUIJCgdf'
    'YW1vdW50');

@$core.Deprecated('Use budgetsCreateDescriptor instead')
const BudgetsCreate$json = {
  '1': 'BudgetsCreate',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'year', '3': 4, '4': 1, '5': 18, '10': 'year'},
    {'1': 'term', '3': 5, '4': 1, '5': 12, '9': 0, '10': 'term', '17': true},
    {
      '1': 'department',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'note', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_term'},
    {'1': '_department'},
    {'1': '_note'},
  ],
};

/// Descriptor for `BudgetsCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsCreateDescriptor = $convert.base64Decode(
    'Cg1CdWRnZXRzQ3JlYXRlEg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEhIKBG'
    'tpbmQYAyABKBJSBGtpbmQSEgoEeWVhchgEIAEoElIEeWVhchIXCgR0ZXJtGAUgASgMSABSBHRl'
    'cm2IAQESIwoKZGVwYXJ0bWVudBgGIAEoDEgBUgpkZXBhcnRtZW50iAEBEhcKBG5vdGUYByABKA'
    'lIAlIEbm90ZYgBAUIHCgVfdGVybUINCgtfZGVwYXJ0bWVudEIHCgVfbm90ZQ==');

@$core.Deprecated('Use budgetsEditDescriptor instead')
const BudgetsEdit$json = {
  '1': 'BudgetsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'kind', '3': 3, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'year', '3': 4, '4': 1, '5': 18, '10': 'year'},
    {'1': 'term', '3': 5, '4': 1, '5': 12, '9': 0, '10': 'term', '17': true},
    {
      '1': 'department',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'department',
      '17': true
    },
    {'1': 'note', '3': 7, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_term'},
    {'1': '_department'},
    {'1': '_note'},
  ],
};

/// Descriptor for `BudgetsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsEditDescriptor = $convert.base64Decode(
    'CgtCdWRnZXRzRWRpdBIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRISCgRraW'
    '5kGAMgASgSUgRraW5kEhIKBHllYXIYBCABKBJSBHllYXISFwoEdGVybRgFIAEoDEgAUgR0ZXJt'
    'iAEBEiMKCmRlcGFydG1lbnQYBiABKAxIAVIKZGVwYXJ0bWVudIgBARIXCgRub3RlGAcgASgJSA'
    'JSBG5vdGWIAQFCBwoFX3Rlcm1CDQoLX2RlcGFydG1lbnRCBwoFX25vdGU=');

@$core.Deprecated('Use budgetsSubmitDescriptor instead')
const BudgetsSubmit$json = {
  '1': 'BudgetsSubmit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BudgetsSubmit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsSubmitDescriptor =
    $convert.base64Decode('Cg1CdWRnZXRzU3VibWl0Eg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use budgetsWithdrawDescriptor instead')
const BudgetsWithdraw$json = {
  '1': 'BudgetsWithdraw',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BudgetsWithdraw`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsWithdrawDescriptor =
    $convert.base64Decode('Cg9CdWRnZXRzV2l0aGRyYXcSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use budgetsApproveDescriptor instead')
const BudgetsApprove$json = {
  '1': 'BudgetsApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BudgetsApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsApproveDescriptor =
    $convert.base64Decode('Cg5CdWRnZXRzQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use budgetsDiscardDescriptor instead')
const BudgetsDiscard$json = {
  '1': 'BudgetsDiscard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BudgetsDiscard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsDiscardDescriptor =
    $convert.base64Decode('Cg5CdWRnZXRzRGlzY2FyZBIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use budgetsCopyDescriptor instead')
const BudgetsCopy$json = {
  '1': 'BudgetsCopy',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'source', '3': 2, '4': 1, '5': 12, '10': 'source'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'year', '3': 4, '4': 1, '5': 18, '10': 'year'},
    {'1': 'term', '3': 5, '4': 1, '5': 12, '9': 0, '10': 'term', '17': true},
    {'1': 'percent', '3': 6, '4': 1, '5': 18, '10': 'percent'},
  ],
  '8': [
    {'1': '_term'},
  ],
};

/// Descriptor for `BudgetsCopy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetsCopyDescriptor = $convert.base64Decode(
    'CgtCdWRnZXRzQ29weRIOCgJpZBgBIAEoDFICaWQSFgoGc291cmNlGAIgASgMUgZzb3VyY2USEg'
    'oEbmFtZRgDIAEoCVIEbmFtZRISCgR5ZWFyGAQgASgSUgR5ZWFyEhcKBHRlcm0YBSABKAxIAFIE'
    'dGVybYgBARIYCgdwZXJjZW50GAYgASgSUgdwZXJjZW50QgcKBV90ZXJt');

@$core.Deprecated('Use budgetLinesSetDescriptor instead')
const BudgetLinesSet$json = {
  '1': 'BudgetLinesSet',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'budget', '3': 2, '4': 1, '5': 12, '10': 'budget'},
    {'1': 'account', '3': 3, '4': 1, '5': 12, '10': 'account'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `BudgetLinesSet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetLinesSetDescriptor = $convert.base64Decode(
    'Cg5CdWRnZXRMaW5lc1NldBIOCgJpZBgBIAEoDFICaWQSFgoGYnVkZ2V0GAIgASgMUgZidWRnZX'
    'QSGAoHYWNjb3VudBgDIAEoDFIHYWNjb3VudBIWCgZhbW91bnQYBCABKBJSBmFtb3VudBIXCgRu'
    'b3RlGAUgASgJSABSBG5vdGWIAQFCBwoFX25vdGU=');

@$core.Deprecated('Use budgetLinesRemoveDescriptor instead')
const BudgetLinesRemove$json = {
  '1': 'BudgetLinesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `BudgetLinesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetLinesRemoveDescriptor =
    $convert.base64Decode('ChFCdWRnZXRMaW5lc1JlbW92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use budgetLinesAmendDescriptor instead')
const BudgetLinesAmend$json = {
  '1': 'BudgetLinesAmend',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'budget', '3': 2, '4': 1, '5': 12, '10': 'budget'},
    {'1': 'account', '3': 3, '4': 1, '5': 12, '10': 'account'},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'reason', '3': 5, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `BudgetLinesAmend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List budgetLinesAmendDescriptor = $convert.base64Decode(
    'ChBCdWRnZXRMaW5lc0FtZW5kEg4KAmlkGAEgASgMUgJpZBIWCgZidWRnZXQYAiABKAxSBmJ1ZG'
    'dldBIYCgdhY2NvdW50GAMgASgMUgdhY2NvdW50EhYKBmFtb3VudBgEIAEoElIGYW1vdW50EhYK'
    'BnJlYXNvbhgFIAEoCVIGcmVhc29u');

@$core.Deprecated('Use suppliersAddDescriptor instead')
const SuppliersAdd$json = {
  '1': 'SuppliersAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'contact',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'contact',
      '17': true
    },
    {'1': 'phone', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'phone', '17': true},
    {'1': 'email', '3': 5, '4': 1, '5': 9, '9': 2, '10': 'email', '17': true},
    {'1': 'tax', '3': 6, '4': 1, '5': 9, '9': 3, '10': 'tax', '17': true},
    {
      '1': 'supplies',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 4,
      '10': 'supplies',
      '17': true
    },
    {'1': 'pay', '3': 8, '4': 1, '5': 9, '9': 5, '10': 'pay', '17': true},
    {'1': 'note', '3': 9, '4': 1, '5': 9, '9': 6, '10': 'note', '17': true},
    {'1': 'force', '3': 10, '4': 1, '5': 8, '9': 7, '10': 'force', '17': true},
  ],
  '8': [
    {'1': '_contact'},
    {'1': '_phone'},
    {'1': '_email'},
    {'1': '_tax'},
    {'1': '_supplies'},
    {'1': '_pay'},
    {'1': '_note'},
    {'1': '_force'},
  ],
};

/// Descriptor for `SuppliersAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List suppliersAddDescriptor = $convert.base64Decode(
    'CgxTdXBwbGllcnNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSHQoHY2'
    '9udGFjdBgDIAEoCUgAUgdjb250YWN0iAEBEhkKBXBob25lGAQgASgJSAFSBXBob25liAEBEhkK'
    'BWVtYWlsGAUgASgJSAJSBWVtYWlsiAEBEhUKA3RheBgGIAEoCUgDUgN0YXiIAQESHwoIc3VwcG'
    'xpZXMYByABKAlIBFIIc3VwcGxpZXOIAQESFQoDcGF5GAggASgJSAVSA3BheYgBARIXCgRub3Rl'
    'GAkgASgJSAZSBG5vdGWIAQESGQoFZm9yY2UYCiABKAhIB1IFZm9yY2WIAQFCCgoIX2NvbnRhY3'
    'RCCAoGX3Bob25lQggKBl9lbWFpbEIGCgRfdGF4QgsKCV9zdXBwbGllc0IGCgRfcGF5QgcKBV9u'
    'b3RlQggKBl9mb3JjZQ==');

@$core.Deprecated('Use suppliersEditDescriptor instead')
const SuppliersEdit$json = {
  '1': 'SuppliersEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'contact',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'contact',
      '17': true
    },
    {'1': 'phone', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'phone', '17': true},
    {'1': 'email', '3': 5, '4': 1, '5': 9, '9': 2, '10': 'email', '17': true},
    {'1': 'tax', '3': 6, '4': 1, '5': 9, '9': 3, '10': 'tax', '17': true},
    {
      '1': 'supplies',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 4,
      '10': 'supplies',
      '17': true
    },
    {'1': 'pay', '3': 8, '4': 1, '5': 9, '9': 5, '10': 'pay', '17': true},
    {'1': 'note', '3': 9, '4': 1, '5': 9, '9': 6, '10': 'note', '17': true},
    {'1': 'force', '3': 10, '4': 1, '5': 8, '9': 7, '10': 'force', '17': true},
  ],
  '8': [
    {'1': '_contact'},
    {'1': '_phone'},
    {'1': '_email'},
    {'1': '_tax'},
    {'1': '_supplies'},
    {'1': '_pay'},
    {'1': '_note'},
    {'1': '_force'},
  ],
};

/// Descriptor for `SuppliersEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List suppliersEditDescriptor = $convert.base64Decode(
    'Cg1TdXBwbGllcnNFZGl0Eg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEh0KB2'
    'NvbnRhY3QYAyABKAlIAFIHY29udGFjdIgBARIZCgVwaG9uZRgEIAEoCUgBUgVwaG9uZYgBARIZ'
    'CgVlbWFpbBgFIAEoCUgCUgVlbWFpbIgBARIVCgN0YXgYBiABKAlIA1IDdGF4iAEBEh8KCHN1cH'
    'BsaWVzGAcgASgJSARSCHN1cHBsaWVziAEBEhUKA3BheRgIIAEoCUgFUgNwYXmIAQESFwoEbm90'
    'ZRgJIAEoCUgGUgRub3RliAEBEhkKBWZvcmNlGAogASgISAdSBWZvcmNliAEBQgoKCF9jb250YW'
    'N0QggKBl9waG9uZUIICgZfZW1haWxCBgoEX3RheEILCglfc3VwcGxpZXNCBgoEX3BheUIHCgVf'
    'bm90ZUIICgZfZm9yY2U=');

@$core.Deprecated('Use suppliersCloseDescriptor instead')
const SuppliersClose$json = {
  '1': 'SuppliersClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SuppliersClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List suppliersCloseDescriptor =
    $convert.base64Decode('Cg5TdXBwbGllcnNDbG9zZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use suppliersReopenDescriptor instead')
const SuppliersReopen$json = {
  '1': 'SuppliersReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SuppliersReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List suppliersReopenDescriptor =
    $convert.base64Decode('Cg9TdXBwbGllcnNSZW9wZW4SDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use quotesAskDescriptor instead')
const QuotesAsk$json = {
  '1': 'QuotesAsk',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'purchase', '3': 2, '4': 1, '5': 12, '10': 'purchase'},
    {'1': 'supplier', '3': 3, '4': 1, '5': 12, '10': 'supplier'},
  ],
};

/// Descriptor for `QuotesAsk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List quotesAskDescriptor = $convert.base64Decode(
    'CglRdW90ZXNBc2sSDgoCaWQYASABKAxSAmlkEhoKCHB1cmNoYXNlGAIgASgMUghwdXJjaGFzZR'
    'IaCghzdXBwbGllchgDIAEoDFIIc3VwcGxpZXI=');

@$core.Deprecated('Use quotesReceiveDescriptor instead')
const QuotesReceive$json = {
  '1': 'QuotesReceive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'files', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'files', '17': true},
    {'1': 'note', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'note', '17': true},
    {'1': 'valid', '3': 4, '4': 1, '5': 18, '9': 2, '10': 'valid', '17': true},
    {
      '1': 'lines',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.QuotesReceive.LinesItem',
      '10': 'lines'
    },
  ],
  '3': [QuotesReceive_LinesItem$json],
  '8': [
    {'1': '_files'},
    {'1': '_note'},
    {'1': '_valid'},
  ],
};

@$core.Deprecated('Use quotesReceiveDescriptor instead')
const QuotesReceive_LinesItem$json = {
  '1': 'LinesItem',
  '2': [
    {'1': 'need', '3': 1, '4': 1, '5': 12, '10': 'need'},
    {'1': 'price', '3': 2, '4': 1, '5': 18, '10': 'price'},
  ],
};

/// Descriptor for `QuotesReceive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List quotesReceiveDescriptor = $convert.base64Decode(
    'Cg1RdW90ZXNSZWNlaXZlEg4KAmlkGAEgASgMUgJpZBIZCgVmaWxlcxgCIAEoCUgAUgVmaWxlc4'
    'gBARIXCgRub3RlGAMgASgJSAFSBG5vdGWIAQESGQoFdmFsaWQYBCABKBJIAlIFdmFsaWSIAQES'
    'PwoFbGluZXMYBSADKAsyKS5lZHV4YWwuc2Nob29sLnYxLlF1b3Rlc1JlY2VpdmUuTGluZXNJdG'
    'VtUgVsaW5lcxo1CglMaW5lc0l0ZW0SEgoEbmVlZBgBIAEoDFIEbmVlZBIUCgVwcmljZRgCIAEo'
    'ElIFcHJpY2VCCAoGX2ZpbGVzQgcKBV9ub3RlQggKBl92YWxpZA==');

@$core.Deprecated('Use quotesChooseDescriptor instead')
const QuotesChoose$json = {
  '1': 'QuotesChoose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `QuotesChoose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List quotesChooseDescriptor = $convert.base64Decode(
    'CgxRdW90ZXNDaG9vc2USDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcmVhc29u');

@$core.Deprecated('Use quotesRemoveDescriptor instead')
const QuotesRemove$json = {
  '1': 'QuotesRemove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `QuotesRemove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List quotesRemoveDescriptor =
    $convert.base64Decode('CgxRdW90ZXNSZW1vdmUSDgoCaWQYASABKAxSAmlk');

@$core.Deprecated('Use ordersIssueDescriptor instead')
const OrdersIssue$json = {
  '1': 'OrdersIssue',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'purchase', '3': 2, '4': 1, '5': 12, '10': 'purchase'},
    {'1': 'supplier', '3': 3, '4': 1, '5': 12, '10': 'supplier'},
    {'1': 'note', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `OrdersIssue`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ordersIssueDescriptor = $convert.base64Decode(
    'CgtPcmRlcnNJc3N1ZRIOCgJpZBgBIAEoDFICaWQSGgoIcHVyY2hhc2UYAiABKAxSCHB1cmNoYX'
    'NlEhoKCHN1cHBsaWVyGAMgASgMUghzdXBwbGllchIXCgRub3RlGAQgASgJSABSBG5vdGWIAQFC'
    'BwoFX25vdGU=');

@$core.Deprecated('Use ordersSendDescriptor instead')
const OrdersSend$json = {
  '1': 'OrdersSend',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `OrdersSend`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ordersSendDescriptor =
    $convert.base64Decode('CgpPcmRlcnNTZW5kEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use ordersCancelDescriptor instead')
const OrdersCancel$json = {
  '1': 'OrdersCancel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `OrdersCancel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ordersCancelDescriptor = $convert.base64Decode(
    'CgxPcmRlcnNDYW5jZWwSDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcmVhc29u');

@$core.Deprecated('Use sinvoicesEnterDescriptor instead')
const SinvoicesEnter$json = {
  '1': 'SinvoicesEnter',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'supplier', '3': 2, '4': 1, '5': 12, '10': 'supplier'},
    {'1': 'order', '3': 3, '4': 1, '5': 12, '9': 0, '10': 'order', '17': true},
    {'1': 'ref', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'ref', '17': true},
    {'1': 'day', '3': 5, '4': 1, '5': 18, '10': 'day'},
    {'1': 'due', '3': 6, '4': 1, '5': 18, '9': 2, '10': 'due', '17': true},
    {'1': 'total', '3': 7, '4': 1, '5': 18, '10': 'total'},
    {'1': 'note', '3': 8, '4': 1, '5': 9, '9': 3, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_order'},
    {'1': '_ref'},
    {'1': '_due'},
    {'1': '_note'},
  ],
};

/// Descriptor for `SinvoicesEnter`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sinvoicesEnterDescriptor = $convert.base64Decode(
    'Cg5TaW52b2ljZXNFbnRlchIOCgJpZBgBIAEoDFICaWQSGgoIc3VwcGxpZXIYAiABKAxSCHN1cH'
    'BsaWVyEhkKBW9yZGVyGAMgASgMSABSBW9yZGVyiAEBEhUKA3JlZhgEIAEoCUgBUgNyZWaIAQES'
    'EAoDZGF5GAUgASgSUgNkYXkSFQoDZHVlGAYgASgSSAJSA2R1ZYgBARIUCgV0b3RhbBgHIAEoEl'
    'IFdG90YWwSFwoEbm90ZRgIIAEoCUgDUgRub3RliAEBQggKBl9vcmRlckIGCgRfcmVmQgYKBF9k'
    'dWVCBwoFX25vdGU=');

@$core.Deprecated('Use sinvoicesApproveDescriptor instead')
const SinvoicesApprove$json = {
  '1': 'SinvoicesApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SinvoicesApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sinvoicesApproveDescriptor =
    $convert.base64Decode('ChBTaW52b2ljZXNBcHByb3ZlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use sinvoicesRefuseDescriptor instead')
const SinvoicesRefuse$json = {
  '1': 'SinvoicesRefuse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `SinvoicesRefuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sinvoicesRefuseDescriptor = $convert.base64Decode(
    'Cg9TaW52b2ljZXNSZWZ1c2USDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcmVhc2'
    '9u');

@$core.Deprecated('Use sinvoicesReverseDescriptor instead')
const SinvoicesReverse$json = {
  '1': 'SinvoicesReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reversal', '3': 2, '4': 1, '5': 12, '10': 'reversal'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `SinvoicesReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sinvoicesReverseDescriptor = $convert.base64Decode(
    'ChBTaW52b2ljZXNSZXZlcnNlEg4KAmlkGAEgASgMUgJpZBIaCghyZXZlcnNhbBgCIAEoDFIIcm'
    'V2ZXJzYWwSFgoGcmVhc29uGAMgASgJUgZyZWFzb24=');

@$core.Deprecated('Use spaysPayDescriptor instead')
const SpaysPay$json = {
  '1': 'SpaysPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'invoice', '3': 2, '4': 1, '5': 12, '10': 'invoice'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'method', '3': 4, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'account',
      '17': true
    },
    {'1': 'day', '3': 6, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'reference',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_account'},
    {'1': '_reference'},
  ],
};

/// Descriptor for `SpaysPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List spaysPayDescriptor = $convert.base64Decode(
    'CghTcGF5c1BheRIOCgJpZBgBIAEoDFICaWQSGAoHaW52b2ljZRgCIAEoDFIHaW52b2ljZRIWCg'
    'ZhbW91bnQYAyABKBJSBmFtb3VudBIWCgZtZXRob2QYBCABKBJSBm1ldGhvZBIdCgdhY2NvdW50'
    'GAUgASgMSABSB2FjY291bnSIAQESEAoDZGF5GAYgASgSUgNkYXkSIQoJcmVmZXJlbmNlGAcgAS'
    'gJSAFSCXJlZmVyZW5jZYgBAUIKCghfYWNjb3VudEIMCgpfcmVmZXJlbmNl');

@$core.Deprecated('Use spaysReverseDescriptor instead')
const SpaysReverse$json = {
  '1': 'SpaysReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reversal', '3': 2, '4': 1, '5': 12, '10': 'reversal'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `SpaysReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List spaysReverseDescriptor = $convert.base64Decode(
    'CgxTcGF5c1JldmVyc2USDgoCaWQYASABKAxSAmlkEhoKCHJldmVyc2FsGAIgASgMUghyZXZlcn'
    'NhbBIWCgZyZWFzb24YAyABKAlSBnJlYXNvbg==');

@$core.Deprecated('Use statRatesAddDescriptor instead')
const StatRatesAdd$json = {
  '1': 'StatRatesAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'code', '3': 2, '4': 1, '5': 9, '10': 'code'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'mode', '3': 5, '4': 1, '5': 18, '10': 'mode'},
    {'1': 'rate', '3': 6, '4': 1, '5': 18, '9': 0, '10': 'rate', '17': true},
    {
      '1': 'amount',
      '3': 7,
      '4': 1,
      '5': 18,
      '9': 1,
      '10': 'amount',
      '17': true
    },
    {'1': 'bands', '3': 8, '4': 1, '5': 9, '9': 2, '10': 'bands', '17': true},
    {'1': 'low', '3': 9, '4': 1, '5': 18, '9': 3, '10': 'low', '17': true},
    {'1': 'high', '3': 10, '4': 1, '5': 18, '9': 4, '10': 'high', '17': true},
    {
      '1': 'employer',
      '3': 11,
      '4': 1,
      '5': 18,
      '9': 5,
      '10': 'employer',
      '17': true
    },
    {
      '1': 'relief',
      '3': 12,
      '4': 1,
      '5': 18,
      '9': 6,
      '10': 'relief',
      '17': true
    },
    {
      '1': 'before',
      '3': 13,
      '4': 1,
      '5': 8,
      '9': 7,
      '10': 'before',
      '17': true
    },
    {'1': 'note', '3': 14, '4': 1, '5': 9, '9': 8, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_rate'},
    {'1': '_amount'},
    {'1': '_bands'},
    {'1': '_low'},
    {'1': '_high'},
    {'1': '_employer'},
    {'1': '_relief'},
    {'1': '_before'},
    {'1': '_note'},
  ],
};

/// Descriptor for `StatRatesAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statRatesAddDescriptor = $convert.base64Decode(
    'CgxTdGF0UmF0ZXNBZGQSDgoCaWQYASABKAxSAmlkEhIKBGNvZGUYAiABKAlSBGNvZGUSEgoEbm'
    'FtZRgDIAEoCVIEbmFtZRIWCgZzdGFydHMYBCABKBJSBnN0YXJ0cxISCgRtb2RlGAUgASgSUgRt'
    'b2RlEhcKBHJhdGUYBiABKBJIAFIEcmF0ZYgBARIbCgZhbW91bnQYByABKBJIAVIGYW1vdW50iA'
    'EBEhkKBWJhbmRzGAggASgJSAJSBWJhbmRziAEBEhUKA2xvdxgJIAEoEkgDUgNsb3eIAQESFwoE'
    'aGlnaBgKIAEoEkgEUgRoaWdoiAEBEh8KCGVtcGxveWVyGAsgASgSSAVSCGVtcGxveWVyiAEBEh'
    'sKBnJlbGllZhgMIAEoEkgGUgZyZWxpZWaIAQESGwoGYmVmb3JlGA0gASgISAdSBmJlZm9yZYgB'
    'ARIXCgRub3RlGA4gASgJSAhSBG5vdGWIAQFCBwoFX3JhdGVCCQoHX2Ftb3VudEIICgZfYmFuZH'
    'NCBgoEX2xvd0IHCgVfaGlnaEILCglfZW1wbG95ZXJCCQoHX3JlbGllZkIJCgdfYmVmb3JlQgcK'
    'BV9ub3Rl');

@$core.Deprecated('Use statRatesKenyaDescriptor instead')
const StatRatesKenya$json = {
  '1': 'StatRatesKenya',
  '2': [
    {'1': 'ids', '3': 1, '4': 3, '5': 12, '10': 'ids'},
  ],
};

/// Descriptor for `StatRatesKenya`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List statRatesKenyaDescriptor =
    $convert.base64Decode('Cg5TdGF0UmF0ZXNLZW55YRIQCgNpZHMYASADKAxSA2lkcw==');

@$core.Deprecated('Use remitsPayDescriptor instead')
const RemitsPay$json = {
  '1': 'RemitsPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'code', '3': 2, '4': 1, '5': 9, '10': 'code'},
    {'1': 'month', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'month', '17': true},
    {'1': 'amount', '3': 4, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'method', '3': 5, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 6,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'account',
      '17': true
    },
    {'1': 'day', '3': 7, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'reference',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_month'},
    {'1': '_account'},
    {'1': '_reference'},
  ],
};

/// Descriptor for `RemitsPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List remitsPayDescriptor = $convert.base64Decode(
    'CglSZW1pdHNQYXkSDgoCaWQYASABKAxSAmlkEhIKBGNvZGUYAiABKAlSBGNvZGUSGQoFbW9udG'
    'gYAyABKBJIAFIFbW9udGiIAQESFgoGYW1vdW50GAQgASgSUgZhbW91bnQSFgoGbWV0aG9kGAUg'
    'ASgSUgZtZXRob2QSHQoHYWNjb3VudBgGIAEoDEgBUgdhY2NvdW50iAEBEhAKA2RheRgHIAEoEl'
    'IDZGF5EiEKCXJlZmVyZW5jZRgIIAEoCUgCUglyZWZlcmVuY2WIAQFCCAoGX21vbnRoQgoKCF9h'
    'Y2NvdW50QgwKCl9yZWZlcmVuY2U=');

@$core.Deprecated('Use remitsReverseDescriptor instead')
const RemitsReverse$json = {
  '1': 'RemitsReverse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reversal', '3': 2, '4': 1, '5': 12, '10': 'reversal'},
    {'1': 'reason', '3': 3, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `RemitsReverse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List remitsReverseDescriptor = $convert.base64Decode(
    'Cg1SZW1pdHNSZXZlcnNlEg4KAmlkGAEgASgMUgJpZBIaCghyZXZlcnNhbBgCIAEoDFIIcmV2ZX'
    'JzYWwSFgoGcmVhc29uGAMgASgJUgZyZWFzb24=');

@$core.Deprecated('Use sponsorsAddDescriptor instead')
const SponsorsAdd$json = {
  '1': 'SponsorsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'contact',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'contact',
      '17': true
    },
    {'1': 'phone', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'phone', '17': true},
    {'1': 'email', '3': 5, '4': 1, '5': 9, '9': 2, '10': 'email', '17': true},
    {
      '1': 'promised',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 3,
      '10': 'promised',
      '17': true
    },
    {'1': 'note', '3': 7, '4': 1, '5': 9, '9': 4, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_contact'},
    {'1': '_phone'},
    {'1': '_email'},
    {'1': '_promised'},
    {'1': '_note'},
  ],
};

/// Descriptor for `SponsorsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sponsorsAddDescriptor = $convert.base64Decode(
    'CgtTcG9uc29yc0FkZBIOCgJpZBgBIAEoDFICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRIdCgdjb2'
    '50YWN0GAMgASgJSABSB2NvbnRhY3SIAQESGQoFcGhvbmUYBCABKAlIAVIFcGhvbmWIAQESGQoF'
    'ZW1haWwYBSABKAlIAlIFZW1haWyIAQESHwoIcHJvbWlzZWQYBiABKBJIA1IIcHJvbWlzZWSIAQ'
    'ESFwoEbm90ZRgHIAEoCUgEUgRub3RliAEBQgoKCF9jb250YWN0QggKBl9waG9uZUIICgZfZW1h'
    'aWxCCwoJX3Byb21pc2VkQgcKBV9ub3Rl');

@$core.Deprecated('Use sponsorsEditDescriptor instead')
const SponsorsEdit$json = {
  '1': 'SponsorsEdit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {
      '1': 'contact',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'contact',
      '17': true
    },
    {'1': 'phone', '3': 4, '4': 1, '5': 9, '9': 2, '10': 'phone', '17': true},
    {'1': 'email', '3': 5, '4': 1, '5': 9, '9': 3, '10': 'email', '17': true},
    {
      '1': 'promised',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'promised',
      '17': true
    },
    {'1': 'note', '3': 7, '4': 1, '5': 9, '9': 5, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_contact'},
    {'1': '_phone'},
    {'1': '_email'},
    {'1': '_promised'},
    {'1': '_note'},
  ],
};

/// Descriptor for `SponsorsEdit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sponsorsEditDescriptor = $convert.base64Decode(
    'CgxTcG9uc29yc0VkaXQSDgoCaWQYASABKAxSAmlkEhcKBG5hbWUYAiABKAlIAFIEbmFtZYgBAR'
    'IdCgdjb250YWN0GAMgASgJSAFSB2NvbnRhY3SIAQESGQoFcGhvbmUYBCABKAlIAlIFcGhvbmWI'
    'AQESGQoFZW1haWwYBSABKAlIA1IFZW1haWyIAQESHwoIcHJvbWlzZWQYBiABKBJIBFIIcHJvbW'
    'lzZWSIAQESFwoEbm90ZRgHIAEoCUgFUgRub3RliAEBQgcKBV9uYW1lQgoKCF9jb250YWN0QggK'
    'Bl9waG9uZUIICgZfZW1haWxCCwoJX3Byb21pc2VkQgcKBV9ub3Rl');

@$core.Deprecated('Use sponsorsCloseDescriptor instead')
const SponsorsClose$json = {
  '1': 'SponsorsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SponsorsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sponsorsCloseDescriptor =
    $convert.base64Decode('Cg1TcG9uc29yc0Nsb3NlEg4KAmlkGAEgASgMUgJpZA==');

@$core.Deprecated('Use sponsorsReopenDescriptor instead')
const SponsorsReopen$json = {
  '1': 'SponsorsReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `SponsorsReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sponsorsReopenDescriptor =
    $convert.base64Decode('Cg5TcG9uc29yc1Jlb3BlbhIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use unmatchedAddDescriptor instead')
const UnmatchedAdd$json = {
  '1': 'UnmatchedAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'amount', '3': 2, '4': 1, '5': 18, '10': 'amount'},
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
    {'1': 'payer', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'payer', '17': true},
    {'1': 'paid', '3': 6, '4': 1, '5': 18, '10': 'paid'},
    {
      '1': 'account',
      '3': 7,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'account',
      '17': true
    },
    {'1': 'note', '3': 8, '4': 1, '5': 9, '9': 3, '10': 'note', '17': true},
  ],
  '8': [
    {'1': '_reference'},
    {'1': '_payer'},
    {'1': '_account'},
    {'1': '_note'},
  ],
};

/// Descriptor for `UnmatchedAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List unmatchedAddDescriptor = $convert.base64Decode(
    'CgxVbm1hdGNoZWRBZGQSDgoCaWQYASABKAxSAmlkEhYKBmFtb3VudBgCIAEoElIGYW1vdW50Eh'
    'YKBm1ldGhvZBgDIAEoElIGbWV0aG9kEiEKCXJlZmVyZW5jZRgEIAEoCUgAUglyZWZlcmVuY2WI'
    'AQESGQoFcGF5ZXIYBSABKAlIAVIFcGF5ZXKIAQESEgoEcGFpZBgGIAEoElIEcGFpZBIdCgdhY2'
    'NvdW50GAcgASgMSAJSB2FjY291bnSIAQESFwoEbm90ZRgIIAEoCUgDUgRub3RliAEBQgwKCl9y'
    'ZWZlcmVuY2VCCAoGX3BheWVyQgoKCF9hY2NvdW50QgcKBV9ub3Rl');

@$core.Deprecated('Use unmatchedGiveDescriptor instead')
const UnmatchedGive$json = {
  '1': 'UnmatchedGive',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'payment', '3': 2, '4': 1, '5': 12, '10': 'payment'},
    {'1': 'student', '3': 3, '4': 1, '5': 12, '10': 'student'},
    {
      '1': 'invoice',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'invoice',
      '17': true
    },
  ],
  '8': [
    {'1': '_invoice'},
  ],
};

/// Descriptor for `UnmatchedGive`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List unmatchedGiveDescriptor = $convert.base64Decode(
    'Cg1Vbm1hdGNoZWRHaXZlEg4KAmlkGAEgASgMUgJpZBIYCgdwYXltZW50GAIgASgMUgdwYXltZW'
    '50EhgKB3N0dWRlbnQYAyABKAxSB3N0dWRlbnQSHQoHaW52b2ljZRgEIAEoDEgAUgdpbnZvaWNl'
    'iAEBQgoKCF9pbnZvaWNl');

@$core.Deprecated('Use unmatchedReturnDescriptor instead')
const UnmatchedReturn$json = {
  '1': 'UnmatchedReturn',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `UnmatchedReturn`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List unmatchedReturnDescriptor = $convert.base64Decode(
    'Cg9Vbm1hdGNoZWRSZXR1cm4SDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcmVhc2'
    '9u');

@$core.Deprecated('Use refundsAskDescriptor instead')
const RefundsAsk$json = {
  '1': 'RefundsAsk',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
    {
      '1': 'payment',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'payment',
      '17': true
    },
  ],
  '8': [
    {'1': '_payment'},
  ],
};

/// Descriptor for `RefundsAsk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List refundsAskDescriptor = $convert.base64Decode(
    'CgpSZWZ1bmRzQXNrEg4KAmlkGAEgASgMUgJpZBIYCgdzdHVkZW50GAIgASgMUgdzdHVkZW50Eh'
    'YKBmFtb3VudBgDIAEoElIGYW1vdW50EhYKBnJlYXNvbhgEIAEoCVIGcmVhc29uEh0KB3BheW1l'
    'bnQYBSABKAxIAFIHcGF5bWVudIgBAUIKCghfcGF5bWVudA==');

@$core.Deprecated('Use refundsApproveDescriptor instead')
const RefundsApprove$json = {
  '1': 'RefundsApprove',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

/// Descriptor for `RefundsApprove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List refundsApproveDescriptor =
    $convert.base64Decode('Cg5SZWZ1bmRzQXBwcm92ZRIOCgJpZBgBIAEoDFICaWQ=');

@$core.Deprecated('Use refundsRefuseDescriptor instead')
const RefundsRefuse$json = {
  '1': 'RefundsRefuse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `RefundsRefuse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List refundsRefuseDescriptor = $convert.base64Decode(
    'Cg1SZWZ1bmRzUmVmdXNlEg4KAmlkGAEgASgMUgJpZBIWCgZyZWFzb24YAiABKAlSBnJlYXNvbg'
    '==');

@$core.Deprecated('Use refundsPayDescriptor instead')
const RefundsPay$json = {
  '1': 'RefundsPay',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'method', '3': 2, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'account',
      '17': true
    },
    {
      '1': 'reference',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'reference',
      '17': true
    },
  ],
  '8': [
    {'1': '_account'},
    {'1': '_reference'},
  ],
};

/// Descriptor for `RefundsPay`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List refundsPayDescriptor = $convert.base64Decode(
    'CgpSZWZ1bmRzUGF5Eg4KAmlkGAEgASgMUgJpZBIWCgZtZXRob2QYAiABKBJSBm1ldGhvZBIdCg'
    'dhY2NvdW50GAMgASgMSABSB2FjY291bnSIAQESIQoJcmVmZXJlbmNlGAQgASgJSAFSCXJlZmVy'
    'ZW5jZYgBAUIKCghfYWNjb3VudEIMCgpfcmVmZXJlbmNl');

@$core.Deprecated('Use fyearsAddDescriptor instead')
const FyearsAdd$json = {
  '1': 'FyearsAdd',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'starts', '3': 3, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '10': 'ends'},
  ],
};

/// Descriptor for `FyearsAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fyearsAddDescriptor = $convert.base64Decode(
    'CglGeWVhcnNBZGQSDgoCaWQYASABKAxSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSFgoGc3Rhcn'
    'RzGAMgASgSUgZzdGFydHMSEgoEZW5kcxgEIAEoElIEZW5kcw==');

@$core.Deprecated('Use fyearsCloseDescriptor instead')
const FyearsClose$json = {
  '1': 'FyearsClose',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'journal', '3': 2, '4': 1, '5': 12, '10': 'journal'},
  ],
};

/// Descriptor for `FyearsClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fyearsCloseDescriptor = $convert.base64Decode(
    'CgtGeWVhcnNDbG9zZRIOCgJpZBgBIAEoDFICaWQSGAoHam91cm5hbBgCIAEoDFIHam91cm5hbA'
    '==');

@$core.Deprecated('Use fyearsReopenDescriptor instead')
const FyearsReopen$json = {
  '1': 'FyearsReopen',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'reversal', '3': 3, '4': 1, '5': 12, '10': 'reversal'},
  ],
};

/// Descriptor for `FyearsReopen`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fyearsReopenDescriptor = $convert.base64Decode(
    'CgxGeWVhcnNSZW9wZW4SDgoCaWQYASABKAxSAmlkEhYKBnJlYXNvbhgCIAEoCVIGcmVhc29uEh'
    'oKCHJldmVyc2FsGAMgASgMUghyZXZlcnNhbA==');

@$core.Deprecated('Use sponsorPaysSplitDescriptor instead')
const SponsorPaysSplit$json = {
  '1': 'SponsorPaysSplit',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'sponsor', '3': 2, '4': 1, '5': 12, '10': 'sponsor'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {'1': 'method', '3': 4, '4': 1, '5': 18, '10': 'method'},
    {
      '1': 'account',
      '3': 5,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'account',
      '17': true
    },
    {'1': 'day', '3': 6, '4': 1, '5': 18, '10': 'day'},
    {
      '1': 'reference',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'reference',
      '17': true
    },
    {'1': 'note', '3': 8, '4': 1, '5': 9, '9': 2, '10': 'note', '17': true},
    {
      '1': 'shares',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.SponsorPaysSplit.SharesItem',
      '10': 'shares'
    },
  ],
  '3': [SponsorPaysSplit_SharesItem$json],
  '8': [
    {'1': '_account'},
    {'1': '_reference'},
    {'1': '_note'},
  ],
};

@$core.Deprecated('Use sponsorPaysSplitDescriptor instead')
const SponsorPaysSplit_SharesItem$json = {
  '1': 'SharesItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'student', '3': 2, '4': 1, '5': 12, '10': 'student'},
    {'1': 'amount', '3': 3, '4': 1, '5': 18, '10': 'amount'},
    {
      '1': 'invoice',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'invoice',
      '17': true
    },
  ],
  '8': [
    {'1': '_invoice'},
  ],
};

/// Descriptor for `SponsorPaysSplit`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sponsorPaysSplitDescriptor = $convert.base64Decode(
    'ChBTcG9uc29yUGF5c1NwbGl0Eg4KAmlkGAEgASgMUgJpZBIYCgdzcG9uc29yGAIgASgMUgdzcG'
    '9uc29yEhYKBmFtb3VudBgDIAEoElIGYW1vdW50EhYKBm1ldGhvZBgEIAEoElIGbWV0aG9kEh0K'
    'B2FjY291bnQYBSABKAxIAFIHYWNjb3VudIgBARIQCgNkYXkYBiABKBJSA2RheRIhCglyZWZlcm'
    'VuY2UYByABKAlIAVIJcmVmZXJlbmNliAEBEhcKBG5vdGUYCCABKAlIAlIEbm90ZYgBARJFCgZz'
    'aGFyZXMYCSADKAsyLS5lZHV4YWwuc2Nob29sLnYxLlNwb25zb3JQYXlzU3BsaXQuU2hhcmVzSX'
    'RlbVIGc2hhcmVzGnkKClNoYXJlc0l0ZW0SDgoCaWQYASABKAxSAmlkEhgKB3N0dWRlbnQYAiAB'
    'KAxSB3N0dWRlbnQSFgoGYW1vdW50GAMgASgSUgZhbW91bnQSHQoHaW52b2ljZRgEIAEoDEgAUg'
    'dpbnZvaWNliAEBQgoKCF9pbnZvaWNlQgoKCF9hY2NvdW50QgwKCl9yZWZlcmVuY2VCBwoFX25v'
    'dGU=');

@$core.Deprecated('Use examWorkStartDescriptor instead')
const ExamWorkStart$json = {
  '1': 'ExamWorkStart',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'term', '3': 3, '4': 1, '5': 12, '10': 'term'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 5, '4': 1, '5': 18, '10': 'ends'},
    {'1': 'kind', '3': 6, '4': 1, '5': 18, '10': 'kind'},
    {'1': 'plan', '3': 7, '4': 1, '5': 9, '9': 0, '10': 'plan', '17': true},
    {'1': 'type', '3': 8, '4': 1, '5': 18, '9': 1, '10': 'type', '17': true},
  ],
  '8': [
    {'1': '_plan'},
    {'1': '_type'},
  ],
};

/// Descriptor for `ExamWorkStart`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkStartDescriptor = $convert.base64Decode(
    'Cg1FeGFtV29ya1N0YXJ0Eg4KAmlkGAEgASgMUgJpZBISCgRuYW1lGAIgASgJUgRuYW1lEhIKBH'
    'Rlcm0YAyABKAxSBHRlcm0SFgoGc3RhcnRzGAQgASgSUgZzdGFydHMSEgoEZW5kcxgFIAEoElIE'
    'ZW5kcxISCgRraW5kGAYgASgSUgRraW5kEhcKBHBsYW4YByABKAlIAFIEcGxhbogBARIXCgR0eX'
    'BlGAggASgSSAFSBHR5cGWIAQFCBwoFX3BsYW5CBwoFX3R5cGU=');

@$core.Deprecated('Use examWorkSaveDescriptor instead')
const ExamWorkSave$json = {
  '1': 'ExamWorkSave',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'step', '3': 2, '4': 1, '5': 18, '10': 'step'},
    {'1': 'plan', '3': 3, '4': 1, '5': 9, '10': 'plan'},
    {'1': 'name', '3': 4, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'term', '3': 5, '4': 1, '5': 12, '9': 1, '10': 'term', '17': true},
    {
      '1': 'starts',
      '3': 6,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'starts',
      '17': true
    },
    {'1': 'ends', '3': 7, '4': 1, '5': 18, '9': 3, '10': 'ends', '17': true},
  ],
  '8': [
    {'1': '_name'},
    {'1': '_term'},
    {'1': '_starts'},
    {'1': '_ends'},
  ],
};

/// Descriptor for `ExamWorkSave`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkSaveDescriptor = $convert.base64Decode(
    'CgxFeGFtV29ya1NhdmUSEgoEZXhhbRgBIAEoDFIEZXhhbRISCgRzdGVwGAIgASgSUgRzdGVwEh'
    'IKBHBsYW4YAyABKAlSBHBsYW4SFwoEbmFtZRgEIAEoCUgAUgRuYW1liAEBEhcKBHRlcm0YBSAB'
    'KAxIAVIEdGVybYgBARIbCgZzdGFydHMYBiABKBJIAlIGc3RhcnRziAEBEhcKBGVuZHMYByABKB'
    'JIA1IEZW5kc4gBAUIHCgVfbmFtZUIHCgVfdGVybUIJCgdfc3RhcnRzQgcKBV9lbmRz');

@$core.Deprecated('Use examWorkSwitchDescriptor instead')
const ExamWorkSwitch$json = {
  '1': 'ExamWorkSwitch',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'kind', '3': 2, '4': 1, '5': 18, '10': 'kind'},
  ],
};

/// Descriptor for `ExamWorkSwitch`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkSwitchDescriptor = $convert.base64Decode(
    'Cg5FeGFtV29ya1N3aXRjaBISCgRleGFtGAEgASgMUgRleGFtEhIKBGtpbmQYAiABKBJSBGtpbm'
    'Q=');

@$core.Deprecated('Use examWorkPapersDescriptor instead')
const ExamWorkPapers$json = {
  '1': 'ExamWorkPapers',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {
      '1': 'papers',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkPapers.PapersItem',
      '10': 'papers'
    },
    {'1': 'remove', '3': 3, '4': 3, '5': 12, '10': 'remove'},
  ],
  '3': [ExamWorkPapers_PapersItem$json],
};

@$core.Deprecated('Use examWorkPapersDescriptor instead')
const ExamWorkPapers_PapersItem$json = {
  '1': 'PapersItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '10': 'grade'},
    {'1': 'subject', '3': 3, '4': 1, '5': 12, '10': 'subject'},
    {
      '1': 'format',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'format',
      '17': true
    },
    {'1': 'name', '3': 5, '4': 1, '5': 9, '9': 1, '10': 'name', '17': true},
    {'1': 'marks', '3': 6, '4': 1, '5': 18, '10': 'marks'},
    {
      '1': 'minutes',
      '3': 7,
      '4': 1,
      '5': 18,
      '9': 2,
      '10': 'minutes',
      '17': true
    },
    {'1': 'date', '3': 8, '4': 1, '5': 18, '9': 3, '10': 'date', '17': true},
    {
      '1': 'position',
      '3': 9,
      '4': 1,
      '5': 18,
      '9': 4,
      '10': 'position',
      '17': true
    },
  ],
  '8': [
    {'1': '_format'},
    {'1': '_name'},
    {'1': '_minutes'},
    {'1': '_date'},
    {'1': '_position'},
  ],
};

/// Descriptor for `ExamWorkPapers`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkPapersDescriptor = $convert.base64Decode(
    'Cg5FeGFtV29ya1BhcGVycxISCgRleGFtGAEgASgMUgRleGFtEkMKBnBhcGVycxgCIAMoCzIrLm'
    'VkdXhhbC5zY2hvb2wudjEuRXhhbVdvcmtQYXBlcnMuUGFwZXJzSXRlbVIGcGFwZXJzEhYKBnJl'
    'bW92ZRgDIAMoDFIGcmVtb3ZlGqcCCgpQYXBlcnNJdGVtEg4KAmlkGAEgASgMUgJpZBIUCgVncm'
    'FkZRgCIAEoDFIFZ3JhZGUSGAoHc3ViamVjdBgDIAEoDFIHc3ViamVjdBIbCgZmb3JtYXQYBCAB'
    'KAxIAFIGZm9ybWF0iAEBEhcKBG5hbWUYBSABKAlIAVIEbmFtZYgBARIUCgVtYXJrcxgGIAEoEl'
    'IFbWFya3MSHQoHbWludXRlcxgHIAEoEkgCUgdtaW51dGVziAEBEhcKBGRhdGUYCCABKBJIA1IE'
    'ZGF0ZYgBARIfCghwb3NpdGlvbhgJIAEoEkgEUghwb3NpdGlvbogBAUIJCgdfZm9ybWF0QgcKBV'
    '9uYW1lQgoKCF9taW51dGVzQgcKBV9kYXRlQgsKCV9wb3NpdGlvbg==');

@$core.Deprecated('Use examWorkEnterDescriptor instead')
const ExamWorkEnter$json = {
  '1': 'ExamWorkEnter',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {
      '1': 'entries',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkEnter.EntriesItem',
      '10': 'entries'
    },
  ],
  '3': [ExamWorkEnter_EntriesItem$json],
};

@$core.Deprecated('Use examWorkEnterDescriptor instead')
const ExamWorkEnter_EntriesItem$json = {
  '1': 'EntriesItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'paper', '3': 2, '4': 1, '5': 12, '10': 'paper'},
    {'1': 'score', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'score', '17': true},
    {'1': 'absent', '3': 4, '4': 1, '5': 8, '9': 1, '10': 'absent', '17': true},
  ],
  '8': [
    {'1': '_score'},
    {'1': '_absent'},
  ],
};

/// Descriptor for `ExamWorkEnter`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkEnterDescriptor = $convert.base64Decode(
    'Cg1FeGFtV29ya0VudGVyEhIKBGV4YW0YASABKAxSBGV4YW0SRQoHZW50cmllcxgCIAMoCzIrLm'
    'VkdXhhbC5zY2hvb2wudjEuRXhhbVdvcmtFbnRlci5FbnRyaWVzSXRlbVIHZW50cmllcxqKAQoL'
    'RW50cmllc0l0ZW0SGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIUCgVwYXBlchgCIAEoDFIFcG'
    'FwZXISGQoFc2NvcmUYAyABKBJIAFIFc2NvcmWIAQESGwoGYWJzZW50GAQgASgISAFSBmFic2Vu'
    'dIgBAUIICgZfc2NvcmVCCQoHX2Fic2VudA==');

@$core.Deprecated('Use examWorkTimetableDescriptor instead')
const ExamWorkTimetable$json = {
  '1': 'ExamWorkTimetable',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {
      '1': 'sittings',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkTimetable.SittingsItem',
      '10': 'sittings'
    },
    {
      '1': 'duties',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkTimetable.DutiesItem',
      '10': 'duties'
    },
  ],
  '3': [ExamWorkTimetable_SittingsItem$json, ExamWorkTimetable_DutiesItem$json],
};

@$core.Deprecated('Use examWorkTimetableDescriptor instead')
const ExamWorkTimetable_SittingsItem$json = {
  '1': 'SittingsItem',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'paper', '3': 2, '4': 1, '5': 12, '10': 'paper'},
    {'1': 'day', '3': 3, '4': 1, '5': 18, '10': 'day'},
    {'1': 'starts', '3': 4, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 5, '4': 1, '5': 18, '10': 'ends'},
    {'1': 'fixed', '3': 6, '4': 1, '5': 8, '9': 0, '10': 'fixed', '17': true},
  ],
  '8': [
    {'1': '_fixed'},
  ],
};

@$core.Deprecated('Use examWorkTimetableDescriptor instead')
const ExamWorkTimetable_DutiesItem$json = {
  '1': 'DutiesItem',
  '2': [
    {'1': 'sitting', '3': 1, '4': 1, '5': 12, '10': 'sitting'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {
      '1': 'invigilator',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'invigilator',
      '17': true
    },
    {'1': 'room', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'room', '17': true},
  ],
  '8': [
    {'1': '_invigilator'},
    {'1': '_room'},
  ],
};

/// Descriptor for `ExamWorkTimetable`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkTimetableDescriptor = $convert.base64Decode(
    'ChFFeGFtV29ya1RpbWV0YWJsZRISCgRleGFtGAEgASgMUgRleGFtEkwKCHNpdHRpbmdzGAIgAy'
    'gLMjAuZWR1eGFsLnNjaG9vbC52MS5FeGFtV29ya1RpbWV0YWJsZS5TaXR0aW5nc0l0ZW1SCHNp'
    'dHRpbmdzEkYKBmR1dGllcxgDIAMoCzIuLmVkdXhhbC5zY2hvb2wudjEuRXhhbVdvcmtUaW1ldG'
    'FibGUuRHV0aWVzSXRlbVIGZHV0aWVzGpcBCgxTaXR0aW5nc0l0ZW0SDgoCaWQYASABKAxSAmlk'
    'EhQKBXBhcGVyGAIgASgMUgVwYXBlchIQCgNkYXkYAyABKBJSA2RheRIWCgZzdGFydHMYBCABKB'
    'JSBnN0YXJ0cxISCgRlbmRzGAUgASgSUgRlbmRzEhkKBWZpeGVkGAYgASgISABSBWZpeGVkiAEB'
    'QggKBl9maXhlZBqXAQoKRHV0aWVzSXRlbRIYCgdzaXR0aW5nGAEgASgMUgdzaXR0aW5nEhYKBn'
    'N0cmVhbRgCIAEoDFIGc3RyZWFtEiUKC2ludmlnaWxhdG9yGAMgASgMSABSC2ludmlnaWxhdG9y'
    'iAEBEhcKBHJvb20YBCABKAlIAVIEcm9vbYgBAUIOCgxfaW52aWdpbGF0b3JCBwoFX3Jvb20=');

@$core.Deprecated('Use examWorkMoveDescriptor instead')
const ExamWorkMove$json = {
  '1': 'ExamWorkMove',
  '2': [
    {'1': 'sitting', '3': 1, '4': 1, '5': 12, '10': 'sitting'},
    {'1': 'day', '3': 2, '4': 1, '5': 18, '10': 'day'},
    {'1': 'starts', '3': 3, '4': 1, '5': 18, '10': 'starts'},
    {'1': 'ends', '3': 4, '4': 1, '5': 18, '10': 'ends'},
    {'1': 'fixed', '3': 5, '4': 1, '5': 8, '9': 0, '10': 'fixed', '17': true},
  ],
  '8': [
    {'1': '_fixed'},
  ],
};

/// Descriptor for `ExamWorkMove`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkMoveDescriptor = $convert.base64Decode(
    'CgxFeGFtV29ya01vdmUSGAoHc2l0dGluZxgBIAEoDFIHc2l0dGluZxIQCgNkYXkYAiABKBJSA2'
    'RheRIWCgZzdGFydHMYAyABKBJSBnN0YXJ0cxISCgRlbmRzGAQgASgSUgRlbmRzEhkKBWZpeGVk'
    'GAUgASgISABSBWZpeGVkiAEBQggKBl9maXhlZA==');

@$core.Deprecated('Use examWorkInvigilateDescriptor instead')
const ExamWorkInvigilate$json = {
  '1': 'ExamWorkInvigilate',
  '2': [
    {'1': 'sitting', '3': 1, '4': 1, '5': 12, '10': 'sitting'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {
      '1': 'invigilator',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'invigilator',
      '17': true
    },
    {'1': 'room', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'room', '17': true},
  ],
  '8': [
    {'1': '_invigilator'},
    {'1': '_room'},
  ],
};

/// Descriptor for `ExamWorkInvigilate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkInvigilateDescriptor = $convert.base64Decode(
    'ChJFeGFtV29ya0ludmlnaWxhdGUSGAoHc2l0dGluZxgBIAEoDFIHc2l0dGluZxIWCgZzdHJlYW'
    '0YAiABKAxSBnN0cmVhbRIlCgtpbnZpZ2lsYXRvchgDIAEoDEgAUgtpbnZpZ2lsYXRvcogBARIX'
    'CgRyb29tGAQgASgJSAFSBHJvb22IAQFCDgoMX2ludmlnaWxhdG9yQgcKBV9yb29t');

@$core.Deprecated('Use examWorkSwapDescriptor instead')
const ExamWorkSwap$json = {
  '1': 'ExamWorkSwap',
  '2': [
    {'1': 'sitting', '3': 1, '4': 1, '5': 12, '10': 'sitting'},
    {'1': 'stream', '3': 2, '4': 1, '5': 12, '10': 'stream'},
    {'1': 'other', '3': 3, '4': 1, '5': 12, '10': 'other'},
    {'1': 'other_stream', '3': 4, '4': 1, '5': 12, '10': 'otherStream'},
  ],
};

/// Descriptor for `ExamWorkSwap`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkSwapDescriptor = $convert.base64Decode(
    'CgxFeGFtV29ya1N3YXASGAoHc2l0dGluZxgBIAEoDFIHc2l0dGluZxIWCgZzdHJlYW0YAiABKA'
    'xSBnN0cmVhbRIUCgVvdGhlchgDIAEoDFIFb3RoZXISIQoMb3RoZXJfc3RyZWFtGAQgASgMUgtv'
    'dGhlclN0cmVhbQ==');

@$core.Deprecated('Use examWorkPublishDescriptor instead')
const ExamWorkPublish$json = {
  '1': 'ExamWorkPublish',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
  ],
};

/// Descriptor for `ExamWorkPublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkPublishDescriptor = $convert
    .base64Decode('Cg9FeGFtV29ya1B1Ymxpc2gSEgoEZXhhbRgBIAEoDFIEZXhhbQ==');

@$core.Deprecated('Use examWorkUnpublishDescriptor instead')
const ExamWorkUnpublish$json = {
  '1': 'ExamWorkUnpublish',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
  ],
};

/// Descriptor for `ExamWorkUnpublish`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkUnpublishDescriptor = $convert
    .base64Decode('ChFFeGFtV29ya1VucHVibGlzaBISCgRleGFtGAEgASgMUgRleGFt');

@$core.Deprecated('Use examWorkAcceptDescriptor instead')
const ExamWorkAccept$json = {
  '1': 'ExamWorkAccept',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'papers', '3': 2, '4': 3, '5': 12, '10': 'papers'},
    {'1': 'undo', '3': 3, '4': 1, '5': 8, '9': 0, '10': 'undo', '17': true},
  ],
  '8': [
    {'1': '_undo'},
  ],
};

/// Descriptor for `ExamWorkAccept`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkAcceptDescriptor = $convert.base64Decode(
    'Cg5FeGFtV29ya0FjY2VwdBISCgRleGFtGAEgASgMUgRleGFtEhYKBnBhcGVycxgCIAMoDFIGcG'
    'FwZXJzEhcKBHVuZG8YAyABKAhIAFIEdW5kb4gBAUIHCgVfdW5kbw==');

@$core.Deprecated('Use examWorkComposeDescriptor instead')
const ExamWorkCompose$json = {
  '1': 'ExamWorkCompose',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'paper', '3': 2, '4': 1, '5': 12, '10': 'paper'},
    {
      '1': 'picks',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkCompose.PicksItem',
      '10': 'picks'
    },
    {
      '1': 'versions',
      '3': 4,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'versions',
      '17': true
    },
  ],
  '3': [ExamWorkCompose_PicksItem$json],
  '8': [
    {'1': '_versions'},
  ],
};

@$core.Deprecated('Use examWorkComposeDescriptor instead')
const ExamWorkCompose_PicksItem$json = {
  '1': 'PicksItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'list', '3': 2, '4': 1, '5': 9, '10': 'list'},
    {'1': 'pages', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'pages', '17': true},
  ],
  '8': [
    {'1': '_pages'},
  ],
};

/// Descriptor for `ExamWorkCompose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkComposeDescriptor = $convert.base64Decode(
    'Cg9FeGFtV29ya0NvbXBvc2USEgoEZXhhbRgBIAEoDFIEZXhhbRIUCgVwYXBlchgCIAEoDFIFcG'
    'FwZXISQQoFcGlja3MYAyADKAsyKy5lZHV4YWwuc2Nob29sLnYxLkV4YW1Xb3JrQ29tcG9zZS5Q'
    'aWNrc0l0ZW1SBXBpY2tzEh8KCHZlcnNpb25zGAQgASgSSABSCHZlcnNpb25ziAEBGl4KCVBpY2'
    'tzSXRlbRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhIKBGxpc3QYAiABKAlSBGxpc3QSGQoF'
    'cGFnZXMYAyABKBJIAFIFcGFnZXOIAQFCCAoGX3BhZ2VzQgsKCV92ZXJzaW9ucw==');

@$core.Deprecated('Use examWorkSourcesDescriptor instead')
const ExamWorkSources$json = {
  '1': 'ExamWorkSources',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {
      '1': 'sources',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkSources.SourcesItem',
      '10': 'sources'
    },
    {
      '1': 'missing',
      '3': 3,
      '4': 1,
      '5': 18,
      '9': 0,
      '10': 'missing',
      '17': true
    },
    {'1': 'least', '3': 4, '4': 1, '5': 18, '9': 1, '10': 'least', '17': true},
    {'1': 'agree', '3': 5, '4': 1, '5': 8, '9': 2, '10': 'agree', '17': true},
  ],
  '3': [ExamWorkSources_SourcesItem$json],
  '8': [
    {'1': '_missing'},
    {'1': '_least'},
    {'1': '_agree'},
  ],
};

@$core.Deprecated('Use examWorkSourcesDescriptor instead')
const ExamWorkSources_SourcesItem$json = {
  '1': 'SourcesItem',
  '2': [
    {'1': 'source', '3': 1, '4': 1, '5': 12, '10': 'source'},
    {'1': 'weight', '3': 2, '4': 1, '5': 18, '10': 'weight'},
  ],
};

/// Descriptor for `ExamWorkSources`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkSourcesDescriptor = $convert.base64Decode(
    'Cg9FeGFtV29ya1NvdXJjZXMSEgoEZXhhbRgBIAEoDFIEZXhhbRJHCgdzb3VyY2VzGAIgAygLMi'
    '0uZWR1eGFsLnNjaG9vbC52MS5FeGFtV29ya1NvdXJjZXMuU291cmNlc0l0ZW1SB3NvdXJjZXMS'
    'HQoHbWlzc2luZxgDIAEoEkgAUgdtaXNzaW5niAEBEhkKBWxlYXN0GAQgASgSSAFSBWxlYXN0iA'
    'EBEhkKBWFncmVlGAUgASgISAJSBWFncmVliAEBGj0KC1NvdXJjZXNJdGVtEhYKBnNvdXJjZRgB'
    'IAEoDFIGc291cmNlEhYKBndlaWdodBgCIAEoElIGd2VpZ2h0QgoKCF9taXNzaW5nQggKBl9sZW'
    'FzdEIICgZfYWdyZWU=');

@$core.Deprecated('Use examWorkExtraDescriptor instead')
const ExamWorkExtra$json = {
  '1': 'ExamWorkExtra',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'base', '3': 2, '4': 1, '5': 12, '10': 'base'},
    {'1': 'count', '3': 3, '4': 1, '5': 18, '10': 'count'},
    {'1': 'below', '3': 4, '4': 1, '5': 18, '9': 0, '10': 'below', '17': true},
    {'1': 'cap', '3': 5, '4': 1, '5': 18, '9': 1, '10': 'cap', '17': true},
    {
      '1': 'students',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkExtra.StudentsItem',
      '10': 'students'
    },
    {'1': 'agree', '3': 7, '4': 1, '5': 8, '9': 2, '10': 'agree', '17': true},
  ],
  '3': [ExamWorkExtra_StudentsItem$json],
  '8': [
    {'1': '_below'},
    {'1': '_cap'},
    {'1': '_agree'},
  ],
};

@$core.Deprecated('Use examWorkExtraDescriptor instead')
const ExamWorkExtra_StudentsItem$json = {
  '1': 'StudentsItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'why', '3': 3, '4': 1, '5': 18, '10': 'why'},
  ],
};

/// Descriptor for `ExamWorkExtra`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkExtraDescriptor = $convert.base64Decode(
    'Cg1FeGFtV29ya0V4dHJhEhIKBGV4YW0YASABKAxSBGV4YW0SEgoEYmFzZRgCIAEoDFIEYmFzZR'
    'IUCgVjb3VudBgDIAEoElIFY291bnQSGQoFYmVsb3cYBCABKBJIAFIFYmVsb3eIAQESFQoDY2Fw'
    'GAUgASgSSAFSA2NhcIgBARJICghzdHVkZW50cxgGIAMoCzIsLmVkdXhhbC5zY2hvb2wudjEuRX'
    'hhbVdvcmtFeHRyYS5TdHVkZW50c0l0ZW1SCHN0dWRlbnRzEhkKBWFncmVlGAcgASgISAJSBWFn'
    'cmVliAEBGlQKDFN0dWRlbnRzSXRlbRIYCgdzdHVkZW50GAEgASgMUgdzdHVkZW50EhgKB3N1Ym'
    'plY3QYAiABKAxSB3N1YmplY3QSEAoDd2h5GAMgASgSUgN3aHlCCAoGX2JlbG93QgYKBF9jYXBC'
    'CAoGX2FncmVl');

@$core.Deprecated('Use examWorkMarkDescriptor instead')
const ExamWorkMark$json = {
  '1': 'ExamWorkMark',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {
      '1': 'marks',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.eduxal.school.v1.ExamWorkMark.MarksItem',
      '10': 'marks'
    },
    {'1': 'why', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'why', '17': true},
  ],
  '3': [ExamWorkMark_MarksItem$json],
  '8': [
    {'1': '_why'},
  ],
};

@$core.Deprecated('Use examWorkMarkDescriptor instead')
const ExamWorkMark_MarksItem$json = {
  '1': 'MarksItem',
  '2': [
    {'1': 'student', '3': 1, '4': 1, '5': 12, '10': 'student'},
    {'1': 'subject', '3': 2, '4': 1, '5': 12, '10': 'subject'},
    {'1': 'mark', '3': 3, '4': 1, '5': 18, '9': 0, '10': 'mark', '17': true},
  ],
  '8': [
    {'1': '_mark'},
  ],
};

/// Descriptor for `ExamWorkMark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkMarkDescriptor = $convert.base64Decode(
    'CgxFeGFtV29ya01hcmsSEgoEZXhhbRgBIAEoDFIEZXhhbRI+CgVtYXJrcxgCIAMoCzIoLmVkdX'
    'hhbC5zY2hvb2wudjEuRXhhbVdvcmtNYXJrLk1hcmtzSXRlbVIFbWFya3MSFQoDd2h5GAMgASgS'
    'SABSA3doeYgBARphCglNYXJrc0l0ZW0SGAoHc3R1ZGVudBgBIAEoDFIHc3R1ZGVudBIYCgdzdW'
    'JqZWN0GAIgASgMUgdzdWJqZWN0EhcKBG1hcmsYAyABKBJIAFIEbWFya4gBAUIHCgVfbWFya0IG'
    'CgRfd2h5');

@$core.Deprecated('Use examWorkReworkDescriptor instead')
const ExamWorkRework$json = {
  '1': 'ExamWorkRework',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'typed', '3': 2, '4': 1, '5': 8, '9': 0, '10': 'typed', '17': true},
  ],
  '8': [
    {'1': '_typed'},
  ],
};

/// Descriptor for `ExamWorkRework`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkReworkDescriptor = $convert.base64Decode(
    'Cg5FeGFtV29ya1Jld29yaxISCgRleGFtGAEgASgMUgRleGFtEhkKBXR5cGVkGAIgASgISABSBX'
    'R5cGVkiAEBQggKBl90eXBlZA==');

@$core.Deprecated('Use examWorkMaxmarkDescriptor instead')
const ExamWorkMaxmark$json = {
  '1': 'ExamWorkMaxmark',
  '2': [
    {'1': 'paper', '3': 1, '4': 1, '5': 12, '10': 'paper'},
    {'1': 'marks', '3': 2, '4': 1, '5': 18, '10': 'marks'},
  ],
};

/// Descriptor for `ExamWorkMaxmark`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkMaxmarkDescriptor = $convert.base64Decode(
    'Cg9FeGFtV29ya01heG1hcmsSFAoFcGFwZXIYASABKAxSBXBhcGVyEhQKBW1hcmtzGAIgASgSUg'
    'VtYXJrcw==');

@$core.Deprecated('Use examWorkFillDescriptor instead')
const ExamWorkFill$json = {
  '1': 'ExamWorkFill',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'grade', '17': true},
    {
      '1': 'stream',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'stream',
      '17': true
    },
    {
      '1': 'subject',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'subject',
      '17': true
    },
    {'1': 'again', '3': 5, '4': 1, '5': 8, '9': 3, '10': 'again', '17': true},
  ],
  '8': [
    {'1': '_grade'},
    {'1': '_stream'},
    {'1': '_subject'},
    {'1': '_again'},
  ],
};

/// Descriptor for `ExamWorkFill`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkFillDescriptor = $convert.base64Decode(
    'CgxFeGFtV29ya0ZpbGwSEgoEZXhhbRgBIAEoDFIEZXhhbRIZCgVncmFkZRgCIAEoDEgAUgVncm'
    'FkZYgBARIbCgZzdHJlYW0YAyABKAxIAVIGc3RyZWFtiAEBEh0KB3N1YmplY3QYBCABKAxIAlIH'
    'c3ViamVjdIgBARIZCgVhZ2FpbhgFIAEoCEgDUgVhZ2FpbogBAUIICgZfZ3JhZGVCCQoHX3N0cm'
    'VhbUIKCghfc3ViamVjdEIICgZfYWdhaW4=');

@$core.Deprecated('Use examWorkClearDescriptor instead')
const ExamWorkClear$json = {
  '1': 'ExamWorkClear',
  '2': [
    {'1': 'exam', '3': 1, '4': 1, '5': 12, '10': 'exam'},
    {'1': 'grade', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'grade', '17': true},
    {
      '1': 'stream',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'stream',
      '17': true
    },
    {
      '1': 'subject',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 2,
      '10': 'subject',
      '17': true
    },
  ],
  '8': [
    {'1': '_grade'},
    {'1': '_stream'},
    {'1': '_subject'},
  ],
};

/// Descriptor for `ExamWorkClear`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List examWorkClearDescriptor = $convert.base64Decode(
    'Cg1FeGFtV29ya0NsZWFyEhIKBGV4YW0YASABKAxSBGV4YW0SGQoFZ3JhZGUYAiABKAxIAFIFZ3'
    'JhZGWIAQESGwoGc3RyZWFtGAMgASgMSAFSBnN0cmVhbYgBARIdCgdzdWJqZWN0GAQgASgMSAJS'
    'B3N1YmplY3SIAQFCCAoGX2dyYWRlQgkKB19zdHJlYW1CCgoIX3N1YmplY3Q=');
