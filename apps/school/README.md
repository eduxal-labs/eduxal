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

## People: one person's page
A teacher, a member of staff and a guardian each have a page (`screens/office_a_people.dart` `PersonPage`; the head, the action row and the tab bar are the student page's own,
shared in `ui/detail_tabs.dart` `TabbedDetail`). Picture, name, what they are, phone and state; the actions as icons with a word (most used first, the rest under More); then
the tabs that fit the person and that the viewer may see (`people/person_facts.dart` `personTabs`): Overview; for a teacher Classes and subjects, Timetable, Work (marks and exam marks still to give,
topics covered), Departments and specialties; for other staff Departments and Duties; for a guardian Children, Fees and payments, Notices; for both Attendance and leave, Pay, Documents and ID,
Roles and access. Somebody who is several of these has the tabs of all, each once. A tab loads when it is opened and the page comes back on the tab it was left on. Tests: `people_tabs_test`,
`people_page_test`, `people_menu_test`; `SHOTS=/some/folder flutter test test/people_shots_test.dart` writes pictures (not kept in the repository).

## Drawn pictures (Test schools)
Made-up people of a Test school have drawn portraits (`ui/photo.dart`). The school sends an SVG where no photo was put; the app turns it into a PNG once and keeps that (an SVG an older app kept as the photo
file is turned into a picture the next time it is shown). The Test tools (Generated) have **Add drawn pictures** for students who have none (all, or chosen). Tests: `portraits_test`.

## Run and check
    flutter build linux --debug --dart-define=DEMO=true --dart-define=START=sunrise/classes
    tool/shot.sh /tmp/x.png 390x844      # phone size; 1280x800 for desktop
START = school/section[/screen]: schools `sunrise` (owner, teaches Maths, parent of Amina) and
`hillside` (parent only). Each section's `dev()` opens its screens by key. Demo rows: `lib/data/demo*.dart`.
Against servers: `--dart-define=API=http://localhost:8790 --dart-define=SYNC=ws://localhost:8790`.

## Exam types
An exam has a kind (the app makes it, or the school keeps the results: `exams.kind`) and a type (`exams.type`: none or 1 written test, 2 consolidated exam, 3 supplementary exam, 4 year average). Making one asks who makes it
(`exams/new_exam.dart`), then what type it is (four choices, each with a line that says what it is; a person is offered only the types they hold the actions for). The sums are the school's
(`services/school/src/exam_types.ts`), worked out here too (`exams/types_data.dart`) so that a page shows them at once and offline; marks are hundredths of a percent as the lines of a report.
- **Consolidated exam and year average** (`exams/blend_setup.dart`, `blend_page.dart`, `blend_import.dart`): nothing is sat. The school picks the exams, of either kind, and a weight for each (equal at first, 100% together), says what is done with a student who has no mark in
  one of them (scale the others up, or every mark is needed; the least that must be there) and the marks are worked out per student and subject. Automatic: the app follows the exams until the exam is finished. Record keeping: it starts with the
  worked out marks (none when the school has no exams to work from), the school types or imports its own, and the page keeps what the exams give beside it and who changed it. A finished exam keeps its marks; "Work out again" is the school's own act.
- **Supplementary exam** (`exams/supp_setup.dart`, `supp_section.dart`): a second chance for an earlier exam. The app proposes the students and subjects (absent, or under a mark the school sets), the school changes the list, only those have papers, a place in the
  exam timetable (`plan.dart` `suppPlan`, `buildInput`) or cells to fill in (`exam_data.dart` `suppListOf`). It replaces the first mark, counts the better of both, or replaces up to a pass mark at most; the first mark stays kept and shown, and the second chance flows into the
  consolidated and year exams built on the first exam.
- What depends on an exam is said on its page (`types_ui.dart` `DependentsCard`) and when it is deleted; sources of another year or curriculum, circles and a source counted twice by way of another are refused or warned of (`sourceProblem`, `twiceWarning`).
- Lists of exams show the type and filter by it; report cards name the type and, for a consolidated exam or a year average, show the parts (`exams/report_parts.dart`).
Tests: `test/exams/types_sums_test.dart` (the sums against examples worked out by hand), `types_test.dart` (the pages), `types_layout_test.dart` (every page at 320, 390, 1024 and 1280, text at twice the size, 44 px), `types_menu_test.dart` (through the menu);
`SHOTS=/some/folder flutter test test/exams/types_shots_test.dart` writes pictures (not kept in the repository).

## Exam analysis
`lib/analytics/` works out everything on the device from rows the app already has (no service, offline): `engine.dart` is the one place for the sums
(the same rules as the school's report cards: absent is never 0, missing marks are counted, weights, ties, curriculums that do not rank), `series.dart`
the exam before / last year / one student over time, `value.dart` value added, forecasts and goals, `attention.dart`, `topics.dart`, `insights.dart`
(sentences from fixed rules, each with its proof), `rights.dart` (what a person may see, from `s.access`), `load.dart` (rows read one exam at a time and kept
until a table changes), `pdf.dart` (five print documents through `ui/pdf_preview.dart`) and `ui/` (the page, opened from an exam, a grade, a class, a subject
or a child's report card). Tests: `test/analytics/` (`SHOTS=/some/folder flutter test test/analytics/shots_test.dart` writes pictures, `PDFS=/some/folder` the
PDFs of `pdf_test.dart`; neither is kept in the repository).
Exam types: a consolidated exam and a year average are lines without papers (from `exam_marks`); they are set against the one of their type before them and are never a point in a line over time beside
the exams they are made of (`Dataset.countsAlone`). A supplementary exam is about the students on its list only (`secondChance`), with no positions and nothing to compare. By hand in `test/analytics/types_test.dart`;
the way through the menu in `menu_test.dart`; from making an exam to its report card in `test/exams/whole_way_test.dart`.

## Class pages and the student page
A class page (Academics > grade > class, and the teacher's own class: `screens/grades.dart` `_StreamTab`, `screens/classes_stream.dart` `StreamPage`) has its class teacher as the FIRST figure of the
strip (`class_teacher.dart` `ClassTeacherCell`, handed to `StatsStrip.lead`): picture and name ("You" for the person), a tap opens the person or, for those who may give the role, the change sheet;
with none there is a + that chooses one, and for others only "Not chosen". Its Exams tab (`class_exams.dart`) lists this term's exams that the class sits (its grade is one of the grades of the exam, or it has
reports for it) with dates, state, how many have marks and the mean; a tap opens `ExamGradePage(exam, grade, stream: class, only: true)`. Report cards are reached from the same tab (one row per exam,
`ClassReportsPage`) and, for the whole grade, on the grade page's All tab (`GradeReportCards`). `exams/results/grade_page.dart` and `student_results.dart` are placeholders of the contract of the results part.

ONE student page (`screens/student_page.dart`, tabs in `student_tabs.dart`, the things staff do to a student in `student_manage.dart`) for staff and teachers; the old places (`classes.openStudent`,
`office.openStudent`, search, lists) all open it. Head: picture, name, class and admission number; actions with a word (Call, Edit, Move class, ID ... the rest under More; each only when the school's
rules allow it). Tabs: Overview, Guardians, Subjects, Exams (`StudentExams`), Assessments, Assignments, Homework; words where they fit, else icons only (44 px each, a tooltip and a screen-reader name,
the open tab's name under the bar). A tab is built, and reads its data, only when it is opened; the page comes back on the tab it was left on (`studentTabMemory`). The device holds only the rows the
person may see, so Overview, Guardians and the lists show exactly that. No amounts of money are shown under People: Overview only links to the fee account (`openStudentFees`) for those who may.
How the work is split: the app keeps assessments and homeworks. Assessments = the assessments; what the app calls an assignment is a homework, so Assignments = homeworks with one set of questions for the
whole class (`shared`) and Homework = homeworks where each student has their own; every piece is in exactly one tab, and a piece a teacher has not accepted yet (a draft) is in none.
Tests: `test/classpages_test.dart`; `SHOTS=/some/folder flutter test test/classpages_shots_test.dart` writes pictures (phone 390, wide 1280; not kept in the repository).
