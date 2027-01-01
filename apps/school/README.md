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
- **No page has a title.** The open tab or the menu entry names the page, so `Heading`, `DrillPage`, `DetailPage`, `AreaPage` and the phone app bars draw none (the room goes to content, tools and tabs; the back button stays).
  Their `title` is only the page's name for screen readers (`Semantics`, `pageName(...)`; tests ask `pageNamed(...)` in `test/support/page_name.dart`). What is drawn: the name of the ONE thing that is open (a student,
  a class, an exam: `DrillPage(named: true)`, `Heading(named: true)`), once; headings of dialogs and sheets; headings on paper. `test/no_titles_test.dart` goes through every entry of the menu at 390 and 1280 and finds none.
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

## Settings, the sidebar and invites
- **Settings** (`lib/settings/`) is one place for what is the school's own: School (name, type, teaching days, time zone), Academics (lessons a day, Subjects of each grade, and the entries of `academic_settings.dart`), Finance
  (the rules, accounts, limits, numbers and payments that Finance held), Online, ID cards, Records (boarding, library limits) and, for the owner of a Test school, what Generate made. `settings_parts.dart` says who sees which part
  (nobody sees a part, or a button, they may not use); on a phone the parts are tabs on top, on a wide screen rows under Settings in the sidebar. Old keys (`admin.settings`, `finance.settings`, `academics.subjects`) lead here (`places.dart`
  `resolveKey`); search finds the parts (`settingsPages`). A person's own settings (account, app lock, language, notifications) stay in the account page.
- **Subjects** (Settings > Academics, `subjects_grades.dart`): the grades of the school listed and closed, each saying in a line what it has; a tap opens one and closes the one that was open (no tabs of grades). An open grade (`GradeSubjects` in
  `screens/subjects.dart`) shows its subjects from the curriculum, the school's own and the joint ones, each marked and changed right there (a tap; the small menu copies or removes one of the school's own), with a + that adds to that grade (to several at once if ticked).
  **Academics** in the sidebar is a page of its own (the academic years) and a group (the timetable, exams and grades of the current term): a click on it opens the page and the group (`NavNode.page`); there is no Terms child.
- **Sidebar**: folds to icons (button in the top bar, Ctrl+B); names are tooltips, a group opens a small menu beside its icon, the numbers waiting stay on the icons (`ui/nav_rail.dart`), remembered per person on the device.
- **Invites** are the third tab of People > Staff (`screens/staff_invites.dart`). The Home item about them opens that tab. **Snooze** (`data/snooze.dart`, `ui/snooze_button.dart`): reminders that only remind (invites not accepted, a
  timetable draft, a term to make, fee structures to publish) can sleep for 24 hours for this person on this device; they wake by themselves and come back only if there is still something to say, and a newer invite does not wake them early.
  Reminders that need a decision never have the button.
Tests: `settings_place_test`, `snooze_invites_test`, `sidebar_fold_test`; `SHOTS=/some/folder flutter test test/settings_shots_test.dart` writes pictures (not kept in the repository).

## Pay and Finance
Finance has Overview, Fees, Expenses, Requests and Salaries (its rules are under Settings > Finance). Salaries has Staff (everyone paid, and their pay), Runs and Advances; Requests lists each department's requests still going.
Every staff member and teacher has their own **Pay** page (payslips, advances) whatever else they may do. A refusal by the school is said at once where the person is
(`SchoolSync.onRefused`), as well as listed on Home. Widget tests: `test/salaries_test.dart` (set `SHOTS=/some/folder` to write pictures of each page at phone and wide size in the app's fonts; they are not kept in the repository).

## Departments
A department has Members, Meetings and Requests (no Records tab: what is written down belongs to a meeting; records written before are read from a quiet line at the end of
Members). People are Head, Deputy or Member (`screens/dept_people.dart`): chosen when adding one or several people, from the department and from a person's page, and changed
later; making a head or deputy needs `assignments.head`. The minutes are a list of entries (`screens/minutes_page.dart` takes them during a meeting, `minutes_view.dart` reads
them, `minutes_model.dart` writes each entry on the device at once and queues `dept_minutes.write`; `minutes_pdf.dart` prints them by person). Tests: `test/department_work_test.dart`,
`test/department_people_test.dart`; `SHOTS=/some/folder flutter test test/departments_shots_test.dart` writes pictures (not kept in the repository).

## Timetable
Four views: Full, Grades, Teachers, Subjects (`screens/school_timetable.dart`). In Grades the grades are tabs at the left and, at the opposite end of the same line, All and each class of the chosen grade
(on phones the classes are a second line); All is the grade with its classes, a class is its week. A link that opens a class (`TimetablePage(stream:)`) opens Grades on that grade and class.
Teachers and Subjects have filters for grade, class and day (`timetable/tt_filter.dart` `TtFilter`, `tt_bar.dart`), alone or together, the classes following the grade, and Full and Grades the day; what is chosen is always
on view, "Show everything" clears it, a filter that leaves nothing says so, and the choices of Teachers and Subjects are kept on the device. Print (`tt_pdf.dart`) puts exactly what is shown on paper, with a heading that
names the teacher or subject, grade, class and day; "The whole set" (every grade, every class of a grade, every teacher, every subject) is one tap away. Someone without the whole timetable sees only their own
lessons (and their children's) and filters those. Tests: `test/timetable_filters_test.dart`; `SHOTS=/some/folder flutter test test/timetable_shots_test.dart` writes pictures (not kept in the repository).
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

## The exam page
Exams of a term are in two tabs, Exams and Requests (`screens/office_exams.dart`): the round + makes an exam on the first and a request on the second; choosing exams offers delete (`exams/exam_actions.dart`: one
question that says what goes with each, and why one may not: finished, a report card published, something built on it, scanned pages; the school decides in the end), publish the report cards that are ready, and
finish. Report cards by class are not listed here: `screens/class_reports.dart` (`ReportSet`, `reportSets`, `publishSets`, `ClassReportsPage`) is reached from the grade and class pages.
- **One page for every exam**, of any kind and type: `exams/exam_page.dart` (`ExamPage`) with its data in `exam_view.dart`. A small head (name, type, term, dates, state, students and how far the results are), the actions that fit
  the person and the state (Edit, Analysis, Publish, Print, Finish, Delete; the next step first; the exam timetable of an exam the app makes; a consolidated exam's marks; the rest under More), for a teacher first **Your subjects**
  (each subject they teach in the exam with its classes, how many results are in, a button to fill them in, and what the paper is out of, which they may change until the marks are published: `exam_work.maxmark`, refused with
  the number of marks above it; the others who teach it read who changed it from `paper_log`), then the **Grades** that take part (classes, students, how far, the mean); a grade opens `ExamGradePage`.
- **Edit** is the one page that changes an exam (no separate Setup): `exams/exam_setup.dart` for an exam the school keeps (and one made one paper at a time), the steps for an exam the app makes, the lists for a supplementary
  exam, what it is made of for a consolidated exam or a year average. The grades of an exam are listed closed with one line of what is set in each (`grade_fold.dart`: a tap opens one and closes the one that was open; "All subjects out
  of ..." for everything and one in each grade); the steps of an exam the app makes list their subjects and what they cover the same way.
- **Filling in results**: `exams/fill_results.dart` (`FillResultsPage`): a class with the subjects of its own grade, one subject of a class (students down, one column; Enter goes down, A is absent), or one student. It serves every exam
  (`exam_work.enter`). **Print** makes mark sheets for the teachers to write on (`exam_actions.dart` `markSheetTables`).
- **Test schools**: `exams/fill_marks.dart` (`fillMarks`, `mayFillMarks`): fills believable results for an exam, a grade, a class or a subject (what is empty, or everything again when asked), and takes away what it filled.
Tests: `test/exams/page_test.dart`, `list_test.dart`, `page_layout_test.dart` (320, 390, 1024, 1280 and 1920 wide, text twice), `page_menu_test.dart` (through the menu, with Back), `kept_test.dart` (the set-up),
`steps_test.dart`; `SHOTS=/some/folder flutter test test/exams/page_shots_test.dart` writes pictures (not kept in the repository).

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

## Academic years, the calendar, promotion and grading
Academics lists the school's **academic years** (`years`), newest first, the current one marked; a tap opens one year to show its terms (one is open at a time) with their dates and whether each is over, current or ahead, and a term opens its page. The + makes a year (`settings/academic/new_year_page.dart`): the name is proposed (2027, or 2026-2027 when it crosses a new year), the terms are cut from the school calendar and every date can be changed before saving; saving is one action, `terms.year`, that the school can receive twice. A term has a number and is shown as Term I, Term II (`data/term_words.dart`); the `terms.name` column is still filled for the apps that read it. A term that no year holds yet (made by an older app, or before the year reached this device) is listed in a year of its number (`settings/academic/years_data.dart`).
`settings/academic_settings.dart` gives the rows of Settings > Academics: **School calendar** (`calendar_page.dart`: trimester, semester or 1 to 6 terms, the day a year starts, each term and its holiday in days, weeks or months, with the year it gives drawn as you change them; the sums are in `calendar_math.dart`, the same as the school's), **Promotion** (`promotion_page.dart`: off at first, each year or term, when, what decides, the pass mark or grade, a grade's own way, a person confirms or it runs by itself; `promotion_run_page.dart` shows a prepared promotion class by class with the reason for each student, lets a person change anyone, confirm or undo it) and **Grading** (`grading_pages.dart`: the grades, a grade's subjects, and a scale written as rows by where each grade starts, so that it covers 0 to 100 with no gap; ready sets when a curriculum has no bands; copy to other subjects; back to the curriculum's). `data/grading.dart` is where a grade, a subject and a score give a band on this device, and `bandLabels` is a table to join to find the label of any band id (the curriculum's or the school's own); `analytics/school_grading.dart` puts the school's bands over the curriculum's scale for the analysis.
Tests: `test/academics/` (`calendar_math_test` the sums and words, `years_page_test`, `year_actions_test`, `settings_pages_test`, `promotion_run_test`, `grading_test`, `analysis_grading_test`, `layout_test` every page at 320, 390, 1024, 1280 and 1920 with the text at twice the size and targets of 44 px, `menu_test` through the menu with Back); `SHOTS=/some/folder flutter test test/academics/shots_test.dart` writes pictures (not kept in the repository).

## Results of an exam for a grade
`exams/results/grade_page.dart` (`ExamGradePage(exam, grade, stream, only)`) shows what one exam gave one grade: tabs All and one for each class, a strip of figures (students, sat, mean,
mean grade, passed, best), how the grades are spread with the strongest and weakest subjects, the classes side by side (All), and the merit list (`merit_table.dart`). The sums are
`analytics/merit.dart` and `analytics/cohort.dart`, built on the engine's lines: a one-paper subject is shown in marks, a subject with several papers as a percent; the total adds them and is
out of what they could give; when totals are out of different maximums (other subjects, a mark missing) the mean decides and the page says so; ties share a position; absent is AB, missing a dash,
never 0; a curriculum that does not rank has no positions. Rights are `analytics/rights.dart`: the office sees all, a class teacher their class, a subject teacher their subjects with no totals,
families never. `merit_pdf.dart` makes the landscape PDF (head and column heads on every page) and the spreadsheet file from the same list. `student_results.dart` (`StudentExams`) is a student's exams
by term for the student page. `fill_link.dart` holds the stand-ins for filling in results until `exams/fill_marks.dart` is joined.
Tests: `test/analytics/merit_test.dart` (by hand), `test/exams/results/page_test.dart`; `SHOTS=/some/folder flutter test test/exams/results/shots_test.dart` writes pictures (not kept in the repository).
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

## Colours of grades
A grade (A-, EE1) has one colour everywhere: the swatch chosen for it (0 to 47 of the shared grid; Console chooses for the curriculum's scale, Settings > Academics > Grading for the school's own), else the one `packages/eduxal_core/lib/src/grade_colours.dart` works out from its place in the scale (best green, through teal, blue, amber and orange, to red; grades of one letter or band stay in one family). The label is always written too. The analysis gets it from `Scale.swatchOf` / `swatchByLabel` (`analytics/model.dart`; the fixed list of colours is gone), reports and the student's lists from `BandColours` (`data/grading.dart`: the colour the grade has on the scale in force, else the row the report points at), the merit list, its PDF and the report card PDF use `GradeChip` / `pdfGradeChip`. A report a school published keeps pointing at its grade; colours are only for showing, so changing one never works a report out again. Tests: `test/grade_colours_test.dart`; pictures: `SHOTS=/some/folder flutter test test/grade_colours_shots_test.dart`.

## Edit with Save, bell times with Save, and phones with swipe navigation
- **Timetable Edit** keeps and sends nothing while it is on (`timetable/tt_edit.dart`): each drag of a line and each move of a lesson is one step; the bar has Undo, Redo (also Ctrl+Z, Ctrl+Y, Ctrl+Shift+Z), Cancel and Save.
  A move shows at once and is judged with the unsaved moves before it (`tt_move.dart` takes the book with them laid over it). Save keeps the sizes and sends the moves, each judged again against the timetable as it is then:
  what no longer fits is said and stays to decide on. Leaving (Back, the switch, another view, another part of the app through `ui/leave_guard.dart`) asks Save, Don't save or Stay. After Save a message has Undo.
- **Bell times step** (`timetable/bell_state.dart`): changes are drafts with Undo and Redo; Save keeps them, Save and continue keeps them and goes on, leaving asks. The app going to the background keeps the draft on the device (never as saved times) and it comes back. Tests: `timetable_save_test`, `timetable_edit_test`, `bell_step_test`.
- **Swipe navigation** (`eduxal_core` `swipeNavigation`, `toastHost`): with back, home and recents buttons the app keeps a strip above them; with swipe navigation there is no strip, the system bar is see-through, and no page is given the swipe line's inset. Test: `phone_swipe_test` (also in apps/staff), beside `phone_buttons_test`.

## Finance on the device (first part)
`finance/books_copy.dart` keeps the journals, their lines, the lines of a bank statement and the ticks in the school's file (`bk_*` tables), filled in the background in pages that resume (`books_keeper.dart`: when Finance opens, after connecting, after the money tables change).
`finance/books_local.dart` works out trial, ledger, cashbook, journals, journal, statement and aging from them, the same as the school's answers to the cent (`test/books_local_test.dart` against `test/fixtures/books_ledger.json`); `Books.get` asks the device first for those. The other pages still ask the school (dashboard, reports, reconciliation, checklist and the rest), and what waits on the device to be sent is not yet counted in the books: Finance is not yet fully offline.
