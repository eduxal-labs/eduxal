/// What kind of school this is, as System's `schools.kind` says it: 0 Offline, 1 Online, 2 Test.
/// A Test school has the offline features and the online features, and never sends or charges anyone.
/// Use these instead of comparing the number, so a new kind needs one change here.
library;

const kindOffline = 0;
const kindOnline = 1;
const kindTest = 2;

/// The single word shown wherever a type is chosen or shown.
const schoolKindNames = <int, String>{kindOffline: 'Offline', kindOnline: 'Online', kindTest: 'Test'};

/// (value, label) pairs for a select. Test is not here: an Offline or Online school is changed to Test from its own page.
const schoolKindChoices = <(String, String)>[('0', 'Offline'), ('1', 'Online')];

/// The word for a type; an unknown number (a newer server) shows as 'Other'.
String schoolKindName(int? kind) => schoolKindNames[kind] ?? 'Other';

bool hasOnline(int? kind) => kind == kindOnline || kind == kindTest;
bool hasOffline(int? kind) => kind == kindOffline || kind == kindTest;
bool isTest(int? kind) => kind == kindTest;
