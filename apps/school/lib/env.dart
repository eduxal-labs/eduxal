// Where the app talks to. Change at build time:
//   --dart-define=API=https://...   System API (sign-in, account, memberships)
//   --dart-define=SYNC=wss://...    School Durable Objects (sync)
//   --dart-define=DEMO=true         fill a sample school on this device, no server needed

const apiBase = String.fromEnvironment('API', defaultValue: 'https://api.eduxal.com');
const syncBase = String.fromEnvironment('SYNC', defaultValue: 'wss://api.eduxal.com');
const demoMode = bool.fromEnvironment('DEMO');

/// Development: open a school, section and screen at start, e.g. --dart-define=START=sunrise/classes
/// or sunrise/today/register (demo schools: sunrise, hillside). Screens are listed in screens/routes.dart.
const startAt = String.fromEnvironment('START');
