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

## Correcting a question, and papers as PDFs
A teacher who teaches a subject (and the principal and owners) sees an edit button on a question wherever it is shown (checking the questions, the questions of a student's paper, a marked answer, a lesson):
`work/question_tools.dart` (edit, history, tell Eduxal), `work/question_editor.dart` (wording, options, answer, marking points with their marks; the school's own checks are in
`content/corrections.dart` `bodyProblems` and told as you type). Saving makes a NEW version; the history (`QuestionHistoryPage`) lists every version and can make an older one current again.
For a question of Eduxal's the new version belongs to this school alone (`question_fixes`) and Eduxal's is never touched. Every correction is written on the device first (`correctQuestion`),
with the rows it asks of work worked out at once (`raiseLocal`), then sent. Work that still holds an older version shows a notice (`NewsBanner`, a Today item) and the choice page
(`work/question_news.dart`: old and new side by side with changes marked; Keep the version it has, or Use the new version, and how many papers were printed already).
"Papers" on the work page opens the shared PDF preview (`work/papers_preview.dart`): whole class, one student or the marking scheme, with answer space or compact. A finished PDF is kept
(`content/kept_papers.dart`) under a key made of everything that changes the page, so it opens at once, also offline; it is limited in space, written whole or not at all, and removed at sign out,
when a school is left or reset, and when the person may no longer see the work or its scheme. Tests: `corrections_test`, `question_editor_test`, `papers_kept_test`;
`SHOTS=/some/folder flutter test test/questions_shots_test.dart` writes pictures and PDFs (not kept in the repository).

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
