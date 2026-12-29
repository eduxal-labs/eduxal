# Eduxal (customer app)

The app for everyone who belongs to a school: owners, staff and guardians, on Android, iOS,
Windows, macOS and Linux. Spec: project files `app-design/requirements.md`; mockups source
`app-design/mock-src/` (core.js = sections and dialogs, screens.js = drill-down screens).

## How it works
- **Offline-first.** Every screen reads the school's SQLite file on the device (`SchoolCtx.db`).
  Nothing waits on the network. Tables and columns come from `assets/catalogue.json` (the sync
  engine's catalogue, `tool/contract.sh` refreshes it and regenerates `lib/proto/`).
- **Writes are actions**: `School.of(context).sync.act('registers', 'take', RegistersTake(...), what: 'Took the 7 Blue register', local: (l) { l.put('registers', {...}); })`.
  `local` writes the optimistic rows now (recorded for rollback); the school answers applied or
  rejected, and a rejection undoes them and shows on Today. Args are the generated messages in
  `lib/proto/actions.pb.dart` (ids as 12-byte `bytesOf(hex)`, ints as `Int64`). After an action
  call `done('…', offline: !s.sync.online)`.
- **What shows comes from access**, never role names: `s.access.can(table, action, chain)`,
  `anywhere(table, action)`, `children`, `teaching`, `classStreams`, `officeAreas`, `owner`.
- Ids: BLOB in SQLite, `hexOf(blob)` / `bytesOf(hex)` in code.

## UI rules (from the spec)
- Phone and desktop are different layouts (`isWide(context)`), not a wrapped desktop.
- Kit in `lib/ui/kit.dart`: `Item` rows in `Group` cards, `Tiles`, `Heading`, `SectionPage`
  (desktop right rail), `DrillPage` (phone: full screen + bottom primary button; desktop: back link,
  action top right, real tables), `openSheet` (bottom sheet / side panel), `confirm` (centred,
  red when destructive), `Note`, `Pill`, `done` (toast after every action).
- Open drill-downs with `go(context, page)`; read data with `SchoolWatch(tables: {...}, query: ..., builder: ...)`
  so screens refresh when those tables change.
- Plain words, no role names or permission tables. Every action has an icon (`actionIcon`).
- Confirm before anything that tells guardians, cannot be undone, or removes data from the device.

## Pay and Finance
Finance has Overview, Fees, Expenses, Requests and Salaries. Salaries has Staff (everyone paid, and their pay), Runs and Advances; Requests lists each department's requests still going.
Every staff member and teacher has their own **Pay** page (payslips, advances) whatever else they may do. A refusal by the school is said at once where the person is
(`SchoolSync.onRefused`), as well as listed on Home. Widget tests: `test/salaries_test.dart` (set `SHOTS=/some/folder` to write pictures of each page at phone and wide size in the app's fonts; they are not kept in the repository).

Loans and payouts: Salaries has Staff, Runs, Advances, Loans and Payouts. The advance limit is soft (the form says it is above the limit; finance sees the numbers and gives a reason, marked "Over limit"); a loan above its limit cannot be approved until an owner raises it or agrees to more for that person (Finance settings). The loan arithmetic is `lib/data/loan_math.dart` (the school's, tested). Every loan has the whole month-by-month schedule on the form, the approval page and the person's accept page, and a PDF of the agreement. Pay is "M-Pesa" (prepare, then someone else approves, then a third sends with a one-time code: two HTTP calls, never queued, needs the connection) or "By hand" (the old dialogs). A payout account (provider 3 channel) is set up in Payment details under "Staff payouts" and never shown to guardians. Tests: `test/loan_math_test.dart`, `test/loans_test.dart` (fixture in `test/support/pay_fixture.dart`), `test_e2e/loans_e2e_test.dart`. The app has no dark theme, so "dark" pictures equal the light ones.

## Run and check
    flutter build linux --debug --dart-define=DEMO=true --dart-define=START=sunrise/classes
    tool/shot.sh /tmp/x.png 390x844      # phone size; 1280x800 for desktop
START = school/section[/screen]: schools `sunrise` (owner, teaches Maths, parent of Amina) and
`hillside` (parent only). Each section's `dev()` opens its screens by key. Demo rows: `lib/data/demo*.dart`.
Against servers: `--dart-define=API=http://localhost:8790 --dart-define=SYNC=ws://localhost:8790`.
