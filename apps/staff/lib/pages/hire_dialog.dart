// Add staff in three short steps, as the web's HireDialog: Teacher or Staff, then only a phone number,
// then only what is missing. A number that already has an Eduxal account shows that person, so nobody
// retypes their details; a new number asks for the name too. Teachers need a licence number and issuer.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../phone_field.dart';
import '../session.dart';
import 'staff_shared.dart';

/// A curriculum node to hire onto: they become a member there (relationship: head, member, …).
typedef HireNode = ({int scope, String object, String name});

/// Resolves the new staff member's id, or null when closed. With [node], the person is added to that curriculum
/// node with [relationship]; someone already on staff only gets the relationship.
Future<String?> showHire(BuildContext context, {String? department, HireNode? node, int? relationship, String? relationshipName}) =>
    showSheet<String>(context, (c) => _Hire(department: department, node: node, relationship: relationship, relationshipName: relationshipName));

enum _Kind { teacher, staff }

class _Hire extends StatefulWidget {
  const _Hire({this.department, this.node, this.relationship, this.relationshipName});
  final String? department;
  final HireNode? node;
  final int? relationship;
  final String? relationshipName;
  @override
  State<_Hire> createState() => _HireState();
}

class _HireState extends State<_Hire> {
  _Kind? _kind;
  String _country = 'KE';
  final _local = TextEditingController();
  final _name = TextEditingController();
  final _title = TextEditingController();
  final _license = TextEditingController();
  final _issuer = TextEditingController();
  final _find = TextEditingController();
  late String _department = widget.department ?? '';

  /// The lookup answer; null until looked up.
  Json? _look;
  String? _error;
  bool _busy = false;

  List<Json> get _countries => phoneCountries(session.countries.value);
  String get _phone => fullPhone(_countries, _country, _local.text);
  bool get _teacher => _kind == _Kind.teacher;
  Json? get _user => _look?.obj('user');
  Json? get _staff => _look?.obj('staff');
  bool get _onStaff => _staff != null && _staff!.i('status') <= 1;
  bool get _hasLicence => (_staff?.s('license') ?? '').isNotEmpty;

  /// Already on staff and hiring onto a node: only the relationship is added.
  bool get _addOnly => _onStaff && widget.node != null;
  bool get _ready =>
      _look != null &&
      (_addOnly ||
          !_onStaff &&
              _title.text.trim().isNotEmpty &&
              (_user != null || _name.text.trim().isNotEmpty) &&
              (!_teacher || _hasLicence || (_license.text.trim().isNotEmpty && _issuer.text.trim().isNotEmpty)));

  @override
  void initState() {
    super.initState();
    for (final c in [_local, _name, _title, _license, _issuer, _find]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_local, _name, _title, _license, _issuer, _find]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _lookup() async {
    if (!phoneLooksRight(_phone)) return setState(() => _error = 'Enter the phone number without the country code, e.g. 712 345 678.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await api.lookupStaff(_phone);
      final s = r.obj('staff');
      if ((s?.s('license') ?? '').isNotEmpty) {
        _license.text = s!.str('license');
        _issuer.text = s.s('issuer') ?? '';
      }
      if ((s?.s('title') ?? '').isNotEmpty && _title.text.isEmpty) _title.text = s!.str('title');
      setState(() => _look = r);
    } catch (e) {
      setState(
        () => _error = e is ApiError && e.code == 'unsupported_country'
            ? 'Eduxal does not serve that country yet.'
            : e is ApiError && e.code == 'invalid_phone'
            ? 'That phone number does not look right.'
            : errorText(e),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _hire() async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final name = _user?.str('name') ?? _name.text.trim();
      final node = widget.node;
      final r = await api.hire({
        'phone': _look!.str('phone'),
        'kind': _teacher ? 1 : 0,
        'title': _addOnly ? _staff!.str('title') : _title.text.trim(),
        if (node != null) 'node': {'scope': node.scope, 'object': node.object},
        if (node != null && widget.relationship != null) 'relationship': widget.relationship,
        if (_user == null) 'name': _name.text.trim(),
        if (_teacher && _license.text.trim().isNotEmpty && _issuer.text.trim().isNotEmpty) ...{'license': _license.text.trim(), 'issuer': _issuer.text.trim()},
        if (_department.isNotEmpty) 'department': _department,
      });
      final as = (widget.relationshipName ?? 'member').toLowerCase();
      toast(
        r.b('existing')
            ? '$name is now $as of ${node?.name ?? 'this place'}'
            : node != null
            ? '$name added to ${node.name} as $as${_user == null ? '. They can sign in with this number.' : ''}'
            : '$name added as ${_title.text.trim()}',
      );
      session.refreshStaff();
      if (mounted) Navigator.of(context).pop(r.s('id'));
    } catch (e) {
      setState(() {
        _busy = false;
        _error = e is ApiError && e.code == 'license_taken'
            ? 'Another staff member already has this licence number.'
            : e is ApiError && e.code == 'already_staff'
            ? 'They are already on staff.'
            : errorText(e);
      });
    }
  }

  /// Someone already on Eduxal staff goes onto the node or department with one tap: no phone number to type again.
  Future<void> _pick(Json p) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final node = widget.node;
      final r = await api.hire({
        'phone': p.str('phone'),
        'kind': 0,
        'title': p.s('title') ?? 'Staff',
        if (node != null) 'node': {'scope': node.scope, 'object': node.object},
        if (node != null && widget.relationship != null) 'relationship': widget.relationship,
        if (_department.isNotEmpty) 'department': _department,
      });
      toast('${p.str('name')} is now ${(widget.relationshipName ?? 'member').toLowerCase()} of ${node?.name ?? 'this department'}');
      session.refreshStaff();
      if (mounted) Navigator.of(context).pop(r.s('id'));
    } catch (e) {
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  void _changeNumber() => setState(() {
    _look = null;
    _error = null;
  });

  String get _heading => _kind == null ? 'Add to the team' : (_teacher ? 'Add a teacher' : 'Add staff');

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (_kind != null) ...[
              IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.chevron_left, size: 20),
                onPressed: () => _look != null
                    ? _changeNumber()
                    : setState(() {
                        _kind = null;
                        _error = null;
                      }),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(child: Text(_heading, style: Ex.heading(size: 20))),
            IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.node != null) _intro('They join ${widget.node!.name} as ${(widget.relationshipName ?? 'member').toLowerCase()}.'),
        ...(_kind == null
            ? _kinds()
            : _look == null
            ? _phoneStep()
            : _details()),
      ],
    ),
  );

  Widget _intro(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(t, style: Ex.text(size: 14, color: Ex.muted, height: 1.45)),
  );

  Widget _label(String t, {bool optional = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: t),
          if (optional)
            TextSpan(
              text: ' (optional)',
              style: Ex.text(size: 13, color: Ex.muted),
            ),
        ],
      ),
      style: Ex.text(size: 14, weight: FontWeight.w600),
    ),
  );

  Widget _field(String label, TextEditingController c, {String? hint, int max = 100, bool autofocus = false, bool optional = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, optional: optional),
        TextField(
          controller: c,
          autofocus: autofocus,
          maxLength: max,
          decoration: InputDecoration(hintText: hint, counterText: ''),
          onSubmitted: (_) => _hire(),
        ),
      ],
    ),
  );

  Widget? _errorLine([String? text]) {
    final t = text ?? _error;
    if (t == null) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 16, color: Ex.redInk),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t, style: Ex.text(size: 14, color: Ex.redInk)),
          ),
        ],
      ),
    );
  }

  Widget _kindTile(_Kind k, IconData icon, String title, String body) => Material(
    color: Ex.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: Ex.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => setState(() => _kind = k),
      hoverColor: Ex.paper2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            RowIcon(icon, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Ex.text(size: 15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(body, style: Ex.mutedSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Staff already on Eduxal, searchable, shown first when adding to a place. What the list holds is what the server lets this person see.
  List<Widget> _existing() {
    if (widget.node == null && _department.isEmpty) return const [];
    final people = session.staffList.value.where((p) => p.i('status') <= 1 && (p.s('phone') ?? '').isNotEmpty).toList();
    if (people.isEmpty) return const [];
    final q = _find.text.trim().toLowerCase();
    final shown = people.where((p) => q.isEmpty || '${p.str('name')} ${p.s('title') ?? ''}'.toLowerCase().contains(q)).take(6).toList();
    return [
      _label('Already on staff'),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: _find,
          decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search, size: 18)),
        ),
      ),
      if (shown.isEmpty) _intro('No one on staff matches.'),
      for (final p in shown)
        LineTile(
          leading: Initials(name: p.str('name'), size: 36),
          title: Text(p.str('name')),
          subtitle: Text(p.s('title') ?? 'Staff'),
          onTap: _busy ? null : () => _pick(p),
        ),
      ?_errorLine(),
      const SizedBox(height: 14),
      _label('Someone new'),
    ];
  }

  List<Widget> _kinds() => [
    ..._existing(),
    _intro('Who are you adding?'),
    _kindTile(_Kind.teacher, LucideIcons.book, 'Teacher', 'Writes or reviews lessons. Needs a teaching licence.'),
    const SizedBox(height: 10),
    _kindTile(_Kind.staff, LucideIcons.user, 'Staff', 'Support, sales, finance and everyone else.'),
  ];

  List<Widget> _phoneStep() => [
    _intro("Enter their phone number. If they already have an Eduxal account, we'll fill in their details."),
    _label('Phone number'),
    ValueListenableBuilder(
      valueListenable: session.countries,
      // Find sits beside the number as an icon button (Geek, Dec 26: no wordy find buttons).
      builder: (context, _, _) => Row(
        children: [
          Expanded(
            child: PhoneField(
              countries: _countries,
              country: _country,
              onCountry: (c) => setState(() => _country = c),
              controller: _local,
              autofocus: true,
              onSubmitted: (_) => _lookup(),
            ),
          ),
          const SizedBox(width: 8),
          _busy
              ? const SizedBox(
                  width: 40,
                  height: 40,
                  child: Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : Tip(icon: LucideIcons.search, label: 'Find', primary: true, onPressed: phoneLooksRight(_phone) ? _lookup : null),
        ],
      ),
    ),
    const SizedBox(height: 12),
    ?_errorLine(),
    Text("To protect people's privacy, each person can look up a limited number of numbers a day without adding them.", style: Ex.mutedSmall),
  ];

  Widget _person() {
    final u = _user;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Ex.line),
      ),
      child: Row(
        children: [
          if (u != null) PersonAvatar(name: u.str('name'), id: u.s('id'), photo: u.n('photo'), size: 40) else const RowIcon(LucideIcons.userPlus),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u?.str('name') ?? _look!.str('phone'), style: Ex.text(size: 15, weight: FontWeight.w600)),
                Text(u != null ? '${_look!.str('phone')} · has an Eduxal account' : 'No Eduxal account yet. One is made for them.', style: Ex.mutedSmall),
              ],
            ),
          ),
          Tip(icon: Icons.edit_outlined, label: 'Change', size: 18, onPressed: _changeNumber),
        ],
      ),
    );
  }

  List<Widget> _details() {
    final deps = session.departmentList.value;
    final s = _staff;
    return [
      _person(),
      if (_user == null) _field('Full name', _name, autofocus: true),
      if (_user == null)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            'This number has no Eduxal account yet. Adding them creates an invited account; they sign in with this number on WhatsApp.',
            style: Ex.mutedSmall,
          ),
        ),
      if (_addOnly)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            '${_user?.str('name') ?? 'They'} is already on staff (${s!.str('title')}). They will be added to ${widget.node!.name} as ${(widget.relationshipName ?? 'member').toLowerCase()}.',
            style: Ex.mutedSmall,
          ),
        )
      else if (_onStaff)
        _errorLine('${_user?.str('name') ?? 'They'} is already on staff (${(staffStatus[s!.i('status')]?.$1 ?? 'Active').toLowerCase()}, ${s.str('title')}).')!
      else ...[
        _field('Job title', _title, hint: _teacher ? 'Mathematics reviewer' : 'Support lead', autofocus: _user != null),
        if (_teacher && !_hasLicence)
          Row(
            // Inputs line up when the longer label wraps on a phone.
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: _field('Teaching licence number', _license, max: 60)),
              const SizedBox(width: 10),
              Expanded(child: _field('Issued by', _issuer, hint: 'TSC-KE', max: 60)),
            ],
          ),
        if (_teacher && _hasLicence)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text('Licence ${_license.text}${_issuer.text.isNotEmpty ? ', issued by ${_issuer.text}' : ''} is already on file.', style: Ex.mutedSmall),
          ),
        if (deps.isNotEmpty && widget.node == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Department', optional: true),
                SelectBox<String>(
                  label: null,
                  value: deps.any((d) => d.str('id') == _department) ? _department : '',
                  options: [('', 'None'), for (final d in deps) (d.str('id'), d.str('name'))],
                  onChanged: (v) => setState(() => _department = v),
                ),
              ],
            ),
          ),
      ],
      ?_errorLine(),
      const SizedBox(height: 4),
      // One icon button at the bottom right (Geek, Dec 26: not a big button naming everything). Close is the ×.
      Align(
        alignment: Alignment.centerRight,
        child: Tip(icon: LucideIcons.userPlus, label: 'Add', primary: true, onPressed: _busy || !_ready ? null : _hire),
      ),
    ];
  }
}
