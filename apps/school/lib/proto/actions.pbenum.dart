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

import 'package:protobuf/protobuf.dart' as $pb;

class Resource extends $pb.ProtobufEnum {
  static const Resource RESOURCE_USERS =
      Resource._(0, _omitEnumNames ? '' : 'RESOURCE_USERS');
  static const Resource RESOURCE_MEMBERSHIPS =
      Resource._(1, _omitEnumNames ? '' : 'RESOURCE_MEMBERSHIPS');
  static const Resource RESOURCE_STAFF =
      Resource._(2, _omitEnumNames ? '' : 'RESOURCE_STAFF');
  static const Resource RESOURCE_TEACHERS =
      Resource._(3, _omitEnumNames ? '' : 'RESOURCE_TEACHERS');
  static const Resource RESOURCE_DEPARTMENTS =
      Resource._(4, _omitEnumNames ? '' : 'RESOURCE_DEPARTMENTS');
  static const Resource RESOURCE_ASSIGNMENTS =
      Resource._(5, _omitEnumNames ? '' : 'RESOURCE_ASSIGNMENTS');
  static const Resource RESOURCE_ROLES =
      Resource._(6, _omitEnumNames ? '' : 'RESOURCE_ROLES');
  static const Resource RESOURCE_PERMISSIONS =
      Resource._(7, _omitEnumNames ? '' : 'RESOURCE_PERMISSIONS');
  static const Resource RESOURCE_RELATIONS =
      Resource._(8, _omitEnumNames ? '' : 'RESOURCE_RELATIONS');
  static const Resource RESOURCE_STUDENTS =
      Resource._(9, _omitEnumNames ? '' : 'RESOURCE_STUDENTS');
  static const Resource RESOURCE_IDENTIFIERS =
      Resource._(10, _omitEnumNames ? '' : 'RESOURCE_IDENTIFIERS');
  static const Resource RESOURCE_GUARDIANS =
      Resource._(11, _omitEnumNames ? '' : 'RESOURCE_GUARDIANS');
  static const Resource RESOURCE_PLACEMENTS =
      Resource._(12, _omitEnumNames ? '' : 'RESOURCE_PLACEMENTS');
  static const Resource RESOURCE_RECORDS =
      Resource._(13, _omitEnumNames ? '' : 'RESOURCE_RECORDS');
  static const Resource RESOURCE_TRANSFERS =
      Resource._(14, _omitEnumNames ? '' : 'RESOURCE_TRANSFERS');
  static const Resource RESOURCE_CURRICULUMS =
      Resource._(15, _omitEnumNames ? '' : 'RESOURCE_CURRICULUMS');
  static const Resource RESOURCE_GRADES =
      Resource._(16, _omitEnumNames ? '' : 'RESOURCE_GRADES');
  static const Resource RESOURCE_SUBJECTS =
      Resource._(17, _omitEnumNames ? '' : 'RESOURCE_SUBJECTS');
  static const Resource RESOURCE_TOPICS =
      Resource._(18, _omitEnumNames ? '' : 'RESOURCE_TOPICS');
  static const Resource RESOURCE_LESSONS =
      Resource._(19, _omitEnumNames ? '' : 'RESOURCE_LESSONS');
  static const Resource RESOURCE_FORMATS =
      Resource._(20, _omitEnumNames ? '' : 'RESOURCE_FORMATS');
  static const Resource RESOURCE_BANDS =
      Resource._(21, _omitEnumNames ? '' : 'RESOURCE_BANDS');
  static const Resource RESOURCE_TERMS =
      Resource._(22, _omitEnumNames ? '' : 'RESOURCE_TERMS');
  static const Resource RESOURCE_STREAMS =
      Resource._(23, _omitEnumNames ? '' : 'RESOURCE_STREAMS');
  static const Resource RESOURCE_ALLOCATIONS =
      Resource._(24, _omitEnumNames ? '' : 'RESOURCE_ALLOCATIONS');
  static const Resource RESOURCE_SCHEDULES =
      Resource._(25, _omitEnumNames ? '' : 'RESOURCE_SCHEDULES');
  static const Resource RESOURCE_PERIODS =
      Resource._(26, _omitEnumNames ? '' : 'RESOURCE_PERIODS');
  static const Resource RESOURCE_TIMETABLES =
      Resource._(27, _omitEnumNames ? '' : 'RESOURCE_TIMETABLES');
  static const Resource RESOURCE_SLOTS =
      Resource._(28, _omitEnumNames ? '' : 'RESOURCE_SLOTS');
  static const Resource RESOURCE_PROGRESS =
      Resource._(29, _omitEnumNames ? '' : 'RESOURCE_PROGRESS');
  static const Resource RESOURCE_REGISTERS =
      Resource._(30, _omitEnumNames ? '' : 'RESOURCE_REGISTERS');
  static const Resource RESOURCE_ATTENDANCE =
      Resource._(31, _omitEnumNames ? '' : 'RESOURCE_ATTENDANCE');
  static const Resource RESOURCE_ASSESSMENTS =
      Resource._(32, _omitEnumNames ? '' : 'RESOURCE_ASSESSMENTS');
  static const Resource RESOURCE_HOMEWORKS =
      Resource._(33, _omitEnumNames ? '' : 'RESOURCE_HOMEWORKS');
  static const Resource RESOURCE_COVERAGE =
      Resource._(34, _omitEnumNames ? '' : 'RESOURCE_COVERAGE');
  static const Resource RESOURCE_EXAMS =
      Resource._(35, _omitEnumNames ? '' : 'RESOURCE_EXAMS');
  static const Resource RESOURCE_PAPERS =
      Resource._(36, _omitEnumNames ? '' : 'RESOURCE_PAPERS');
  static const Resource RESOURCE_RESULTS =
      Resource._(37, _omitEnumNames ? '' : 'RESOURCE_RESULTS');
  static const Resource RESOURCE_ANSWERS =
      Resource._(38, _omitEnumNames ? '' : 'RESOURCE_ANSWERS');
  static const Resource RESOURCE_ATTEMPTS =
      Resource._(39, _omitEnumNames ? '' : 'RESOURCE_ATTEMPTS');
  static const Resource RESOURCE_REPORTS =
      Resource._(40, _omitEnumNames ? '' : 'RESOURCE_REPORTS');
  static const Resource RESOURCE_LINES =
      Resource._(41, _omitEnumNames ? '' : 'RESOURCE_LINES');
  static const Resource RESOURCE_STRUCTURES =
      Resource._(42, _omitEnumNames ? '' : 'RESOURCE_STRUCTURES');
  static const Resource RESOURCE_FEES =
      Resource._(43, _omitEnumNames ? '' : 'RESOURCE_FEES');
  static const Resource RESOURCE_CHOICES =
      Resource._(44, _omitEnumNames ? '' : 'RESOURCE_CHOICES');
  static const Resource RESOURCE_INVOICES =
      Resource._(45, _omitEnumNames ? '' : 'RESOURCE_INVOICES');
  static const Resource RESOURCE_ITEMS =
      Resource._(46, _omitEnumNames ? '' : 'RESOURCE_ITEMS');
  static const Resource RESOURCE_WAIVERS =
      Resource._(47, _omitEnumNames ? '' : 'RESOURCE_WAIVERS');
  static const Resource RESOURCE_PAYMENTS =
      Resource._(48, _omitEnumNames ? '' : 'RESOURCE_PAYMENTS');
  static const Resource RESOURCE_SETTLEMENTS =
      Resource._(49, _omitEnumNames ? '' : 'RESOURCE_SETTLEMENTS');
  static const Resource RESOURCE_REQUESTS =
      Resource._(50, _omitEnumNames ? '' : 'RESOURCE_REQUESTS');
  static const Resource RESOURCE_INCIDENTS =
      Resource._(51, _omitEnumNames ? '' : 'RESOURCE_INCIDENTS');
  static const Resource RESOURCE_CONDITIONS =
      Resource._(52, _omitEnumNames ? '' : 'RESOURCE_CONDITIONS');
  static const Resource RESOURCE_VISITS =
      Resource._(53, _omitEnumNames ? '' : 'RESOURCE_VISITS');
  static const Resource RESOURCE_NOTICES =
      Resource._(54, _omitEnumNames ? '' : 'RESOURCE_NOTICES');
  static const Resource RESOURCE_TARGETS =
      Resource._(55, _omitEnumNames ? '' : 'RESOURCE_TARGETS');
  static const Resource RESOURCE_READS =
      Resource._(56, _omitEnumNames ? '' : 'RESOURCE_READS');
  static const Resource RESOURCE_AUDIT =
      Resource._(57, _omitEnumNames ? '' : 'RESOURCE_AUDIT');
  static const Resource RESOURCE_CHANNELS =
      Resource._(58, _omitEnumNames ? '' : 'RESOURCE_CHANNELS');
  static const Resource RESOURCE_SETTINGS =
      Resource._(59, _omitEnumNames ? '' : 'RESOURCE_SETTINGS');
  static const Resource RESOURCE_SHEETS =
      Resource._(60, _omitEnumNames ? '' : 'RESOURCE_SHEETS');
  static const Resource RESOURCE_HOURS =
      Resource._(61, _omitEnumNames ? '' : 'RESOURCE_HOURS');
  static const Resource RESOURCE_ENROLMENTS =
      Resource._(62, _omitEnumNames ? '' : 'RESOURCE_ENROLMENTS');
  static const Resource RESOURCE_OFFERS =
      Resource._(63, _omitEnumNames ? '' : 'RESOURCE_OFFERS');
  static const Resource RESOURCE_MEETINGS =
      Resource._(64, _omitEnumNames ? '' : 'RESOURCE_MEETINGS');
  static const Resource RESOURCE_PRESENCE =
      Resource._(65, _omitEnumNames ? '' : 'RESOURCE_PRESENCE');
  static const Resource RESOURCE_PRICES =
      Resource._(66, _omitEnumNames ? '' : 'RESOURCE_PRICES');
  static const Resource RESOURCE_RATES =
      Resource._(67, _omitEnumNames ? '' : 'RESOURCE_RATES');
  static const Resource RESOURCE_SKILLS =
      Resource._(68, _omitEnumNames ? '' : 'RESOURCE_SKILLS');
  static const Resource RESOURCE_PAYOUTS =
      Resource._(69, _omitEnumNames ? '' : 'RESOURCE_PAYOUTS');
  static const Resource RESOURCE_TASKS =
      Resource._(70, _omitEnumNames ? '' : 'RESOURCE_TASKS');
  static const Resource RESOURCE_REPLIES =
      Resource._(71, _omitEnumNames ? '' : 'RESOURCE_REPLIES');
  static const Resource RESOURCE_LIMITS =
      Resource._(72, _omitEnumNames ? '' : 'RESOURCE_LIMITS');
  static const Resource RESOURCE_CATEGORIES =
      Resource._(73, _omitEnumNames ? '' : 'RESOURCE_CATEGORIES');
  static const Resource RESOURCE_EXPENSES =
      Resource._(74, _omitEnumNames ? '' : 'RESOURCE_EXPENSES');
  static const Resource RESOURCE_PURCHASES =
      Resource._(75, _omitEnumNames ? '' : 'RESOURCE_PURCHASES');
  static const Resource RESOURCE_NEEDS =
      Resource._(76, _omitEnumNames ? '' : 'RESOURCE_NEEDS');
  static const Resource RESOURCE_DELIVERIES =
      Resource._(77, _omitEnumNames ? '' : 'RESOURCE_DELIVERIES');
  static const Resource RESOURCE_PAY =
      Resource._(78, _omitEnumNames ? '' : 'RESOURCE_PAY');
  static const Resource RESOURCE_ADJUSTS =
      Resource._(79, _omitEnumNames ? '' : 'RESOURCE_ADJUSTS');
  static const Resource RESOURCE_RUNS =
      Resource._(80, _omitEnumNames ? '' : 'RESOURCE_RUNS');
  static const Resource RESOURCE_PAYSLIPS =
      Resource._(81, _omitEnumNames ? '' : 'RESOURCE_PAYSLIPS');
  static const Resource RESOURCE_CLOSINGS =
      Resource._(82, _omitEnumNames ? '' : 'RESOURCE_CLOSINGS');
  static const Resource RESOURCE_TALLIES =
      Resource._(83, _omitEnumNames ? '' : 'RESOURCE_TALLIES');
  static const Resource RESOURCE_ADVANCES =
      Resource._(84, _omitEnumNames ? '' : 'RESOURCE_ADVANCES');
  static const Resource RESOURCE_RECOVERIES =
      Resource._(85, _omitEnumNames ? '' : 'RESOURCE_RECOVERIES');
  static const Resource RESOURCE_CHARGES =
      Resource._(86, _omitEnumNames ? '' : 'RESOURCE_CHARGES');
  static const Resource RESOURCE_PAYRULES =
      Resource._(87, _omitEnumNames ? '' : 'RESOURCE_PAYRULES');
  static const Resource RESOURCE_OWN_QUESTIONS =
      Resource._(90, _omitEnumNames ? '' : 'RESOURCE_OWN_QUESTIONS');
  static const Resource RESOURCE_OWN_VERSIONS =
      Resource._(91, _omitEnumNames ? '' : 'RESOURCE_OWN_VERSIONS');
  static const Resource RESOURCE_COMMENTS =
      Resource._(92, _omitEnumNames ? '' : 'RESOURCE_COMMENTS');
  static const Resource RESOURCE_QUESTION_FIXES =
      Resource._(93, _omitEnumNames ? '' : 'RESOURCE_QUESTION_FIXES');
  static const Resource RESOURCE_QUESTION_VERSIONS =
      Resource._(94, _omitEnumNames ? '' : 'RESOURCE_QUESTION_VERSIONS');
  static const Resource RESOURCE_QUESTION_NEWS =
      Resource._(95, _omitEnumNames ? '' : 'RESOURCE_QUESTION_NEWS');
  static const Resource RESOURCE_STORES =
      Resource._(110, _omitEnumNames ? '' : 'RESOURCE_STORES');
  static const Resource RESOURCE_STOCK =
      Resource._(111, _omitEnumNames ? '' : 'RESOURCE_STOCK');
  static const Resource RESOURCE_BATCHES =
      Resource._(112, _omitEnumNames ? '' : 'RESOURCE_BATCHES');
  static const Resource RESOURCE_MOVEMENTS =
      Resource._(113, _omitEnumNames ? '' : 'RESOURCE_MOVEMENTS');
  static const Resource RESOURCE_COUNTS =
      Resource._(114, _omitEnumNames ? '' : 'RESOURCE_COUNTS');
  static const Resource RESOURCE_ASSETS =
      Resource._(115, _omitEnumNames ? '' : 'RESOURCE_ASSETS');
  static const Resource RESOURCE_SERVICES =
      Resource._(116, _omitEnumNames ? '' : 'RESOURCE_SERVICES');
  static const Resource RESOURCE_BOOKS =
      Resource._(117, _omitEnumNames ? '' : 'RESOURCE_BOOKS');
  static const Resource RESOURCE_COPIES =
      Resource._(118, _omitEnumNames ? '' : 'RESOURCE_COPIES');
  static const Resource RESOURCE_LOANS =
      Resource._(119, _omitEnumNames ? '' : 'RESOURCE_LOANS');
  static const Resource RESOURCE_HOUSES =
      Resource._(120, _omitEnumNames ? '' : 'RESOURCE_HOUSES');
  static const Resource RESOURCE_HOUSESTAFF =
      Resource._(121, _omitEnumNames ? '' : 'RESOURCE_HOUSESTAFF');
  static const Resource RESOURCE_CUBES =
      Resource._(122, _omitEnumNames ? '' : 'RESOURCE_CUBES');
  static const Resource RESOURCE_BEDS =
      Resource._(123, _omitEnumNames ? '' : 'RESOURCE_BEDS');
  static const Resource RESOURCE_ROLLS =
      Resource._(124, _omitEnumNames ? '' : 'RESOURCE_ROLLS');
  static const Resource RESOURCE_LEAVES =
      Resource._(125, _omitEnumNames ? '' : 'RESOURCE_LEAVES');
  static const Resource RESOURCE_MENUS =
      Resource._(126, _omitEnumNames ? '' : 'RESOURCE_MENUS');
  static const Resource RESOURCE_MEALS =
      Resource._(127, _omitEnumNames ? '' : 'RESOURCE_MEALS');
  static const Resource RESOURCE_LABS =
      Resource._(128, _omitEnumNames ? '' : 'RESOURCE_LABS');
  static const Resource RESOURCE_BOOKINGS =
      Resource._(129, _omitEnumNames ? '' : 'RESOURCE_BOOKINGS');
  static const Resource RESOURCE_KEEPING =
      Resource._(130, _omitEnumNames ? '' : 'RESOURCE_KEEPING');
  static const Resource RESOURCE_DOSES =
      Resource._(135, _omitEnumNames ? '' : 'RESOURCE_DOSES');
  static const Resource RESOURCE_RESTOCKS =
      Resource._(136, _omitEnumNames ? '' : 'RESOURCE_RESTOCKS');
  static const Resource RESOURCE_CASES =
      Resource._(137, _omitEnumNames ? '' : 'RESOURCE_CASES');
  static const Resource RESOURCE_STATEMENTS =
      Resource._(138, _omitEnumNames ? '' : 'RESOURCE_STATEMENTS');
  static const Resource RESOURCE_LEVELS =
      Resource._(139, _omitEnumNames ? '' : 'RESOURCE_LEVELS');
  static const Resource RESOURCE_CONTACTS =
      Resource._(140, _omitEnumNames ? '' : 'RESOURCE_CONTACTS');
  static const Resource RESOURCE_DAMAGES =
      Resource._(141, _omitEnumNames ? '' : 'RESOURCE_DAMAGES');
  static const Resource RESOURCE_SHARES =
      Resource._(142, _omitEnumNames ? '' : 'RESOURCE_SHARES');
  static const Resource RESOURCE_REVERSALS =
      Resource._(143, _omitEnumNames ? '' : 'RESOURCE_REVERSALS');
  static const Resource RESOURCE_PICKS =
      Resource._(144, _omitEnumNames ? '' : 'RESOURCE_PICKS');
  static const Resource RESOURCE_ABSENCES =
      Resource._(145, _omitEnumNames ? '' : 'RESOURCE_ABSENCES');
  static const Resource RESOURCE_IDCARD =
      Resource._(147, _omitEnumNames ? '' : 'RESOURCE_IDCARD');
  static const Resource RESOURCE_SPECIALTIES =
      Resource._(150, _omitEnumNames ? '' : 'RESOURCE_SPECIALTIES');
  static const Resource RESOURCE_SUBJECT_GROUPS =
      Resource._(200, _omitEnumNames ? '' : 'RESOURCE_SUBJECT_GROUPS');
  static const Resource RESOURCE_TAKES =
      Resource._(201, _omitEnumNames ? '' : 'RESOURCE_TAKES');
  static const Resource RESOURCE_JOINTS =
      Resource._(202, _omitEnumNames ? '' : 'RESOURCE_JOINTS');
  static const Resource RESOURCE_JOINT_CLASSES =
      Resource._(203, _omitEnumNames ? '' : 'RESOURCE_JOINT_CLASSES');
  static const Resource RESOURCE_JOINT_MEMBERS =
      Resource._(204, _omitEnumNames ? '' : 'RESOURCE_JOINT_MEMBERS');
  static const Resource RESOURCE_JOINT_STUDENTS =
      Resource._(205, _omitEnumNames ? '' : 'RESOURCE_JOINT_STUDENTS');
  static const Resource RESOURCE_LIMIT_TIMES =
      Resource._(206, _omitEnumNames ? '' : 'RESOURCE_LIMIT_TIMES');
  static const Resource RESOURCE_DEPT_MEETINGS =
      Resource._(207, _omitEnumNames ? '' : 'RESOURCE_DEPT_MEETINGS');
  static const Resource RESOURCE_DEPT_INVITES =
      Resource._(208, _omitEnumNames ? '' : 'RESOURCE_DEPT_INVITES');
  static const Resource RESOURCE_DEPT_MINUTES =
      Resource._(209, _omitEnumNames ? '' : 'RESOURCE_DEPT_MINUTES');
  static const Resource RESOURCE_DEPT_TASKS =
      Resource._(210, _omitEnumNames ? '' : 'RESOURCE_DEPT_TASKS');
  static const Resource RESOURCE_DEPT_RECORDS =
      Resource._(211, _omitEnumNames ? '' : 'RESOURCE_DEPT_RECORDS');
  static const Resource RESOURCE_DEPT_ENTRIES =
      Resource._(214, _omitEnumNames ? '' : 'RESOURCE_DEPT_ENTRIES');
  static const Resource RESOURCE_ACCOUNTS =
      Resource._(220, _omitEnumNames ? '' : 'RESOURCE_ACCOUNTS');
  static const Resource RESOURCE_JOURNALS =
      Resource._(221, _omitEnumNames ? '' : 'RESOURCE_JOURNALS');
  static const Resource RESOURCE_JLINES =
      Resource._(222, _omitEnumNames ? '' : 'RESOURCE_JLINES');
  static const Resource RESOURCE_MAPPING =
      Resource._(223, _omitEnumNames ? '' : 'RESOURCE_MAPPING');
  static const Resource RESOURCE_COUNTERS =
      Resource._(224, _omitEnumNames ? '' : 'RESOURCE_COUNTERS');
  static const Resource RESOURCE_FINRULES =
      Resource._(225, _omitEnumNames ? '' : 'RESOURCE_FINRULES');
  static const Resource RESOURCE_FIN_LIMITS =
      Resource._(226, _omitEnumNames ? '' : 'RESOURCE_FIN_LIMITS');
  static const Resource RESOURCE_BANKACCTS =
      Resource._(227, _omitEnumNames ? '' : 'RESOURCE_BANKACCTS');
  static const Resource RESOURCE_MOVES =
      Resource._(228, _omitEnumNames ? '' : 'RESOURCE_MOVES');
  static const Resource RESOURCE_RECONS =
      Resource._(229, _omitEnumNames ? '' : 'RESOURCE_RECONS');
  static const Resource RESOURCE_RECON_LINES =
      Resource._(230, _omitEnumNames ? '' : 'RESOURCE_RECON_LINES');
  static const Resource RESOURCE_TICKS =
      Resource._(231, _omitEnumNames ? '' : 'RESOURCE_TICKS');
  static const Resource RESOURCE_ASKS =
      Resource._(232, _omitEnumNames ? '' : 'RESOURCE_ASKS');
  static const Resource RESOURCE_REPEATS =
      Resource._(233, _omitEnumNames ? '' : 'RESOURCE_REPEATS');
  static const Resource RESOURCE_BUDGETS =
      Resource._(234, _omitEnumNames ? '' : 'RESOURCE_BUDGETS');
  static const Resource RESOURCE_BUDGET_LINES =
      Resource._(235, _omitEnumNames ? '' : 'RESOURCE_BUDGET_LINES');
  static const Resource RESOURCE_AMENDMENTS =
      Resource._(236, _omitEnumNames ? '' : 'RESOURCE_AMENDMENTS');
  static const Resource RESOURCE_SUPPLIERS =
      Resource._(237, _omitEnumNames ? '' : 'RESOURCE_SUPPLIERS');
  static const Resource RESOURCE_QUOTES =
      Resource._(238, _omitEnumNames ? '' : 'RESOURCE_QUOTES');
  static const Resource RESOURCE_QUOTE_LINES =
      Resource._(239, _omitEnumNames ? '' : 'RESOURCE_QUOTE_LINES');
  static const Resource RESOURCE_ORDERS =
      Resource._(240, _omitEnumNames ? '' : 'RESOURCE_ORDERS');
  static const Resource RESOURCE_SINVOICES =
      Resource._(241, _omitEnumNames ? '' : 'RESOURCE_SINVOICES');
  static const Resource RESOURCE_SPAYS =
      Resource._(242, _omitEnumNames ? '' : 'RESOURCE_SPAYS');
  static const Resource RESOURCE_STAT_RATES =
      Resource._(243, _omitEnumNames ? '' : 'RESOURCE_STAT_RATES');
  static const Resource RESOURCE_SLIP_STAT =
      Resource._(244, _omitEnumNames ? '' : 'RESOURCE_SLIP_STAT');
  static const Resource RESOURCE_REMITS =
      Resource._(245, _omitEnumNames ? '' : 'RESOURCE_REMITS');
  static const Resource RESOURCE_SPONSORS =
      Resource._(246, _omitEnumNames ? '' : 'RESOURCE_SPONSORS');
  static const Resource RESOURCE_UNMATCHED =
      Resource._(247, _omitEnumNames ? '' : 'RESOURCE_UNMATCHED');
  static const Resource RESOURCE_REFUNDS =
      Resource._(248, _omitEnumNames ? '' : 'RESOURCE_REFUNDS');
  static const Resource RESOURCE_PRINTLOG =
      Resource._(249, _omitEnumNames ? '' : 'RESOURCE_PRINTLOG');
  static const Resource RESOURCE_FYEARS =
      Resource._(250, _omitEnumNames ? '' : 'RESOURCE_FYEARS');
  static const Resource RESOURCE_NUMBERS =
      Resource._(251, _omitEnumNames ? '' : 'RESOURCE_NUMBERS');
  static const Resource RESOURCE_SPONSOR_PAYS =
      Resource._(252, _omitEnumNames ? '' : 'RESOURCE_SPONSOR_PAYS');
  static const Resource RESOURCE_STATEMENT_LOG =
      Resource._(253, _omitEnumNames ? '' : 'RESOURCE_STATEMENT_LOG');
  static const Resource RESOURCE_LEDGER =
      Resource._(254, _omitEnumNames ? '' : 'RESOURCE_LEDGER');
  static const Resource RESOURCE_EXAM_WORK =
      Resource._(255, _omitEnumNames ? '' : 'RESOURCE_EXAM_WORK');
  static const Resource RESOURCE_EXAM_SETUPS =
      Resource._(270, _omitEnumNames ? '' : 'RESOURCE_EXAM_SETUPS');
  static const Resource RESOURCE_EXAM_ENTRIES =
      Resource._(271, _omitEnumNames ? '' : 'RESOURCE_EXAM_ENTRIES');
  static const Resource RESOURCE_EXAM_LOG =
      Resource._(272, _omitEnumNames ? '' : 'RESOURCE_EXAM_LOG');
  static const Resource RESOURCE_EXAM_SITTINGS =
      Resource._(273, _omitEnumNames ? '' : 'RESOURCE_EXAM_SITTINGS');
  static const Resource RESOURCE_EXAM_DUTIES =
      Resource._(274, _omitEnumNames ? '' : 'RESOURCE_EXAM_DUTIES');
  static const Resource RESOURCE_EXAM_RULES =
      Resource._(275, _omitEnumNames ? '' : 'RESOURCE_EXAM_RULES');
  static const Resource RESOURCE_EXAM_SOURCES =
      Resource._(276, _omitEnumNames ? '' : 'RESOURCE_EXAM_SOURCES');
  static const Resource RESOURCE_EXAM_TAKERS =
      Resource._(277, _omitEnumNames ? '' : 'RESOURCE_EXAM_TAKERS');
  static const Resource RESOURCE_EXAM_MARKS =
      Resource._(278, _omitEnumNames ? '' : 'RESOURCE_EXAM_MARKS');
  static const Resource RESOURCE_EXAM_MARK_LOG =
      Resource._(279, _omitEnumNames ? '' : 'RESOURCE_EXAM_MARK_LOG');
  static const Resource RESOURCE_YEARS =
      Resource._(290, _omitEnumNames ? '' : 'RESOURCE_YEARS');
  static const Resource RESOURCE_CALENDAR =
      Resource._(291, _omitEnumNames ? '' : 'RESOURCE_CALENDAR');
  static const Resource RESOURCE_TERM_PLANS =
      Resource._(292, _omitEnumNames ? '' : 'RESOURCE_TERM_PLANS');
  static const Resource RESOURCE_PROMOTION =
      Resource._(293, _omitEnumNames ? '' : 'RESOURCE_PROMOTION');
  static const Resource RESOURCE_PROMOTION_RULES =
      Resource._(294, _omitEnumNames ? '' : 'RESOURCE_PROMOTION_RULES');
  static const Resource RESOURCE_PROMOTIONS =
      Resource._(295, _omitEnumNames ? '' : 'RESOURCE_PROMOTIONS');
  static const Resource RESOURCE_PROMOTION_ITEMS =
      Resource._(296, _omitEnumNames ? '' : 'RESOURCE_PROMOTION_ITEMS');
  static const Resource RESOURCE_SCHOOL_BANDS =
      Resource._(297, _omitEnumNames ? '' : 'RESOURCE_SCHOOL_BANDS');
  static const Resource RESOURCE_PAPER_LOG =
      Resource._(300, _omitEnumNames ? '' : 'RESOURCE_PAPER_LOG');
  static const Resource RESOURCE_EXAM_FILLS =
      Resource._(301, _omitEnumNames ? '' : 'RESOURCE_EXAM_FILLS');

  static const $core.List<Resource> values = <Resource>[
    RESOURCE_USERS,
    RESOURCE_MEMBERSHIPS,
    RESOURCE_STAFF,
    RESOURCE_TEACHERS,
    RESOURCE_DEPARTMENTS,
    RESOURCE_ASSIGNMENTS,
    RESOURCE_ROLES,
    RESOURCE_PERMISSIONS,
    RESOURCE_RELATIONS,
    RESOURCE_STUDENTS,
    RESOURCE_IDENTIFIERS,
    RESOURCE_GUARDIANS,
    RESOURCE_PLACEMENTS,
    RESOURCE_RECORDS,
    RESOURCE_TRANSFERS,
    RESOURCE_CURRICULUMS,
    RESOURCE_GRADES,
    RESOURCE_SUBJECTS,
    RESOURCE_TOPICS,
    RESOURCE_LESSONS,
    RESOURCE_FORMATS,
    RESOURCE_BANDS,
    RESOURCE_TERMS,
    RESOURCE_STREAMS,
    RESOURCE_ALLOCATIONS,
    RESOURCE_SCHEDULES,
    RESOURCE_PERIODS,
    RESOURCE_TIMETABLES,
    RESOURCE_SLOTS,
    RESOURCE_PROGRESS,
    RESOURCE_REGISTERS,
    RESOURCE_ATTENDANCE,
    RESOURCE_ASSESSMENTS,
    RESOURCE_HOMEWORKS,
    RESOURCE_COVERAGE,
    RESOURCE_EXAMS,
    RESOURCE_PAPERS,
    RESOURCE_RESULTS,
    RESOURCE_ANSWERS,
    RESOURCE_ATTEMPTS,
    RESOURCE_REPORTS,
    RESOURCE_LINES,
    RESOURCE_STRUCTURES,
    RESOURCE_FEES,
    RESOURCE_CHOICES,
    RESOURCE_INVOICES,
    RESOURCE_ITEMS,
    RESOURCE_WAIVERS,
    RESOURCE_PAYMENTS,
    RESOURCE_SETTLEMENTS,
    RESOURCE_REQUESTS,
    RESOURCE_INCIDENTS,
    RESOURCE_CONDITIONS,
    RESOURCE_VISITS,
    RESOURCE_NOTICES,
    RESOURCE_TARGETS,
    RESOURCE_READS,
    RESOURCE_AUDIT,
    RESOURCE_CHANNELS,
    RESOURCE_SETTINGS,
    RESOURCE_SHEETS,
    RESOURCE_HOURS,
    RESOURCE_ENROLMENTS,
    RESOURCE_OFFERS,
    RESOURCE_MEETINGS,
    RESOURCE_PRESENCE,
    RESOURCE_PRICES,
    RESOURCE_RATES,
    RESOURCE_SKILLS,
    RESOURCE_PAYOUTS,
    RESOURCE_TASKS,
    RESOURCE_REPLIES,
    RESOURCE_LIMITS,
    RESOURCE_CATEGORIES,
    RESOURCE_EXPENSES,
    RESOURCE_PURCHASES,
    RESOURCE_NEEDS,
    RESOURCE_DELIVERIES,
    RESOURCE_PAY,
    RESOURCE_ADJUSTS,
    RESOURCE_RUNS,
    RESOURCE_PAYSLIPS,
    RESOURCE_CLOSINGS,
    RESOURCE_TALLIES,
    RESOURCE_ADVANCES,
    RESOURCE_RECOVERIES,
    RESOURCE_CHARGES,
    RESOURCE_PAYRULES,
    RESOURCE_OWN_QUESTIONS,
    RESOURCE_OWN_VERSIONS,
    RESOURCE_COMMENTS,
    RESOURCE_QUESTION_FIXES,
    RESOURCE_QUESTION_VERSIONS,
    RESOURCE_QUESTION_NEWS,
    RESOURCE_STORES,
    RESOURCE_STOCK,
    RESOURCE_BATCHES,
    RESOURCE_MOVEMENTS,
    RESOURCE_COUNTS,
    RESOURCE_ASSETS,
    RESOURCE_SERVICES,
    RESOURCE_BOOKS,
    RESOURCE_COPIES,
    RESOURCE_LOANS,
    RESOURCE_HOUSES,
    RESOURCE_HOUSESTAFF,
    RESOURCE_CUBES,
    RESOURCE_BEDS,
    RESOURCE_ROLLS,
    RESOURCE_LEAVES,
    RESOURCE_MENUS,
    RESOURCE_MEALS,
    RESOURCE_LABS,
    RESOURCE_BOOKINGS,
    RESOURCE_KEEPING,
    RESOURCE_DOSES,
    RESOURCE_RESTOCKS,
    RESOURCE_CASES,
    RESOURCE_STATEMENTS,
    RESOURCE_LEVELS,
    RESOURCE_CONTACTS,
    RESOURCE_DAMAGES,
    RESOURCE_SHARES,
    RESOURCE_REVERSALS,
    RESOURCE_PICKS,
    RESOURCE_ABSENCES,
    RESOURCE_IDCARD,
    RESOURCE_SPECIALTIES,
    RESOURCE_SUBJECT_GROUPS,
    RESOURCE_TAKES,
    RESOURCE_JOINTS,
    RESOURCE_JOINT_CLASSES,
    RESOURCE_JOINT_MEMBERS,
    RESOURCE_JOINT_STUDENTS,
    RESOURCE_LIMIT_TIMES,
    RESOURCE_DEPT_MEETINGS,
    RESOURCE_DEPT_INVITES,
    RESOURCE_DEPT_MINUTES,
    RESOURCE_DEPT_TASKS,
    RESOURCE_DEPT_RECORDS,
    RESOURCE_DEPT_ENTRIES,
    RESOURCE_ACCOUNTS,
    RESOURCE_JOURNALS,
    RESOURCE_JLINES,
    RESOURCE_MAPPING,
    RESOURCE_COUNTERS,
    RESOURCE_FINRULES,
    RESOURCE_FIN_LIMITS,
    RESOURCE_BANKACCTS,
    RESOURCE_MOVES,
    RESOURCE_RECONS,
    RESOURCE_RECON_LINES,
    RESOURCE_TICKS,
    RESOURCE_ASKS,
    RESOURCE_REPEATS,
    RESOURCE_BUDGETS,
    RESOURCE_BUDGET_LINES,
    RESOURCE_AMENDMENTS,
    RESOURCE_SUPPLIERS,
    RESOURCE_QUOTES,
    RESOURCE_QUOTE_LINES,
    RESOURCE_ORDERS,
    RESOURCE_SINVOICES,
    RESOURCE_SPAYS,
    RESOURCE_STAT_RATES,
    RESOURCE_SLIP_STAT,
    RESOURCE_REMITS,
    RESOURCE_SPONSORS,
    RESOURCE_UNMATCHED,
    RESOURCE_REFUNDS,
    RESOURCE_PRINTLOG,
    RESOURCE_FYEARS,
    RESOURCE_NUMBERS,
    RESOURCE_SPONSOR_PAYS,
    RESOURCE_STATEMENT_LOG,
    RESOURCE_LEDGER,
    RESOURCE_EXAM_WORK,
    RESOURCE_EXAM_SETUPS,
    RESOURCE_EXAM_ENTRIES,
    RESOURCE_EXAM_LOG,
    RESOURCE_EXAM_SITTINGS,
    RESOURCE_EXAM_DUTIES,
    RESOURCE_EXAM_RULES,
    RESOURCE_EXAM_SOURCES,
    RESOURCE_EXAM_TAKERS,
    RESOURCE_EXAM_MARKS,
    RESOURCE_EXAM_MARK_LOG,
    RESOURCE_YEARS,
    RESOURCE_CALENDAR,
    RESOURCE_TERM_PLANS,
    RESOURCE_PROMOTION,
    RESOURCE_PROMOTION_RULES,
    RESOURCE_PROMOTIONS,
    RESOURCE_PROMOTION_ITEMS,
    RESOURCE_SCHOOL_BANDS,
    RESOURCE_PAPER_LOG,
    RESOURCE_EXAM_FILLS,
  ];

  static final $core.Map<$core.int, Resource> _byValue =
      $pb.ProtobufEnum.initByValue(values);
  static Resource? valueOf($core.int value) => _byValue[value];

  const Resource._(super.value, super.name);
}

/// ---- users (0) ----
class UsersAction extends $pb.ProtobufEnum {
  static const UsersAction USERS_CONTACT =
      UsersAction._(0, _omitEnumNames ? '' : 'USERS_CONTACT');
  static const UsersAction USERS_EMAIL =
      UsersAction._(1, _omitEnumNames ? '' : 'USERS_EMAIL');

  static const $core.List<UsersAction> values = <UsersAction>[
    USERS_CONTACT,
    USERS_EMAIL,
  ];

  static final $core.List<UsersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static UsersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const UsersAction._(super.value, super.name);
}

/// ---- memberships (1) ----
class MembershipsAction extends $pb.ProtobufEnum {
  static const MembershipsAction MEMBERSHIPS_LIST =
      MembershipsAction._(0, _omitEnumNames ? '' : 'MEMBERSHIPS_LIST');
  static const MembershipsAction MEMBERSHIPS_VIEW =
      MembershipsAction._(1, _omitEnumNames ? '' : 'MEMBERSHIPS_VIEW');
  static const MembershipsAction MEMBERSHIPS_INVITE =
      MembershipsAction._(2, _omitEnumNames ? '' : 'MEMBERSHIPS_INVITE');
  static const MembershipsAction MEMBERSHIPS_RESEND =
      MembershipsAction._(3, _omitEnumNames ? '' : 'MEMBERSHIPS_RESEND');
  static const MembershipsAction MEMBERSHIPS_CANCEL =
      MembershipsAction._(4, _omitEnumNames ? '' : 'MEMBERSHIPS_CANCEL');
  static const MembershipsAction MEMBERSHIPS_REVOKE =
      MembershipsAction._(5, _omitEnumNames ? '' : 'MEMBERSHIPS_REVOKE');
  static const MembershipsAction MEMBERSHIPS_OWN =
      MembershipsAction._(6, _omitEnumNames ? '' : 'MEMBERSHIPS_OWN');
  static const MembershipsAction MEMBERSHIPS_DISOWN =
      MembershipsAction._(7, _omitEnumNames ? '' : 'MEMBERSHIPS_DISOWN');
  static const MembershipsAction MEMBERSHIPS_ACCEPT =
      MembershipsAction._(8, _omitEnumNames ? '' : 'MEMBERSHIPS_ACCEPT');
  static const MembershipsAction MEMBERSHIPS_DECLINE =
      MembershipsAction._(9, _omitEnumNames ? '' : 'MEMBERSHIPS_DECLINE');
  static const MembershipsAction MEMBERSHIPS_LEAVE =
      MembershipsAction._(10, _omitEnumNames ? '' : 'MEMBERSHIPS_LEAVE');

  static const $core.List<MembershipsAction> values = <MembershipsAction>[
    MEMBERSHIPS_LIST,
    MEMBERSHIPS_VIEW,
    MEMBERSHIPS_INVITE,
    MEMBERSHIPS_RESEND,
    MEMBERSHIPS_CANCEL,
    MEMBERSHIPS_REVOKE,
    MEMBERSHIPS_OWN,
    MEMBERSHIPS_DISOWN,
    MEMBERSHIPS_ACCEPT,
    MEMBERSHIPS_DECLINE,
    MEMBERSHIPS_LEAVE,
  ];

  static final $core.List<MembershipsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 10);
  static MembershipsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MembershipsAction._(super.value, super.name);
}

/// ---- staff (2) ----
class StaffAction extends $pb.ProtobufEnum {
  static const StaffAction STAFF_LIST =
      StaffAction._(0, _omitEnumNames ? '' : 'STAFF_LIST');
  static const StaffAction STAFF_VIEW =
      StaffAction._(1, _omitEnumNames ? '' : 'STAFF_VIEW');
  static const StaffAction STAFF_ADD =
      StaffAction._(2, _omitEnumNames ? '' : 'STAFF_ADD');
  static const StaffAction STAFF_TITLE =
      StaffAction._(3, _omitEnumNames ? '' : 'STAFF_TITLE');
  static const StaffAction STAFF_STATUS =
      StaffAction._(4, _omitEnumNames ? '' : 'STAFF_STATUS');
  static const StaffAction STAFF_IMPORT =
      StaffAction._(5, _omitEnumNames ? '' : 'STAFF_IMPORT');

  static const $core.List<StaffAction> values = <StaffAction>[
    STAFF_LIST,
    STAFF_VIEW,
    STAFF_ADD,
    STAFF_TITLE,
    STAFF_STATUS,
    STAFF_IMPORT,
  ];

  static final $core.List<StaffAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static StaffAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StaffAction._(super.value, super.name);
}

/// ---- teachers (3) ----
class TeachersAction extends $pb.ProtobufEnum {
  static const TeachersAction TEACHERS_LIST =
      TeachersAction._(0, _omitEnumNames ? '' : 'TEACHERS_LIST');
  static const TeachersAction TEACHERS_VIEW =
      TeachersAction._(1, _omitEnumNames ? '' : 'TEACHERS_VIEW');
  static const TeachersAction TEACHERS_REGISTER =
      TeachersAction._(2, _omitEnumNames ? '' : 'TEACHERS_REGISTER');
  static const TeachersAction TEACHERS_LICENSE =
      TeachersAction._(3, _omitEnumNames ? '' : 'TEACHERS_LICENSE');
  static const TeachersAction TEACHERS_REMOVE =
      TeachersAction._(4, _omitEnumNames ? '' : 'TEACHERS_REMOVE');
  static const TeachersAction TEACHERS_COLOUR =
      TeachersAction._(5, _omitEnumNames ? '' : 'TEACHERS_COLOUR');

  static const $core.List<TeachersAction> values = <TeachersAction>[
    TEACHERS_LIST,
    TEACHERS_VIEW,
    TEACHERS_REGISTER,
    TEACHERS_LICENSE,
    TEACHERS_REMOVE,
    TEACHERS_COLOUR,
  ];

  static final $core.List<TeachersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static TeachersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TeachersAction._(super.value, super.name);
}

/// ---- departments (4) ----
class DepartmentsAction extends $pb.ProtobufEnum {
  static const DepartmentsAction DEPARTMENTS_LIST =
      DepartmentsAction._(0, _omitEnumNames ? '' : 'DEPARTMENTS_LIST');
  static const DepartmentsAction DEPARTMENTS_VIEW =
      DepartmentsAction._(1, _omitEnumNames ? '' : 'DEPARTMENTS_VIEW');
  static const DepartmentsAction DEPARTMENTS_CREATE =
      DepartmentsAction._(2, _omitEnumNames ? '' : 'DEPARTMENTS_CREATE');
  static const DepartmentsAction DEPARTMENTS_EDIT =
      DepartmentsAction._(3, _omitEnumNames ? '' : 'DEPARTMENTS_EDIT');
  static const DepartmentsAction DEPARTMENTS_MOVE =
      DepartmentsAction._(4, _omitEnumNames ? '' : 'DEPARTMENTS_MOVE');
  static const DepartmentsAction DEPARTMENTS_DELETE =
      DepartmentsAction._(5, _omitEnumNames ? '' : 'DEPARTMENTS_DELETE');

  static const $core.List<DepartmentsAction> values = <DepartmentsAction>[
    DEPARTMENTS_LIST,
    DEPARTMENTS_VIEW,
    DEPARTMENTS_CREATE,
    DEPARTMENTS_EDIT,
    DEPARTMENTS_MOVE,
    DEPARTMENTS_DELETE,
  ];

  static final $core.List<DepartmentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static DepartmentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DepartmentsAction._(super.value, super.name);
}

/// ---- assignments (5) ----
class AssignmentsAction extends $pb.ProtobufEnum {
  static const AssignmentsAction ASSIGNMENTS_LIST =
      AssignmentsAction._(0, _omitEnumNames ? '' : 'ASSIGNMENTS_LIST');
  static const AssignmentsAction ASSIGNMENTS_ADD =
      AssignmentsAction._(1, _omitEnumNames ? '' : 'ASSIGNMENTS_ADD');
  static const AssignmentsAction ASSIGNMENTS_REMOVE =
      AssignmentsAction._(2, _omitEnumNames ? '' : 'ASSIGNMENTS_REMOVE');
  static const AssignmentsAction ASSIGNMENTS_HEAD =
      AssignmentsAction._(3, _omitEnumNames ? '' : 'ASSIGNMENTS_HEAD');
  static const AssignmentsAction ASSIGNMENTS_RANK =
      AssignmentsAction._(4, _omitEnumNames ? '' : 'ASSIGNMENTS_RANK');

  static const $core.List<AssignmentsAction> values = <AssignmentsAction>[
    ASSIGNMENTS_LIST,
    ASSIGNMENTS_ADD,
    ASSIGNMENTS_REMOVE,
    ASSIGNMENTS_HEAD,
    ASSIGNMENTS_RANK,
  ];

  static final $core.List<AssignmentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static AssignmentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AssignmentsAction._(super.value, super.name);
}

/// ---- roles (6) ----
class RolesAction extends $pb.ProtobufEnum {
  static const RolesAction ROLES_LIST =
      RolesAction._(0, _omitEnumNames ? '' : 'ROLES_LIST');
  static const RolesAction ROLES_VIEW =
      RolesAction._(1, _omitEnumNames ? '' : 'ROLES_VIEW');
  static const RolesAction ROLES_CREATE =
      RolesAction._(2, _omitEnumNames ? '' : 'ROLES_CREATE');
  static const RolesAction ROLES_EDIT =
      RolesAction._(3, _omitEnumNames ? '' : 'ROLES_EDIT');
  static const RolesAction ROLES_CLONE =
      RolesAction._(4, _omitEnumNames ? '' : 'ROLES_CLONE');
  static const RolesAction ROLES_ENABLE =
      RolesAction._(5, _omitEnumNames ? '' : 'ROLES_ENABLE');
  static const RolesAction ROLES_DELETE =
      RolesAction._(6, _omitEnumNames ? '' : 'ROLES_DELETE');

  static const $core.List<RolesAction> values = <RolesAction>[
    ROLES_LIST,
    ROLES_VIEW,
    ROLES_CREATE,
    ROLES_EDIT,
    ROLES_CLONE,
    ROLES_ENABLE,
    ROLES_DELETE,
  ];

  static final $core.List<RolesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static RolesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RolesAction._(super.value, super.name);
}

/// ---- permissions (7) ----
class PermissionsAction extends $pb.ProtobufEnum {
  static const PermissionsAction PERMISSIONS_VIEW =
      PermissionsAction._(0, _omitEnumNames ? '' : 'PERMISSIONS_VIEW');
  static const PermissionsAction PERMISSIONS_ADD =
      PermissionsAction._(1, _omitEnumNames ? '' : 'PERMISSIONS_ADD');
  static const PermissionsAction PERMISSIONS_REMOVE =
      PermissionsAction._(2, _omitEnumNames ? '' : 'PERMISSIONS_REMOVE');

  static const $core.List<PermissionsAction> values = <PermissionsAction>[
    PERMISSIONS_VIEW,
    PERMISSIONS_ADD,
    PERMISSIONS_REMOVE,
  ];

  static final $core.List<PermissionsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static PermissionsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PermissionsAction._(super.value, super.name);
}

/// ---- relations (8) ----
class RelationsAction extends $pb.ProtobufEnum {
  static const RelationsAction RELATIONS_LIST =
      RelationsAction._(0, _omitEnumNames ? '' : 'RELATIONS_LIST');
  static const RelationsAction RELATIONS_ASSIGN =
      RelationsAction._(1, _omitEnumNames ? '' : 'RELATIONS_ASSIGN');
  static const RelationsAction RELATIONS_REVOKE =
      RelationsAction._(2, _omitEnumNames ? '' : 'RELATIONS_REVOKE');

  static const $core.List<RelationsAction> values = <RelationsAction>[
    RELATIONS_LIST,
    RELATIONS_ASSIGN,
    RELATIONS_REVOKE,
  ];

  static final $core.List<RelationsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static RelationsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RelationsAction._(super.value, super.name);
}

/// ---- students (9) ----
class StudentsAction extends $pb.ProtobufEnum {
  static const StudentsAction STUDENTS_LIST =
      StudentsAction._(0, _omitEnumNames ? '' : 'STUDENTS_LIST');
  static const StudentsAction STUDENTS_VIEW =
      StudentsAction._(1, _omitEnumNames ? '' : 'STUDENTS_VIEW');
  static const StudentsAction STUDENTS_ADMIT =
      StudentsAction._(2, _omitEnumNames ? '' : 'STUDENTS_ADMIT');
  static const StudentsAction STUDENTS_EDIT =
      StudentsAction._(3, _omitEnumNames ? '' : 'STUDENTS_EDIT');
  static const StudentsAction STUDENTS_STATUS =
      StudentsAction._(4, _omitEnumNames ? '' : 'STUDENTS_STATUS');
  static const StudentsAction STUDENTS_PHOTO =
      StudentsAction._(5, _omitEnumNames ? '' : 'STUDENTS_PHOTO');
  static const StudentsAction STUDENTS_EXPORT =
      StudentsAction._(6, _omitEnumNames ? '' : 'STUDENTS_EXPORT');
  static const StudentsAction STUDENTS_DELETE =
      StudentsAction._(7, _omitEnumNames ? '' : 'STUDENTS_DELETE');
  static const StudentsAction STUDENTS_IMPORT =
      StudentsAction._(8, _omitEnumNames ? '' : 'STUDENTS_IMPORT');
  static const StudentsAction STUDENTS_ACCOUNT =
      StudentsAction._(9, _omitEnumNames ? '' : 'STUDENTS_ACCOUNT');
  static const StudentsAction STUDENTS_RELEASE =
      StudentsAction._(10, _omitEnumNames ? '' : 'STUDENTS_RELEASE');
  static const StudentsAction STUDENTS_LODGING =
      StudentsAction._(11, _omitEnumNames ? '' : 'STUDENTS_LODGING');

  static const $core.List<StudentsAction> values = <StudentsAction>[
    STUDENTS_LIST,
    STUDENTS_VIEW,
    STUDENTS_ADMIT,
    STUDENTS_EDIT,
    STUDENTS_STATUS,
    STUDENTS_PHOTO,
    STUDENTS_EXPORT,
    STUDENTS_DELETE,
    STUDENTS_IMPORT,
    STUDENTS_ACCOUNT,
    STUDENTS_RELEASE,
    STUDENTS_LODGING,
  ];

  static final $core.List<StudentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 11);
  static StudentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StudentsAction._(super.value, super.name);
}

/// ---- identifiers (10) ----
class IdentifiersAction extends $pb.ProtobufEnum {
  static const IdentifiersAction IDENTIFIERS_VIEW =
      IdentifiersAction._(0, _omitEnumNames ? '' : 'IDENTIFIERS_VIEW');
  static const IdentifiersAction IDENTIFIERS_ADD =
      IdentifiersAction._(1, _omitEnumNames ? '' : 'IDENTIFIERS_ADD');
  static const IdentifiersAction IDENTIFIERS_EDIT =
      IdentifiersAction._(2, _omitEnumNames ? '' : 'IDENTIFIERS_EDIT');
  static const IdentifiersAction IDENTIFIERS_REMOVE =
      IdentifiersAction._(3, _omitEnumNames ? '' : 'IDENTIFIERS_REMOVE');

  static const $core.List<IdentifiersAction> values = <IdentifiersAction>[
    IDENTIFIERS_VIEW,
    IDENTIFIERS_ADD,
    IDENTIFIERS_EDIT,
    IDENTIFIERS_REMOVE,
  ];

  static final $core.List<IdentifiersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static IdentifiersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const IdentifiersAction._(super.value, super.name);
}

/// ---- guardians (11) ----
class GuardiansAction extends $pb.ProtobufEnum {
  static const GuardiansAction GUARDIANS_LIST =
      GuardiansAction._(0, _omitEnumNames ? '' : 'GUARDIANS_LIST');
  static const GuardiansAction GUARDIANS_CONTACT =
      GuardiansAction._(1, _omitEnumNames ? '' : 'GUARDIANS_CONTACT');
  static const GuardiansAction GUARDIANS_LINK =
      GuardiansAction._(2, _omitEnumNames ? '' : 'GUARDIANS_LINK');
  static const GuardiansAction GUARDIANS_FLAGS =
      GuardiansAction._(3, _omitEnumNames ? '' : 'GUARDIANS_FLAGS');
  static const GuardiansAction GUARDIANS_UNLINK =
      GuardiansAction._(4, _omitEnumNames ? '' : 'GUARDIANS_UNLINK');

  static const $core.List<GuardiansAction> values = <GuardiansAction>[
    GUARDIANS_LIST,
    GUARDIANS_CONTACT,
    GUARDIANS_LINK,
    GUARDIANS_FLAGS,
    GUARDIANS_UNLINK,
  ];

  static final $core.List<GuardiansAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static GuardiansAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const GuardiansAction._(super.value, super.name);
}

/// ---- placements (12) ----
class PlacementsAction extends $pb.ProtobufEnum {
  static const PlacementsAction PLACEMENTS_VIEW =
      PlacementsAction._(0, _omitEnumNames ? '' : 'PLACEMENTS_VIEW');
  static const PlacementsAction PLACEMENTS_PLACE =
      PlacementsAction._(1, _omitEnumNames ? '' : 'PLACEMENTS_PLACE');
  static const PlacementsAction PLACEMENTS_MOVE =
      PlacementsAction._(2, _omitEnumNames ? '' : 'PLACEMENTS_MOVE');
  static const PlacementsAction PLACEMENTS_END =
      PlacementsAction._(3, _omitEnumNames ? '' : 'PLACEMENTS_END');
  static const PlacementsAction PLACEMENTS_PROMOTE =
      PlacementsAction._(4, _omitEnumNames ? '' : 'PLACEMENTS_PROMOTE');
  static const PlacementsAction PLACEMENTS_PREPARE =
      PlacementsAction._(5, _omitEnumNames ? '' : 'PLACEMENTS_PREPARE');
  static const PlacementsAction PLACEMENTS_DECIDE =
      PlacementsAction._(6, _omitEnumNames ? '' : 'PLACEMENTS_DECIDE');
  static const PlacementsAction PLACEMENTS_CONFIRM =
      PlacementsAction._(7, _omitEnumNames ? '' : 'PLACEMENTS_CONFIRM');
  static const PlacementsAction PLACEMENTS_UNDO =
      PlacementsAction._(8, _omitEnumNames ? '' : 'PLACEMENTS_UNDO');
  static const PlacementsAction PLACEMENTS_ASIDE =
      PlacementsAction._(9, _omitEnumNames ? '' : 'PLACEMENTS_ASIDE');

  static const $core.List<PlacementsAction> values = <PlacementsAction>[
    PLACEMENTS_VIEW,
    PLACEMENTS_PLACE,
    PLACEMENTS_MOVE,
    PLACEMENTS_END,
    PLACEMENTS_PROMOTE,
    PLACEMENTS_PREPARE,
    PLACEMENTS_DECIDE,
    PLACEMENTS_CONFIRM,
    PLACEMENTS_UNDO,
    PLACEMENTS_ASIDE,
  ];

  static final $core.List<PlacementsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static PlacementsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PlacementsAction._(super.value, super.name);
}

/// ---- records (13) ----
class RecordsAction extends $pb.ProtobufEnum {
  static const RecordsAction RECORDS_HISTORY =
      RecordsAction._(0, _omitEnumNames ? '' : 'RECORDS_HISTORY');
  static const RecordsAction RECORDS_TRANSCRIPT =
      RecordsAction._(1, _omitEnumNames ? '' : 'RECORDS_TRANSCRIPT');

  static const $core.List<RecordsAction> values = <RecordsAction>[
    RECORDS_HISTORY,
    RECORDS_TRANSCRIPT,
  ];

  static final $core.List<RecordsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static RecordsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RecordsAction._(super.value, super.name);
}

/// ---- transfers (14) ----
class TransfersAction extends $pb.ProtobufEnum {
  static const TransfersAction TRANSFERS_VIEW =
      TransfersAction._(0, _omitEnumNames ? '' : 'TRANSFERS_VIEW');
  static const TransfersAction TRANSFERS_RELEASE =
      TransfersAction._(1, _omitEnumNames ? '' : 'TRANSFERS_RELEASE');
  static const TransfersAction TRANSFERS_APPROVE =
      TransfersAction._(2, _omitEnumNames ? '' : 'TRANSFERS_APPROVE');
  static const TransfersAction TRANSFERS_OVERRIDE =
      TransfersAction._(3, _omitEnumNames ? '' : 'TRANSFERS_OVERRIDE');
  static const TransfersAction TRANSFERS_CANCEL =
      TransfersAction._(4, _omitEnumNames ? '' : 'TRANSFERS_CANCEL');
  static const TransfersAction TRANSFERS_CLAIM =
      TransfersAction._(5, _omitEnumNames ? '' : 'TRANSFERS_CLAIM');
  static const TransfersAction TRANSFERS_DOWNLOAD =
      TransfersAction._(6, _omitEnumNames ? '' : 'TRANSFERS_DOWNLOAD');

  static const $core.List<TransfersAction> values = <TransfersAction>[
    TRANSFERS_VIEW,
    TRANSFERS_RELEASE,
    TRANSFERS_APPROVE,
    TRANSFERS_OVERRIDE,
    TRANSFERS_CANCEL,
    TRANSFERS_CLAIM,
    TRANSFERS_DOWNLOAD,
  ];

  static final $core.List<TransfersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static TransfersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TransfersAction._(super.value, super.name);
}

/// ---- curriculums (15) ----
class CurriculumsAction extends $pb.ProtobufEnum {
  static const CurriculumsAction CURRICULUMS_VIEW =
      CurriculumsAction._(0, _omitEnumNames ? '' : 'CURRICULUMS_VIEW');
  static const CurriculumsAction CURRICULUMS_RANKING =
      CurriculumsAction._(1, _omitEnumNames ? '' : 'CURRICULUMS_RANKING');

  static const $core.List<CurriculumsAction> values = <CurriculumsAction>[
    CURRICULUMS_VIEW,
    CURRICULUMS_RANKING,
  ];

  static final $core.List<CurriculumsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static CurriculumsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CurriculumsAction._(super.value, super.name);
}

/// ---- grades (16) ----
class GradesAction extends $pb.ProtobufEnum {
  static const GradesAction GRADES_VIEW =
      GradesAction._(0, _omitEnumNames ? '' : 'GRADES_VIEW');

  static const $core.List<GradesAction> values = <GradesAction>[
    GRADES_VIEW,
  ];

  static final $core.List<GradesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static GradesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const GradesAction._(super.value, super.name);
}

/// ---- subjects (17) ----
class SubjectsAction extends $pb.ProtobufEnum {
  static const SubjectsAction SUBJECTS_VIEW =
      SubjectsAction._(0, _omitEnumNames ? '' : 'SUBJECTS_VIEW');
  static const SubjectsAction SUBJECTS_ADD =
      SubjectsAction._(1, _omitEnumNames ? '' : 'SUBJECTS_ADD');
  static const SubjectsAction SUBJECTS_EDIT =
      SubjectsAction._(2, _omitEnumNames ? '' : 'SUBJECTS_EDIT');
  static const SubjectsAction SUBJECTS_REMOVE =
      SubjectsAction._(3, _omitEnumNames ? '' : 'SUBJECTS_REMOVE');
  static const SubjectsAction SUBJECTS_SETUP =
      SubjectsAction._(4, _omitEnumNames ? '' : 'SUBJECTS_SETUP');
  static const SubjectsAction SUBJECTS_COPY =
      SubjectsAction._(5, _omitEnumNames ? '' : 'SUBJECTS_COPY');
  static const SubjectsAction SUBJECTS_SPREAD =
      SubjectsAction._(6, _omitEnumNames ? '' : 'SUBJECTS_SPREAD');

  static const $core.List<SubjectsAction> values = <SubjectsAction>[
    SUBJECTS_VIEW,
    SUBJECTS_ADD,
    SUBJECTS_EDIT,
    SUBJECTS_REMOVE,
    SUBJECTS_SETUP,
    SUBJECTS_COPY,
    SUBJECTS_SPREAD,
  ];

  static final $core.List<SubjectsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static SubjectsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SubjectsAction._(super.value, super.name);
}

/// ---- topics (18) ----
class TopicsAction extends $pb.ProtobufEnum {
  static const TopicsAction TOPICS_VIEW =
      TopicsAction._(0, _omitEnumNames ? '' : 'TOPICS_VIEW');

  static const $core.List<TopicsAction> values = <TopicsAction>[
    TOPICS_VIEW,
  ];

  static final $core.List<TopicsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static TopicsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TopicsAction._(super.value, super.name);
}

/// ---- lessons (19) ----
class LessonsAction extends $pb.ProtobufEnum {
  static const LessonsAction LESSONS_VIEW =
      LessonsAction._(0, _omitEnumNames ? '' : 'LESSONS_VIEW');

  static const $core.List<LessonsAction> values = <LessonsAction>[
    LESSONS_VIEW,
  ];

  static final $core.List<LessonsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static LessonsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LessonsAction._(super.value, super.name);
}

/// ---- formats (20) ----
class FormatsAction extends $pb.ProtobufEnum {
  static const FormatsAction FORMATS_VIEW =
      FormatsAction._(0, _omitEnumNames ? '' : 'FORMATS_VIEW');

  static const $core.List<FormatsAction> values = <FormatsAction>[
    FORMATS_VIEW,
  ];

  static final $core.List<FormatsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static FormatsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FormatsAction._(super.value, super.name);
}

/// ---- bands (21) ----
class BandsAction extends $pb.ProtobufEnum {
  static const BandsAction BANDS_VIEW =
      BandsAction._(0, _omitEnumNames ? '' : 'BANDS_VIEW');

  static const $core.List<BandsAction> values = <BandsAction>[
    BANDS_VIEW,
  ];

  static final $core.List<BandsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static BandsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BandsAction._(super.value, super.name);
}

/// ---- terms (22) ----
class TermsAction extends $pb.ProtobufEnum {
  static const TermsAction TERMS_LIST =
      TermsAction._(0, _omitEnumNames ? '' : 'TERMS_LIST');
  static const TermsAction TERMS_CREATE =
      TermsAction._(1, _omitEnumNames ? '' : 'TERMS_CREATE');
  static const TermsAction TERMS_EDIT =
      TermsAction._(2, _omitEnumNames ? '' : 'TERMS_EDIT');
  static const TermsAction TERMS_DELETE =
      TermsAction._(3, _omitEnumNames ? '' : 'TERMS_DELETE');
  static const TermsAction TERMS_YEAR =
      TermsAction._(4, _omitEnumNames ? '' : 'TERMS_YEAR');
  static const TermsAction TERMS_YEAR_EDIT =
      TermsAction._(5, _omitEnumNames ? '' : 'TERMS_YEAR_EDIT');
  static const TermsAction TERMS_YEAR_DELETE =
      TermsAction._(6, _omitEnumNames ? '' : 'TERMS_YEAR_DELETE');
  static const TermsAction TERMS_ADD =
      TermsAction._(7, _omitEnumNames ? '' : 'TERMS_ADD');

  static const $core.List<TermsAction> values = <TermsAction>[
    TERMS_LIST,
    TERMS_CREATE,
    TERMS_EDIT,
    TERMS_DELETE,
    TERMS_YEAR,
    TERMS_YEAR_EDIT,
    TERMS_YEAR_DELETE,
    TERMS_ADD,
  ];

  static final $core.List<TermsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static TermsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TermsAction._(super.value, super.name);
}

/// ---- streams (23) ----
class StreamsAction extends $pb.ProtobufEnum {
  static const StreamsAction STREAMS_LIST =
      StreamsAction._(0, _omitEnumNames ? '' : 'STREAMS_LIST');
  static const StreamsAction STREAMS_VIEW =
      StreamsAction._(1, _omitEnumNames ? '' : 'STREAMS_VIEW');
  static const StreamsAction STREAMS_CREATE =
      StreamsAction._(2, _omitEnumNames ? '' : 'STREAMS_CREATE');
  static const StreamsAction STREAMS_RENAME =
      StreamsAction._(3, _omitEnumNames ? '' : 'STREAMS_RENAME');
  static const StreamsAction STREAMS_SCHEDULE =
      StreamsAction._(4, _omitEnumNames ? '' : 'STREAMS_SCHEDULE');
  static const StreamsAction STREAMS_CLOSE =
      StreamsAction._(5, _omitEnumNames ? '' : 'STREAMS_CLOSE');
  static const StreamsAction STREAMS_COLOUR =
      StreamsAction._(6, _omitEnumNames ? '' : 'STREAMS_COLOUR');

  static const $core.List<StreamsAction> values = <StreamsAction>[
    STREAMS_LIST,
    STREAMS_VIEW,
    STREAMS_CREATE,
    STREAMS_RENAME,
    STREAMS_SCHEDULE,
    STREAMS_CLOSE,
    STREAMS_COLOUR,
  ];

  static final $core.List<StreamsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static StreamsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StreamsAction._(super.value, super.name);
}

/// ---- allocations (24) ----
class AllocationsAction extends $pb.ProtobufEnum {
  static const AllocationsAction ALLOCATIONS_LIST =
      AllocationsAction._(0, _omitEnumNames ? '' : 'ALLOCATIONS_LIST');
  static const AllocationsAction ALLOCATIONS_ALLOCATE =
      AllocationsAction._(1, _omitEnumNames ? '' : 'ALLOCATIONS_ALLOCATE');
  static const AllocationsAction ALLOCATIONS_TEACHER =
      AllocationsAction._(2, _omitEnumNames ? '' : 'ALLOCATIONS_TEACHER');
  static const AllocationsAction ALLOCATIONS_LOAD =
      AllocationsAction._(3, _omitEnumNames ? '' : 'ALLOCATIONS_LOAD');
  static const AllocationsAction ALLOCATIONS_REMOVE =
      AllocationsAction._(4, _omitEnumNames ? '' : 'ALLOCATIONS_REMOVE');

  static const $core.List<AllocationsAction> values = <AllocationsAction>[
    ALLOCATIONS_LIST,
    ALLOCATIONS_ALLOCATE,
    ALLOCATIONS_TEACHER,
    ALLOCATIONS_LOAD,
    ALLOCATIONS_REMOVE,
  ];

  static final $core.List<AllocationsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static AllocationsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AllocationsAction._(super.value, super.name);
}

/// ---- schedules (25) ----
class SchedulesAction extends $pb.ProtobufEnum {
  static const SchedulesAction SCHEDULES_VIEW =
      SchedulesAction._(0, _omitEnumNames ? '' : 'SCHEDULES_VIEW');
  static const SchedulesAction SCHEDULES_CREATE =
      SchedulesAction._(1, _omitEnumNames ? '' : 'SCHEDULES_CREATE');
  static const SchedulesAction SCHEDULES_EDIT =
      SchedulesAction._(2, _omitEnumNames ? '' : 'SCHEDULES_EDIT');
  static const SchedulesAction SCHEDULES_DELETE =
      SchedulesAction._(3, _omitEnumNames ? '' : 'SCHEDULES_DELETE');
  static const SchedulesAction SCHEDULES_DAYS =
      SchedulesAction._(4, _omitEnumNames ? '' : 'SCHEDULES_DAYS');

  static const $core.List<SchedulesAction> values = <SchedulesAction>[
    SCHEDULES_VIEW,
    SCHEDULES_CREATE,
    SCHEDULES_EDIT,
    SCHEDULES_DELETE,
    SCHEDULES_DAYS,
  ];

  static final $core.List<SchedulesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static SchedulesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SchedulesAction._(super.value, super.name);
}

/// ---- periods (26) ----
class PeriodsAction extends $pb.ProtobufEnum {
  static const PeriodsAction PERIODS_VIEW =
      PeriodsAction._(0, _omitEnumNames ? '' : 'PERIODS_VIEW');
  static const PeriodsAction PERIODS_CREATE =
      PeriodsAction._(1, _omitEnumNames ? '' : 'PERIODS_CREATE');
  static const PeriodsAction PERIODS_EDIT =
      PeriodsAction._(2, _omitEnumNames ? '' : 'PERIODS_EDIT');
  static const PeriodsAction PERIODS_DELETE =
      PeriodsAction._(3, _omitEnumNames ? '' : 'PERIODS_DELETE');

  static const $core.List<PeriodsAction> values = <PeriodsAction>[
    PERIODS_VIEW,
    PERIODS_CREATE,
    PERIODS_EDIT,
    PERIODS_DELETE,
  ];

  static final $core.List<PeriodsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static PeriodsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PeriodsAction._(super.value, super.name);
}

/// ---- timetables (27) ----
class TimetablesAction extends $pb.ProtobufEnum {
  static const TimetablesAction TIMETABLES_LIST =
      TimetablesAction._(0, _omitEnumNames ? '' : 'TIMETABLES_LIST');
  static const TimetablesAction TIMETABLES_DRAFTS =
      TimetablesAction._(1, _omitEnumNames ? '' : 'TIMETABLES_DRAFTS');
  static const TimetablesAction TIMETABLES_GENERATE =
      TimetablesAction._(2, _omitEnumNames ? '' : 'TIMETABLES_GENERATE');
  static const TimetablesAction TIMETABLES_EDIT =
      TimetablesAction._(3, _omitEnumNames ? '' : 'TIMETABLES_EDIT');
  static const TimetablesAction TIMETABLES_PUBLISH =
      TimetablesAction._(4, _omitEnumNames ? '' : 'TIMETABLES_PUBLISH');
  static const TimetablesAction TIMETABLES_ARCHIVE =
      TimetablesAction._(5, _omitEnumNames ? '' : 'TIMETABLES_ARCHIVE');
  static const TimetablesAction TIMETABLES_CREATE =
      TimetablesAction._(6, _omitEnumNames ? '' : 'TIMETABLES_CREATE');
  static const TimetablesAction TIMETABLES_DELETE =
      TimetablesAction._(7, _omitEnumNames ? '' : 'TIMETABLES_DELETE');

  static const $core.List<TimetablesAction> values = <TimetablesAction>[
    TIMETABLES_LIST,
    TIMETABLES_DRAFTS,
    TIMETABLES_GENERATE,
    TIMETABLES_EDIT,
    TIMETABLES_PUBLISH,
    TIMETABLES_ARCHIVE,
    TIMETABLES_CREATE,
    TIMETABLES_DELETE,
  ];

  static final $core.List<TimetablesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static TimetablesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TimetablesAction._(super.value, super.name);
}

/// ---- slots (28) ----
class SlotsAction extends $pb.ProtobufEnum {
  static const SlotsAction SLOTS_VIEW =
      SlotsAction._(0, _omitEnumNames ? '' : 'SLOTS_VIEW');
  static const SlotsAction SLOTS_ADD =
      SlotsAction._(1, _omitEnumNames ? '' : 'SLOTS_ADD');
  static const SlotsAction SLOTS_MOVE =
      SlotsAction._(2, _omitEnumNames ? '' : 'SLOTS_MOVE');
  static const SlotsAction SLOTS_REMOVE =
      SlotsAction._(3, _omitEnumNames ? '' : 'SLOTS_REMOVE');
  static const SlotsAction SLOTS_DRAFTS =
      SlotsAction._(4, _omitEnumNames ? '' : 'SLOTS_DRAFTS');
  static const SlotsAction SLOTS_MINE =
      SlotsAction._(5, _omitEnumNames ? '' : 'SLOTS_MINE');

  static const $core.List<SlotsAction> values = <SlotsAction>[
    SLOTS_VIEW,
    SLOTS_ADD,
    SLOTS_MOVE,
    SLOTS_REMOVE,
    SLOTS_DRAFTS,
    SLOTS_MINE,
  ];

  static final $core.List<SlotsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static SlotsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SlotsAction._(super.value, super.name);
}

/// ---- progress (29) ----
class ProgressAction extends $pb.ProtobufEnum {
  static const ProgressAction PROGRESS_VIEW =
      ProgressAction._(0, _omitEnumNames ? '' : 'PROGRESS_VIEW');

  static const $core.List<ProgressAction> values = <ProgressAction>[
    PROGRESS_VIEW,
  ];

  static final $core.List<ProgressAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static ProgressAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ProgressAction._(super.value, super.name);
}

/// ---- registers (30) ----
class RegistersAction extends $pb.ProtobufEnum {
  static const RegistersAction REGISTERS_VIEW =
      RegistersAction._(0, _omitEnumNames ? '' : 'REGISTERS_VIEW');
  static const RegistersAction REGISTERS_TAKE =
      RegistersAction._(1, _omitEnumNames ? '' : 'REGISTERS_TAKE');
  static const RegistersAction REGISTERS_REOPEN =
      RegistersAction._(2, _omitEnumNames ? '' : 'REGISTERS_REOPEN');

  static const $core.List<RegistersAction> values = <RegistersAction>[
    REGISTERS_VIEW,
    REGISTERS_TAKE,
    REGISTERS_REOPEN,
  ];

  static final $core.List<RegistersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static RegistersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RegistersAction._(super.value, super.name);
}

/// ---- attendance (31) ----
class AttendanceAction extends $pb.ProtobufEnum {
  static const AttendanceAction ATTENDANCE_VIEW =
      AttendanceAction._(0, _omitEnumNames ? '' : 'ATTENDANCE_VIEW');
  static const AttendanceAction ATTENDANCE_MARK =
      AttendanceAction._(1, _omitEnumNames ? '' : 'ATTENDANCE_MARK');
  static const AttendanceAction ATTENDANCE_EXCUSE =
      AttendanceAction._(2, _omitEnumNames ? '' : 'ATTENDANCE_EXCUSE');
  static const AttendanceAction ATTENDANCE_REASON =
      AttendanceAction._(3, _omitEnumNames ? '' : 'ATTENDANCE_REASON');
  static const AttendanceAction ATTENDANCE_CLEAR =
      AttendanceAction._(4, _omitEnumNames ? '' : 'ATTENDANCE_CLEAR');

  static const $core.List<AttendanceAction> values = <AttendanceAction>[
    ATTENDANCE_VIEW,
    ATTENDANCE_MARK,
    ATTENDANCE_EXCUSE,
    ATTENDANCE_REASON,
    ATTENDANCE_CLEAR,
  ];

  static final $core.List<AttendanceAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static AttendanceAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AttendanceAction._(super.value, super.name);
}

/// ---- assessments (32) ----
class AssessmentsAction extends $pb.ProtobufEnum {
  static const AssessmentsAction ASSESSMENTS_LIST =
      AssessmentsAction._(0, _omitEnumNames ? '' : 'ASSESSMENTS_LIST');
  static const AssessmentsAction ASSESSMENTS_VIEW =
      AssessmentsAction._(1, _omitEnumNames ? '' : 'ASSESSMENTS_VIEW');
  static const AssessmentsAction ASSESSMENTS_CREATE =
      AssessmentsAction._(2, _omitEnumNames ? '' : 'ASSESSMENTS_CREATE');
  static const AssessmentsAction ASSESSMENTS_EDIT =
      AssessmentsAction._(3, _omitEnumNames ? '' : 'ASSESSMENTS_EDIT');
  static const AssessmentsAction ASSESSMENTS_QUESTIONS =
      AssessmentsAction._(4, _omitEnumNames ? '' : 'ASSESSMENTS_QUESTIONS');
  static const AssessmentsAction ASSESSMENTS_DELETE =
      AssessmentsAction._(5, _omitEnumNames ? '' : 'ASSESSMENTS_DELETE');

  static const $core.List<AssessmentsAction> values = <AssessmentsAction>[
    ASSESSMENTS_LIST,
    ASSESSMENTS_VIEW,
    ASSESSMENTS_CREATE,
    ASSESSMENTS_EDIT,
    ASSESSMENTS_QUESTIONS,
    ASSESSMENTS_DELETE,
  ];

  static final $core.List<AssessmentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static AssessmentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AssessmentsAction._(super.value, super.name);
}

/// ---- homeworks (33) ----
class HomeworksAction extends $pb.ProtobufEnum {
  static const HomeworksAction HOMEWORKS_LIST =
      HomeworksAction._(0, _omitEnumNames ? '' : 'HOMEWORKS_LIST');
  static const HomeworksAction HOMEWORKS_VIEW =
      HomeworksAction._(1, _omitEnumNames ? '' : 'HOMEWORKS_VIEW');
  static const HomeworksAction HOMEWORKS_SET =
      HomeworksAction._(2, _omitEnumNames ? '' : 'HOMEWORKS_SET');
  static const HomeworksAction HOMEWORKS_EDIT =
      HomeworksAction._(3, _omitEnumNames ? '' : 'HOMEWORKS_EDIT');
  static const HomeworksAction HOMEWORKS_DELETE =
      HomeworksAction._(4, _omitEnumNames ? '' : 'HOMEWORKS_DELETE');

  static const $core.List<HomeworksAction> values = <HomeworksAction>[
    HOMEWORKS_LIST,
    HOMEWORKS_VIEW,
    HOMEWORKS_SET,
    HOMEWORKS_EDIT,
    HOMEWORKS_DELETE,
  ];

  static final $core.List<HomeworksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static HomeworksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const HomeworksAction._(super.value, super.name);
}

/// ---- exams (35) ----
class ExamsAction extends $pb.ProtobufEnum {
  static const ExamsAction EXAMS_LIST =
      ExamsAction._(0, _omitEnumNames ? '' : 'EXAMS_LIST');
  static const ExamsAction EXAMS_VIEW =
      ExamsAction._(1, _omitEnumNames ? '' : 'EXAMS_VIEW');
  static const ExamsAction EXAMS_CREATE =
      ExamsAction._(2, _omitEnumNames ? '' : 'EXAMS_CREATE');
  static const ExamsAction EXAMS_EDIT =
      ExamsAction._(3, _omitEnumNames ? '' : 'EXAMS_EDIT');
  static const ExamsAction EXAMS_SCHEDULE =
      ExamsAction._(4, _omitEnumNames ? '' : 'EXAMS_SCHEDULE');
  static const ExamsAction EXAMS_MARK =
      ExamsAction._(5, _omitEnumNames ? '' : 'EXAMS_MARK');
  static const ExamsAction EXAMS_PUBLISH =
      ExamsAction._(6, _omitEnumNames ? '' : 'EXAMS_PUBLISH');
  static const ExamsAction EXAMS_DELETE =
      ExamsAction._(7, _omitEnumNames ? '' : 'EXAMS_DELETE');

  static const $core.List<ExamsAction> values = <ExamsAction>[
    EXAMS_LIST,
    EXAMS_VIEW,
    EXAMS_CREATE,
    EXAMS_EDIT,
    EXAMS_SCHEDULE,
    EXAMS_MARK,
    EXAMS_PUBLISH,
    EXAMS_DELETE,
  ];

  static final $core.List<ExamsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static ExamsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamsAction._(super.value, super.name);
}

/// ---- papers (36) ----
class PapersAction extends $pb.ProtobufEnum {
  static const PapersAction PAPERS_VIEW =
      PapersAction._(0, _omitEnumNames ? '' : 'PAPERS_VIEW');
  static const PapersAction PAPERS_ADD =
      PapersAction._(1, _omitEnumNames ? '' : 'PAPERS_ADD');
  static const PapersAction PAPERS_EDIT =
      PapersAction._(2, _omitEnumNames ? '' : 'PAPERS_EDIT');
  static const PapersAction PAPERS_CONTENT =
      PapersAction._(3, _omitEnumNames ? '' : 'PAPERS_CONTENT');
  static const PapersAction PAPERS_REMOVE =
      PapersAction._(4, _omitEnumNames ? '' : 'PAPERS_REMOVE');

  static const $core.List<PapersAction> values = <PapersAction>[
    PAPERS_VIEW,
    PAPERS_ADD,
    PAPERS_EDIT,
    PAPERS_CONTENT,
    PAPERS_REMOVE,
  ];

  static final $core.List<PapersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static PapersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PapersAction._(super.value, super.name);
}

/// ---- results (37) ----
class ResultsAction extends $pb.ProtobufEnum {
  static const ResultsAction RESULTS_VIEW =
      ResultsAction._(0, _omitEnumNames ? '' : 'RESULTS_VIEW');
  static const ResultsAction RESULTS_SCAN =
      ResultsAction._(1, _omitEnumNames ? '' : 'RESULTS_SCAN');
  static const ResultsAction RESULTS_SCORE =
      ResultsAction._(2, _omitEnumNames ? '' : 'RESULTS_SCORE');
  static const ResultsAction RESULTS_OVERRIDE =
      ResultsAction._(3, _omitEnumNames ? '' : 'RESULTS_OVERRIDE');
  static const ResultsAction RESULTS_REVIEW =
      ResultsAction._(4, _omitEnumNames ? '' : 'RESULTS_REVIEW');
  static const ResultsAction RESULTS_EXPORT =
      ResultsAction._(5, _omitEnumNames ? '' : 'RESULTS_EXPORT');
  static const ResultsAction RESULTS_RELEASE =
      ResultsAction._(6, _omitEnumNames ? '' : 'RESULTS_RELEASE');
  static const ResultsAction RESULTS_PLACE =
      ResultsAction._(7, _omitEnumNames ? '' : 'RESULTS_PLACE');
  static const ResultsAction RESULTS_DISCARD =
      ResultsAction._(8, _omitEnumNames ? '' : 'RESULTS_DISCARD');
  static const ResultsAction RESULTS_REMARK =
      ResultsAction._(9, _omitEnumNames ? '' : 'RESULTS_REMARK');
  static const ResultsAction RESULTS_PIN =
      ResultsAction._(10, _omitEnumNames ? '' : 'RESULTS_PIN');
  static const ResultsAction RESULTS_MARK =
      ResultsAction._(11, _omitEnumNames ? '' : 'RESULTS_MARK');
  static const ResultsAction RESULTS_ACCEPT =
      ResultsAction._(12, _omitEnumNames ? '' : 'RESULTS_ACCEPT');
  static const ResultsAction RESULTS_LIST =
      ResultsAction._(13, _omitEnumNames ? '' : 'RESULTS_LIST');
  static const ResultsAction RESULTS_REPIN =
      ResultsAction._(14, _omitEnumNames ? '' : 'RESULTS_REPIN');
  static const ResultsAction RESULTS_PAGES =
      ResultsAction._(15, _omitEnumNames ? '' : 'RESULTS_PAGES');
  static const ResultsAction RESULTS_ABSENT =
      ResultsAction._(16, _omitEnumNames ? '' : 'RESULTS_ABSENT');

  static const $core.List<ResultsAction> values = <ResultsAction>[
    RESULTS_VIEW,
    RESULTS_SCAN,
    RESULTS_SCORE,
    RESULTS_OVERRIDE,
    RESULTS_REVIEW,
    RESULTS_EXPORT,
    RESULTS_RELEASE,
    RESULTS_PLACE,
    RESULTS_DISCARD,
    RESULTS_REMARK,
    RESULTS_PIN,
    RESULTS_MARK,
    RESULTS_ACCEPT,
    RESULTS_LIST,
    RESULTS_REPIN,
    RESULTS_PAGES,
    RESULTS_ABSENT,
  ];

  static final $core.List<ResultsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 16);
  static ResultsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ResultsAction._(super.value, super.name);
}

/// ---- answers (38) ----
class AnswersAction extends $pb.ProtobufEnum {
  static const AnswersAction ANSWERS_VIEW =
      AnswersAction._(0, _omitEnumNames ? '' : 'ANSWERS_VIEW');
  static const AnswersAction ANSWERS_MARK =
      AnswersAction._(1, _omitEnumNames ? '' : 'ANSWERS_MARK');
  static const AnswersAction ANSWERS_FEEDBACK =
      AnswersAction._(2, _omitEnumNames ? '' : 'ANSWERS_FEEDBACK');

  static const $core.List<AnswersAction> values = <AnswersAction>[
    ANSWERS_VIEW,
    ANSWERS_MARK,
    ANSWERS_FEEDBACK,
  ];

  static final $core.List<AnswersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static AnswersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AnswersAction._(super.value, super.name);
}

/// ---- attempts (39) ----
class AttemptsAction extends $pb.ProtobufEnum {
  static const AttemptsAction ATTEMPTS_VIEW =
      AttemptsAction._(0, _omitEnumNames ? '' : 'ATTEMPTS_VIEW');

  static const $core.List<AttemptsAction> values = <AttemptsAction>[
    ATTEMPTS_VIEW,
  ];

  static final $core.List<AttemptsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static AttemptsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AttemptsAction._(super.value, super.name);
}

/// ---- reports (40) ----
class ReportsAction extends $pb.ProtobufEnum {
  static const ReportsAction REPORTS_VIEW =
      ReportsAction._(0, _omitEnumNames ? '' : 'REPORTS_VIEW');
  static const ReportsAction REPORTS_COMMENT =
      ReportsAction._(1, _omitEnumNames ? '' : 'REPORTS_COMMENT');
  static const ReportsAction REPORTS_REMARK =
      ReportsAction._(2, _omitEnumNames ? '' : 'REPORTS_REMARK');
  static const ReportsAction REPORTS_PUBLISH =
      ReportsAction._(3, _omitEnumNames ? '' : 'REPORTS_PUBLISH');
  static const ReportsAction REPORTS_UNPUBLISH =
      ReportsAction._(4, _omitEnumNames ? '' : 'REPORTS_UNPUBLISH');
  static const ReportsAction REPORTS_PRINT =
      ReportsAction._(5, _omitEnumNames ? '' : 'REPORTS_PRINT');
  static const ReportsAction REPORTS_PUBLISH_ALL =
      ReportsAction._(6, _omitEnumNames ? '' : 'REPORTS_PUBLISH_ALL');

  static const $core.List<ReportsAction> values = <ReportsAction>[
    REPORTS_VIEW,
    REPORTS_COMMENT,
    REPORTS_REMARK,
    REPORTS_PUBLISH,
    REPORTS_UNPUBLISH,
    REPORTS_PRINT,
    REPORTS_PUBLISH_ALL,
  ];

  static final $core.List<ReportsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static ReportsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ReportsAction._(super.value, super.name);
}

/// ---- lines (41) ----
class LinesAction extends $pb.ProtobufEnum {
  static const LinesAction LINES_VIEW =
      LinesAction._(0, _omitEnumNames ? '' : 'LINES_VIEW');
  static const LinesAction LINES_COMMENT =
      LinesAction._(1, _omitEnumNames ? '' : 'LINES_COMMENT');

  static const $core.List<LinesAction> values = <LinesAction>[
    LINES_VIEW,
    LINES_COMMENT,
  ];

  static final $core.List<LinesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static LinesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LinesAction._(super.value, super.name);
}

/// ---- structures (42) ----
class StructuresAction extends $pb.ProtobufEnum {
  static const StructuresAction STRUCTURES_LIST =
      StructuresAction._(0, _omitEnumNames ? '' : 'STRUCTURES_LIST');
  static const StructuresAction STRUCTURES_VIEW =
      StructuresAction._(1, _omitEnumNames ? '' : 'STRUCTURES_VIEW');
  static const StructuresAction STRUCTURES_CREATE =
      StructuresAction._(2, _omitEnumNames ? '' : 'STRUCTURES_CREATE');
  static const StructuresAction STRUCTURES_EDIT =
      StructuresAction._(3, _omitEnumNames ? '' : 'STRUCTURES_EDIT');
  static const StructuresAction STRUCTURES_PUBLISH =
      StructuresAction._(4, _omitEnumNames ? '' : 'STRUCTURES_PUBLISH');
  static const StructuresAction STRUCTURES_CLOSE =
      StructuresAction._(5, _omitEnumNames ? '' : 'STRUCTURES_CLOSE');
  static const StructuresAction STRUCTURES_COPY =
      StructuresAction._(6, _omitEnumNames ? '' : 'STRUCTURES_COPY');
  static const StructuresAction STRUCTURES_REFRESH =
      StructuresAction._(7, _omitEnumNames ? '' : 'STRUCTURES_REFRESH');
  static const StructuresAction STRUCTURES_PLAN =
      StructuresAction._(8, _omitEnumNames ? '' : 'STRUCTURES_PLAN');
  static const StructuresAction STRUCTURES_ASSIGN =
      StructuresAction._(9, _omitEnumNames ? '' : 'STRUCTURES_ASSIGN');

  static const $core.List<StructuresAction> values = <StructuresAction>[
    STRUCTURES_LIST,
    STRUCTURES_VIEW,
    STRUCTURES_CREATE,
    STRUCTURES_EDIT,
    STRUCTURES_PUBLISH,
    STRUCTURES_CLOSE,
    STRUCTURES_COPY,
    STRUCTURES_REFRESH,
    STRUCTURES_PLAN,
    STRUCTURES_ASSIGN,
  ];

  static final $core.List<StructuresAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static StructuresAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StructuresAction._(super.value, super.name);
}

/// ---- fees (43) ----
class FeesAction extends $pb.ProtobufEnum {
  static const FeesAction FEES_VIEW =
      FeesAction._(0, _omitEnumNames ? '' : 'FEES_VIEW');
  static const FeesAction FEES_ADD =
      FeesAction._(1, _omitEnumNames ? '' : 'FEES_ADD');
  static const FeesAction FEES_EDIT =
      FeesAction._(2, _omitEnumNames ? '' : 'FEES_EDIT');
  static const FeesAction FEES_REMOVE =
      FeesAction._(3, _omitEnumNames ? '' : 'FEES_REMOVE');

  static const $core.List<FeesAction> values = <FeesAction>[
    FEES_VIEW,
    FEES_ADD,
    FEES_EDIT,
    FEES_REMOVE,
  ];

  static final $core.List<FeesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static FeesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FeesAction._(super.value, super.name);
}

/// ---- choices (44) ----
class ChoicesAction extends $pb.ProtobufEnum {
  static const ChoicesAction CHOICES_VIEW =
      ChoicesAction._(0, _omitEnumNames ? '' : 'CHOICES_VIEW');
  static const ChoicesAction CHOICES_IN =
      ChoicesAction._(1, _omitEnumNames ? '' : 'CHOICES_IN');
  static const ChoicesAction CHOICES_OUT =
      ChoicesAction._(2, _omitEnumNames ? '' : 'CHOICES_OUT');

  static const $core.List<ChoicesAction> values = <ChoicesAction>[
    CHOICES_VIEW,
    CHOICES_IN,
    CHOICES_OUT,
  ];

  static final $core.List<ChoicesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static ChoicesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ChoicesAction._(super.value, super.name);
}

/// ---- invoices (45) ----
class InvoicesAction extends $pb.ProtobufEnum {
  static const InvoicesAction INVOICES_LIST =
      InvoicesAction._(0, _omitEnumNames ? '' : 'INVOICES_LIST');
  static const InvoicesAction INVOICES_VIEW =
      InvoicesAction._(1, _omitEnumNames ? '' : 'INVOICES_VIEW');
  static const InvoicesAction INVOICES_CHARGE =
      InvoicesAction._(2, _omitEnumNames ? '' : 'INVOICES_CHARGE');
  static const InvoicesAction INVOICES_CANCEL =
      InvoicesAction._(3, _omitEnumNames ? '' : 'INVOICES_CANCEL');
  static const InvoicesAction INVOICES_SEND =
      InvoicesAction._(4, _omitEnumNames ? '' : 'INVOICES_SEND');
  static const InvoicesAction INVOICES_EXPORT =
      InvoicesAction._(5, _omitEnumNames ? '' : 'INVOICES_EXPORT');
  static const InvoicesAction INVOICES_STATEMENT =
      InvoicesAction._(6, _omitEnumNames ? '' : 'INVOICES_STATEMENT');

  static const $core.List<InvoicesAction> values = <InvoicesAction>[
    INVOICES_LIST,
    INVOICES_VIEW,
    INVOICES_CHARGE,
    INVOICES_CANCEL,
    INVOICES_SEND,
    INVOICES_EXPORT,
    INVOICES_STATEMENT,
  ];

  static final $core.List<InvoicesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static InvoicesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const InvoicesAction._(super.value, super.name);
}

/// ---- waivers (47) ----
class WaiversAction extends $pb.ProtobufEnum {
  static const WaiversAction WAIVERS_LIST =
      WaiversAction._(0, _omitEnumNames ? '' : 'WAIVERS_LIST');
  static const WaiversAction WAIVERS_VIEW =
      WaiversAction._(1, _omitEnumNames ? '' : 'WAIVERS_VIEW');
  static const WaiversAction WAIVERS_CREATE =
      WaiversAction._(2, _omitEnumNames ? '' : 'WAIVERS_CREATE');
  static const WaiversAction WAIVERS_APPROVE =
      WaiversAction._(3, _omitEnumNames ? '' : 'WAIVERS_APPROVE');
  static const WaiversAction WAIVERS_END =
      WaiversAction._(4, _omitEnumNames ? '' : 'WAIVERS_END');
  static const WaiversAction WAIVERS_DELETE =
      WaiversAction._(5, _omitEnumNames ? '' : 'WAIVERS_DELETE');
  static const WaiversAction WAIVERS_AWARD =
      WaiversAction._(6, _omitEnumNames ? '' : 'WAIVERS_AWARD');
  static const WaiversAction WAIVERS_APPROVE_MANY =
      WaiversAction._(7, _omitEnumNames ? '' : 'WAIVERS_APPROVE_MANY');

  static const $core.List<WaiversAction> values = <WaiversAction>[
    WAIVERS_LIST,
    WAIVERS_VIEW,
    WAIVERS_CREATE,
    WAIVERS_APPROVE,
    WAIVERS_END,
    WAIVERS_DELETE,
    WAIVERS_AWARD,
    WAIVERS_APPROVE_MANY,
  ];

  static final $core.List<WaiversAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static WaiversAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const WaiversAction._(super.value, super.name);
}

/// ---- payments (48) ----
class PaymentsAction extends $pb.ProtobufEnum {
  static const PaymentsAction PAYMENTS_LIST =
      PaymentsAction._(0, _omitEnumNames ? '' : 'PAYMENTS_LIST');
  static const PaymentsAction PAYMENTS_VIEW =
      PaymentsAction._(1, _omitEnumNames ? '' : 'PAYMENTS_VIEW');
  static const PaymentsAction PAYMENTS_CASH =
      PaymentsAction._(2, _omitEnumNames ? '' : 'PAYMENTS_CASH');
  static const PaymentsAction PAYMENTS_BANK =
      PaymentsAction._(3, _omitEnumNames ? '' : 'PAYMENTS_BANK');
  static const PaymentsAction PAYMENTS_APPLY =
      PaymentsAction._(4, _omitEnumNames ? '' : 'PAYMENTS_APPLY');
  static const PaymentsAction PAYMENTS_REVERSE =
      PaymentsAction._(5, _omitEnumNames ? '' : 'PAYMENTS_REVERSE');
  static const PaymentsAction PAYMENTS_RECEIPT =
      PaymentsAction._(6, _omitEnumNames ? '' : 'PAYMENTS_RECEIPT');
  static const PaymentsAction PAYMENTS_STATEMENT =
      PaymentsAction._(7, _omitEnumNames ? '' : 'PAYMENTS_STATEMENT');
  static const PaymentsAction PAYMENTS_TAKE =
      PaymentsAction._(8, _omitEnumNames ? '' : 'PAYMENTS_TAKE');
  static const PaymentsAction PAYMENTS_MANY =
      PaymentsAction._(9, _omitEnumNames ? '' : 'PAYMENTS_MANY');
  static const PaymentsAction PAYMENTS_CONFIRM =
      PaymentsAction._(10, _omitEnumNames ? '' : 'PAYMENTS_CONFIRM');
  static const PaymentsAction PAYMENTS_MOVE =
      PaymentsAction._(11, _omitEnumNames ? '' : 'PAYMENTS_MOVE');
  static const PaymentsAction PAYMENTS_PRINTED =
      PaymentsAction._(12, _omitEnumNames ? '' : 'PAYMENTS_PRINTED');

  static const $core.List<PaymentsAction> values = <PaymentsAction>[
    PAYMENTS_LIST,
    PAYMENTS_VIEW,
    PAYMENTS_CASH,
    PAYMENTS_BANK,
    PAYMENTS_APPLY,
    PAYMENTS_REVERSE,
    PAYMENTS_RECEIPT,
    PAYMENTS_STATEMENT,
    PAYMENTS_TAKE,
    PAYMENTS_MANY,
    PAYMENTS_CONFIRM,
    PAYMENTS_MOVE,
    PAYMENTS_PRINTED,
  ];

  static final $core.List<PaymentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 12);
  static PaymentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PaymentsAction._(super.value, super.name);
}

/// ---- requests (50) ----
class RequestsAction extends $pb.ProtobufEnum {
  static const RequestsAction REQUESTS_VIEW =
      RequestsAction._(0, _omitEnumNames ? '' : 'REQUESTS_VIEW');
  static const RequestsAction REQUESTS_PUSH =
      RequestsAction._(1, _omitEnumNames ? '' : 'REQUESTS_PUSH');
  static const RequestsAction REQUESTS_CANCEL =
      RequestsAction._(2, _omitEnumNames ? '' : 'REQUESTS_CANCEL');

  static const $core.List<RequestsAction> values = <RequestsAction>[
    REQUESTS_VIEW,
    REQUESTS_PUSH,
    REQUESTS_CANCEL,
  ];

  static final $core.List<RequestsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static RequestsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RequestsAction._(super.value, super.name);
}

/// ---- incidents (51) ----
class IncidentsAction extends $pb.ProtobufEnum {
  static const IncidentsAction INCIDENTS_LIST =
      IncidentsAction._(0, _omitEnumNames ? '' : 'INCIDENTS_LIST');
  static const IncidentsAction INCIDENTS_VIEW =
      IncidentsAction._(1, _omitEnumNames ? '' : 'INCIDENTS_VIEW');
  static const IncidentsAction INCIDENTS_REPORT =
      IncidentsAction._(2, _omitEnumNames ? '' : 'INCIDENTS_REPORT');
  static const IncidentsAction INCIDENTS_EDIT =
      IncidentsAction._(3, _omitEnumNames ? '' : 'INCIDENTS_EDIT');
  static const IncidentsAction INCIDENTS_DECIDE =
      IncidentsAction._(4, _omitEnumNames ? '' : 'INCIDENTS_DECIDE');
  static const IncidentsAction INCIDENTS_NOTIFY =
      IncidentsAction._(5, _omitEnumNames ? '' : 'INCIDENTS_NOTIFY');
  static const IncidentsAction INCIDENTS_CLOSE =
      IncidentsAction._(6, _omitEnumNames ? '' : 'INCIDENTS_CLOSE');
  static const IncidentsAction INCIDENTS_PART =
      IncidentsAction._(7, _omitEnumNames ? '' : 'INCIDENTS_PART');
  static const IncidentsAction INCIDENTS_LEVEL =
      IncidentsAction._(8, _omitEnumNames ? '' : 'INCIDENTS_LEVEL');
  static const IncidentsAction INCIDENTS_SERVED =
      IncidentsAction._(9, _omitEnumNames ? '' : 'INCIDENTS_SERVED');
  static const IncidentsAction INCIDENTS_APPEAL =
      IncidentsAction._(10, _omitEnumNames ? '' : 'INCIDENTS_APPEAL');
  static const IncidentsAction INCIDENTS_RULE =
      IncidentsAction._(11, _omitEnumNames ? '' : 'INCIDENTS_RULE');
  static const IncidentsAction INCIDENTS_FOLLOW =
      IncidentsAction._(12, _omitEnumNames ? '' : 'INCIDENTS_FOLLOW');
  static const IncidentsAction INCIDENTS_MINE =
      IncidentsAction._(13, _omitEnumNames ? '' : 'INCIDENTS_MINE');

  static const $core.List<IncidentsAction> values = <IncidentsAction>[
    INCIDENTS_LIST,
    INCIDENTS_VIEW,
    INCIDENTS_REPORT,
    INCIDENTS_EDIT,
    INCIDENTS_DECIDE,
    INCIDENTS_NOTIFY,
    INCIDENTS_CLOSE,
    INCIDENTS_PART,
    INCIDENTS_LEVEL,
    INCIDENTS_SERVED,
    INCIDENTS_APPEAL,
    INCIDENTS_RULE,
    INCIDENTS_FOLLOW,
    INCIDENTS_MINE,
  ];

  static final $core.List<IncidentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 13);
  static IncidentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const IncidentsAction._(super.value, super.name);
}

/// ---- conditions (52) ----
class ConditionsAction extends $pb.ProtobufEnum {
  static const ConditionsAction CONDITIONS_CRITICAL =
      ConditionsAction._(0, _omitEnumNames ? '' : 'CONDITIONS_CRITICAL');
  static const ConditionsAction CONDITIONS_VIEW =
      ConditionsAction._(1, _omitEnumNames ? '' : 'CONDITIONS_VIEW');
  static const ConditionsAction CONDITIONS_ADD =
      ConditionsAction._(2, _omitEnumNames ? '' : 'CONDITIONS_ADD');
  static const ConditionsAction CONDITIONS_EDIT =
      ConditionsAction._(3, _omitEnumNames ? '' : 'CONDITIONS_EDIT');
  static const ConditionsAction CONDITIONS_REMOVE =
      ConditionsAction._(4, _omitEnumNames ? '' : 'CONDITIONS_REMOVE');

  static const $core.List<ConditionsAction> values = <ConditionsAction>[
    CONDITIONS_CRITICAL,
    CONDITIONS_VIEW,
    CONDITIONS_ADD,
    CONDITIONS_EDIT,
    CONDITIONS_REMOVE,
  ];

  static final $core.List<ConditionsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static ConditionsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ConditionsAction._(super.value, super.name);
}

/// ---- visits (53) ----
class VisitsAction extends $pb.ProtobufEnum {
  static const VisitsAction VISITS_LIST =
      VisitsAction._(0, _omitEnumNames ? '' : 'VISITS_LIST');
  static const VisitsAction VISITS_VIEW =
      VisitsAction._(1, _omitEnumNames ? '' : 'VISITS_VIEW');
  static const VisitsAction VISITS_LOG =
      VisitsAction._(2, _omitEnumNames ? '' : 'VISITS_LOG');
  static const VisitsAction VISITS_EDIT =
      VisitsAction._(3, _omitEnumNames ? '' : 'VISITS_EDIT');
  static const VisitsAction VISITS_HOME =
      VisitsAction._(4, _omitEnumNames ? '' : 'VISITS_HOME');
  static const VisitsAction VISITS_STATUS =
      VisitsAction._(5, _omitEnumNames ? '' : 'VISITS_STATUS');
  static const VisitsAction VISITS_RECORD =
      VisitsAction._(6, _omitEnumNames ? '' : 'VISITS_RECORD');
  static const VisitsAction VISITS_CHANGE =
      VisitsAction._(7, _omitEnumNames ? '' : 'VISITS_CHANGE');
  static const VisitsAction VISITS_LEAVE =
      VisitsAction._(8, _omitEnumNames ? '' : 'VISITS_LEAVE');
  static const VisitsAction VISITS_TOLD =
      VisitsAction._(9, _omitEnumNames ? '' : 'VISITS_TOLD');

  static const $core.List<VisitsAction> values = <VisitsAction>[
    VISITS_LIST,
    VISITS_VIEW,
    VISITS_LOG,
    VISITS_EDIT,
    VISITS_HOME,
    VISITS_STATUS,
    VISITS_RECORD,
    VISITS_CHANGE,
    VISITS_LEAVE,
    VISITS_TOLD,
  ];

  static final $core.List<VisitsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static VisitsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VisitsAction._(super.value, super.name);
}

/// ---- notices (54) ----
class NoticesAction extends $pb.ProtobufEnum {
  static const NoticesAction NOTICES_LIST =
      NoticesAction._(0, _omitEnumNames ? '' : 'NOTICES_LIST');
  static const NoticesAction NOTICES_VIEW =
      NoticesAction._(1, _omitEnumNames ? '' : 'NOTICES_VIEW');
  static const NoticesAction NOTICES_DRAFT =
      NoticesAction._(2, _omitEnumNames ? '' : 'NOTICES_DRAFT');
  static const NoticesAction NOTICES_EDIT =
      NoticesAction._(3, _omitEnumNames ? '' : 'NOTICES_EDIT');
  static const NoticesAction NOTICES_PUBLISH =
      NoticesAction._(4, _omitEnumNames ? '' : 'NOTICES_PUBLISH');
  static const NoticesAction NOTICES_PIN =
      NoticesAction._(5, _omitEnumNames ? '' : 'NOTICES_PIN');
  static const NoticesAction NOTICES_WITHDRAW =
      NoticesAction._(6, _omitEnumNames ? '' : 'NOTICES_WITHDRAW');
  static const NoticesAction NOTICES_DELETE =
      NoticesAction._(7, _omitEnumNames ? '' : 'NOTICES_DELETE');
  static const NoticesAction NOTICES_REMIND =
      NoticesAction._(8, _omitEnumNames ? '' : 'NOTICES_REMIND');

  static const $core.List<NoticesAction> values = <NoticesAction>[
    NOTICES_LIST,
    NOTICES_VIEW,
    NOTICES_DRAFT,
    NOTICES_EDIT,
    NOTICES_PUBLISH,
    NOTICES_PIN,
    NOTICES_WITHDRAW,
    NOTICES_DELETE,
    NOTICES_REMIND,
  ];

  static final $core.List<NoticesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 8);
  static NoticesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NoticesAction._(super.value, super.name);
}

/// ---- reads (56) ----
class ReadsAction extends $pb.ProtobufEnum {
  static const ReadsAction READS_VIEW =
      ReadsAction._(0, _omitEnumNames ? '' : 'READS_VIEW');
  static const ReadsAction READS_MARK =
      ReadsAction._(1, _omitEnumNames ? '' : 'READS_MARK');

  static const $core.List<ReadsAction> values = <ReadsAction>[
    READS_VIEW,
    READS_MARK,
  ];

  static final $core.List<ReadsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ReadsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ReadsAction._(super.value, super.name);
}

/// ---- audit (57) ----
class AuditAction extends $pb.ProtobufEnum {
  static const AuditAction AUDIT_VIEW =
      AuditAction._(0, _omitEnumNames ? '' : 'AUDIT_VIEW');
  static const AuditAction AUDIT_EXPORT =
      AuditAction._(1, _omitEnumNames ? '' : 'AUDIT_EXPORT');

  static const $core.List<AuditAction> values = <AuditAction>[
    AUDIT_VIEW,
    AUDIT_EXPORT,
  ];

  static final $core.List<AuditAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static AuditAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AuditAction._(super.value, super.name);
}

/// ---- channels (58) ----
class ChannelsAction extends $pb.ProtobufEnum {
  static const ChannelsAction CHANNELS_VIEW =
      ChannelsAction._(0, _omitEnumNames ? '' : 'CHANNELS_VIEW');
  static const ChannelsAction CHANNELS_MANAGE =
      ChannelsAction._(1, _omitEnumNames ? '' : 'CHANNELS_MANAGE');

  static const $core.List<ChannelsAction> values = <ChannelsAction>[
    CHANNELS_VIEW,
    CHANNELS_MANAGE,
  ];

  static final $core.List<ChannelsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ChannelsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ChannelsAction._(super.value, super.name);
}

/// ---- settings (59) ----
class SettingsAction extends $pb.ProtobufEnum {
  static const SettingsAction SETTINGS_VIEW =
      SettingsAction._(0, _omitEnumNames ? '' : 'SETTINGS_VIEW');
  static const SettingsAction SETTINGS_DAYS =
      SettingsAction._(1, _omitEnumNames ? '' : 'SETTINGS_DAYS');
  static const SettingsAction SETTINGS_ONLINE =
      SettingsAction._(2, _omitEnumNames ? '' : 'SETTINGS_ONLINE');
  static const SettingsAction SETTINGS_CAPS =
      SettingsAction._(3, _omitEnumNames ? '' : 'SETTINGS_CAPS');
  static const SettingsAction SETTINGS_CURRENCY =
      SettingsAction._(4, _omitEnumNames ? '' : 'SETTINGS_CURRENCY');
  static const SettingsAction SETTINGS_RELAX =
      SettingsAction._(5, _omitEnumNames ? '' : 'SETTINGS_RELAX');
  static const SettingsAction SETTINGS_ZONE =
      SettingsAction._(6, _omitEnumNames ? '' : 'SETTINGS_ZONE');
  static const SettingsAction SETTINGS_CALENDAR =
      SettingsAction._(7, _omitEnumNames ? '' : 'SETTINGS_CALENDAR');
  static const SettingsAction SETTINGS_PROMOTION =
      SettingsAction._(8, _omitEnumNames ? '' : 'SETTINGS_PROMOTION');
  static const SettingsAction SETTINGS_PROMOTION_GRADE =
      SettingsAction._(9, _omitEnumNames ? '' : 'SETTINGS_PROMOTION_GRADE');
  static const SettingsAction SETTINGS_GRADING =
      SettingsAction._(10, _omitEnumNames ? '' : 'SETTINGS_GRADING');
  static const SettingsAction SETTINGS_GRADING_COPY =
      SettingsAction._(11, _omitEnumNames ? '' : 'SETTINGS_GRADING_COPY');
  static const SettingsAction SETTINGS_GRADING_RESET =
      SettingsAction._(12, _omitEnumNames ? '' : 'SETTINGS_GRADING_RESET');

  static const $core.List<SettingsAction> values = <SettingsAction>[
    SETTINGS_VIEW,
    SETTINGS_DAYS,
    SETTINGS_ONLINE,
    SETTINGS_CAPS,
    SETTINGS_CURRENCY,
    SETTINGS_RELAX,
    SETTINGS_ZONE,
    SETTINGS_CALENDAR,
    SETTINGS_PROMOTION,
    SETTINGS_PROMOTION_GRADE,
    SETTINGS_GRADING,
    SETTINGS_GRADING_COPY,
    SETTINGS_GRADING_RESET,
  ];

  static final $core.List<SettingsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 12);
  static SettingsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SettingsAction._(super.value, super.name);
}

/// ---- hours (61) ----
class HoursAction extends $pb.ProtobufEnum {
  static const HoursAction HOURS_VIEW =
      HoursAction._(0, _omitEnumNames ? '' : 'HOURS_VIEW');
  static const HoursAction HOURS_SET =
      HoursAction._(1, _omitEnumNames ? '' : 'HOURS_SET');

  static const $core.List<HoursAction> values = <HoursAction>[
    HOURS_VIEW,
    HOURS_SET,
  ];

  static final $core.List<HoursAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static HoursAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const HoursAction._(super.value, super.name);
}

/// ---- enrolments (62) ----
class EnrolmentsAction extends $pb.ProtobufEnum {
  static const EnrolmentsAction ENROLMENTS_VIEW =
      EnrolmentsAction._(0, _omitEnumNames ? '' : 'ENROLMENTS_VIEW');
  static const EnrolmentsAction ENROLMENTS_JOIN =
      EnrolmentsAction._(1, _omitEnumNames ? '' : 'ENROLMENTS_JOIN');
  static const EnrolmentsAction ENROLMENTS_PAUSE =
      EnrolmentsAction._(2, _omitEnumNames ? '' : 'ENROLMENTS_PAUSE');
  static const EnrolmentsAction ENROLMENTS_RESUME =
      EnrolmentsAction._(3, _omitEnumNames ? '' : 'ENROLMENTS_RESUME');
  static const EnrolmentsAction ENROLMENTS_STOP =
      EnrolmentsAction._(4, _omitEnumNames ? '' : 'ENROLMENTS_STOP');
  static const EnrolmentsAction ENROLMENTS_MOVE =
      EnrolmentsAction._(5, _omitEnumNames ? '' : 'ENROLMENTS_MOVE');
  static const EnrolmentsAction ENROLMENTS_SHARE =
      EnrolmentsAction._(6, _omitEnumNames ? '' : 'ENROLMENTS_SHARE');

  static const $core.List<EnrolmentsAction> values = <EnrolmentsAction>[
    ENROLMENTS_VIEW,
    ENROLMENTS_JOIN,
    ENROLMENTS_PAUSE,
    ENROLMENTS_RESUME,
    ENROLMENTS_STOP,
    ENROLMENTS_MOVE,
    ENROLMENTS_SHARE,
  ];

  static final $core.List<EnrolmentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static EnrolmentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const EnrolmentsAction._(super.value, super.name);
}

/// ---- offers (63) ----
class OffersAction extends $pb.ProtobufEnum {
  static const OffersAction OFFERS_VIEW =
      OffersAction._(0, _omitEnumNames ? '' : 'OFFERS_VIEW');
  static const OffersAction OFFERS_ACCEPT =
      OffersAction._(1, _omitEnumNames ? '' : 'OFFERS_ACCEPT');
  static const OffersAction OFFERS_DECLINE =
      OffersAction._(2, _omitEnumNames ? '' : 'OFFERS_DECLINE');
  static const OffersAction OFFERS_MAKE =
      OffersAction._(3, _omitEnumNames ? '' : 'OFFERS_MAKE');

  static const $core.List<OffersAction> values = <OffersAction>[
    OFFERS_VIEW,
    OFFERS_ACCEPT,
    OFFERS_DECLINE,
    OFFERS_MAKE,
  ];

  static final $core.List<OffersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static OffersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const OffersAction._(super.value, super.name);
}

/// ---- meetings (64) ----
class MeetingsAction extends $pb.ProtobufEnum {
  static const MeetingsAction MEETINGS_VIEW =
      MeetingsAction._(0, _omitEnumNames ? '' : 'MEETINGS_VIEW');
  static const MeetingsAction MEETINGS_ABSENT =
      MeetingsAction._(1, _omitEnumNames ? '' : 'MEETINGS_ABSENT');
  static const MeetingsAction MEETINGS_ASK =
      MeetingsAction._(2, _omitEnumNames ? '' : 'MEETINGS_ASK');
  static const MeetingsAction MEETINGS_MOVE =
      MeetingsAction._(3, _omitEnumNames ? '' : 'MEETINGS_MOVE');
  static const MeetingsAction MEETINGS_CANCEL =
      MeetingsAction._(4, _omitEnumNames ? '' : 'MEETINGS_CANCEL');
  static const MeetingsAction MEETINGS_TOPIC =
      MeetingsAction._(5, _omitEnumNames ? '' : 'MEETINGS_TOPIC');

  static const $core.List<MeetingsAction> values = <MeetingsAction>[
    MEETINGS_VIEW,
    MEETINGS_ABSENT,
    MEETINGS_ASK,
    MEETINGS_MOVE,
    MEETINGS_CANCEL,
    MEETINGS_TOPIC,
  ];

  static final $core.List<MeetingsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static MeetingsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MeetingsAction._(super.value, super.name);
}

/// ---- presence (65) ----
class PresenceAction extends $pb.ProtobufEnum {
  static const PresenceAction PRESENCE_VIEW =
      PresenceAction._(0, _omitEnumNames ? '' : 'PRESENCE_VIEW');

  static const $core.List<PresenceAction> values = <PresenceAction>[
    PRESENCE_VIEW,
  ];

  static final $core.List<PresenceAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static PresenceAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PresenceAction._(super.value, super.name);
}

/// ---- prices (66) ----
class PricesAction extends $pb.ProtobufEnum {
  static const PricesAction PRICES_VIEW =
      PricesAction._(0, _omitEnumNames ? '' : 'PRICES_VIEW');
  static const PricesAction PRICES_SET =
      PricesAction._(1, _omitEnumNames ? '' : 'PRICES_SET');
  static const PricesAction PRICES_REMOVE =
      PricesAction._(2, _omitEnumNames ? '' : 'PRICES_REMOVE');

  static const $core.List<PricesAction> values = <PricesAction>[
    PRICES_VIEW,
    PRICES_SET,
    PRICES_REMOVE,
  ];

  static final $core.List<PricesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static PricesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PricesAction._(super.value, super.name);
}

/// ---- rates (67) ----
class RatesAction extends $pb.ProtobufEnum {
  static const RatesAction RATES_VIEW =
      RatesAction._(0, _omitEnumNames ? '' : 'RATES_VIEW');
  static const RatesAction RATES_SET =
      RatesAction._(1, _omitEnumNames ? '' : 'RATES_SET');
  static const RatesAction RATES_REMOVE =
      RatesAction._(2, _omitEnumNames ? '' : 'RATES_REMOVE');

  static const $core.List<RatesAction> values = <RatesAction>[
    RATES_VIEW,
    RATES_SET,
    RATES_REMOVE,
  ];

  static final $core.List<RatesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static RatesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RatesAction._(super.value, super.name);
}

/// ---- skills (68) ----
class SkillsAction extends $pb.ProtobufEnum {
  static const SkillsAction SKILLS_VIEW =
      SkillsAction._(0, _omitEnumNames ? '' : 'SKILLS_VIEW');
  static const SkillsAction SKILLS_ADD =
      SkillsAction._(1, _omitEnumNames ? '' : 'SKILLS_ADD');
  static const SkillsAction SKILLS_REMOVE =
      SkillsAction._(2, _omitEnumNames ? '' : 'SKILLS_REMOVE');

  static const $core.List<SkillsAction> values = <SkillsAction>[
    SKILLS_VIEW,
    SKILLS_ADD,
    SKILLS_REMOVE,
  ];

  static final $core.List<SkillsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static SkillsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SkillsAction._(super.value, super.name);
}

/// ---- payouts (69) ----
class PayoutsAction extends $pb.ProtobufEnum {
  static const PayoutsAction PAYOUTS_VIEW =
      PayoutsAction._(0, _omitEnumNames ? '' : 'PAYOUTS_VIEW');
  static const PayoutsAction PAYOUTS_PAY =
      PayoutsAction._(1, _omitEnumNames ? '' : 'PAYOUTS_PAY');
  static const PayoutsAction PAYOUTS_UNDO =
      PayoutsAction._(2, _omitEnumNames ? '' : 'PAYOUTS_UNDO');

  static const $core.List<PayoutsAction> values = <PayoutsAction>[
    PAYOUTS_VIEW,
    PAYOUTS_PAY,
    PAYOUTS_UNDO,
  ];

  static final $core.List<PayoutsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static PayoutsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PayoutsAction._(super.value, super.name);
}

/// ---- tasks (70) ----
class TasksAction extends $pb.ProtobufEnum {
  static const TasksAction TASKS_VIEW =
      TasksAction._(0, _omitEnumNames ? '' : 'TASKS_VIEW');
  static const TasksAction TASKS_ANSWER =
      TasksAction._(1, _omitEnumNames ? '' : 'TASKS_ANSWER');
  static const TasksAction TASKS_HAND =
      TasksAction._(2, _omitEnumNames ? '' : 'TASKS_HAND');
  static const TasksAction TASKS_MORE =
      TasksAction._(3, _omitEnumNames ? '' : 'TASKS_MORE');

  static const $core.List<TasksAction> values = <TasksAction>[
    TASKS_VIEW,
    TASKS_ANSWER,
    TASKS_HAND,
    TASKS_MORE,
  ];

  static final $core.List<TasksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static TasksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TasksAction._(super.value, super.name);
}

/// ---- limits (72) ----
class LimitsAction extends $pb.ProtobufEnum {
  static const LimitsAction LIMITS_VIEW =
      LimitsAction._(0, _omitEnumNames ? '' : 'LIMITS_VIEW');
  static const LimitsAction LIMITS_ADD =
      LimitsAction._(1, _omitEnumNames ? '' : 'LIMITS_ADD');
  static const LimitsAction LIMITS_EDIT =
      LimitsAction._(2, _omitEnumNames ? '' : 'LIMITS_EDIT');
  static const LimitsAction LIMITS_REMOVE =
      LimitsAction._(3, _omitEnumNames ? '' : 'LIMITS_REMOVE');

  static const $core.List<LimitsAction> values = <LimitsAction>[
    LIMITS_VIEW,
    LIMITS_ADD,
    LIMITS_EDIT,
    LIMITS_REMOVE,
  ];

  static final $core.List<LimitsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static LimitsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LimitsAction._(super.value, super.name);
}

/// ---- categories (73) ----
class CategoriesAction extends $pb.ProtobufEnum {
  static const CategoriesAction CATEGORIES_LIST =
      CategoriesAction._(0, _omitEnumNames ? '' : 'CATEGORIES_LIST');
  static const CategoriesAction CATEGORIES_ADD =
      CategoriesAction._(1, _omitEnumNames ? '' : 'CATEGORIES_ADD');
  static const CategoriesAction CATEGORIES_RENAME =
      CategoriesAction._(2, _omitEnumNames ? '' : 'CATEGORIES_RENAME');
  static const CategoriesAction CATEGORIES_REMOVE =
      CategoriesAction._(3, _omitEnumNames ? '' : 'CATEGORIES_REMOVE');

  static const $core.List<CategoriesAction> values = <CategoriesAction>[
    CATEGORIES_LIST,
    CATEGORIES_ADD,
    CATEGORIES_RENAME,
    CATEGORIES_REMOVE,
  ];

  static final $core.List<CategoriesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static CategoriesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CategoriesAction._(super.value, super.name);
}

/// ---- expenses (74) ----
class ExpensesAction extends $pb.ProtobufEnum {
  static const ExpensesAction EXPENSES_LIST =
      ExpensesAction._(0, _omitEnumNames ? '' : 'EXPENSES_LIST');
  static const ExpensesAction EXPENSES_VIEW =
      ExpensesAction._(1, _omitEnumNames ? '' : 'EXPENSES_VIEW');
  static const ExpensesAction EXPENSES_POST =
      ExpensesAction._(2, _omitEnumNames ? '' : 'EXPENSES_POST');
  static const ExpensesAction EXPENSES_REVERSE =
      ExpensesAction._(3, _omitEnumNames ? '' : 'EXPENSES_REVERSE');
  static const ExpensesAction EXPENSES_PHOTO =
      ExpensesAction._(4, _omitEnumNames ? '' : 'EXPENSES_PHOTO');

  static const $core.List<ExpensesAction> values = <ExpensesAction>[
    EXPENSES_LIST,
    EXPENSES_VIEW,
    EXPENSES_POST,
    EXPENSES_REVERSE,
    EXPENSES_PHOTO,
  ];

  static final $core.List<ExpensesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static ExpensesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExpensesAction._(super.value, super.name);
}

/// ---- purchases (75) ----
class PurchasesAction extends $pb.ProtobufEnum {
  static const PurchasesAction PURCHASES_LIST =
      PurchasesAction._(0, _omitEnumNames ? '' : 'PURCHASES_LIST');
  static const PurchasesAction PURCHASES_VIEW =
      PurchasesAction._(1, _omitEnumNames ? '' : 'PURCHASES_VIEW');
  static const PurchasesAction PURCHASES_CREATE =
      PurchasesAction._(2, _omitEnumNames ? '' : 'PURCHASES_CREATE');
  static const PurchasesAction PURCHASES_EDIT =
      PurchasesAction._(3, _omitEnumNames ? '' : 'PURCHASES_EDIT');
  static const PurchasesAction PURCHASES_SUBMIT =
      PurchasesAction._(4, _omitEnumNames ? '' : 'PURCHASES_SUBMIT');
  static const PurchasesAction PURCHASES_APPROVE =
      PurchasesAction._(5, _omitEnumNames ? '' : 'PURCHASES_APPROVE');
  static const PurchasesAction PURCHASES_REJECT =
      PurchasesAction._(6, _omitEnumNames ? '' : 'PURCHASES_REJECT');
  static const PurchasesAction PURCHASES_REVISE =
      PurchasesAction._(7, _omitEnumNames ? '' : 'PURCHASES_REVISE');
  static const PurchasesAction PURCHASES_RELEASE =
      PurchasesAction._(8, _omitEnumNames ? '' : 'PURCHASES_RELEASE');
  static const PurchasesAction PURCHASES_CLOSE =
      PurchasesAction._(9, _omitEnumNames ? '' : 'PURCHASES_CLOSE');
  static const PurchasesAction PURCHASES_DISCARD =
      PurchasesAction._(10, _omitEnumNames ? '' : 'PURCHASES_DISCARD');

  static const $core.List<PurchasesAction> values = <PurchasesAction>[
    PURCHASES_LIST,
    PURCHASES_VIEW,
    PURCHASES_CREATE,
    PURCHASES_EDIT,
    PURCHASES_SUBMIT,
    PURCHASES_APPROVE,
    PURCHASES_REJECT,
    PURCHASES_REVISE,
    PURCHASES_RELEASE,
    PURCHASES_CLOSE,
    PURCHASES_DISCARD,
  ];

  static final $core.List<PurchasesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 10);
  static PurchasesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PurchasesAction._(super.value, super.name);
}

/// ---- needs (76) ----
class NeedsAction extends $pb.ProtobufEnum {
  static const NeedsAction NEEDS_LIST =
      NeedsAction._(0, _omitEnumNames ? '' : 'NEEDS_LIST');
  static const NeedsAction NEEDS_ADD =
      NeedsAction._(1, _omitEnumNames ? '' : 'NEEDS_ADD');
  static const NeedsAction NEEDS_EDIT =
      NeedsAction._(2, _omitEnumNames ? '' : 'NEEDS_EDIT');
  static const NeedsAction NEEDS_REMOVE =
      NeedsAction._(3, _omitEnumNames ? '' : 'NEEDS_REMOVE');
  static const NeedsAction NEEDS_LINK =
      NeedsAction._(4, _omitEnumNames ? '' : 'NEEDS_LINK');

  static const $core.List<NeedsAction> values = <NeedsAction>[
    NEEDS_LIST,
    NEEDS_ADD,
    NEEDS_EDIT,
    NEEDS_REMOVE,
    NEEDS_LINK,
  ];

  static final $core.List<NeedsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static NeedsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NeedsAction._(super.value, super.name);
}

/// ---- deliveries (77) ----
class DeliveriesAction extends $pb.ProtobufEnum {
  static const DeliveriesAction DELIVERIES_LIST =
      DeliveriesAction._(0, _omitEnumNames ? '' : 'DELIVERIES_LIST');
  static const DeliveriesAction DELIVERIES_RECEIVE =
      DeliveriesAction._(1, _omitEnumNames ? '' : 'DELIVERIES_RECEIVE');

  static const $core.List<DeliveriesAction> values = <DeliveriesAction>[
    DELIVERIES_LIST,
    DELIVERIES_RECEIVE,
  ];

  static final $core.List<DeliveriesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static DeliveriesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeliveriesAction._(super.value, super.name);
}

/// ---- pay (78) ----
class PayAction extends $pb.ProtobufEnum {
  static const PayAction PAY_LIST =
      PayAction._(0, _omitEnumNames ? '' : 'PAY_LIST');
  static const PayAction PAY_VIEW =
      PayAction._(1, _omitEnumNames ? '' : 'PAY_VIEW');
  static const PayAction PAY_SET =
      PayAction._(2, _omitEnumNames ? '' : 'PAY_SET');
  static const PayAction PAY_SAVE =
      PayAction._(3, _omitEnumNames ? '' : 'PAY_SAVE');
  static const PayAction PAY_MANY =
      PayAction._(4, _omitEnumNames ? '' : 'PAY_MANY');

  static const $core.List<PayAction> values = <PayAction>[
    PAY_LIST,
    PAY_VIEW,
    PAY_SET,
    PAY_SAVE,
    PAY_MANY,
  ];

  static final $core.List<PayAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static PayAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PayAction._(super.value, super.name);
}

/// ---- adjusts (79) ----
class AdjustsAction extends $pb.ProtobufEnum {
  static const AdjustsAction ADJUSTS_LIST =
      AdjustsAction._(0, _omitEnumNames ? '' : 'ADJUSTS_LIST');
  static const AdjustsAction ADJUSTS_ADD =
      AdjustsAction._(1, _omitEnumNames ? '' : 'ADJUSTS_ADD');
  static const AdjustsAction ADJUSTS_REMOVE =
      AdjustsAction._(2, _omitEnumNames ? '' : 'ADJUSTS_REMOVE');

  static const $core.List<AdjustsAction> values = <AdjustsAction>[
    ADJUSTS_LIST,
    ADJUSTS_ADD,
    ADJUSTS_REMOVE,
  ];

  static final $core.List<AdjustsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static AdjustsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AdjustsAction._(super.value, super.name);
}

/// ---- runs (80) ----
class RunsAction extends $pb.ProtobufEnum {
  static const RunsAction RUNS_LIST =
      RunsAction._(0, _omitEnumNames ? '' : 'RUNS_LIST');
  static const RunsAction RUNS_VIEW =
      RunsAction._(1, _omitEnumNames ? '' : 'RUNS_VIEW');
  static const RunsAction RUNS_PAID =
      RunsAction._(2, _omitEnumNames ? '' : 'RUNS_PAID');
  static const RunsAction RUNS_CREATE =
      RunsAction._(3, _omitEnumNames ? '' : 'RUNS_CREATE');
  static const RunsAction RUNS_REFRESH =
      RunsAction._(4, _omitEnumNames ? '' : 'RUNS_REFRESH');
  static const RunsAction RUNS_APPROVE =
      RunsAction._(5, _omitEnumNames ? '' : 'RUNS_APPROVE');
  static const RunsAction RUNS_PAY =
      RunsAction._(6, _omitEnumNames ? '' : 'RUNS_PAY');
  static const RunsAction RUNS_REPAY =
      RunsAction._(7, _omitEnumNames ? '' : 'RUNS_REPAY');
  static const RunsAction RUNS_DISCARD =
      RunsAction._(8, _omitEnumNames ? '' : 'RUNS_DISCARD');
  static const RunsAction RUNS_RECOVER =
      RunsAction._(9, _omitEnumNames ? '' : 'RUNS_RECOVER');

  static const $core.List<RunsAction> values = <RunsAction>[
    RUNS_LIST,
    RUNS_VIEW,
    RUNS_PAID,
    RUNS_CREATE,
    RUNS_REFRESH,
    RUNS_APPROVE,
    RUNS_PAY,
    RUNS_REPAY,
    RUNS_DISCARD,
    RUNS_RECOVER,
  ];

  static final $core.List<RunsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static RunsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RunsAction._(super.value, super.name);
}

/// ---- payslips (81) ----
class PayslipsAction extends $pb.ProtobufEnum {
  static const PayslipsAction PAYSLIPS_LIST =
      PayslipsAction._(0, _omitEnumNames ? '' : 'PAYSLIPS_LIST');
  static const PayslipsAction PAYSLIPS_VIEW =
      PayslipsAction._(1, _omitEnumNames ? '' : 'PAYSLIPS_VIEW');
  static const PayslipsAction PAYSLIPS_MINE =
      PayslipsAction._(2, _omitEnumNames ? '' : 'PAYSLIPS_MINE');
  static const PayslipsAction PAYSLIPS_PRINT =
      PayslipsAction._(3, _omitEnumNames ? '' : 'PAYSLIPS_PRINT');

  static const $core.List<PayslipsAction> values = <PayslipsAction>[
    PAYSLIPS_LIST,
    PAYSLIPS_VIEW,
    PAYSLIPS_MINE,
    PAYSLIPS_PRINT,
  ];

  static final $core.List<PayslipsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static PayslipsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PayslipsAction._(super.value, super.name);
}

/// ---- closings (82) ----
class ClosingsAction extends $pb.ProtobufEnum {
  static const ClosingsAction CLOSINGS_LIST =
      ClosingsAction._(0, _omitEnumNames ? '' : 'CLOSINGS_LIST');
  static const ClosingsAction CLOSINGS_CLOSE =
      ClosingsAction._(1, _omitEnumNames ? '' : 'CLOSINGS_CLOSE');
  static const ClosingsAction CLOSINGS_REOPEN =
      ClosingsAction._(2, _omitEnumNames ? '' : 'CLOSINGS_REOPEN');

  static const $core.List<ClosingsAction> values = <ClosingsAction>[
    CLOSINGS_LIST,
    CLOSINGS_CLOSE,
    CLOSINGS_REOPEN,
  ];

  static final $core.List<ClosingsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static ClosingsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ClosingsAction._(super.value, super.name);
}

/// ---- tallies (83) ----
class TalliesAction extends $pb.ProtobufEnum {
  static const TalliesAction TALLIES_VIEW =
      TalliesAction._(0, _omitEnumNames ? '' : 'TALLIES_VIEW');

  static const $core.List<TalliesAction> values = <TalliesAction>[
    TALLIES_VIEW,
  ];

  static final $core.List<TalliesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static TalliesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TalliesAction._(super.value, super.name);
}

/// ---- advances (84) ----
class AdvancesAction extends $pb.ProtobufEnum {
  static const AdvancesAction ADVANCES_LIST =
      AdvancesAction._(0, _omitEnumNames ? '' : 'ADVANCES_LIST');
  static const AdvancesAction ADVANCES_REQUEST =
      AdvancesAction._(1, _omitEnumNames ? '' : 'ADVANCES_REQUEST');
  static const AdvancesAction ADVANCES_WITHDRAW =
      AdvancesAction._(2, _omitEnumNames ? '' : 'ADVANCES_WITHDRAW');
  static const AdvancesAction ADVANCES_APPROVE =
      AdvancesAction._(3, _omitEnumNames ? '' : 'ADVANCES_APPROVE');
  static const AdvancesAction ADVANCES_REFUSE =
      AdvancesAction._(4, _omitEnumNames ? '' : 'ADVANCES_REFUSE');
  static const AdvancesAction ADVANCES_PAY =
      AdvancesAction._(5, _omitEnumNames ? '' : 'ADVANCES_PAY');

  static const $core.List<AdvancesAction> values = <AdvancesAction>[
    ADVANCES_LIST,
    ADVANCES_REQUEST,
    ADVANCES_WITHDRAW,
    ADVANCES_APPROVE,
    ADVANCES_REFUSE,
    ADVANCES_PAY,
  ];

  static final $core.List<AdvancesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static AdvancesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AdvancesAction._(super.value, super.name);
}

/// ---- recoveries (85) ----
class RecoveriesAction extends $pb.ProtobufEnum {
  static const RecoveriesAction RECOVERIES_LIST =
      RecoveriesAction._(0, _omitEnumNames ? '' : 'RECOVERIES_LIST');

  static const $core.List<RecoveriesAction> values = <RecoveriesAction>[
    RECOVERIES_LIST,
  ];

  static final $core.List<RecoveriesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static RecoveriesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RecoveriesAction._(super.value, super.name);
}

/// ---- charges (86) ----
class ChargesAction extends $pb.ProtobufEnum {
  static const ChargesAction CHARGES_LIST =
      ChargesAction._(0, _omitEnumNames ? '' : 'CHARGES_LIST');
  static const ChargesAction CHARGES_ADD =
      ChargesAction._(1, _omitEnumNames ? '' : 'CHARGES_ADD');
  static const ChargesAction CHARGES_REMOVE =
      ChargesAction._(2, _omitEnumNames ? '' : 'CHARGES_REMOVE');

  static const $core.List<ChargesAction> values = <ChargesAction>[
    CHARGES_LIST,
    CHARGES_ADD,
    CHARGES_REMOVE,
  ];

  static final $core.List<ChargesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static ChargesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ChargesAction._(super.value, super.name);
}

/// ---- payrules (87) ----
class PayrulesAction extends $pb.ProtobufEnum {
  static const PayrulesAction PAYRULES_VIEW =
      PayrulesAction._(0, _omitEnumNames ? '' : 'PAYRULES_VIEW');
  static const PayrulesAction PAYRULES_SET =
      PayrulesAction._(1, _omitEnumNames ? '' : 'PAYRULES_SET');

  static const $core.List<PayrulesAction> values = <PayrulesAction>[
    PAYRULES_VIEW,
    PAYRULES_SET,
  ];

  static final $core.List<PayrulesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static PayrulesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PayrulesAction._(super.value, super.name);
}

/// ---- own_questions (90) ----
class OwnQuestionsAction extends $pb.ProtobufEnum {
  static const OwnQuestionsAction OWN_QUESTIONS_LIST =
      OwnQuestionsAction._(0, _omitEnumNames ? '' : 'OWN_QUESTIONS_LIST');
  static const OwnQuestionsAction OWN_QUESTIONS_VIEW =
      OwnQuestionsAction._(1, _omitEnumNames ? '' : 'OWN_QUESTIONS_VIEW');
  static const OwnQuestionsAction OWN_QUESTIONS_ADD =
      OwnQuestionsAction._(2, _omitEnumNames ? '' : 'OWN_QUESTIONS_ADD');
  static const OwnQuestionsAction OWN_QUESTIONS_EDIT =
      OwnQuestionsAction._(3, _omitEnumNames ? '' : 'OWN_QUESTIONS_EDIT');
  static const OwnQuestionsAction OWN_QUESTIONS_ARCHIVE =
      OwnQuestionsAction._(4, _omitEnumNames ? '' : 'OWN_QUESTIONS_ARCHIVE');
  static const OwnQuestionsAction OWN_QUESTIONS_RESTORE =
      OwnQuestionsAction._(5, _omitEnumNames ? '' : 'OWN_QUESTIONS_RESTORE');
  static const OwnQuestionsAction OWN_QUESTIONS_DELETE =
      OwnQuestionsAction._(6, _omitEnumNames ? '' : 'OWN_QUESTIONS_DELETE');
  static const OwnQuestionsAction OWN_QUESTIONS_USE =
      OwnQuestionsAction._(7, _omitEnumNames ? '' : 'OWN_QUESTIONS_USE');

  static const $core.List<OwnQuestionsAction> values = <OwnQuestionsAction>[
    OWN_QUESTIONS_LIST,
    OWN_QUESTIONS_VIEW,
    OWN_QUESTIONS_ADD,
    OWN_QUESTIONS_EDIT,
    OWN_QUESTIONS_ARCHIVE,
    OWN_QUESTIONS_RESTORE,
    OWN_QUESTIONS_DELETE,
    OWN_QUESTIONS_USE,
  ];

  static final $core.List<OwnQuestionsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static OwnQuestionsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const OwnQuestionsAction._(super.value, super.name);
}

/// ---- comments (92) ----
class CommentsAction extends $pb.ProtobufEnum {
  static const CommentsAction COMMENTS_LIST =
      CommentsAction._(0, _omitEnumNames ? '' : 'COMMENTS_LIST');
  static const CommentsAction COMMENTS_VIEW =
      CommentsAction._(1, _omitEnumNames ? '' : 'COMMENTS_VIEW');
  static const CommentsAction COMMENTS_SEND =
      CommentsAction._(2, _omitEnumNames ? '' : 'COMMENTS_SEND');

  static const $core.List<CommentsAction> values = <CommentsAction>[
    COMMENTS_LIST,
    COMMENTS_VIEW,
    COMMENTS_SEND,
  ];

  static final $core.List<CommentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static CommentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CommentsAction._(super.value, super.name);
}

/// ---- question_fixes (93) ----
class QuestionFixesAction extends $pb.ProtobufEnum {
  static const QuestionFixesAction QUESTION_FIXES_LIST =
      QuestionFixesAction._(0, _omitEnumNames ? '' : 'QUESTION_FIXES_LIST');
  static const QuestionFixesAction QUESTION_FIXES_VIEW =
      QuestionFixesAction._(1, _omitEnumNames ? '' : 'QUESTION_FIXES_VIEW');
  static const QuestionFixesAction QUESTION_FIXES_CORRECT =
      QuestionFixesAction._(2, _omitEnumNames ? '' : 'QUESTION_FIXES_CORRECT');
  static const QuestionFixesAction QUESTION_FIXES_RESTORE =
      QuestionFixesAction._(3, _omitEnumNames ? '' : 'QUESTION_FIXES_RESTORE');
  static const QuestionFixesAction QUESTION_FIXES_USE_EDUXAL =
      QuestionFixesAction._(
          4, _omitEnumNames ? '' : 'QUESTION_FIXES_USE_EDUXAL');
  static const QuestionFixesAction QUESTION_FIXES_KEEP_OWN =
      QuestionFixesAction._(5, _omitEnumNames ? '' : 'QUESTION_FIXES_KEEP_OWN');

  static const $core.List<QuestionFixesAction> values = <QuestionFixesAction>[
    QUESTION_FIXES_LIST,
    QUESTION_FIXES_VIEW,
    QUESTION_FIXES_CORRECT,
    QUESTION_FIXES_RESTORE,
    QUESTION_FIXES_USE_EDUXAL,
    QUESTION_FIXES_KEEP_OWN,
  ];

  static final $core.List<QuestionFixesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static QuestionFixesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const QuestionFixesAction._(super.value, super.name);
}

/// ---- question_versions (94) ----
class QuestionVersionsAction extends $pb.ProtobufEnum {
  static const QuestionVersionsAction QUESTION_VERSIONS_LIST =
      QuestionVersionsAction._(
          0, _omitEnumNames ? '' : 'QUESTION_VERSIONS_LIST');

  static const $core.List<QuestionVersionsAction> values =
      <QuestionVersionsAction>[
    QUESTION_VERSIONS_LIST,
  ];

  static final $core.List<QuestionVersionsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static QuestionVersionsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const QuestionVersionsAction._(super.value, super.name);
}

/// ---- question_news (95) ----
class QuestionNewsAction extends $pb.ProtobufEnum {
  static const QuestionNewsAction QUESTION_NEWS_LIST =
      QuestionNewsAction._(0, _omitEnumNames ? '' : 'QUESTION_NEWS_LIST');
  static const QuestionNewsAction QUESTION_NEWS_VIEW =
      QuestionNewsAction._(1, _omitEnumNames ? '' : 'QUESTION_NEWS_VIEW');
  static const QuestionNewsAction QUESTION_NEWS_CHOOSE =
      QuestionNewsAction._(2, _omitEnumNames ? '' : 'QUESTION_NEWS_CHOOSE');

  static const $core.List<QuestionNewsAction> values = <QuestionNewsAction>[
    QUESTION_NEWS_LIST,
    QUESTION_NEWS_VIEW,
    QUESTION_NEWS_CHOOSE,
  ];

  static final $core.List<QuestionNewsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static QuestionNewsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const QuestionNewsAction._(super.value, super.name);
}

/// ---- stores (110) ----
class StoresAction extends $pb.ProtobufEnum {
  static const StoresAction STORES_LIST =
      StoresAction._(0, _omitEnumNames ? '' : 'STORES_LIST');
  static const StoresAction STORES_ADD =
      StoresAction._(1, _omitEnumNames ? '' : 'STORES_ADD');
  static const StoresAction STORES_RENAME =
      StoresAction._(2, _omitEnumNames ? '' : 'STORES_RENAME');

  static const $core.List<StoresAction> values = <StoresAction>[
    STORES_LIST,
    STORES_ADD,
    STORES_RENAME,
  ];

  static final $core.List<StoresAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static StoresAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StoresAction._(super.value, super.name);
}

/// ---- stock (111) ----
class StockAction extends $pb.ProtobufEnum {
  static const StockAction STOCK_LIST =
      StockAction._(0, _omitEnumNames ? '' : 'STOCK_LIST');
  static const StockAction STOCK_ADD =
      StockAction._(1, _omitEnumNames ? '' : 'STOCK_ADD');
  static const StockAction STOCK_ARCHIVE =
      StockAction._(2, _omitEnumNames ? '' : 'STOCK_ARCHIVE');
  static const StockAction STOCK_EDIT =
      StockAction._(3, _omitEnumNames ? '' : 'STOCK_EDIT');

  static const $core.List<StockAction> values = <StockAction>[
    STOCK_LIST,
    STOCK_ADD,
    STOCK_ARCHIVE,
    STOCK_EDIT,
  ];

  static final $core.List<StockAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static StockAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StockAction._(super.value, super.name);
}

/// ---- batches (112) ----
class BatchesAction extends $pb.ProtobufEnum {
  static const BatchesAction BATCHES_LIST =
      BatchesAction._(0, _omitEnumNames ? '' : 'BATCHES_LIST');

  static const $core.List<BatchesAction> values = <BatchesAction>[
    BATCHES_LIST,
  ];

  static final $core.List<BatchesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static BatchesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BatchesAction._(super.value, super.name);
}

/// ---- movements (113) ----
class MovementsAction extends $pb.ProtobufEnum {
  static const MovementsAction MOVEMENTS_LIST =
      MovementsAction._(0, _omitEnumNames ? '' : 'MOVEMENTS_LIST');
  static const MovementsAction MOVEMENTS_RECEIVE =
      MovementsAction._(1, _omitEnumNames ? '' : 'MOVEMENTS_RECEIVE');
  static const MovementsAction MOVEMENTS_OUT =
      MovementsAction._(2, _omitEnumNames ? '' : 'MOVEMENTS_OUT');
  static const MovementsAction MOVEMENTS_BACK =
      MovementsAction._(3, _omitEnumNames ? '' : 'MOVEMENTS_BACK');
  static const MovementsAction MOVEMENTS_MOVE =
      MovementsAction._(4, _omitEnumNames ? '' : 'MOVEMENTS_MOVE');
  static const MovementsAction MOVEMENTS_FIX =
      MovementsAction._(5, _omitEnumNames ? '' : 'MOVEMENTS_FIX');

  static const $core.List<MovementsAction> values = <MovementsAction>[
    MOVEMENTS_LIST,
    MOVEMENTS_RECEIVE,
    MOVEMENTS_OUT,
    MOVEMENTS_BACK,
    MOVEMENTS_MOVE,
    MOVEMENTS_FIX,
  ];

  static final $core.List<MovementsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static MovementsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MovementsAction._(super.value, super.name);
}

/// ---- counts (114) ----
class CountsAction extends $pb.ProtobufEnum {
  static const CountsAction COUNTS_LIST =
      CountsAction._(0, _omitEnumNames ? '' : 'COUNTS_LIST');
  static const CountsAction COUNTS_COUNT =
      CountsAction._(1, _omitEnumNames ? '' : 'COUNTS_COUNT');

  static const $core.List<CountsAction> values = <CountsAction>[
    COUNTS_LIST,
    COUNTS_COUNT,
  ];

  static final $core.List<CountsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static CountsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CountsAction._(super.value, super.name);
}

/// ---- assets (115) ----
class AssetsAction extends $pb.ProtobufEnum {
  static const AssetsAction ASSETS_LIST =
      AssetsAction._(0, _omitEnumNames ? '' : 'ASSETS_LIST');
  static const AssetsAction ASSETS_ADD =
      AssetsAction._(1, _omitEnumNames ? '' : 'ASSETS_ADD');
  static const AssetsAction ASSETS_EDIT =
      AssetsAction._(2, _omitEnumNames ? '' : 'ASSETS_EDIT');
  static const AssetsAction ASSETS_STATUS =
      AssetsAction._(3, _omitEnumNames ? '' : 'ASSETS_STATUS');
  static const AssetsAction ASSETS_MANY =
      AssetsAction._(4, _omitEnumNames ? '' : 'ASSETS_MANY');

  static const $core.List<AssetsAction> values = <AssetsAction>[
    ASSETS_LIST,
    ASSETS_ADD,
    ASSETS_EDIT,
    ASSETS_STATUS,
    ASSETS_MANY,
  ];

  static final $core.List<AssetsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static AssetsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AssetsAction._(super.value, super.name);
}

/// ---- services (116) ----
class ServicesAction extends $pb.ProtobufEnum {
  static const ServicesAction SERVICES_LIST =
      ServicesAction._(0, _omitEnumNames ? '' : 'SERVICES_LIST');
  static const ServicesAction SERVICES_LOG =
      ServicesAction._(1, _omitEnumNames ? '' : 'SERVICES_LOG');

  static const $core.List<ServicesAction> values = <ServicesAction>[
    SERVICES_LIST,
    SERVICES_LOG,
  ];

  static final $core.List<ServicesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ServicesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ServicesAction._(super.value, super.name);
}

/// ---- books (117) ----
class BooksAction extends $pb.ProtobufEnum {
  static const BooksAction BOOKS_LIST =
      BooksAction._(0, _omitEnumNames ? '' : 'BOOKS_LIST');
  static const BooksAction BOOKS_ADD =
      BooksAction._(1, _omitEnumNames ? '' : 'BOOKS_ADD');
  static const BooksAction BOOKS_EDIT =
      BooksAction._(2, _omitEnumNames ? '' : 'BOOKS_EDIT');

  static const $core.List<BooksAction> values = <BooksAction>[
    BOOKS_LIST,
    BOOKS_ADD,
    BOOKS_EDIT,
  ];

  static final $core.List<BooksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static BooksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BooksAction._(super.value, super.name);
}

/// ---- copies (118) ----
class CopiesAction extends $pb.ProtobufEnum {
  static const CopiesAction COPIES_LIST =
      CopiesAction._(0, _omitEnumNames ? '' : 'COPIES_LIST');
  static const CopiesAction COPIES_ADD =
      CopiesAction._(1, _omitEnumNames ? '' : 'COPIES_ADD');
  static const CopiesAction COPIES_SHELVE =
      CopiesAction._(2, _omitEnumNames ? '' : 'COPIES_SHELVE');
  static const CopiesAction COPIES_MEND =
      CopiesAction._(3, _omitEnumNames ? '' : 'COPIES_MEND');
  static const CopiesAction COPIES_MAKE =
      CopiesAction._(4, _omitEnumNames ? '' : 'COPIES_MAKE');
  static const CopiesAction COPIES_WITHDRAW =
      CopiesAction._(5, _omitEnumNames ? '' : 'COPIES_WITHDRAW');

  static const $core.List<CopiesAction> values = <CopiesAction>[
    COPIES_LIST,
    COPIES_ADD,
    COPIES_SHELVE,
    COPIES_MEND,
    COPIES_MAKE,
    COPIES_WITHDRAW,
  ];

  static final $core.List<CopiesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static CopiesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CopiesAction._(super.value, super.name);
}

/// ---- loans (119) ----
class LoansAction extends $pb.ProtobufEnum {
  static const LoansAction LOANS_LIST =
      LoansAction._(0, _omitEnumNames ? '' : 'LOANS_LIST');
  static const LoansAction LOANS_LEND =
      LoansAction._(1, _omitEnumNames ? '' : 'LOANS_LEND');
  static const LoansAction LOANS_RENEW =
      LoansAction._(2, _omitEnumNames ? '' : 'LOANS_RENEW');
  static const LoansAction LOANS_RETURN =
      LoansAction._(3, _omitEnumNames ? '' : 'LOANS_RETURN');
  static const LoansAction LOANS_LOSE =
      LoansAction._(4, _omitEnumNames ? '' : 'LOANS_LOSE');
  static const LoansAction LOANS_DAMAGE =
      LoansAction._(5, _omitEnumNames ? '' : 'LOANS_DAMAGE');

  static const $core.List<LoansAction> values = <LoansAction>[
    LOANS_LIST,
    LOANS_LEND,
    LOANS_RENEW,
    LOANS_RETURN,
    LOANS_LOSE,
    LOANS_DAMAGE,
  ];

  static final $core.List<LoansAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static LoansAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LoansAction._(super.value, super.name);
}

/// ---- houses (120) ----
class HousesAction extends $pb.ProtobufEnum {
  static const HousesAction HOUSES_LIST =
      HousesAction._(0, _omitEnumNames ? '' : 'HOUSES_LIST');
  static const HousesAction HOUSES_ADD =
      HousesAction._(1, _omitEnumNames ? '' : 'HOUSES_ADD');
  static const HousesAction HOUSES_EDIT =
      HousesAction._(2, _omitEnumNames ? '' : 'HOUSES_EDIT');

  static const $core.List<HousesAction> values = <HousesAction>[
    HOUSES_LIST,
    HOUSES_ADD,
    HOUSES_EDIT,
  ];

  static final $core.List<HousesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static HousesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const HousesAction._(super.value, super.name);
}

/// ---- housestaff (121) ----
class HousestaffAction extends $pb.ProtobufEnum {
  static const HousestaffAction HOUSESTAFF_LIST =
      HousestaffAction._(0, _omitEnumNames ? '' : 'HOUSESTAFF_LIST');
  static const HousestaffAction HOUSESTAFF_ASSIGN =
      HousestaffAction._(1, _omitEnumNames ? '' : 'HOUSESTAFF_ASSIGN');
  static const HousestaffAction HOUSESTAFF_REMOVE =
      HousestaffAction._(2, _omitEnumNames ? '' : 'HOUSESTAFF_REMOVE');

  static const $core.List<HousestaffAction> values = <HousestaffAction>[
    HOUSESTAFF_LIST,
    HOUSESTAFF_ASSIGN,
    HOUSESTAFF_REMOVE,
  ];

  static final $core.List<HousestaffAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static HousestaffAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const HousestaffAction._(super.value, super.name);
}

/// ---- cubes (122) ----
class CubesAction extends $pb.ProtobufEnum {
  static const CubesAction CUBES_LIST =
      CubesAction._(0, _omitEnumNames ? '' : 'CUBES_LIST');
  static const CubesAction CUBES_ADD =
      CubesAction._(1, _omitEnumNames ? '' : 'CUBES_ADD');
  static const CubesAction CUBES_EDIT =
      CubesAction._(2, _omitEnumNames ? '' : 'CUBES_EDIT');

  static const $core.List<CubesAction> values = <CubesAction>[
    CUBES_LIST,
    CUBES_ADD,
    CUBES_EDIT,
  ];

  static final $core.List<CubesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static CubesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CubesAction._(super.value, super.name);
}

/// ---- beds (123) ----
class BedsAction extends $pb.ProtobufEnum {
  static const BedsAction BEDS_LIST =
      BedsAction._(0, _omitEnumNames ? '' : 'BEDS_LIST');
  static const BedsAction BEDS_PLACE =
      BedsAction._(1, _omitEnumNames ? '' : 'BEDS_PLACE');
  static const BedsAction BEDS_MOVE =
      BedsAction._(2, _omitEnumNames ? '' : 'BEDS_MOVE');
  static const BedsAction BEDS_END =
      BedsAction._(3, _omitEnumNames ? '' : 'BEDS_END');
  static const BedsAction BEDS_FILL =
      BedsAction._(4, _omitEnumNames ? '' : 'BEDS_FILL');

  static const $core.List<BedsAction> values = <BedsAction>[
    BEDS_LIST,
    BEDS_PLACE,
    BEDS_MOVE,
    BEDS_END,
    BEDS_FILL,
  ];

  static final $core.List<BedsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static BedsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BedsAction._(super.value, super.name);
}

/// ---- rolls (124) ----
class RollsAction extends $pb.ProtobufEnum {
  static const RollsAction ROLLS_LIST =
      RollsAction._(0, _omitEnumNames ? '' : 'ROLLS_LIST');
  static const RollsAction ROLLS_MARK =
      RollsAction._(1, _omitEnumNames ? '' : 'ROLLS_MARK');

  static const $core.List<RollsAction> values = <RollsAction>[
    ROLLS_LIST,
    ROLLS_MARK,
  ];

  static final $core.List<RollsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static RollsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RollsAction._(super.value, super.name);
}

/// ---- leaves (125) ----
class LeavesAction extends $pb.ProtobufEnum {
  static const LeavesAction LEAVES_LIST =
      LeavesAction._(0, _omitEnumNames ? '' : 'LEAVES_LIST');
  static const LeavesAction LEAVES_OUT =
      LeavesAction._(1, _omitEnumNames ? '' : 'LEAVES_OUT');
  static const LeavesAction LEAVES_BACK =
      LeavesAction._(2, _omitEnumNames ? '' : 'LEAVES_BACK');

  static const $core.List<LeavesAction> values = <LeavesAction>[
    LEAVES_LIST,
    LEAVES_OUT,
    LEAVES_BACK,
  ];

  static final $core.List<LeavesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static LeavesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LeavesAction._(super.value, super.name);
}

/// ---- menus (126) ----
class MenusAction extends $pb.ProtobufEnum {
  static const MenusAction MENUS_LIST =
      MenusAction._(0, _omitEnumNames ? '' : 'MENUS_LIST');
  static const MenusAction MENUS_SET =
      MenusAction._(1, _omitEnumNames ? '' : 'MENUS_SET');
  static const MenusAction MENUS_CLEAR =
      MenusAction._(2, _omitEnumNames ? '' : 'MENUS_CLEAR');

  static const $core.List<MenusAction> values = <MenusAction>[
    MENUS_LIST,
    MENUS_SET,
    MENUS_CLEAR,
  ];

  static final $core.List<MenusAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static MenusAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MenusAction._(super.value, super.name);
}

/// ---- meals (127) ----
class MealsAction extends $pb.ProtobufEnum {
  static const MealsAction MEALS_LIST =
      MealsAction._(0, _omitEnumNames ? '' : 'MEALS_LIST');
  static const MealsAction MEALS_SERVE =
      MealsAction._(1, _omitEnumNames ? '' : 'MEALS_SERVE');

  static const $core.List<MealsAction> values = <MealsAction>[
    MEALS_LIST,
    MEALS_SERVE,
  ];

  static final $core.List<MealsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static MealsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MealsAction._(super.value, super.name);
}

/// ---- labs (128) ----
class LabsAction extends $pb.ProtobufEnum {
  static const LabsAction LABS_LIST =
      LabsAction._(0, _omitEnumNames ? '' : 'LABS_LIST');
  static const LabsAction LABS_ADD =
      LabsAction._(1, _omitEnumNames ? '' : 'LABS_ADD');
  static const LabsAction LABS_EDIT =
      LabsAction._(2, _omitEnumNames ? '' : 'LABS_EDIT');

  static const $core.List<LabsAction> values = <LabsAction>[
    LABS_LIST,
    LABS_ADD,
    LABS_EDIT,
  ];

  static final $core.List<LabsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static LabsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LabsAction._(super.value, super.name);
}

/// ---- bookings (129) ----
class BookingsAction extends $pb.ProtobufEnum {
  static const BookingsAction BOOKINGS_LIST =
      BookingsAction._(0, _omitEnumNames ? '' : 'BOOKINGS_LIST');
  static const BookingsAction BOOKINGS_BOOK =
      BookingsAction._(1, _omitEnumNames ? '' : 'BOOKINGS_BOOK');
  static const BookingsAction BOOKINGS_CANCEL =
      BookingsAction._(2, _omitEnumNames ? '' : 'BOOKINGS_CANCEL');
  static const BookingsAction BOOKINGS_FINISH =
      BookingsAction._(3, _omitEnumNames ? '' : 'BOOKINGS_FINISH');

  static const $core.List<BookingsAction> values = <BookingsAction>[
    BOOKINGS_LIST,
    BOOKINGS_BOOK,
    BOOKINGS_CANCEL,
    BOOKINGS_FINISH,
  ];

  static final $core.List<BookingsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static BookingsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BookingsAction._(super.value, super.name);
}

/// ---- keeping (130) ----
class KeepingAction extends $pb.ProtobufEnum {
  static const KeepingAction KEEPING_VIEW =
      KeepingAction._(0, _omitEnumNames ? '' : 'KEEPING_VIEW');
  static const KeepingAction KEEPING_BOARDING =
      KeepingAction._(1, _omitEnumNames ? '' : 'KEEPING_BOARDING');
  static const KeepingAction KEEPING_LIBRARY =
      KeepingAction._(2, _omitEnumNames ? '' : 'KEEPING_LIBRARY');

  static const $core.List<KeepingAction> values = <KeepingAction>[
    KEEPING_VIEW,
    KEEPING_BOARDING,
    KEEPING_LIBRARY,
  ];

  static final $core.List<KeepingAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static KeepingAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const KeepingAction._(super.value, super.name);
}

/// ---- doses (135) ----
class DosesAction extends $pb.ProtobufEnum {
  static const DosesAction DOSES_VIEW =
      DosesAction._(0, _omitEnumNames ? '' : 'DOSES_VIEW');
  static const DosesAction DOSES_GIVE =
      DosesAction._(1, _omitEnumNames ? '' : 'DOSES_GIVE');
  static const DosesAction DOSES_REPORT =
      DosesAction._(2, _omitEnumNames ? '' : 'DOSES_REPORT');

  static const $core.List<DosesAction> values = <DosesAction>[
    DOSES_VIEW,
    DOSES_GIVE,
    DOSES_REPORT,
  ];

  static final $core.List<DosesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static DosesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DosesAction._(super.value, super.name);
}

/// ---- restocks (136) ----
class RestocksAction extends $pb.ProtobufEnum {
  static const RestocksAction RESTOCKS_VIEW =
      RestocksAction._(0, _omitEnumNames ? '' : 'RESTOCKS_VIEW');
  static const RestocksAction RESTOCKS_ASK =
      RestocksAction._(1, _omitEnumNames ? '' : 'RESTOCKS_ASK');

  static const $core.List<RestocksAction> values = <RestocksAction>[
    RESTOCKS_VIEW,
    RESTOCKS_ASK,
  ];

  static final $core.List<RestocksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static RestocksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RestocksAction._(super.value, super.name);
}

/// ---- cases (137) ----
class CasesAction extends $pb.ProtobufEnum {
  static const CasesAction CASES_LIST =
      CasesAction._(0, _omitEnumNames ? '' : 'CASES_LIST');
  static const CasesAction CASES_VIEW =
      CasesAction._(1, _omitEnumNames ? '' : 'CASES_VIEW');
  static const CasesAction CASES_MINE =
      CasesAction._(2, _omitEnumNames ? '' : 'CASES_MINE');
  static const CasesAction CASES_OPEN =
      CasesAction._(3, _omitEnumNames ? '' : 'CASES_OPEN');
  static const CasesAction CASES_ADD =
      CasesAction._(4, _omitEnumNames ? '' : 'CASES_ADD');
  static const CasesAction CASES_EDIT =
      CasesAction._(5, _omitEnumNames ? '' : 'CASES_EDIT');
  static const CasesAction CASES_HEARING =
      CasesAction._(6, _omitEnumNames ? '' : 'CASES_HEARING');
  static const CasesAction CASES_DECIDE =
      CasesAction._(7, _omitEnumNames ? '' : 'CASES_DECIDE');
  static const CasesAction CASES_CLOSE =
      CasesAction._(8, _omitEnumNames ? '' : 'CASES_CLOSE');
  static const CasesAction CASES_REOPEN =
      CasesAction._(9, _omitEnumNames ? '' : 'CASES_REOPEN');
  static const CasesAction CASES_EVIDENCE =
      CasesAction._(10, _omitEnumNames ? '' : 'CASES_EVIDENCE');

  static const $core.List<CasesAction> values = <CasesAction>[
    CASES_LIST,
    CASES_VIEW,
    CASES_MINE,
    CASES_OPEN,
    CASES_ADD,
    CASES_EDIT,
    CASES_HEARING,
    CASES_DECIDE,
    CASES_CLOSE,
    CASES_REOPEN,
    CASES_EVIDENCE,
  ];

  static final $core.List<CasesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 10);
  static CasesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CasesAction._(super.value, super.name);
}

/// ---- statements (138) ----
class StatementsAction extends $pb.ProtobufEnum {
  static const StatementsAction STATEMENTS_VIEW =
      StatementsAction._(0, _omitEnumNames ? '' : 'STATEMENTS_VIEW');
  static const StatementsAction STATEMENTS_ADD =
      StatementsAction._(1, _omitEnumNames ? '' : 'STATEMENTS_ADD');
  static const StatementsAction STATEMENTS_REMOVE =
      StatementsAction._(2, _omitEnumNames ? '' : 'STATEMENTS_REMOVE');

  static const $core.List<StatementsAction> values = <StatementsAction>[
    STATEMENTS_VIEW,
    STATEMENTS_ADD,
    STATEMENTS_REMOVE,
  ];

  static final $core.List<StatementsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static StatementsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StatementsAction._(super.value, super.name);
}

/// ---- levels (139) ----
class LevelsAction extends $pb.ProtobufEnum {
  static const LevelsAction LEVELS_VIEW =
      LevelsAction._(0, _omitEnumNames ? '' : 'LEVELS_VIEW');
  static const LevelsAction LEVELS_ADD =
      LevelsAction._(1, _omitEnumNames ? '' : 'LEVELS_ADD');
  static const LevelsAction LEVELS_EDIT =
      LevelsAction._(2, _omitEnumNames ? '' : 'LEVELS_EDIT');
  static const LevelsAction LEVELS_REMOVE =
      LevelsAction._(3, _omitEnumNames ? '' : 'LEVELS_REMOVE');

  static const $core.List<LevelsAction> values = <LevelsAction>[
    LEVELS_VIEW,
    LEVELS_ADD,
    LEVELS_EDIT,
    LEVELS_REMOVE,
  ];

  static final $core.List<LevelsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static LevelsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LevelsAction._(super.value, super.name);
}

/// ---- contacts (140) ----
class ContactsAction extends $pb.ProtobufEnum {
  static const ContactsAction CONTACTS_VIEW =
      ContactsAction._(0, _omitEnumNames ? '' : 'CONTACTS_VIEW');
  static const ContactsAction CONTACTS_LOG =
      ContactsAction._(1, _omitEnumNames ? '' : 'CONTACTS_LOG');

  static const $core.List<ContactsAction> values = <ContactsAction>[
    CONTACTS_VIEW,
    CONTACTS_LOG,
  ];

  static final $core.List<ContactsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ContactsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ContactsAction._(super.value, super.name);
}

/// ---- damages (141) ----
class DamagesAction extends $pb.ProtobufEnum {
  static const DamagesAction DAMAGES_LIST =
      DamagesAction._(0, _omitEnumNames ? '' : 'DAMAGES_LIST');
  static const DamagesAction DAMAGES_VIEW =
      DamagesAction._(1, _omitEnumNames ? '' : 'DAMAGES_VIEW');
  static const DamagesAction DAMAGES_MINE =
      DamagesAction._(2, _omitEnumNames ? '' : 'DAMAGES_MINE');
  static const DamagesAction DAMAGES_REPORT =
      DamagesAction._(3, _omitEnumNames ? '' : 'DAMAGES_REPORT');
  static const DamagesAction DAMAGES_APPROVE =
      DamagesAction._(4, _omitEnumNames ? '' : 'DAMAGES_APPROVE');
  static const DamagesAction DAMAGES_WAIVE =
      DamagesAction._(5, _omitEnumNames ? '' : 'DAMAGES_WAIVE');
  static const DamagesAction DAMAGES_REDUCE =
      DamagesAction._(6, _omitEnumNames ? '' : 'DAMAGES_REDUCE');
  static const DamagesAction DAMAGES_CANCEL =
      DamagesAction._(7, _omitEnumNames ? '' : 'DAMAGES_CANCEL');
  static const DamagesAction DAMAGES_FIXED =
      DamagesAction._(8, _omitEnumNames ? '' : 'DAMAGES_FIXED');
  static const DamagesAction DAMAGES_REPLACE =
      DamagesAction._(9, _omitEnumNames ? '' : 'DAMAGES_REPLACE');

  static const $core.List<DamagesAction> values = <DamagesAction>[
    DAMAGES_LIST,
    DAMAGES_VIEW,
    DAMAGES_MINE,
    DAMAGES_REPORT,
    DAMAGES_APPROVE,
    DAMAGES_WAIVE,
    DAMAGES_REDUCE,
    DAMAGES_CANCEL,
    DAMAGES_FIXED,
    DAMAGES_REPLACE,
  ];

  static final $core.List<DamagesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static DamagesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DamagesAction._(super.value, super.name);
}

/// ---- idcard (147) ----
class IdcardAction extends $pb.ProtobufEnum {
  static const IdcardAction IDCARD_VIEW =
      IdcardAction._(0, _omitEnumNames ? '' : 'IDCARD_VIEW');
  static const IdcardAction IDCARD_SET =
      IdcardAction._(1, _omitEnumNames ? '' : 'IDCARD_SET');
  static const IdcardAction IDCARD_RESET =
      IdcardAction._(2, _omitEnumNames ? '' : 'IDCARD_RESET');

  static const $core.List<IdcardAction> values = <IdcardAction>[
    IDCARD_VIEW,
    IDCARD_SET,
    IDCARD_RESET,
  ];

  static final $core.List<IdcardAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static IdcardAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const IdcardAction._(super.value, super.name);
}

/// ---- specialties (150) ----
class SpecialtiesAction extends $pb.ProtobufEnum {
  static const SpecialtiesAction SPECIALTIES_SET =
      SpecialtiesAction._(0, _omitEnumNames ? '' : 'SPECIALTIES_SET');

  static const $core.List<SpecialtiesAction> values = <SpecialtiesAction>[
    SPECIALTIES_SET,
  ];

  static final $core.List<SpecialtiesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static SpecialtiesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SpecialtiesAction._(super.value, super.name);
}

/// ---- subject_groups (200) ----
class SubjectGroupsAction extends $pb.ProtobufEnum {
  static const SubjectGroupsAction SUBJECT_GROUPS_LIST =
      SubjectGroupsAction._(0, _omitEnumNames ? '' : 'SUBJECT_GROUPS_LIST');
  static const SubjectGroupsAction SUBJECT_GROUPS_ADD =
      SubjectGroupsAction._(1, _omitEnumNames ? '' : 'SUBJECT_GROUPS_ADD');
  static const SubjectGroupsAction SUBJECT_GROUPS_EDIT =
      SubjectGroupsAction._(2, _omitEnumNames ? '' : 'SUBJECT_GROUPS_EDIT');
  static const SubjectGroupsAction SUBJECT_GROUPS_REMOVE =
      SubjectGroupsAction._(3, _omitEnumNames ? '' : 'SUBJECT_GROUPS_REMOVE');

  static const $core.List<SubjectGroupsAction> values = <SubjectGroupsAction>[
    SUBJECT_GROUPS_LIST,
    SUBJECT_GROUPS_ADD,
    SUBJECT_GROUPS_EDIT,
    SUBJECT_GROUPS_REMOVE,
  ];

  static final $core.List<SubjectGroupsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static SubjectGroupsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SubjectGroupsAction._(super.value, super.name);
}

/// ---- takes (201) ----
class TakesAction extends $pb.ProtobufEnum {
  static const TakesAction TAKES_VIEW =
      TakesAction._(0, _omitEnumNames ? '' : 'TAKES_VIEW');
  static const TakesAction TAKES_CHOOSE =
      TakesAction._(1, _omitEnumNames ? '' : 'TAKES_CHOOSE');

  static const $core.List<TakesAction> values = <TakesAction>[
    TAKES_VIEW,
    TAKES_CHOOSE,
  ];

  static final $core.List<TakesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static TakesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TakesAction._(super.value, super.name);
}

/// ---- joints (202) ----
class JointsAction extends $pb.ProtobufEnum {
  static const JointsAction JOINTS_LIST =
      JointsAction._(0, _omitEnumNames ? '' : 'JOINTS_LIST');
  static const JointsAction JOINTS_VIEW =
      JointsAction._(1, _omitEnumNames ? '' : 'JOINTS_VIEW');
  static const JointsAction JOINTS_MAKE =
      JointsAction._(2, _omitEnumNames ? '' : 'JOINTS_MAKE');
  static const JointsAction JOINTS_EDIT =
      JointsAction._(3, _omitEnumNames ? '' : 'JOINTS_EDIT');
  static const JointsAction JOINTS_CLASSES =
      JointsAction._(4, _omitEnumNames ? '' : 'JOINTS_CLASSES');
  static const JointsAction JOINTS_MEMBER =
      JointsAction._(5, _omitEnumNames ? '' : 'JOINTS_MEMBER');
  static const JointsAction JOINTS_UNMEMBER =
      JointsAction._(6, _omitEnumNames ? '' : 'JOINTS_UNMEMBER');
  static const JointsAction JOINTS_ASSIGN =
      JointsAction._(7, _omitEnumNames ? '' : 'JOINTS_ASSIGN');
  static const JointsAction JOINTS_REMOVE =
      JointsAction._(8, _omitEnumNames ? '' : 'JOINTS_REMOVE');
  static const JointsAction JOINTS_PLACE =
      JointsAction._(9, _omitEnumNames ? '' : 'JOINTS_PLACE');

  static const $core.List<JointsAction> values = <JointsAction>[
    JOINTS_LIST,
    JOINTS_VIEW,
    JOINTS_MAKE,
    JOINTS_EDIT,
    JOINTS_CLASSES,
    JOINTS_MEMBER,
    JOINTS_UNMEMBER,
    JOINTS_ASSIGN,
    JOINTS_REMOVE,
    JOINTS_PLACE,
  ];

  static final $core.List<JointsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static JointsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const JointsAction._(super.value, super.name);
}

/// ---- joint_classes (203) ----
class JointClassesAction extends $pb.ProtobufEnum {
  static const JointClassesAction JOINT_CLASSES_VIEW =
      JointClassesAction._(0, _omitEnumNames ? '' : 'JOINT_CLASSES_VIEW');

  static const $core.List<JointClassesAction> values = <JointClassesAction>[
    JOINT_CLASSES_VIEW,
  ];

  static final $core.List<JointClassesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static JointClassesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const JointClassesAction._(super.value, super.name);
}

/// ---- joint_members (204) ----
class JointMembersAction extends $pb.ProtobufEnum {
  static const JointMembersAction JOINT_MEMBERS_VIEW =
      JointMembersAction._(0, _omitEnumNames ? '' : 'JOINT_MEMBERS_VIEW');

  static const $core.List<JointMembersAction> values = <JointMembersAction>[
    JOINT_MEMBERS_VIEW,
  ];

  static final $core.List<JointMembersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static JointMembersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const JointMembersAction._(super.value, super.name);
}

/// ---- joint_students (205) ----
class JointStudentsAction extends $pb.ProtobufEnum {
  static const JointStudentsAction JOINT_STUDENTS_VIEW =
      JointStudentsAction._(0, _omitEnumNames ? '' : 'JOINT_STUDENTS_VIEW');

  static const $core.List<JointStudentsAction> values = <JointStudentsAction>[
    JOINT_STUDENTS_VIEW,
  ];

  static final $core.List<JointStudentsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static JointStudentsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const JointStudentsAction._(super.value, super.name);
}

/// ---- limit_times (206) ----
class LimitTimesAction extends $pb.ProtobufEnum {
  static const LimitTimesAction LIMIT_TIMES_VIEW =
      LimitTimesAction._(0, _omitEnumNames ? '' : 'LIMIT_TIMES_VIEW');
  static const LimitTimesAction LIMIT_TIMES_SET =
      LimitTimesAction._(1, _omitEnumNames ? '' : 'LIMIT_TIMES_SET');
  static const LimitTimesAction LIMIT_TIMES_CLEAR =
      LimitTimesAction._(2, _omitEnumNames ? '' : 'LIMIT_TIMES_CLEAR');

  static const $core.List<LimitTimesAction> values = <LimitTimesAction>[
    LIMIT_TIMES_VIEW,
    LIMIT_TIMES_SET,
    LIMIT_TIMES_CLEAR,
  ];

  static final $core.List<LimitTimesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static LimitTimesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LimitTimesAction._(super.value, super.name);
}

/// ---- dept_meetings (207) ----
class DeptMeetingsAction extends $pb.ProtobufEnum {
  static const DeptMeetingsAction DEPT_MEETINGS_LIST =
      DeptMeetingsAction._(0, _omitEnumNames ? '' : 'DEPT_MEETINGS_LIST');
  static const DeptMeetingsAction DEPT_MEETINGS_VIEW =
      DeptMeetingsAction._(1, _omitEnumNames ? '' : 'DEPT_MEETINGS_VIEW');
  static const DeptMeetingsAction DEPT_MEETINGS_PLAN =
      DeptMeetingsAction._(2, _omitEnumNames ? '' : 'DEPT_MEETINGS_PLAN');
  static const DeptMeetingsAction DEPT_MEETINGS_EDIT =
      DeptMeetingsAction._(3, _omitEnumNames ? '' : 'DEPT_MEETINGS_EDIT');
  static const DeptMeetingsAction DEPT_MEETINGS_INVITE =
      DeptMeetingsAction._(4, _omitEnumNames ? '' : 'DEPT_MEETINGS_INVITE');
  static const DeptMeetingsAction DEPT_MEETINGS_CANCEL =
      DeptMeetingsAction._(5, _omitEnumNames ? '' : 'DEPT_MEETINGS_CANCEL');
  static const DeptMeetingsAction DEPT_MEETINGS_HOLD =
      DeptMeetingsAction._(6, _omitEnumNames ? '' : 'DEPT_MEETINGS_HOLD');
  static const DeptMeetingsAction DEPT_MEETINGS_DELETE =
      DeptMeetingsAction._(7, _omitEnumNames ? '' : 'DEPT_MEETINGS_DELETE');

  static const $core.List<DeptMeetingsAction> values = <DeptMeetingsAction>[
    DEPT_MEETINGS_LIST,
    DEPT_MEETINGS_VIEW,
    DEPT_MEETINGS_PLAN,
    DEPT_MEETINGS_EDIT,
    DEPT_MEETINGS_INVITE,
    DEPT_MEETINGS_CANCEL,
    DEPT_MEETINGS_HOLD,
    DEPT_MEETINGS_DELETE,
  ];

  static final $core.List<DeptMeetingsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static DeptMeetingsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeptMeetingsAction._(super.value, super.name);
}

/// ---- dept_invites (208) ----
class DeptInvitesAction extends $pb.ProtobufEnum {
  static const DeptInvitesAction DEPT_INVITES_LIST =
      DeptInvitesAction._(0, _omitEnumNames ? '' : 'DEPT_INVITES_LIST');
  static const DeptInvitesAction DEPT_INVITES_MARK =
      DeptInvitesAction._(1, _omitEnumNames ? '' : 'DEPT_INVITES_MARK');
  static const DeptInvitesAction DEPT_INVITES_APOLOGY =
      DeptInvitesAction._(2, _omitEnumNames ? '' : 'DEPT_INVITES_APOLOGY');

  static const $core.List<DeptInvitesAction> values = <DeptInvitesAction>[
    DEPT_INVITES_LIST,
    DEPT_INVITES_MARK,
    DEPT_INVITES_APOLOGY,
  ];

  static final $core.List<DeptInvitesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static DeptInvitesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeptInvitesAction._(super.value, super.name);
}

/// ---- dept_minutes (209) ----
class DeptMinutesAction extends $pb.ProtobufEnum {
  static const DeptMinutesAction DEPT_MINUTES_LIST =
      DeptMinutesAction._(0, _omitEnumNames ? '' : 'DEPT_MINUTES_LIST');
  static const DeptMinutesAction DEPT_MINUTES_DRAFTS =
      DeptMinutesAction._(1, _omitEnumNames ? '' : 'DEPT_MINUTES_DRAFTS');
  static const DeptMinutesAction DEPT_MINUTES_SAVE =
      DeptMinutesAction._(2, _omitEnumNames ? '' : 'DEPT_MINUTES_SAVE');
  static const DeptMinutesAction DEPT_MINUTES_PUBLISH =
      DeptMinutesAction._(3, _omitEnumNames ? '' : 'DEPT_MINUTES_PUBLISH');
  static const DeptMinutesAction DEPT_MINUTES_DISCARD =
      DeptMinutesAction._(4, _omitEnumNames ? '' : 'DEPT_MINUTES_DISCARD');
  static const DeptMinutesAction DEPT_MINUTES_WRITE =
      DeptMinutesAction._(5, _omitEnumNames ? '' : 'DEPT_MINUTES_WRITE');

  static const $core.List<DeptMinutesAction> values = <DeptMinutesAction>[
    DEPT_MINUTES_LIST,
    DEPT_MINUTES_DRAFTS,
    DEPT_MINUTES_SAVE,
    DEPT_MINUTES_PUBLISH,
    DEPT_MINUTES_DISCARD,
    DEPT_MINUTES_WRITE,
  ];

  static final $core.List<DeptMinutesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static DeptMinutesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeptMinutesAction._(super.value, super.name);
}

/// ---- dept_tasks (210) ----
class DeptTasksAction extends $pb.ProtobufEnum {
  static const DeptTasksAction DEPT_TASKS_LIST =
      DeptTasksAction._(0, _omitEnumNames ? '' : 'DEPT_TASKS_LIST');
  static const DeptTasksAction DEPT_TASKS_DRAFTS =
      DeptTasksAction._(1, _omitEnumNames ? '' : 'DEPT_TASKS_DRAFTS');
  static const DeptTasksAction DEPT_TASKS_DONE =
      DeptTasksAction._(2, _omitEnumNames ? '' : 'DEPT_TASKS_DONE');

  static const $core.List<DeptTasksAction> values = <DeptTasksAction>[
    DEPT_TASKS_LIST,
    DEPT_TASKS_DRAFTS,
    DEPT_TASKS_DONE,
  ];

  static final $core.List<DeptTasksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static DeptTasksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeptTasksAction._(super.value, super.name);
}

/// ---- dept_records (211) ----
class DeptRecordsAction extends $pb.ProtobufEnum {
  static const DeptRecordsAction DEPT_RECORDS_LIST =
      DeptRecordsAction._(0, _omitEnumNames ? '' : 'DEPT_RECORDS_LIST');
  static const DeptRecordsAction DEPT_RECORDS_ALL =
      DeptRecordsAction._(1, _omitEnumNames ? '' : 'DEPT_RECORDS_ALL');
  static const DeptRecordsAction DEPT_RECORDS_ADD =
      DeptRecordsAction._(2, _omitEnumNames ? '' : 'DEPT_RECORDS_ADD');
  static const DeptRecordsAction DEPT_RECORDS_EDIT =
      DeptRecordsAction._(3, _omitEnumNames ? '' : 'DEPT_RECORDS_EDIT');
  static const DeptRecordsAction DEPT_RECORDS_REMOVE =
      DeptRecordsAction._(4, _omitEnumNames ? '' : 'DEPT_RECORDS_REMOVE');

  static const $core.List<DeptRecordsAction> values = <DeptRecordsAction>[
    DEPT_RECORDS_LIST,
    DEPT_RECORDS_ALL,
    DEPT_RECORDS_ADD,
    DEPT_RECORDS_EDIT,
    DEPT_RECORDS_REMOVE,
  ];

  static final $core.List<DeptRecordsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static DeptRecordsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeptRecordsAction._(super.value, super.name);
}

/// ---- dept_entries (214) ----
class DeptEntriesAction extends $pb.ProtobufEnum {
  static const DeptEntriesAction DEPT_ENTRIES_LIST =
      DeptEntriesAction._(0, _omitEnumNames ? '' : 'DEPT_ENTRIES_LIST');
  static const DeptEntriesAction DEPT_ENTRIES_DRAFTS =
      DeptEntriesAction._(1, _omitEnumNames ? '' : 'DEPT_ENTRIES_DRAFTS');

  static const $core.List<DeptEntriesAction> values = <DeptEntriesAction>[
    DEPT_ENTRIES_LIST,
    DEPT_ENTRIES_DRAFTS,
  ];

  static final $core.List<DeptEntriesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static DeptEntriesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DeptEntriesAction._(super.value, super.name);
}

/// ---- accounts (220) ----
class AccountsAction extends $pb.ProtobufEnum {
  static const AccountsAction ACCOUNTS_LIST =
      AccountsAction._(0, _omitEnumNames ? '' : 'ACCOUNTS_LIST');
  static const AccountsAction ACCOUNTS_VIEW =
      AccountsAction._(1, _omitEnumNames ? '' : 'ACCOUNTS_VIEW');
  static const AccountsAction ACCOUNTS_ADD =
      AccountsAction._(2, _omitEnumNames ? '' : 'ACCOUNTS_ADD');
  static const AccountsAction ACCOUNTS_EDIT =
      AccountsAction._(3, _omitEnumNames ? '' : 'ACCOUNTS_EDIT');
  static const AccountsAction ACCOUNTS_CLOSE =
      AccountsAction._(4, _omitEnumNames ? '' : 'ACCOUNTS_CLOSE');
  static const AccountsAction ACCOUNTS_REOPEN =
      AccountsAction._(5, _omitEnumNames ? '' : 'ACCOUNTS_REOPEN');

  static const $core.List<AccountsAction> values = <AccountsAction>[
    ACCOUNTS_LIST,
    ACCOUNTS_VIEW,
    ACCOUNTS_ADD,
    ACCOUNTS_EDIT,
    ACCOUNTS_CLOSE,
    ACCOUNTS_REOPEN,
  ];

  static final $core.List<AccountsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static AccountsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AccountsAction._(super.value, super.name);
}

/// ---- journals (221) ----
class JournalsAction extends $pb.ProtobufEnum {
  static const JournalsAction JOURNALS_VIEW =
      JournalsAction._(0, _omitEnumNames ? '' : 'JOURNALS_VIEW');
  static const JournalsAction JOURNALS_MANUAL =
      JournalsAction._(1, _omitEnumNames ? '' : 'JOURNALS_MANUAL');
  static const JournalsAction JOURNALS_APPROVE =
      JournalsAction._(2, _omitEnumNames ? '' : 'JOURNALS_APPROVE');
  static const JournalsAction JOURNALS_REFUSE =
      JournalsAction._(3, _omitEnumNames ? '' : 'JOURNALS_REFUSE');
  static const JournalsAction JOURNALS_REVERSE =
      JournalsAction._(4, _omitEnumNames ? '' : 'JOURNALS_REVERSE');
  static const JournalsAction JOURNALS_OPENING =
      JournalsAction._(5, _omitEnumNames ? '' : 'JOURNALS_OPENING');

  static const $core.List<JournalsAction> values = <JournalsAction>[
    JOURNALS_VIEW,
    JOURNALS_MANUAL,
    JOURNALS_APPROVE,
    JOURNALS_REFUSE,
    JOURNALS_REVERSE,
    JOURNALS_OPENING,
  ];

  static final $core.List<JournalsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static JournalsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const JournalsAction._(super.value, super.name);
}

/// ---- mapping (223) ----
class MappingAction extends $pb.ProtobufEnum {
  static const MappingAction MAPPING_LIST =
      MappingAction._(0, _omitEnumNames ? '' : 'MAPPING_LIST');
  static const MappingAction MAPPING_SET =
      MappingAction._(1, _omitEnumNames ? '' : 'MAPPING_SET');
  static const MappingAction MAPPING_CLEAR =
      MappingAction._(2, _omitEnumNames ? '' : 'MAPPING_CLEAR');

  static const $core.List<MappingAction> values = <MappingAction>[
    MAPPING_LIST,
    MAPPING_SET,
    MAPPING_CLEAR,
  ];

  static final $core.List<MappingAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static MappingAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MappingAction._(super.value, super.name);
}

/// ---- counters (224) ----
class CountersAction extends $pb.ProtobufEnum {
  static const CountersAction COUNTERS_LIST =
      CountersAction._(0, _omitEnumNames ? '' : 'COUNTERS_LIST');
  static const CountersAction COUNTERS_SET =
      CountersAction._(1, _omitEnumNames ? '' : 'COUNTERS_SET');

  static const $core.List<CountersAction> values = <CountersAction>[
    COUNTERS_LIST,
    COUNTERS_SET,
  ];

  static final $core.List<CountersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static CountersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CountersAction._(super.value, super.name);
}

/// ---- finrules (225) ----
class FinrulesAction extends $pb.ProtobufEnum {
  static const FinrulesAction FINRULES_VIEW =
      FinrulesAction._(0, _omitEnumNames ? '' : 'FINRULES_VIEW');
  static const FinrulesAction FINRULES_SET =
      FinrulesAction._(1, _omitEnumNames ? '' : 'FINRULES_SET');

  static const $core.List<FinrulesAction> values = <FinrulesAction>[
    FINRULES_VIEW,
    FINRULES_SET,
  ];

  static final $core.List<FinrulesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static FinrulesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FinrulesAction._(super.value, super.name);
}

/// ---- fin_limits (226) ----
class FinLimitsAction extends $pb.ProtobufEnum {
  static const FinLimitsAction FIN_LIMITS_LIST =
      FinLimitsAction._(0, _omitEnumNames ? '' : 'FIN_LIMITS_LIST');
  static const FinLimitsAction FIN_LIMITS_SET =
      FinLimitsAction._(1, _omitEnumNames ? '' : 'FIN_LIMITS_SET');
  static const FinLimitsAction FIN_LIMITS_CLEAR =
      FinLimitsAction._(2, _omitEnumNames ? '' : 'FIN_LIMITS_CLEAR');

  static const $core.List<FinLimitsAction> values = <FinLimitsAction>[
    FIN_LIMITS_LIST,
    FIN_LIMITS_SET,
    FIN_LIMITS_CLEAR,
  ];

  static final $core.List<FinLimitsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static FinLimitsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FinLimitsAction._(super.value, super.name);
}

/// ---- bankaccts (227) ----
class BankacctsAction extends $pb.ProtobufEnum {
  static const BankacctsAction BANKACCTS_LIST =
      BankacctsAction._(0, _omitEnumNames ? '' : 'BANKACCTS_LIST');
  static const BankacctsAction BANKACCTS_VIEW =
      BankacctsAction._(1, _omitEnumNames ? '' : 'BANKACCTS_VIEW');
  static const BankacctsAction BANKACCTS_ADD =
      BankacctsAction._(2, _omitEnumNames ? '' : 'BANKACCTS_ADD');
  static const BankacctsAction BANKACCTS_EDIT =
      BankacctsAction._(3, _omitEnumNames ? '' : 'BANKACCTS_EDIT');
  static const BankacctsAction BANKACCTS_CLOSE =
      BankacctsAction._(4, _omitEnumNames ? '' : 'BANKACCTS_CLOSE');
  static const BankacctsAction BANKACCTS_REOPEN =
      BankacctsAction._(5, _omitEnumNames ? '' : 'BANKACCTS_REOPEN');

  static const $core.List<BankacctsAction> values = <BankacctsAction>[
    BANKACCTS_LIST,
    BANKACCTS_VIEW,
    BANKACCTS_ADD,
    BANKACCTS_EDIT,
    BANKACCTS_CLOSE,
    BANKACCTS_REOPEN,
  ];

  static final $core.List<BankacctsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static BankacctsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BankacctsAction._(super.value, super.name);
}

/// ---- moves (228) ----
class MovesAction extends $pb.ProtobufEnum {
  static const MovesAction MOVES_LIST =
      MovesAction._(0, _omitEnumNames ? '' : 'MOVES_LIST');
  static const MovesAction MOVES_VIEW =
      MovesAction._(1, _omitEnumNames ? '' : 'MOVES_VIEW');
  static const MovesAction MOVES_POST =
      MovesAction._(2, _omitEnumNames ? '' : 'MOVES_POST');
  static const MovesAction MOVES_REVERSE =
      MovesAction._(3, _omitEnumNames ? '' : 'MOVES_REVERSE');

  static const $core.List<MovesAction> values = <MovesAction>[
    MOVES_LIST,
    MOVES_VIEW,
    MOVES_POST,
    MOVES_REVERSE,
  ];

  static final $core.List<MovesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static MovesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MovesAction._(super.value, super.name);
}

/// ---- recons (229) ----
class ReconsAction extends $pb.ProtobufEnum {
  static const ReconsAction RECONS_LIST =
      ReconsAction._(0, _omitEnumNames ? '' : 'RECONS_LIST');
  static const ReconsAction RECONS_VIEW =
      ReconsAction._(1, _omitEnumNames ? '' : 'RECONS_VIEW');
  static const ReconsAction RECONS_START =
      ReconsAction._(2, _omitEnumNames ? '' : 'RECONS_START');
  static const ReconsAction RECONS_IMPORT =
      ReconsAction._(3, _omitEnumNames ? '' : 'RECONS_IMPORT');
  static const ReconsAction RECONS_FINISH =
      ReconsAction._(4, _omitEnumNames ? '' : 'RECONS_FINISH');
  static const ReconsAction RECONS_DISCARD =
      ReconsAction._(5, _omitEnumNames ? '' : 'RECONS_DISCARD');

  static const $core.List<ReconsAction> values = <ReconsAction>[
    RECONS_LIST,
    RECONS_VIEW,
    RECONS_START,
    RECONS_IMPORT,
    RECONS_FINISH,
    RECONS_DISCARD,
  ];

  static final $core.List<ReconsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static ReconsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ReconsAction._(super.value, super.name);
}

/// ---- recon_lines (230) ----
class ReconLinesAction extends $pb.ProtobufEnum {
  static const ReconLinesAction RECON_LINES_LIST =
      ReconLinesAction._(0, _omitEnumNames ? '' : 'RECON_LINES_LIST');
  static const ReconLinesAction RECON_LINES_TICK =
      ReconLinesAction._(1, _omitEnumNames ? '' : 'RECON_LINES_TICK');
  static const ReconLinesAction RECON_LINES_UNTICK =
      ReconLinesAction._(2, _omitEnumNames ? '' : 'RECON_LINES_UNTICK');
  static const ReconLinesAction RECON_LINES_CHARGE =
      ReconLinesAction._(3, _omitEnumNames ? '' : 'RECON_LINES_CHARGE');
  static const ReconLinesAction RECON_LINES_REMOVE =
      ReconLinesAction._(4, _omitEnumNames ? '' : 'RECON_LINES_REMOVE');

  static const $core.List<ReconLinesAction> values = <ReconLinesAction>[
    RECON_LINES_LIST,
    RECON_LINES_TICK,
    RECON_LINES_UNTICK,
    RECON_LINES_CHARGE,
    RECON_LINES_REMOVE,
  ];

  static final $core.List<ReconLinesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static ReconLinesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ReconLinesAction._(super.value, super.name);
}

/// ---- asks (232) ----
class AsksAction extends $pb.ProtobufEnum {
  static const AsksAction ASKS_LIST =
      AsksAction._(0, _omitEnumNames ? '' : 'ASKS_LIST');
  static const AsksAction ASKS_VIEW =
      AsksAction._(1, _omitEnumNames ? '' : 'ASKS_VIEW');
  static const AsksAction ASKS_ASK =
      AsksAction._(2, _omitEnumNames ? '' : 'ASKS_ASK');
  static const AsksAction ASKS_APPROVE =
      AsksAction._(3, _omitEnumNames ? '' : 'ASKS_APPROVE');
  static const AsksAction ASKS_REFUSE =
      AsksAction._(4, _omitEnumNames ? '' : 'ASKS_REFUSE');
  static const AsksAction ASKS_WITHDRAW =
      AsksAction._(5, _omitEnumNames ? '' : 'ASKS_WITHDRAW');

  static const $core.List<AsksAction> values = <AsksAction>[
    ASKS_LIST,
    ASKS_VIEW,
    ASKS_ASK,
    ASKS_APPROVE,
    ASKS_REFUSE,
    ASKS_WITHDRAW,
  ];

  static final $core.List<AsksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static AsksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AsksAction._(super.value, super.name);
}

/// ---- repeats (233) ----
class RepeatsAction extends $pb.ProtobufEnum {
  static const RepeatsAction REPEATS_LIST =
      RepeatsAction._(0, _omitEnumNames ? '' : 'REPEATS_LIST');
  static const RepeatsAction REPEATS_ADD =
      RepeatsAction._(1, _omitEnumNames ? '' : 'REPEATS_ADD');
  static const RepeatsAction REPEATS_EDIT =
      RepeatsAction._(2, _omitEnumNames ? '' : 'REPEATS_EDIT');
  static const RepeatsAction REPEATS_STOP =
      RepeatsAction._(3, _omitEnumNames ? '' : 'REPEATS_STOP');
  static const RepeatsAction REPEATS_START =
      RepeatsAction._(4, _omitEnumNames ? '' : 'REPEATS_START');
  static const RepeatsAction REPEATS_POST =
      RepeatsAction._(5, _omitEnumNames ? '' : 'REPEATS_POST');

  static const $core.List<RepeatsAction> values = <RepeatsAction>[
    REPEATS_LIST,
    REPEATS_ADD,
    REPEATS_EDIT,
    REPEATS_STOP,
    REPEATS_START,
    REPEATS_POST,
  ];

  static final $core.List<RepeatsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static RepeatsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RepeatsAction._(super.value, super.name);
}

/// ---- budgets (234) ----
class BudgetsAction extends $pb.ProtobufEnum {
  static const BudgetsAction BUDGETS_LIST =
      BudgetsAction._(0, _omitEnumNames ? '' : 'BUDGETS_LIST');
  static const BudgetsAction BUDGETS_VIEW =
      BudgetsAction._(1, _omitEnumNames ? '' : 'BUDGETS_VIEW');
  static const BudgetsAction BUDGETS_CREATE =
      BudgetsAction._(2, _omitEnumNames ? '' : 'BUDGETS_CREATE');
  static const BudgetsAction BUDGETS_EDIT =
      BudgetsAction._(3, _omitEnumNames ? '' : 'BUDGETS_EDIT');
  static const BudgetsAction BUDGETS_SUBMIT =
      BudgetsAction._(4, _omitEnumNames ? '' : 'BUDGETS_SUBMIT');
  static const BudgetsAction BUDGETS_WITHDRAW =
      BudgetsAction._(5, _omitEnumNames ? '' : 'BUDGETS_WITHDRAW');
  static const BudgetsAction BUDGETS_APPROVE =
      BudgetsAction._(6, _omitEnumNames ? '' : 'BUDGETS_APPROVE');
  static const BudgetsAction BUDGETS_DISCARD =
      BudgetsAction._(7, _omitEnumNames ? '' : 'BUDGETS_DISCARD');
  static const BudgetsAction BUDGETS_COPY =
      BudgetsAction._(8, _omitEnumNames ? '' : 'BUDGETS_COPY');

  static const $core.List<BudgetsAction> values = <BudgetsAction>[
    BUDGETS_LIST,
    BUDGETS_VIEW,
    BUDGETS_CREATE,
    BUDGETS_EDIT,
    BUDGETS_SUBMIT,
    BUDGETS_WITHDRAW,
    BUDGETS_APPROVE,
    BUDGETS_DISCARD,
    BUDGETS_COPY,
  ];

  static final $core.List<BudgetsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 8);
  static BudgetsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BudgetsAction._(super.value, super.name);
}

/// ---- budget_lines (235) ----
class BudgetLinesAction extends $pb.ProtobufEnum {
  static const BudgetLinesAction BUDGET_LINES_LIST =
      BudgetLinesAction._(0, _omitEnumNames ? '' : 'BUDGET_LINES_LIST');
  static const BudgetLinesAction BUDGET_LINES_SET =
      BudgetLinesAction._(1, _omitEnumNames ? '' : 'BUDGET_LINES_SET');
  static const BudgetLinesAction BUDGET_LINES_REMOVE =
      BudgetLinesAction._(2, _omitEnumNames ? '' : 'BUDGET_LINES_REMOVE');
  static const BudgetLinesAction BUDGET_LINES_AMEND =
      BudgetLinesAction._(3, _omitEnumNames ? '' : 'BUDGET_LINES_AMEND');

  static const $core.List<BudgetLinesAction> values = <BudgetLinesAction>[
    BUDGET_LINES_LIST,
    BUDGET_LINES_SET,
    BUDGET_LINES_REMOVE,
    BUDGET_LINES_AMEND,
  ];

  static final $core.List<BudgetLinesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static BudgetLinesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const BudgetLinesAction._(super.value, super.name);
}

/// ---- suppliers (237) ----
class SuppliersAction extends $pb.ProtobufEnum {
  static const SuppliersAction SUPPLIERS_LIST =
      SuppliersAction._(0, _omitEnumNames ? '' : 'SUPPLIERS_LIST');
  static const SuppliersAction SUPPLIERS_VIEW =
      SuppliersAction._(1, _omitEnumNames ? '' : 'SUPPLIERS_VIEW');
  static const SuppliersAction SUPPLIERS_ADD =
      SuppliersAction._(2, _omitEnumNames ? '' : 'SUPPLIERS_ADD');
  static const SuppliersAction SUPPLIERS_EDIT =
      SuppliersAction._(3, _omitEnumNames ? '' : 'SUPPLIERS_EDIT');
  static const SuppliersAction SUPPLIERS_CLOSE =
      SuppliersAction._(4, _omitEnumNames ? '' : 'SUPPLIERS_CLOSE');
  static const SuppliersAction SUPPLIERS_REOPEN =
      SuppliersAction._(5, _omitEnumNames ? '' : 'SUPPLIERS_REOPEN');

  static const $core.List<SuppliersAction> values = <SuppliersAction>[
    SUPPLIERS_LIST,
    SUPPLIERS_VIEW,
    SUPPLIERS_ADD,
    SUPPLIERS_EDIT,
    SUPPLIERS_CLOSE,
    SUPPLIERS_REOPEN,
  ];

  static final $core.List<SuppliersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static SuppliersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SuppliersAction._(super.value, super.name);
}

/// ---- quotes (238) ----
class QuotesAction extends $pb.ProtobufEnum {
  static const QuotesAction QUOTES_LIST =
      QuotesAction._(0, _omitEnumNames ? '' : 'QUOTES_LIST');
  static const QuotesAction QUOTES_VIEW =
      QuotesAction._(1, _omitEnumNames ? '' : 'QUOTES_VIEW');
  static const QuotesAction QUOTES_ASK =
      QuotesAction._(2, _omitEnumNames ? '' : 'QUOTES_ASK');
  static const QuotesAction QUOTES_RECEIVE =
      QuotesAction._(3, _omitEnumNames ? '' : 'QUOTES_RECEIVE');
  static const QuotesAction QUOTES_CHOOSE =
      QuotesAction._(4, _omitEnumNames ? '' : 'QUOTES_CHOOSE');
  static const QuotesAction QUOTES_REMOVE =
      QuotesAction._(5, _omitEnumNames ? '' : 'QUOTES_REMOVE');

  static const $core.List<QuotesAction> values = <QuotesAction>[
    QUOTES_LIST,
    QUOTES_VIEW,
    QUOTES_ASK,
    QUOTES_RECEIVE,
    QUOTES_CHOOSE,
    QUOTES_REMOVE,
  ];

  static final $core.List<QuotesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static QuotesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const QuotesAction._(super.value, super.name);
}

/// ---- orders (240) ----
class OrdersAction extends $pb.ProtobufEnum {
  static const OrdersAction ORDERS_LIST =
      OrdersAction._(0, _omitEnumNames ? '' : 'ORDERS_LIST');
  static const OrdersAction ORDERS_VIEW =
      OrdersAction._(1, _omitEnumNames ? '' : 'ORDERS_VIEW');
  static const OrdersAction ORDERS_ISSUE =
      OrdersAction._(2, _omitEnumNames ? '' : 'ORDERS_ISSUE');
  static const OrdersAction ORDERS_SEND =
      OrdersAction._(3, _omitEnumNames ? '' : 'ORDERS_SEND');
  static const OrdersAction ORDERS_CANCEL =
      OrdersAction._(4, _omitEnumNames ? '' : 'ORDERS_CANCEL');

  static const $core.List<OrdersAction> values = <OrdersAction>[
    ORDERS_LIST,
    ORDERS_VIEW,
    ORDERS_ISSUE,
    ORDERS_SEND,
    ORDERS_CANCEL,
  ];

  static final $core.List<OrdersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static OrdersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const OrdersAction._(super.value, super.name);
}

/// ---- sinvoices (241) ----
class SinvoicesAction extends $pb.ProtobufEnum {
  static const SinvoicesAction SINVOICES_LIST =
      SinvoicesAction._(0, _omitEnumNames ? '' : 'SINVOICES_LIST');
  static const SinvoicesAction SINVOICES_VIEW =
      SinvoicesAction._(1, _omitEnumNames ? '' : 'SINVOICES_VIEW');
  static const SinvoicesAction SINVOICES_ENTER =
      SinvoicesAction._(2, _omitEnumNames ? '' : 'SINVOICES_ENTER');
  static const SinvoicesAction SINVOICES_APPROVE =
      SinvoicesAction._(3, _omitEnumNames ? '' : 'SINVOICES_APPROVE');
  static const SinvoicesAction SINVOICES_REFUSE =
      SinvoicesAction._(4, _omitEnumNames ? '' : 'SINVOICES_REFUSE');
  static const SinvoicesAction SINVOICES_REVERSE =
      SinvoicesAction._(5, _omitEnumNames ? '' : 'SINVOICES_REVERSE');

  static const $core.List<SinvoicesAction> values = <SinvoicesAction>[
    SINVOICES_LIST,
    SINVOICES_VIEW,
    SINVOICES_ENTER,
    SINVOICES_APPROVE,
    SINVOICES_REFUSE,
    SINVOICES_REVERSE,
  ];

  static final $core.List<SinvoicesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static SinvoicesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SinvoicesAction._(super.value, super.name);
}

/// ---- spays (242) ----
class SpaysAction extends $pb.ProtobufEnum {
  static const SpaysAction SPAYS_LIST =
      SpaysAction._(0, _omitEnumNames ? '' : 'SPAYS_LIST');
  static const SpaysAction SPAYS_VIEW =
      SpaysAction._(1, _omitEnumNames ? '' : 'SPAYS_VIEW');
  static const SpaysAction SPAYS_PAY =
      SpaysAction._(2, _omitEnumNames ? '' : 'SPAYS_PAY');
  static const SpaysAction SPAYS_REVERSE =
      SpaysAction._(3, _omitEnumNames ? '' : 'SPAYS_REVERSE');

  static const $core.List<SpaysAction> values = <SpaysAction>[
    SPAYS_LIST,
    SPAYS_VIEW,
    SPAYS_PAY,
    SPAYS_REVERSE,
  ];

  static final $core.List<SpaysAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static SpaysAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SpaysAction._(super.value, super.name);
}

/// ---- stat_rates (243) ----
class StatRatesAction extends $pb.ProtobufEnum {
  static const StatRatesAction STAT_RATES_LIST =
      StatRatesAction._(0, _omitEnumNames ? '' : 'STAT_RATES_LIST');
  static const StatRatesAction STAT_RATES_ADD =
      StatRatesAction._(1, _omitEnumNames ? '' : 'STAT_RATES_ADD');
  static const StatRatesAction STAT_RATES_KENYA =
      StatRatesAction._(2, _omitEnumNames ? '' : 'STAT_RATES_KENYA');

  static const $core.List<StatRatesAction> values = <StatRatesAction>[
    STAT_RATES_LIST,
    STAT_RATES_ADD,
    STAT_RATES_KENYA,
  ];

  static final $core.List<StatRatesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static StatRatesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StatRatesAction._(super.value, super.name);
}

/// ---- slip_stat (244) ----
class SlipStatAction extends $pb.ProtobufEnum {
  static const SlipStatAction SLIP_STAT_LIST =
      SlipStatAction._(0, _omitEnumNames ? '' : 'SLIP_STAT_LIST');

  static const $core.List<SlipStatAction> values = <SlipStatAction>[
    SLIP_STAT_LIST,
  ];

  static final $core.List<SlipStatAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static SlipStatAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SlipStatAction._(super.value, super.name);
}

/// ---- remits (245) ----
class RemitsAction extends $pb.ProtobufEnum {
  static const RemitsAction REMITS_LIST =
      RemitsAction._(0, _omitEnumNames ? '' : 'REMITS_LIST');
  static const RemitsAction REMITS_VIEW =
      RemitsAction._(1, _omitEnumNames ? '' : 'REMITS_VIEW');
  static const RemitsAction REMITS_PAY =
      RemitsAction._(2, _omitEnumNames ? '' : 'REMITS_PAY');
  static const RemitsAction REMITS_REVERSE =
      RemitsAction._(3, _omitEnumNames ? '' : 'REMITS_REVERSE');

  static const $core.List<RemitsAction> values = <RemitsAction>[
    REMITS_LIST,
    REMITS_VIEW,
    REMITS_PAY,
    REMITS_REVERSE,
  ];

  static final $core.List<RemitsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static RemitsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RemitsAction._(super.value, super.name);
}

/// ---- sponsors (246) ----
class SponsorsAction extends $pb.ProtobufEnum {
  static const SponsorsAction SPONSORS_LIST =
      SponsorsAction._(0, _omitEnumNames ? '' : 'SPONSORS_LIST');
  static const SponsorsAction SPONSORS_VIEW =
      SponsorsAction._(1, _omitEnumNames ? '' : 'SPONSORS_VIEW');
  static const SponsorsAction SPONSORS_ADD =
      SponsorsAction._(2, _omitEnumNames ? '' : 'SPONSORS_ADD');
  static const SponsorsAction SPONSORS_EDIT =
      SponsorsAction._(3, _omitEnumNames ? '' : 'SPONSORS_EDIT');
  static const SponsorsAction SPONSORS_CLOSE =
      SponsorsAction._(4, _omitEnumNames ? '' : 'SPONSORS_CLOSE');
  static const SponsorsAction SPONSORS_REOPEN =
      SponsorsAction._(5, _omitEnumNames ? '' : 'SPONSORS_REOPEN');

  static const $core.List<SponsorsAction> values = <SponsorsAction>[
    SPONSORS_LIST,
    SPONSORS_VIEW,
    SPONSORS_ADD,
    SPONSORS_EDIT,
    SPONSORS_CLOSE,
    SPONSORS_REOPEN,
  ];

  static final $core.List<SponsorsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static SponsorsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SponsorsAction._(super.value, super.name);
}

/// ---- unmatched (247) ----
class UnmatchedAction extends $pb.ProtobufEnum {
  static const UnmatchedAction UNMATCHED_LIST =
      UnmatchedAction._(0, _omitEnumNames ? '' : 'UNMATCHED_LIST');
  static const UnmatchedAction UNMATCHED_VIEW =
      UnmatchedAction._(1, _omitEnumNames ? '' : 'UNMATCHED_VIEW');
  static const UnmatchedAction UNMATCHED_ADD =
      UnmatchedAction._(2, _omitEnumNames ? '' : 'UNMATCHED_ADD');
  static const UnmatchedAction UNMATCHED_GIVE =
      UnmatchedAction._(3, _omitEnumNames ? '' : 'UNMATCHED_GIVE');
  static const UnmatchedAction UNMATCHED_RETURN =
      UnmatchedAction._(4, _omitEnumNames ? '' : 'UNMATCHED_RETURN');

  static const $core.List<UnmatchedAction> values = <UnmatchedAction>[
    UNMATCHED_LIST,
    UNMATCHED_VIEW,
    UNMATCHED_ADD,
    UNMATCHED_GIVE,
    UNMATCHED_RETURN,
  ];

  static final $core.List<UnmatchedAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static UnmatchedAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const UnmatchedAction._(super.value, super.name);
}

/// ---- refunds (248) ----
class RefundsAction extends $pb.ProtobufEnum {
  static const RefundsAction REFUNDS_LIST =
      RefundsAction._(0, _omitEnumNames ? '' : 'REFUNDS_LIST');
  static const RefundsAction REFUNDS_VIEW =
      RefundsAction._(1, _omitEnumNames ? '' : 'REFUNDS_VIEW');
  static const RefundsAction REFUNDS_ASK =
      RefundsAction._(2, _omitEnumNames ? '' : 'REFUNDS_ASK');
  static const RefundsAction REFUNDS_APPROVE =
      RefundsAction._(3, _omitEnumNames ? '' : 'REFUNDS_APPROVE');
  static const RefundsAction REFUNDS_REFUSE =
      RefundsAction._(4, _omitEnumNames ? '' : 'REFUNDS_REFUSE');
  static const RefundsAction REFUNDS_PAY =
      RefundsAction._(5, _omitEnumNames ? '' : 'REFUNDS_PAY');

  static const $core.List<RefundsAction> values = <RefundsAction>[
    REFUNDS_LIST,
    REFUNDS_VIEW,
    REFUNDS_ASK,
    REFUNDS_APPROVE,
    REFUNDS_REFUSE,
    REFUNDS_PAY,
  ];

  static final $core.List<RefundsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static RefundsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const RefundsAction._(super.value, super.name);
}

/// ---- printlog (249) ----
class PrintlogAction extends $pb.ProtobufEnum {
  static const PrintlogAction PRINTLOG_LIST =
      PrintlogAction._(0, _omitEnumNames ? '' : 'PRINTLOG_LIST');

  static const $core.List<PrintlogAction> values = <PrintlogAction>[
    PRINTLOG_LIST,
  ];

  static final $core.List<PrintlogAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static PrintlogAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PrintlogAction._(super.value, super.name);
}

/// ---- fyears (250) ----
class FyearsAction extends $pb.ProtobufEnum {
  static const FyearsAction FYEARS_LIST =
      FyearsAction._(0, _omitEnumNames ? '' : 'FYEARS_LIST');
  static const FyearsAction FYEARS_ADD =
      FyearsAction._(1, _omitEnumNames ? '' : 'FYEARS_ADD');
  static const FyearsAction FYEARS_CLOSE =
      FyearsAction._(2, _omitEnumNames ? '' : 'FYEARS_CLOSE');
  static const FyearsAction FYEARS_REOPEN =
      FyearsAction._(3, _omitEnumNames ? '' : 'FYEARS_REOPEN');

  static const $core.List<FyearsAction> values = <FyearsAction>[
    FYEARS_LIST,
    FYEARS_ADD,
    FYEARS_CLOSE,
    FYEARS_REOPEN,
  ];

  static final $core.List<FyearsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static FyearsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FyearsAction._(super.value, super.name);
}

/// ---- numbers (251) ----
class NumbersAction extends $pb.ProtobufEnum {
  static const NumbersAction NUMBERS_LIST =
      NumbersAction._(0, _omitEnumNames ? '' : 'NUMBERS_LIST');

  static const $core.List<NumbersAction> values = <NumbersAction>[
    NUMBERS_LIST,
  ];

  static final $core.List<NumbersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static NumbersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NumbersAction._(super.value, super.name);
}

/// ---- sponsor_pays (252) ----
class SponsorPaysAction extends $pb.ProtobufEnum {
  static const SponsorPaysAction SPONSOR_PAYS_LIST =
      SponsorPaysAction._(0, _omitEnumNames ? '' : 'SPONSOR_PAYS_LIST');
  static const SponsorPaysAction SPONSOR_PAYS_SPLIT =
      SponsorPaysAction._(1, _omitEnumNames ? '' : 'SPONSOR_PAYS_SPLIT');

  static const $core.List<SponsorPaysAction> values = <SponsorPaysAction>[
    SPONSOR_PAYS_LIST,
    SPONSOR_PAYS_SPLIT,
  ];

  static final $core.List<SponsorPaysAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static SponsorPaysAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SponsorPaysAction._(super.value, super.name);
}

/// ---- statement_log (253) ----
class StatementLogAction extends $pb.ProtobufEnum {
  static const StatementLogAction STATEMENT_LOG_LIST =
      StatementLogAction._(0, _omitEnumNames ? '' : 'STATEMENT_LOG_LIST');

  static const $core.List<StatementLogAction> values = <StatementLogAction>[
    STATEMENT_LOG_LIST,
  ];

  static final $core.List<StatementLogAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static StatementLogAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StatementLogAction._(super.value, super.name);
}

/// ---- ledger (254) ----
class LedgerAction extends $pb.ProtobufEnum {
  static const LedgerAction LEDGER_VIEW =
      LedgerAction._(0, _omitEnumNames ? '' : 'LEDGER_VIEW');
  static const LedgerAction LEDGER_REPORTS =
      LedgerAction._(1, _omitEnumNames ? '' : 'LEDGER_REPORTS');
  static const LedgerAction LEDGER_DASHBOARD =
      LedgerAction._(2, _omitEnumNames ? '' : 'LEDGER_DASHBOARD');

  static const $core.List<LedgerAction> values = <LedgerAction>[
    LEDGER_VIEW,
    LEDGER_REPORTS,
    LEDGER_DASHBOARD,
  ];

  static final $core.List<LedgerAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static LedgerAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LedgerAction._(super.value, super.name);
}

/// ---- exam_work (255) ----
class ExamWorkAction extends $pb.ProtobufEnum {
  static const ExamWorkAction EXAM_WORK_START =
      ExamWorkAction._(0, _omitEnumNames ? '' : 'EXAM_WORK_START');
  static const ExamWorkAction EXAM_WORK_SAVE =
      ExamWorkAction._(1, _omitEnumNames ? '' : 'EXAM_WORK_SAVE');
  static const ExamWorkAction EXAM_WORK_SWITCH =
      ExamWorkAction._(2, _omitEnumNames ? '' : 'EXAM_WORK_SWITCH');
  static const ExamWorkAction EXAM_WORK_PAPERS =
      ExamWorkAction._(3, _omitEnumNames ? '' : 'EXAM_WORK_PAPERS');
  static const ExamWorkAction EXAM_WORK_ENTER =
      ExamWorkAction._(4, _omitEnumNames ? '' : 'EXAM_WORK_ENTER');
  static const ExamWorkAction EXAM_WORK_TIMETABLE =
      ExamWorkAction._(5, _omitEnumNames ? '' : 'EXAM_WORK_TIMETABLE');
  static const ExamWorkAction EXAM_WORK_MOVE =
      ExamWorkAction._(6, _omitEnumNames ? '' : 'EXAM_WORK_MOVE');
  static const ExamWorkAction EXAM_WORK_INVIGILATE =
      ExamWorkAction._(7, _omitEnumNames ? '' : 'EXAM_WORK_INVIGILATE');
  static const ExamWorkAction EXAM_WORK_SWAP =
      ExamWorkAction._(8, _omitEnumNames ? '' : 'EXAM_WORK_SWAP');
  static const ExamWorkAction EXAM_WORK_PUBLISH =
      ExamWorkAction._(9, _omitEnumNames ? '' : 'EXAM_WORK_PUBLISH');
  static const ExamWorkAction EXAM_WORK_UNPUBLISH =
      ExamWorkAction._(10, _omitEnumNames ? '' : 'EXAM_WORK_UNPUBLISH');
  static const ExamWorkAction EXAM_WORK_ACCEPT =
      ExamWorkAction._(11, _omitEnumNames ? '' : 'EXAM_WORK_ACCEPT');
  static const ExamWorkAction EXAM_WORK_COMPOSE =
      ExamWorkAction._(12, _omitEnumNames ? '' : 'EXAM_WORK_COMPOSE');
  static const ExamWorkAction EXAM_WORK_SOURCES =
      ExamWorkAction._(13, _omitEnumNames ? '' : 'EXAM_WORK_SOURCES');
  static const ExamWorkAction EXAM_WORK_EXTRA =
      ExamWorkAction._(14, _omitEnumNames ? '' : 'EXAM_WORK_EXTRA');
  static const ExamWorkAction EXAM_WORK_MARK =
      ExamWorkAction._(15, _omitEnumNames ? '' : 'EXAM_WORK_MARK');
  static const ExamWorkAction EXAM_WORK_REWORK =
      ExamWorkAction._(16, _omitEnumNames ? '' : 'EXAM_WORK_REWORK');
  static const ExamWorkAction EXAM_WORK_MAXMARK =
      ExamWorkAction._(17, _omitEnumNames ? '' : 'EXAM_WORK_MAXMARK');
  static const ExamWorkAction EXAM_WORK_FILL =
      ExamWorkAction._(18, _omitEnumNames ? '' : 'EXAM_WORK_FILL');
  static const ExamWorkAction EXAM_WORK_CLEAR =
      ExamWorkAction._(19, _omitEnumNames ? '' : 'EXAM_WORK_CLEAR');

  static const $core.List<ExamWorkAction> values = <ExamWorkAction>[
    EXAM_WORK_START,
    EXAM_WORK_SAVE,
    EXAM_WORK_SWITCH,
    EXAM_WORK_PAPERS,
    EXAM_WORK_ENTER,
    EXAM_WORK_TIMETABLE,
    EXAM_WORK_MOVE,
    EXAM_WORK_INVIGILATE,
    EXAM_WORK_SWAP,
    EXAM_WORK_PUBLISH,
    EXAM_WORK_UNPUBLISH,
    EXAM_WORK_ACCEPT,
    EXAM_WORK_COMPOSE,
    EXAM_WORK_SOURCES,
    EXAM_WORK_EXTRA,
    EXAM_WORK_MARK,
    EXAM_WORK_REWORK,
    EXAM_WORK_MAXMARK,
    EXAM_WORK_FILL,
    EXAM_WORK_CLEAR,
  ];

  static final $core.List<ExamWorkAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 19);
  static ExamWorkAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamWorkAction._(super.value, super.name);
}

/// ---- exam_setups (270) ----
class ExamSetupsAction extends $pb.ProtobufEnum {
  static const ExamSetupsAction EXAM_SETUPS_LIST =
      ExamSetupsAction._(0, _omitEnumNames ? '' : 'EXAM_SETUPS_LIST');
  static const ExamSetupsAction EXAM_SETUPS_VIEW =
      ExamSetupsAction._(1, _omitEnumNames ? '' : 'EXAM_SETUPS_VIEW');

  static const $core.List<ExamSetupsAction> values = <ExamSetupsAction>[
    EXAM_SETUPS_LIST,
    EXAM_SETUPS_VIEW,
  ];

  static final $core.List<ExamSetupsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ExamSetupsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamSetupsAction._(super.value, super.name);
}

/// ---- exam_entries (271) ----
class ExamEntriesAction extends $pb.ProtobufEnum {
  static const ExamEntriesAction EXAM_ENTRIES_VIEW =
      ExamEntriesAction._(0, _omitEnumNames ? '' : 'EXAM_ENTRIES_VIEW');

  static const $core.List<ExamEntriesAction> values = <ExamEntriesAction>[
    EXAM_ENTRIES_VIEW,
  ];

  static final $core.List<ExamEntriesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static ExamEntriesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamEntriesAction._(super.value, super.name);
}

/// ---- exam_log (272) ----
class ExamLogAction extends $pb.ProtobufEnum {
  static const ExamLogAction EXAM_LOG_VIEW =
      ExamLogAction._(0, _omitEnumNames ? '' : 'EXAM_LOG_VIEW');

  static const $core.List<ExamLogAction> values = <ExamLogAction>[
    EXAM_LOG_VIEW,
  ];

  static final $core.List<ExamLogAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static ExamLogAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamLogAction._(super.value, super.name);
}

/// ---- exam_sittings (273) ----
class ExamSittingsAction extends $pb.ProtobufEnum {
  static const ExamSittingsAction EXAM_SITTINGS_LIST =
      ExamSittingsAction._(0, _omitEnumNames ? '' : 'EXAM_SITTINGS_LIST');
  static const ExamSittingsAction EXAM_SITTINGS_VIEW =
      ExamSittingsAction._(1, _omitEnumNames ? '' : 'EXAM_SITTINGS_VIEW');

  static const $core.List<ExamSittingsAction> values = <ExamSittingsAction>[
    EXAM_SITTINGS_LIST,
    EXAM_SITTINGS_VIEW,
  ];

  static final $core.List<ExamSittingsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ExamSittingsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamSittingsAction._(super.value, super.name);
}

/// ---- exam_duties (274) ----
class ExamDutiesAction extends $pb.ProtobufEnum {
  static const ExamDutiesAction EXAM_DUTIES_LIST =
      ExamDutiesAction._(0, _omitEnumNames ? '' : 'EXAM_DUTIES_LIST');
  static const ExamDutiesAction EXAM_DUTIES_MINE =
      ExamDutiesAction._(1, _omitEnumNames ? '' : 'EXAM_DUTIES_MINE');
  static const ExamDutiesAction EXAM_DUTIES_VIEW =
      ExamDutiesAction._(2, _omitEnumNames ? '' : 'EXAM_DUTIES_VIEW');

  static const $core.List<ExamDutiesAction> values = <ExamDutiesAction>[
    EXAM_DUTIES_LIST,
    EXAM_DUTIES_MINE,
    EXAM_DUTIES_VIEW,
  ];

  static final $core.List<ExamDutiesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static ExamDutiesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamDutiesAction._(super.value, super.name);
}

/// ---- exam_rules (275) ----
class ExamRulesAction extends $pb.ProtobufEnum {
  static const ExamRulesAction EXAM_RULES_LIST =
      ExamRulesAction._(0, _omitEnumNames ? '' : 'EXAM_RULES_LIST');
  static const ExamRulesAction EXAM_RULES_VIEW =
      ExamRulesAction._(1, _omitEnumNames ? '' : 'EXAM_RULES_VIEW');

  static const $core.List<ExamRulesAction> values = <ExamRulesAction>[
    EXAM_RULES_LIST,
    EXAM_RULES_VIEW,
  ];

  static final $core.List<ExamRulesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ExamRulesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamRulesAction._(super.value, super.name);
}

/// ---- exam_sources (276) ----
class ExamSourcesAction extends $pb.ProtobufEnum {
  static const ExamSourcesAction EXAM_SOURCES_LIST =
      ExamSourcesAction._(0, _omitEnumNames ? '' : 'EXAM_SOURCES_LIST');
  static const ExamSourcesAction EXAM_SOURCES_VIEW =
      ExamSourcesAction._(1, _omitEnumNames ? '' : 'EXAM_SOURCES_VIEW');

  static const $core.List<ExamSourcesAction> values = <ExamSourcesAction>[
    EXAM_SOURCES_LIST,
    EXAM_SOURCES_VIEW,
  ];

  static final $core.List<ExamSourcesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ExamSourcesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamSourcesAction._(super.value, super.name);
}

/// ---- exam_takers (277) ----
class ExamTakersAction extends $pb.ProtobufEnum {
  static const ExamTakersAction EXAM_TAKERS_LIST =
      ExamTakersAction._(0, _omitEnumNames ? '' : 'EXAM_TAKERS_LIST');
  static const ExamTakersAction EXAM_TAKERS_VIEW =
      ExamTakersAction._(1, _omitEnumNames ? '' : 'EXAM_TAKERS_VIEW');

  static const $core.List<ExamTakersAction> values = <ExamTakersAction>[
    EXAM_TAKERS_LIST,
    EXAM_TAKERS_VIEW,
  ];

  static final $core.List<ExamTakersAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ExamTakersAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamTakersAction._(super.value, super.name);
}

/// ---- exam_marks (278) ----
class ExamMarksAction extends $pb.ProtobufEnum {
  static const ExamMarksAction EXAM_MARKS_LIST =
      ExamMarksAction._(0, _omitEnumNames ? '' : 'EXAM_MARKS_LIST');
  static const ExamMarksAction EXAM_MARKS_VIEW =
      ExamMarksAction._(1, _omitEnumNames ? '' : 'EXAM_MARKS_VIEW');

  static const $core.List<ExamMarksAction> values = <ExamMarksAction>[
    EXAM_MARKS_LIST,
    EXAM_MARKS_VIEW,
  ];

  static final $core.List<ExamMarksAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ExamMarksAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamMarksAction._(super.value, super.name);
}

/// ---- exam_mark_log (279) ----
class ExamMarkLogAction extends $pb.ProtobufEnum {
  static const ExamMarkLogAction EXAM_MARK_LOG_VIEW =
      ExamMarkLogAction._(0, _omitEnumNames ? '' : 'EXAM_MARK_LOG_VIEW');

  static const $core.List<ExamMarkLogAction> values = <ExamMarkLogAction>[
    EXAM_MARK_LOG_VIEW,
  ];

  static final $core.List<ExamMarkLogAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static ExamMarkLogAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamMarkLogAction._(super.value, super.name);
}

/// ---- years (290) ----
class YearsAction extends $pb.ProtobufEnum {
  static const YearsAction YEARS_LIST =
      YearsAction._(0, _omitEnumNames ? '' : 'YEARS_LIST');

  static const $core.List<YearsAction> values = <YearsAction>[
    YEARS_LIST,
  ];

  static final $core.List<YearsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static YearsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const YearsAction._(super.value, super.name);
}

/// ---- calendar (291) ----
class CalendarAction extends $pb.ProtobufEnum {
  static const CalendarAction CALENDAR_VIEW =
      CalendarAction._(0, _omitEnumNames ? '' : 'CALENDAR_VIEW');

  static const $core.List<CalendarAction> values = <CalendarAction>[
    CALENDAR_VIEW,
  ];

  static final $core.List<CalendarAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static CalendarAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CalendarAction._(super.value, super.name);
}

/// ---- term_plans (292) ----
class TermPlansAction extends $pb.ProtobufEnum {
  static const TermPlansAction TERM_PLANS_VIEW =
      TermPlansAction._(0, _omitEnumNames ? '' : 'TERM_PLANS_VIEW');

  static const $core.List<TermPlansAction> values = <TermPlansAction>[
    TERM_PLANS_VIEW,
  ];

  static final $core.List<TermPlansAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static TermPlansAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TermPlansAction._(super.value, super.name);
}

/// ---- promotion (293) ----
class PromotionAction extends $pb.ProtobufEnum {
  static const PromotionAction PROMOTION_VIEW =
      PromotionAction._(0, _omitEnumNames ? '' : 'PROMOTION_VIEW');

  static const $core.List<PromotionAction> values = <PromotionAction>[
    PROMOTION_VIEW,
  ];

  static final $core.List<PromotionAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static PromotionAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PromotionAction._(super.value, super.name);
}

/// ---- promotion_rules (294) ----
class PromotionRulesAction extends $pb.ProtobufEnum {
  static const PromotionRulesAction PROMOTION_RULES_VIEW =
      PromotionRulesAction._(0, _omitEnumNames ? '' : 'PROMOTION_RULES_VIEW');

  static const $core.List<PromotionRulesAction> values = <PromotionRulesAction>[
    PROMOTION_RULES_VIEW,
  ];

  static final $core.List<PromotionRulesAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static PromotionRulesAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PromotionRulesAction._(super.value, super.name);
}

/// ---- promotions (295) ----
class PromotionsAction extends $pb.ProtobufEnum {
  static const PromotionsAction PROMOTIONS_LIST =
      PromotionsAction._(0, _omitEnumNames ? '' : 'PROMOTIONS_LIST');

  static const $core.List<PromotionsAction> values = <PromotionsAction>[
    PROMOTIONS_LIST,
  ];

  static final $core.List<PromotionsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static PromotionsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PromotionsAction._(super.value, super.name);
}

/// ---- promotion_items (296) ----
class PromotionItemsAction extends $pb.ProtobufEnum {
  static const PromotionItemsAction PROMOTION_ITEMS_LIST =
      PromotionItemsAction._(0, _omitEnumNames ? '' : 'PROMOTION_ITEMS_LIST');

  static const $core.List<PromotionItemsAction> values = <PromotionItemsAction>[
    PROMOTION_ITEMS_LIST,
  ];

  static final $core.List<PromotionItemsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static PromotionItemsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PromotionItemsAction._(super.value, super.name);
}

/// ---- school_bands (297) ----
class SchoolBandsAction extends $pb.ProtobufEnum {
  static const SchoolBandsAction SCHOOL_BANDS_LIST =
      SchoolBandsAction._(0, _omitEnumNames ? '' : 'SCHOOL_BANDS_LIST');

  static const $core.List<SchoolBandsAction> values = <SchoolBandsAction>[
    SCHOOL_BANDS_LIST,
  ];

  static final $core.List<SchoolBandsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static SchoolBandsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SchoolBandsAction._(super.value, super.name);
}

/// ---- paper_log (300) ----
class PaperLogAction extends $pb.ProtobufEnum {
  static const PaperLogAction PAPER_LOG_LIST =
      PaperLogAction._(0, _omitEnumNames ? '' : 'PAPER_LOG_LIST');
  static const PaperLogAction PAPER_LOG_VIEW =
      PaperLogAction._(1, _omitEnumNames ? '' : 'PAPER_LOG_VIEW');

  static const $core.List<PaperLogAction> values = <PaperLogAction>[
    PAPER_LOG_LIST,
    PAPER_LOG_VIEW,
  ];

  static final $core.List<PaperLogAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static PaperLogAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PaperLogAction._(super.value, super.name);
}

/// ---- exam_fills (301) ----
class ExamFillsAction extends $pb.ProtobufEnum {
  static const ExamFillsAction EXAM_FILLS_LIST =
      ExamFillsAction._(0, _omitEnumNames ? '' : 'EXAM_FILLS_LIST');

  static const $core.List<ExamFillsAction> values = <ExamFillsAction>[
    EXAM_FILLS_LIST,
  ];

  static final $core.List<ExamFillsAction?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 0);
  static ExamFillsAction? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ExamFillsAction._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
