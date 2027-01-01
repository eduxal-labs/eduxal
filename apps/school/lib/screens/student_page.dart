// ONE student page, for staff and for teachers: the picture, name, admission number and class, the actions as icons with a word
// (the most used first, the rest under More), then tabs: Overview, Guardians, Subjects, Exams, Assessments, Assignments, Homework.
// It shows what the person's rights allow: the school's device holds only the rows this person may see, and each button is asked of the
// school's rules. A tab loads only when it is opened, and the page comes back on the tab it was left on. (The page of a guardian and of
// the student themselves are children*.dart.)

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart' show Place, Scope;
import '../data/ids.dart';
import '../idcard/idcard_view.dart' show StudentIdPage, mayShowIdCard;
import '../ui/kit.dart';
import '../ui/photo.dart';
import '../ui/scope.dart';
import 'boarding_house.dart' show placeStudent;
import 'class_board.dart' show ClassScroll;
import 'children_screens.dart' show After;
import 'classes_data.dart' show streamName;
import 'file_queue.dart' show pendingFor, queueChanged;
import 'office_a_common.dart';
import 'office_a_students.dart' show genders, guardianKinds, pendingLinks, studentStatus;
import 'office_students.dart' show studentTables;
import 'records_data.dart' show boardingOn;
import 'records_kit.dart' show RIcons;
import 'student_edit.dart' show mayEditStudent, openStudentEdit;
import 'student_manage.dart';
import 'student_tabs.dart';
import 'transfers.dart';

/// The tab each student was left on while the app is open (key: the student's id).
final Map<String, String> studentTabMemory = {};

/// What the head of the page (and the tabs that share it) need: read once for the page.
class StudentHead {
  StudentHead({
    required this.st,
    required this.places,
    required this.guardians,
    required this.ids,
    required this.pending,
    required this.waitPlaces,
    required this.transfer,
    required this.bed,
  });
  final Map<String, Object?>? st;
  final List<Map<String, Object?>> places;
  final List<Map<String, Object?>> guardians;
  final List<Map<String, Object?>> ids;
  final List<dynamic> pending;
  final Set<String> waitPlaces;
  final Transfer? transfer;
  final Map<String, Object?>? bed;

  Map<String, Object?>? get current => places.where((p) => p['left'] == null).firstOrNull;
}

class StudentPage extends StatefulWidget {
  const StudentPage({super.key, required this.student, this.stream, this.release = false, this.tab});
  final String student;

  /// The class the person came from (a teacher's class page); the student's own class now when not given.
  final String? stream;

  /// Development: open "Transfer to another school" once the page is up.
  final bool release;

  /// The tab to open on; else the one it was left on.
  final String? tab;

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  late String _tab = widget.tab ?? studentTabMemory[widget.student] ?? 'overview';

  @override
  void didUpdateWidget(StudentPage old) {
    super.didUpdateWidget(old);
    // a link that asks for another tab, or for another student, is followed
    if (old.student != widget.student || (widget.tab != null && old.tab != widget.tab)) _tab = widget.tab ?? studentTabMemory[widget.student] ?? 'overview';
  }

  void _pick(String v) {
    studentTabMemory[widget.student] = v;
    setState(() => _tab = v);
  }

  String get student => widget.student;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(student);
    // a photo waiting on this device changes the page too, though no row of the school did
    return ValueListenableBuilder<int>(
      valueListenable: queueChanged,
      builder: (context, _, _) => SchoolWatch<StudentHead>(
        tables: {...studentTables, 'beds', 'cubes', 'houses', 'keeping'},
        query: (db, s) => StudentHead(
          st: db.first('SELECT st.* FROM students st WHERE st.id = ?', [id]),
          places: db.select('SELECT stream, joined, "left" FROM placements WHERE student = ? ORDER BY joined DESC', [id]),
          guardians: db.select(
            'SELECT g.*, u.name, u.phone, m.status AS member FROM guardians g JOIN users u ON u.id = g.user LEFT JOIN memberships m ON m.user = g.user WHERE g.student = ? ORDER BY g."primary" DESC, u.name',
            [id],
          ),
          ids: db.select('SELECT scheme, value FROM identifiers WHERE student = ? ORDER BY scheme', [id]),
          pending: pendingLinks(db, student),
          waitPlaces: waitingIds(db, 'placements'),
          transfer: transferFor(db, student),
          bed: db.first('SELECT b.id, h.name AS hname, c.name AS cname FROM beds b JOIN cubes c ON c.id = b.cube JOIN houses h ON h.id = c.house WHERE b.student = ? AND b."left" IS NULL', [id]),
        ),
        builder: (context, d) => _page(context, s, d),
      ),
    );
  }

  Widget _page(BuildContext context, SchoolCtx s, StudentHead d) {
    final st = d.st;
    final wide = isWide(context);
    if (st == null) {
      return const DrillPage(title: 'Student', children: [Note('This student is no longer on this device.', tint: Tint.muted)]);
    }
    final name = st['name'] as String;
    final a = s.access;
    final current = d.current;
    final stream = current == null ? null : hexOf(current['stream']);
    final klass = stream == null ? 'No class' : streamName(s.db, stream);
    final chain = <Place>[(scope: Scope.student, object: student), if (stream != null) (scope: Scope.stream, object: stream)];
    final status = (st['status'] as int?) ?? 0;
    final canMove = a.can('placements', current == null ? 'place' : 'move', chain);
    final canEnd = current != null && a.can('placements', 'end', chain) && s.db.value('SELECT subject FROM streams WHERE id = ?', [current['stream']]) == null;
    final canDelete = a.can('students', 'delete', chain);
    final canPhoto = a.can('students', 'photo', chain);
    final waitingPhoto = pendingFor(s.sync, 'students/$student/photo');
    final hasPhoto = waitingPhoto != null ? !waitingPhoto.remove : st['photo'] != null;
    final canStatus = a.can('students', 'status', chain);
    final canRelease = status == 0 && d.transfer?.open != true && a.can('transfers', 'release', chain);
    final boarding = boardingOn(s.db);
    final boarder = st['lodging'] == 1 || (st['lodging'] == null && d.bed != null);
    final canLodge = boarding && status == 0 && a.can('students', 'lodging', chain);
    final canPlaceBed = boarding && status == 0 && boarder && d.bed == null && (a.can('beds', 'place', chain) || a.can('beds', 'fill', chain));
    final caller = d.guardians.where((g) => ((g['phone'] as String?) ?? '').isNotEmpty).firstOrNull;

    // the most used first; the rest go under More (a danger one last)
    final actions = <Tip>[
      if (caller != null) Tip(icon: Icons.call_outlined, label: 'Call', hint: 'Call ${caller['name']}', onPressed: () => callGuardian(context, '${caller['name']}', '${caller['phone']}')),
      if (mayEditStudent(s, student, stream)) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => openStudentEdit(context, student)),
      if (canMove) Tip(icon: Icons.swap_horiz, label: current == null ? 'Place in class' : 'Move class', onPressed: () => moveStudent(context, student, name, stream)),
      if (mayShowIdCard(s, student, chain)) Tip(icon: LucideIcons.idCard, label: 'ID', onPressed: () => go(context, StudentIdPage(student: student))),
      if (canPhoto) Tip(icon: Icons.photo_camera_outlined, label: hasPhoto ? 'Change photo' : 'Add a photo', onPressed: () => changeStudentPhoto(context, student: student, name: name)),
      if (canPhoto && hasPhoto) Tip(icon: LucideIcons.imageOff, label: 'Remove photo', onPressed: () => removeStudentPhoto(context, student: student, name: name)),
      if (canLodge) Tip(icon: RIcons.bed, label: 'Day or boarding', onPressed: () => changeLodging(context, student, name, boarder, d.bed != null)),
      if (canPlaceBed) Tip(icon: LucideIcons.bedDouble, label: 'Place in a cube', onPressed: () => placeStudent(context, student, name)),
      if (canRelease) Tip(icon: LucideIcons.arrowRightLeft, label: 'Transfer', onPressed: () => openRelease(context, student: student, name: name)),
      if (canEnd) Tip(icon: LucideIcons.logOut, label: 'Take out of class', danger: true, onPressed: () => endClass(context, student, name, stream!)),
      if (canStatus) Tip(icon: Icons.flag_outlined, label: 'Status', danger: true, onPressed: () => changeStatus(context, student, name, status)),
      if (canDelete) Tip(icon: LucideIcons.trash2, label: 'Delete', danger: true, onPressed: () => deleteWrongAdmission(context, student, name, d.places, d.guardians, d.ids)),
    ];

    final tab = studentTabList.any((t) => t.key == _tab) ? _tab : 'overview';
    final body = switch (tab) {
      'guardians' => GuardiansTab(student: student, name: name, stream: stream, head: d),
      'subjects' => SubjectsTab(student: student, stream: stream),
      'exams' => ExamsTab(student: student),
      'assessments' => WorkTab(student: student, kind: WorkKind.assessments),
      'assignments' => WorkTab(student: student, kind: WorkKind.assignments),
      'homework' => WorkTab(student: student, kind: WorkKind.homework),
      _ => OverviewTab(student: student, name: name, stream: stream, head: d),
    };
    final hero = DetailHero(
      leading: StudentPhoto(student: student, name: name, size: wide ? 56 : 72, stamp: st['photo'] as int?),
      title: name,
      subtitle: status == 0 ? '$klass · admission ${st['number']}' : '${studentStatus[status] ?? 'Not active'} · admission ${st['number']}',
      closeRoom: false,
    );
    final top = <Widget>[
      if (wide) ...[const Align(alignment: Alignment.centerLeft, child: BackSquare()), const SizedBox(height: 14)],
      hero,
      DetailActions(actions, keep: wide ? 6 : 4),
      const SizedBox(height: 4),
    ];
    final content = ClassScroll(
      top: top,
      tabs: StudentTabBar(value: tab, onChanged: _pick),
      tabsExtent: wide ? 56 : 64,
      body: TabBody(id: tab, child: Padding(padding: const EdgeInsets.only(top: 6), child: StudentTabFrame(tab: tab, child: body))),
    );
    final page = wide
        ? Scaffold(body: content)
        : Scaffold(
            appBar: AppBar(
              leadingWidth: 68,
              leading: Navigator.of(context).canPop() ? const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())) : null,
              title: Text('Student', style: Ex.heading(size: 17)),
            ),
            body: content,
          );
    return widget.release ? After(when: canRelease, run: (c) => openRelease(c, student: student, name: name), child: page) : page;
  }
}

/// Asks, then opens the phone app to call a guardian (calls are not made through Eduxal).
Future<void> callGuardian(BuildContext context, String name, String phone) async {
  final ok = await confirm(context, title: 'Call $name?', body: '$phone\n\nThis opens your phone app. Calls are not made through Eduxal.', yes: 'Call');
  if (ok) await launchUrl(Uri.parse('tel:${phone.replaceAll(' ', '')}'));
}

/// The words for a guardian's relation and the student's gender, for the tabs.
String guardianKind(Object? k) => guardianKinds[k] ?? 'Guardian';
String genderWord(Object? g) => genders[g] ?? 'Not given';
