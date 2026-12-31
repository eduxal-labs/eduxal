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

## Student papers
Each student's own paper is chosen on a device (`content/compose.dart`) and pinned in the school's `picks` (`content/pins.dart`, first pin stands), so the
Questions button of a student's row on the scan page (`screens/classes_papers.dart`), a second print and the marking are about the same questions.
`content/paper_pdf.dart` makes two kinds of PDF: with answer spaces (page code at the top, layout 3) and compact (questions only, layout 4; not
scanned). `content/paper_state.dart` says what a scanned paper still lacks, by the rule the school keeps (a paper is marked only when complete).
`test/paper_layouts_test.dart` writes real PDFs when `PAPERS_DIR` is set, for the school's reader to read (services `school/test/printed.mjs`).

## Pay and Finance
Finance has Overview, Fees, Expenses, Requests and Salaries. Salaries has Staff (everyone paid, and their pay), Runs and Advances; Requests lists each department's requests still going.
Every staff member and teacher has their own **Pay** page (payslips, advances) whatever else they may do. A refusal by the school is said at once where the person is
(`SchoolSync.onRefused`), as well as listed on Home. Widget tests: `test/salaries_test.dart` (set `SHOTS=/some/folder` to write pictures of each page at phone and wide size in the app's fonts; they are not kept in the repository).

## Departments
A department has Members, Meetings and Requests (no Records tab: what is written down belongs to a meeting; records written before are read from a quiet line at the end of
Members). People are Head, Deputy or Member (`screens/dept_people.dart`): chosen when adding one or several people, from the department and from a person's page, and changed
later; making a head or deputy needs `assignments.head`. The minutes are a list of entries (`screens/minutes_page.dart` takes them during a meeting, `minutes_view.dart` reads
them, `minutes_model.dart` writes each entry on the device at once and queues `dept_minutes.write`; `minutes_pdf.dart` prints them by person). Tests: `test/department_work_test.dart`,
`test/department_people_test.dart`; `SHOTS=/some/folder flutter test test/departments_shots_test.dart` writes pictures (not kept in the repository).

## Run and check
    flutter build linux --debug --dart-define=DEMO=true --dart-define=START=sunrise/classes
    tool/shot.sh /tmp/x.png 390x844      # phone size; 1280x800 for desktop
START = school/section[/screen]: schools `sunrise` (owner, teaches Maths, parent of Amina) and
`hillside` (parent only). Each section's `dev()` opens its screens by key. Demo rows: `lib/data/demo*.dart`.
Against servers: `--dart-define=API=http://localhost:8790 --dart-define=SYNC=ws://localhost:8790`.

## Exam analysis
`lib/analytics/` works out everything on the device from rows the app already has (no service, offline): `engine.dart` is the one place for the sums
(the same rules as the school's report cards: absent is never 0, missing marks are counted, weights, ties, curriculums that do not rank), `series.dart`
the exam before / last year / one student over time, `value.dart` value added, forecasts and goals, `attention.dart`, `topics.dart`, `insights.dart`
(sentences from fixed rules, each with its proof), `rights.dart` (what a person may see, from `s.access`), `load.dart` (rows read one exam at a time and kept
until a table changes), `pdf.dart` (five print documents through `ui/pdf_preview.dart`) and `ui/` (the page, opened from an exam, a grade, a class, a subject
or a child's report card). Tests: `test/analytics/` (`SHOTS=/some/folder flutter test test/analytics/shots_test.dart` writes pictures, `PDFS=/some/folder` the
PDFs of `pdf_test.dart`; neither is kept in the repository).
