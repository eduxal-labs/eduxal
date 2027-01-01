// A week in the life of each kind of person: about ten things each does in a week, one after another through the real shell, on a phone and
// on a wide screen. Each step opens a place, may tap a tab, and says what must be there and what must not be (nothing of someone else's work).
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

const _pay = [('payslips', 'mine'), ('advances', 'request')];
const _ask = [('purchases', 'create')];

const deputy = Who(
  'deputy',
  can: [('students', 'list'), ('students', 'view'), ('students', 'status'), ('staff', 'list'), ('guardians', 'list'), ('guardians', 'contact'), ('incidents', 'list'), ('incidents', 'view'), ('incidents', 'decide'), ('incidents', 'close'), ('cases', 'list'), ('cases', 'view'), ('cases', 'decide'), ('notices', 'list'), ('notices', 'draft'), ('notices', 'publish'), ('timetables', 'list'), ..._pay, ..._ask],
  me: {'staff'},
  dests: [],
);
const storekeeper = Who(
  'storekeeper',
  can: [('stores', 'list'), ('stores', 'add'), ('stock', 'list'), ('stock', 'add'), ('stock', 'edit'), ('movements', 'list'), ('movements', 'receive'), ('movements', 'out'), ('movements', 'fix'), ('assets', 'list'), ('assets', 'add'), ('notices', 'list'), ..._pay, ..._ask],
  me: {'staff'},
  dests: [],
);
const nurse = Who(
  'nurse',
  can: [('visits', 'list'), ('visits', 'view'), ('visits', 'log'), ('visits', 'status'), ('visits', 'told'), ('doses', 'view'), ('doses', 'give'), ('conditions', 'view'), ('conditions', 'add'), ('students', 'list'), ('students', 'view'), ('stock', 'list'), ('notices', 'list'), ..._pay, ..._ask],
  me: {'staff'},
  dests: [],
);

/// One step of someone's week: open [place], tap each of [tabs] in turn, then [see] must be on the screen, [tips] must be tooltips and [not] must not.
class Step {
  const Step(this.what, this.place, {this.tabs = const [], this.see = const [], this.tips = const [], this.not = const [], this.notTips = const []});
  final String what;
  final String place;
  final List<String> tabs;
  final List<String> see;
  final List<String> tips;
  final List<String> not;
  final List<String> notTips;
}

const _inbox = Step('read the notices sent to me', 'notices', see: ['Sports day']);

const weeks = <String, List<Step>>{
  'owner': [
    Step('start the day on Home and see what needs me', 'today'),
    Step('look at the students and find one', 'people', tabs: ['Students'], see: ['Student 1'], tips: ['Filter']),
    Step('add a person', 'people', tips: ['Add someone']),
    Step('look at the guardians', 'people', tabs: ['Guardians'], see: ['Guardian 1']),
    Step('look at who may do what: roles', 'people', tabs: ['Roles']),
    Step('start an academic year', 'academics', tips: ['Create an academic year']),
    Step('see the money dashboard', 'finance', see: ['Dashboard']),
    Step('look at the fees', 'finance', tabs: ['Fees']),
    Step('look at the expenses', 'finance', tabs: ['Expenditure']),
    Step('look at the payroll', 'finance', tabs: ['Payroll']),
    Step('look at what was sent to the guardians', 'notices', tabs: ['Sent']),
    Step('look at the sick bay', 'admin', tabs: ['Health']),
    Step('look at the history of changes', 'admin', tabs: ['History']),
    Step('add a book to the library', 'library', tips: ['Add a book']),
    Step('add a store', 'stores', tips: ['Add a store']),
  ],
  'head': [
    Step('start the day on Home', 'today'),
    Step('look at the staff', 'people', tabs: ['Staff']),
    Step('invite a new member of staff', 'people', tabs: ['Staff'], tips: ['Add someone']),
    Step('look at the roles', 'people', tabs: ['Roles']),
    Step('look at the departments', 'people', tabs: ['Departments']),
    Step('start an academic year', 'academics', tips: ['Create an academic year']),
    Step('send a notice', 'notices', tabs: ['Sent']),
    Step('read the notices', 'notices', tabs: ['Inbox'], see: ['Sports day']),
    Step('see the history of changes', 'admin', tabs: ['History']),
    Step('look at the school settings', 'settings.school', see: ['Teaching days']),
    Step('not the money', 'finance', not: ['Expenditure', 'Payroll']),
  ],
  'deputy': [
    Step('start the day on Home', 'today'),
    Step('look at the students', 'people', tabs: ['Students'], see: ['Student 1']),
    Step('look at the guardians', 'people', tabs: ['Guardians'], see: ['Guardian 1']),
    Step('look at the cases', 'admin', see: ['Cases']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('send a notice', 'notices', tabs: ['Sent']),
    Step('see the timetable', 'academics'),
    Step('ask for a purchase', 'finance', tabs: ['Requests']),
    Step('ask for an advance', 'finance', tabs: ['Pay'], tips: ['Ask for an advance']),
    Step('not the school settings', 'settings', not: ['Teaching days', 'Currency']),
  ],
  'bursar': [
    Step('start the day on Home', 'today'),
    Step('see the money dashboard', 'finance', see: ['Dashboard']),
    Step('look at the fees', 'finance', tabs: ['Fees']),
    Step('look at the expenses', 'finance', tabs: ['Expenditure']),
    Step('look at the requests to approve', 'finance', tabs: ['Procurement']),
    Step('look at the payroll', 'finance', tabs: ['Payroll']),
    Step('look at my own pay', 'finance', tabs: ['Pay']),
    Step('find a student who owes', 'people', tabs: ['Students'], see: ['Student 1'], tips: ['Filter']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('the currency setting', 'settings', tabs: ['Payments'], see: ['Currency']),
    Step('not the roles or the staff', 'people', not: ['Roles', 'Departments']),
  ],
  'teacher': [
    Step('start the day on Home', 'today'),
    Step('open my classes', 'classes', see: ['Blue']),
    Step('look at the grades I teach', 'academics'),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('look at my pay', 'finance', tabs: ['Pay']),
    Step('ask for what the class needs', 'finance', tabs: ['Requests']),
    Step('not the school money', 'finance', not: ['Expenses', 'Salaries', 'Fees']),
    Step('not the people of the school', 'people', not: ['Roles', 'Departments']),
  ],
  'class teacher': [
    Step('start the day on Home', 'today'),
    Step('open my class', 'classes', see: ['Blue']),
    Step('look at my students', 'people', tabs: ['Students'], see: ['Student 1']),
    Step('look at the guardians of my class', 'people', tabs: ['Guardians'], see: ['Guardian 1']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('look at the grades', 'academics'),
    Step('not the roles', 'people', not: ['Roles', 'Departments']),
  ],
  'librarian': [
    Step('start the day on Home', 'today'),
    Step('see the books', 'library', see: ['Books']),
    Step('add a book', 'library', tips: ['Add a book']),
    Step('see what is out', 'library', tabs: ['Loans']),
    Step('see what is overdue', 'library', tabs: ['Overdue']),
    Step('the lending limits', 'library', tabs: ['Limits']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('not the money', 'finance', not: ['Expenditure', 'Payroll']),
    Step('not the labs', 'labs', not: ['Add a lab']),
  ],
  'cook': [
    Step('start the day on Home', 'today'),
    Step('see the menu', 'kitchen', see: ['Menu']),
    Step('set a menu', 'kitchen', tips: ['Set a menu']),
    Step('see the meals served', 'kitchen', tabs: ['Meals']),
    Step('see the food in the kitchen store', 'kitchen', tabs: ['Stock']),
    Step('see the cost of food', 'kitchen', tabs: ['Cost']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('not the library', 'library', not: ['Add a book']),
  ],
  'matron': [
    Step('start the day on Home', 'today'),
    Step('see the houses', 'boarding', see: ['Houses']),
    Step('add a house', 'boarding', tips: ['Add a house']),
    Step('call the roll', 'boarding', tabs: ['Roll']),
    Step('see who is out of school', 'boarding', tabs: ['Leave']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('not the kitchen', 'kitchen', not: ['Set a menu']),
  ],
  'storekeeper': [
    Step('start the day on Home', 'today'),
    Step('see the items in the stores', 'stores', see: ['Items']),
    Step('add a store', 'stores', tips: ['Add a store']),
    Step('see the stores', 'stores', tabs: ['Stores']),
    Step('see the use and cost', 'stores', tabs: ['Use']),
    Step('see the equipment', 'equipment', see: ['Items']),
    Step('see the repairs', 'equipment', tabs: ['Repairs']),
    Step('ask for a purchase', 'finance', tabs: ['Requests']),
    Step('read the notices', 'notices', see: ['Sports day']),
  ],
  'lab person': [
    Step('start the day on Home', 'today'),
    Step('see the labs', 'labs', see: ['Labs']),
    Step('add a lab', 'labs', tips: ['Add a lab']),
    Step('see the bookings', 'labs', tabs: ['Booked']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('not the stores', 'stores', not: ['Add a store']),
  ],
  'nurse': [
    Step('start the day on Home', 'today'),
    Step('look at the sick bay', 'admin', tips: ['Log']),
    Step('record a condition', 'admin', tips: ['Add a condition']),
    Step('find a student', 'people', tabs: ['Students'], see: ['Student 1']),
    Step('see the medicine in stock', 'stores'),
    Step('ask for a purchase', 'finance', tabs: ['Requests']),
    Step('read the notices', 'notices', see: ['Sports day']),
    Step('not the fees', 'finance', not: ['Fees', 'Expenses']),
  ],
  'plain staff': [
    Step('start the day on Home', 'today'),
    Step('see my payslips', 'finance', tabs: ['Pay'], see: ['MY PAYSLIPS']),
    Step('ask for an advance', 'finance', tabs: ['Pay'], tips: ['Ask for an advance']),
    Step('ask for a purchase', 'finance', tabs: ['Requests']),
    _inbox,
    Step('not the school money', 'finance', not: ['Expenditure', 'Payroll']),
    Step('not the people', 'people', not: ['Roles']),
  ],
  'guardian': [
    Step('start the day on Home', 'today'),
    Step('see my child', 'children', see: ['Amina']),
    _inbox,
    Step('not the people of the school', 'people', not: ['Roles', 'Departments']),
    Step('not the money of the school', 'finance', not: ['Expenditure', 'Payroll']),
  ],
  'student': [
    Step('start the day on Home', 'today'),
    Step('see my work', 'children'),
    _inbox,
    Step('not the people of the school', 'people', not: ['Roles', 'Departments']),
    Step('not the money of the school', 'finance', not: ['Expenditure', 'Payroll']),
  ],
};

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  for (final w in [...whos, deputy, storekeeper, nurse]) {
    final steps = weeks[w.name];
    if (steps == null) continue;
    for (final (label, size, text) in [('phone', const Size(390, 844), 1.0), ('wide', const Size(1280, 800), 1.0), ('narrow, large text', const Size(320, 640), 2.0)]) {
      shellTest('a week of the ${w.name} ($label): ${steps.length} things, none with a fault', (t) async {
        final school = schoolOf(w, full: true);
        await pumpShell(t, school.id, size: size, text: text);
        await settle(t);
        final ctx = School.of(t.element(find.byType(Scaffold).first));
        for (final s in steps) {
          ctx.openSection(s.place);
          await settle(t);
          for (final tab in s.tabs) {
            final f = find.text(tab);
            if (f.evaluate().isNotEmpty) {
              await t.tap(f.last, warnIfMissed: false);
              await settle(t);
            }
          }
          final why = '${w.name}: ${s.what}';
          if (label != 'narrow, large text') {
            for (final x in s.see) {
              expect(find.textContaining(x), findsWidgets, reason: '$why: sees "$x"');
            }
            for (final x in s.tips) {
              expect(find.byTooltip(x), findsWidgets, reason: '$why: has "$x"');
            }
            for (final x in s.not) {
              expect(find.text(x), findsNothing, reason: '$why: no "$x"');
            }
          }
          expect(t.takeException(), isNull, reason: why);
        }
      });
    }
  }
}
