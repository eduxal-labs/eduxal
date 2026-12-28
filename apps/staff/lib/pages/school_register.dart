// Register a school, as the web's RegisterSchool: the owner is found from their phone number. An existing
// Eduxal account shows that person (nothing to retype); a new number asks only for their name and invites them.
// Add an owner on the school sheet uses the same lookup.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../phone_field.dart';
import '../session.dart';
import 'staff_shared.dart';

/// Opens the register dialog; resolves the new school, or null when closed.
Future<Json?> showRegisterSchool(BuildContext context) => showSheet<Json>(context, (c) => const _Register());

/// Opens the add-owner dialog for [school]; resolves true once an owner was added.
Future<bool?> showAddOwner(BuildContext context, String school) => showSheet<bool>(context, (c) => _AddOwner(school: school));

/// The owner's phone, looked up as soon as it is complete (users.search, else the limited staff lookup).
class _Owner extends ChangeNotifier {
  _Owner() {
    local.addListener(_changed);
    name.addListener(notifyListeners);
  }
  String dial = 'KE'; // the phone's country, which may differ from the school's
  final local = TextEditingController();
  final name = TextEditingController();

  /// Not looked up yet: [looked] false. Looked up: [user] is the account, or null for a new number.
  bool looked = false;
  bool looking = false;
  Json? user;
  Timer? _timer;
  String _asked = '';

  List<Json> get countries => phoneCountries(session.countries.value);
  String get phone => fullPhone(countries, dial, local.text);
  bool get phoneOk => local.text.replaceAll(RegExp(r'\D'), '').length >= 6 && phoneLooksRight(phone);
  bool get ready => phoneOk && looked && (user != null || name.text.trim().isNotEmpty);
  Json get value => {'phone': phone, if (user == null) 'name': name.text.trim()};

  void setDial(String c) {
    if (c == dial) return;
    dial = c;
    _changed();
  }

  String _last = '';
  void _changed() {
    final p = phone;
    if (p == _last) return;
    _last = p;
    _timer?.cancel();
    looked = false;
    looking = false;
    user = null;
    notifyListeners();
    if (!phoneOk) return;
    _timer = Timer(const Duration(milliseconds: 450), () => _lookup(p));
  }

  Future<void> _lookup(String p) async {
    _asked = p;
    looking = true;
    notifyListeners();
    Json? found;
    try {
      if (session.canAny('users', 'search')) {
        final items = (await api.users(phone: p, limit: 1)).list('items');
        found = items.firstOrNull;
      } else if (session.canAny('employments', 'hire')) {
        found = (await api.lookupStaff(p)).obj('user');
      }
    } catch (_) {
      found = null; // can't look up: ask for the name, the API matches by phone anyway
    }
    if (_asked != p || _disposed) return;
    user = found;
    looked = true;
    looking = false;
    notifyListeners();
  }

  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    local.dispose();
    name.dispose();
    super.dispose();
  }
}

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

Widget _field(String label, TextEditingController c, {String? hint, String? help, int max = 100, bool autofocus = false, bool optional = false}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label(label, optional: optional),
      TextField(
        controller: c,
        autofocus: autofocus,
        maxLength: max,
        decoration: InputDecoration(hintText: hint, counterText: ''),
      ),
      if (help != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(help, style: Ex.mutedSmall),
        ),
    ],
  ),
);

Widget _head(BuildContext context, String title) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: Row(
    children: [
      Expanded(child: Text(title, style: Ex.heading(size: 20))),
      IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 18)),
    ],
  ),
);

Widget? _errorLine(String? t) => t == null
    ? null
    : Padding(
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

Widget _actions(
  BuildContext context, {
  required bool busy,
  required bool ready,
  required String label,
  required String busyLabel,
  required VoidCallback onSubmit,
}) => Wrap(
  alignment: WrapAlignment.end,
  spacing: 10,
  runSpacing: 10,
  children: [
    OutlinedButton(onPressed: busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
    FilledButton(onPressed: busy || !ready ? null : onSubmit, child: Text(busy ? busyLabel : label)),
  ],
);

/// Phone field, then the person found (or the invite card and a name field).
class _OwnerPicker extends StatelessWidget {
  const _OwnerPicker({required this.o, required this.label});
  final _Owner o;
  final String label;

  Widget _card(Widget lead, String title, String sub) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Ex.line),
    ),
    child: Row(
      children: [
        lead,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Ex.text(size: 15, weight: FontWeight.w600)),
              Text(sub, style: Ex.mutedSmall),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final u = o.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(label),
        ValueListenableBuilder(
          valueListenable: session.countries,
          builder: (context, _, _) => PhoneField(countries: o.countries, country: o.dial, onCountry: o.setDial, controller: o.local),
        ),
        const SizedBox(height: 12),
        if (o.looking)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('Looking up the owner…', style: Ex.mutedSmall),
          ),
        if (!o.looking && o.looked && u != null)
          _card(PersonAvatar(name: u.str('name'), id: u.s('id'), photo: u.n('photo'), size: 40), u.str('name'), '${o.phone} · becomes the owner'),
        if (!o.looking && o.looked && u == null) ...[
          _card(const RowIcon(LucideIcons.userPlus), o.phone, 'No Eduxal account yet. They are invited as the owner.'),
          _field("Owner's name", o.name, autofocus: true),
        ],
      ],
    );
  }
}

class _Register extends StatefulWidget {
  const _Register();
  @override
  State<_Register> createState() => _RegisterState();
}

class _RegisterState extends State<_Register> {
  final _name = TextEditingController();
  final _slug = TextEditingController();
  final _county = TextEditingController();
  String _country = 'KE';
  String _kind = '0';
  bool _test = false;
  final _o = _Owner();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _slug, _county]) {
      c.addListener(() => setState(() {}));
    }
    _o.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_name, _slug, _county]) {
      c.dispose();
    }
    _o.dispose();
    super.dispose();
  }

  bool get _ready => _name.text.trim().isNotEmpty && _o.ready;

  Future<void> _save() async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final name = _name.text.trim();
      final county = _county.text.trim();
      final s = await api.registerSchool({
        'name': name,
        'slug': _slug.text.trim().isEmpty ? slugify(name) : _slug.text.trim(),
        'country': _country,
        if (county.isNotEmpty) 'county': county,
        'kind': int.parse(_kind),
        'test': _test ? 1 : 0,
        'owner': _o.value,
      });
      if (mounted) Navigator.of(context).pop(s);
    } catch (e) {
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = phoneCountries(session.countries.value);
    final country = SelectBox<String>(
      value: _country,
      options: [for (final c in list) (c.str('code'), c.str('name'))],
      onChanged: (v) => setState(() {
        _country = v;
        _o.setDial(v); // the phone's country follows the school's until changed by hand
      }),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _head(context, 'Register a school'),
          _field('School name', _name, hint: 'Hillcrest Academy', max: 120, autofocus: true),
          _field(
            'Short name',
            _slug,
            optional: true,
            max: 40,
            hint: slugify(_name.text).isEmpty ? 'hillcrest-academy' : slugify(_name.text),
            help: 'Used in links and sign-in. Left empty, it is made from the name.',
          ),
          Row(
            // Inputs line up when the longer label wraps on a phone.
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_label('Country'), country]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _field('County or region', _county, max: 80, optional: true)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Type'),
                SelectBox<String>(value: _kind, options: schoolKindChoices, onChanged: (v) => setState(() => _kind = v)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: SwitchListTile(
              key: const Key('registerTest'),
              contentPadding: EdgeInsets.zero,
              value: _test,
              onChanged: (v) => setState(() => _test = v),
              title: const Text('Test'),
              subtitle: const Text('Made-up people and work. No real messages, payment prompts or bills.'),
            ),
          ),
          _OwnerPicker(o: _o, label: "Owner's phone"),
          ?_errorLine(_error),
          const SizedBox(height: 4),
          _actions(context, busy: _busy, ready: _ready, label: 'Register', busyLabel: 'Registering…', onSubmit: _save),
        ],
      ),
    );
  }
}

class _AddOwner extends StatefulWidget {
  const _AddOwner({required this.school});
  final String school;
  @override
  State<_AddOwner> createState() => _AddOwnerState();
}

class _AddOwnerState extends State<_AddOwner> {
  final _o = _Owner();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _o.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _o.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_o.ready || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final v = _o.value;
      await api.addOwner(widget.school, phone: v.str('phone'), name: v.s('name'));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _head(context, 'Add an owner'),
        _OwnerPicker(o: _o, label: 'Phone'),
        ?_errorLine(_error),
        const SizedBox(height: 4),
        _actions(context, busy: _busy, ready: _o.ready, label: 'Owner', busyLabel: 'Adding…', onSubmit: _save),
      ],
    ),
  );
}
