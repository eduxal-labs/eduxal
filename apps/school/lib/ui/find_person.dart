// Find someone by phone before adding them (staff, teachers, members, guardians).
//
// Only a country and a number are asked first. POST /schools/{id}/lookup says whether the number
// already has an Eduxal account: if so the person is shown (name, what they already are here) and
// nobody retypes their details; if not, the form asks for the name. The school limits numbers that
// are looked up and not added (10 a day per person per school) so nobody can guess numbers to read
// names: the limit and how many are left are shown, and the find (search) button waits out a 429.
// Offline, nothing can be looked up: the form asks for the name and the school uses the existing
// account's details if the number turns out to have one.

import 'dart:async';

import 'package:country_flags/country_flags.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/ids.dart';
import '../env.dart';
import '../session.dart';
import 'kit.dart';
import 'scope.dart';
import 'sign_in.dart' show CountrySheet, fallbackCountries;

enum FindState { idle, busy, found, missing, offline, limited }

/// What a lookup said about a number.
class Found {
  const Found({required this.phone, required this.state, this.id, this.name, this.member, this.staff = false, this.teacher = false});
  final String phone;
  final FindState state;

  /// The account's id (hex) and name, when the number has one.
  final String? id;
  final String? name;

  /// Membership here: null none, 0 invited, 1 active.
  final int? member;
  final bool staff;
  final bool teacher;

  bool get exists => state == FindState.found;

  /// The name must be typed (nobody has the number, or we could not ask).
  bool get needsName => state == FindState.missing || state == FindState.offline;
}

List<Json>? _countries;

/// Country, number, Find; then the person or "new to Eduxal". Calls [onChanged] with the result,
/// or null whenever the number changes and must be found again.
class FindPerson extends StatefulWidget {
  const FindPerson({super.key, required this.onChanged, this.label = 'Their phone number', this.autofocus = true});
  final ValueChanged<Found?> onChanged;
  final String label;
  final bool autofocus;
  @override
  State<FindPerson> createState() => _FindPersonState();
}

class _FindPersonState extends State<FindPerson> {
  final _local = TextEditingController();
  String? _country;
  FindState _state = FindState.idle;
  Found? _found;
  String? _error;
  int? _left;
  DateTime? _until;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (_countries == null && !demoMode) {
      api.countries().then((c) {
        if (c.isNotEmpty) _countries = c;
        if (mounted) setState(() {});
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _local.dispose();
    super.dispose();
  }

  List<Json> get _list => _countries ?? fallbackCountries.map((m) => Json.from(m)).toList();
  String get _prefix => _list.where((c) => c['code'] == _country).map((c) => c.str('prefix')).firstOrNull ?? '+254';
  String get _digits => _local.text.replaceAll(RegExp(r'\D'), '');
  String get _phone {
    var d = _digits;
    final p = _prefix.replaceAll('+', '');
    if (d.startsWith(p) && d.length > p.length + 7) d = d.substring(p.length); // typed with the code
    return '$_prefix${d.replaceFirst(RegExp(r'^0+'), '')}';
  }

  void _reset() {
    if (_state == FindState.idle && _error == null) return;
    setState(() {
      if (_state != FindState.limited) _state = FindState.idle;
      _found = null;
      _error = null;
    });
    widget.onChanged(null);
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (c) => CountrySheet(countries: _list, value: _country ?? 'KE'),
    );
    if (picked != null && picked != _country) {
      setState(() => _country = picked);
      _reset();
    }
  }

  void _limit(int ms) {
    _until = DateTime.now().add(Duration(milliseconds: ms));
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 30), (t) {
      if (!mounted) return t.cancel();
      if (DateTime.now().isAfter(_until!)) {
        t.cancel();
        setState(() => _state = FindState.idle);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _find(SchoolCtx s) async {
    if (_digits.length < 7) return setState(() => _error = 'Enter the whole number.');
    final phone = _phone;
    setState(() {
      _state = FindState.busy;
      _error = null;
    });
    Found f;
    try {
      final r = demoMode ? _demo(s, phone) : await api.lookup(s.id, phone);
      _left = (r['left'] as num?)?.toInt();
      final u = r['user'] as Map?;
      f = r['found'] == true
          ? Found(
              phone: phone,
              state: FindState.found,
              id: u?['id'] as String?,
              name: u?['name'] as String?,
              member: (r['member'] as num?)?.toInt(),
              staff: r['staff'] == true,
              teacher: r['teacher'] == true,
            )
          : Found(phone: phone, state: FindState.missing);
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.status == 429) {
        _limit((e.data['retry'] as num?)?.toInt() ?? 3600000);
        setState(() => _state = FindState.limited);
        return;
      }
      setState(() {
        _state = FindState.idle;
        _error = e.code == 'phone_invalid'
            ? 'That is not a valid phone number for ${_list.firstWhere((c) => c['code'] == _country, orElse: () => {'name': 'that country'})['name']}.'
            : errorText(e);
      });
      return;
    } catch (_) {
      // no connection (or a timeout): carry on without the check
      f = Found(phone: phone, state: FindState.offline);
    }
    if (!mounted) return;
    setState(() {
      _found = f;
      _state = f.state;
    });
    widget.onChanged(f);
  }

  /// Demo: people the school already has, plus one outside account, answer as found.
  Json _demo(SchoolCtx s, String phone) {
    final u = s.db.first(
      'SELECT u.id, u.name, m.status AS member, (SELECT count(*) FROM staff WHERE user = u.id) AS staff, (SELECT count(*) FROM teachers WHERE user = u.id) AS teacher FROM users u LEFT JOIN memberships m ON m.user = u.id WHERE u.phone = ?',
      [phone],
    );
    if (u != null) {
      return {
        'found': true,
        'user': {'id': hexOf(u['id']), 'name': u['name']},
        'member': u['member'],
        'staff': u['staff'] != 0,
        'teacher': u['teacher'] != 0,
        'left': 9,
      };
    }
    if (phone.endsWith('0700')) {
      return {
        'found': true,
        'user': {'id': '64a0000000000000000000ff', 'name': 'Faith Wanjiru'},
        'member': null,
        'staff': false,
        'teacher': false,
        'left': 9,
      };
    }
    return {'found': false, 'left': 8};
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    _country ??= (session.user.school(s.id)?['country'] as String?) ?? 'KE';
    final busy = _state == FindState.busy;
    final limited = _state == FindState.limited;
    final canFind = !busy && !limited && _found == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label,
          style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Tooltip(
              message: 'Country',
              child: OutlinedButton(
                onPressed: busy ? null : _pickCountry,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CountryFlag.fromCountryCode(_country!, theme: const ImageTheme(width: 24, height: 17, shape: RoundedRectangle(3))),
                    const SizedBox(width: 8),
                    Text(_prefix, style: Ex.text(size: 16, weight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _local,
                autofocus: widget.autofocus,
                enabled: !busy,
                keyboardType: TextInputType.phone,
                style: Ex.text(size: 16, weight: FontWeight.w600),
                decoration: const InputDecoration(hintText: '712 345 678'),
                onChanged: (_) => _reset(),
                onSubmitted: (_) => canFind ? _find(s) : null,
              ),
            ),
            const SizedBox(width: 8),
            // an icon button (Geek, Dec 26: no wordy Find button)
            SizedBox(
              width: 52,
              height: 52,
              child: Tooltip(
                message: 'Find this number',
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: canFind ? () => _find(s) : null,
                  child: busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(LucideIcons.search, size: 22, semanticLabel: 'Find'),
                ),
              ),
            ),
          ],
        ),
        if (_error != null) ...[const SizedBox(height: 10), Note(_error!, tint: Tint.red)],
        if (limited) ...[
          const SizedBox(height: 10),
          Note(
            'You have looked up too many numbers without adding them. You can look up again ${_until == null ? 'later' : 'in ${_wait(_until!)}'}. '
            'Numbers you already found still work.',
            tint: Tint.amber,
          ),
        ],
        if (_found != null) ...[const SizedBox(height: 12), _result(_found!)],
        if (_left != null && _left! <= 3 && !limited) ...[
          const SizedBox(height: 8),
          Text('$_left more ${_left == 1 ? 'lookup' : 'lookups'} today for numbers you don\'t add.', style: Ex.mutedSmall),
        ],
      ],
    );
  }

  Widget _result(Found f) => switch (f.state) {
    FindState.found => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Tint.teal.bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Face(f.name ?? '?', size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.name ?? 'Eduxal user', style: Ex.text(size: 15.5, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  [
                    f.member == 1 ? 'Already in this school' : (f.member == 0 ? 'Invited here, not joined yet' : 'Uses Eduxal'),
                    if (f.teacher) 'teacher here' else if (f.staff) 'staff here',
                  ].join(' · '),
                  style: Ex.mutedSmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.check_circle, color: Ex.teal),
        ],
      ),
    ),
    FindState.missing => const Note(
      'Nobody uses Eduxal with this number yet. Add their name. When they sign in to Eduxal with this number, the school is there to accept.',
      tint: Tint.muted,
    ),
    _ => const Note('You are offline, so the number cannot be checked. Add their name; if they already use Eduxal, their own details are kept.', tint: Tint.amber),
  };
}

String _wait(DateTime until) {
  final m = until.difference(DateTime.now()).inMinutes;
  if (m < 1) return 'a minute';
  if (m < 60) return '$m minutes';
  final h = (m / 60).ceil();
  return h == 1 ? 'an hour' : '$h hours';
}
