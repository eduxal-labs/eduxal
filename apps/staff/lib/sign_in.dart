// Sign in with a phone number: a 6-digit code arrives on WhatsApp. A new number sets up an account.

import 'dart:async';

import 'package:country_flags/country_flags.dart';
import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter/services.dart';

import 'api.dart';
import 'session.dart';

const _fallback = [
  {'code': 'KE', 'name': 'Kenya', 'currency': 'KES', 'timezone': 'Africa/Nairobi', 'prefix': '+254'},
];

enum _Step { phone, code, setup }

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  List<Json> _countries = [];
  bool _countriesFailed = false;
  bool _countriesLoading = true;
  _Step _step = _Step.phone;
  String _country = 'KE';
  final _local = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _terms = false;
  String _phone = '';
  bool _busy = false;
  String? _error;
  String _devCode = '';
  String _setupToken = '';
  int _wait = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _local.dispose();
    _code.dispose();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    setState(() {
      _countriesLoading = true;
      _countriesFailed = false;
    });
    try {
      final c = await api.countries();
      if (mounted) setState(() => _countries = c);
    } catch (_) {
      if (mounted) setState(() => _countriesFailed = true);
    } finally {
      if (mounted) setState(() => _countriesLoading = false);
    }
  }

  List<Json> get _list => _countries.isEmpty ? _fallback.map((m) => Json.from(m)).toList() : _countries;
  String get _prefix => _list.where((c) => c['code'] == _country).map((c) => c.str('prefix')).firstOrNull ?? '+254';
  String get _fullPhone => '$_prefix${_local.text.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '')}';

  void _startTimer() {
    _wait = 60;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait = _wait <= 1 ? 0 : _wait - 1);
      if (_wait == 0) t.cancel();
    });
  }

  Future<void> _run(Future<void> Function() f) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    final p = _step == _Step.phone ? _fullPhone : _phone;
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(p)) {
      setState(() => _error = 'Enter your phone number without the country code, e.g. 712 345 678.');
      return;
    }
    await _run(() async {
      final r = await api.login(p);
      _phone = p;
      _devCode = r.str('code');
      _code.text = _devCode;
      setState(() => _step = _Step.code);
      _startTimer();
    });
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) return;
    await _run(() async {
      final r = await api.verify(_phone, _code.text, deviceInfo());
      if (r['next'] == 'setup') {
        _setupToken = r.str('setup');
        setState(() => _step = _Step.setup);
      } else {
        await session.tokens.set(Tokens.fromJson(r));
      }
    });
  }

  Future<void> _setup() async {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Enter your name.');
    if (!_terms) return setState(() => _error = 'Accept the terms and privacy notice to continue.');
    final email = _email.text.trim();
    await _run(() async {
      final r = await api.setup(_setupToken, name: name, email: email.isEmpty ? null : email, device: deviceInfo());
      await session.tokens.set(Tokens.fromJson(r));
    });
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (c) => _CountrySheet(countries: _list, value: _country),
    );
    if (picked != null) setState(() => _country = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Column(
                  key: ValueKey(_step),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Image(image: Ex.logo, width: 44, height: 44),
                        const SizedBox(width: 10),
                        Text('eduxal', style: Ex.heading(size: 26, weight: FontWeight.w800)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            'staff',
                            style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.tealInk),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    ...switch (_step) {
                      _Step.phone => _phoneStep(),
                      _Step.code => _codeStep(),
                      _Step.setup => _setupStep(),
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorLine() => _error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, size: 18, color: Ex.redInk),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk)),
              ),
            ],
          ),
        );

  List<Widget> _phoneStep() => [
    Text('Sign in', style: Ex.heading(size: 30, weight: FontWeight.w800)),
    const SizedBox(height: 6),
    Text('We will send a 6-digit code to your WhatsApp.', style: Ex.text(color: Ex.muted)),
    const SizedBox(height: 22),
    Text('Phone number', style: Ex.text(size: 14, weight: FontWeight.w600)),
    const SizedBox(height: 6),
    Row(
      children: [
        Tooltip(
          message: 'Country',
          child: OutlinedButton(
            onPressed: _countriesLoading && _countries.isEmpty ? null : _pickCountry,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountryFlag.fromCountryCode(_country, theme: const ImageTheme(width: 26, height: 18, shape: RoundedRectangle(3))),
                const SizedBox(width: 8),
                Text(_prefix),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _local,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            decoration: const InputDecoration(hintText: '712 345 678'),
            onSubmitted: (_) => _sendCode(),
          ),
        ),
      ],
    ),
    const SizedBox(height: 6),
    _countriesFailed
        ? Row(
            children: [
              Text('Could not load the country list. ', style: Ex.mutedSmall),
              TextButton(onPressed: _loadCountries, child: const Text('Retry')),
            ],
          )
        : Text('Your number is shown to Eduxal staff only.', style: Ex.mutedSmall),
    _errorLine(),
    const SizedBox(height: 20),
    FilledButton(onPressed: _busy ? null : _sendCode, child: Text(_busy ? 'Sending…' : 'Send code')),
  ];

  List<Widget> _codeStep() => [
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => setState(() {
          _step = _Step.phone;
          _error = null;
        }),
        icon: const Icon(Icons.chevron_left),
        label: const Text('Change number'),
      ),
    ),
    Text('Enter the code', style: Ex.heading(size: 30, weight: FontWeight.w800)),
    const SizedBox(height: 6),
    Text.rich(
      TextSpan(
        style: Ex.text(color: Ex.muted),
        children: [
          const TextSpan(text: 'Sent on WhatsApp to '),
          TextSpan(
            text: _phone,
            style: Ex.text(weight: FontWeight.w700),
          ),
          const TextSpan(text: '. It works for 10 minutes.'),
        ],
      ),
    ),
    if (_devCode.isNotEmpty)
      Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Ex.amberSoft, borderRadius: BorderRadius.circular(10)),
        child: Text('Development API: your code is $_devCode', style: Ex.text(size: 14, color: Ex.amberInk)),
      ),
    const SizedBox(height: 20),
    TextField(
      controller: _code,
      autofocus: true,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 6,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: Ex.heading(size: 28, weight: FontWeight.w700).copyWith(letterSpacing: 12),
      decoration: const InputDecoration(counterText: '', hintText: '••••••'),
      onChanged: (v) {
        setState(() {});
        if (v.length == 6) _verify();
      },
      onSubmitted: (_) => _verify(),
    ),
    _errorLine(),
    const SizedBox(height: 20),
    FilledButton(onPressed: _busy || _code.text.length < 6 ? null : _verify, child: Text(_busy ? 'Checking…' : 'Sign in')),
    const SizedBox(height: 10),
    Center(
      child: _wait > 0
          ? Text('Send a new code in $_wait s', style: Ex.mutedSmall)
          : TextButton(onPressed: _busy ? null : _sendCode, child: const Text('Send a new code')),
    ),
  ];

  List<Widget> _setupStep() => [
    Text('Welcome to Eduxal', style: Ex.heading(size: 30, weight: FontWeight.w800)),
    const SizedBox(height: 6),
    Text('$_phone is new here. Tell us who you are.', style: Ex.text(color: Ex.muted)),
    const SizedBox(height: 20),
    TextField(
      controller: _name,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(labelText: 'Full name'),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      decoration: const InputDecoration(labelText: 'Email (optional)'),
    ),
    const SizedBox(height: 8),
    CheckboxListTile(
      value: _terms,
      onChanged: (v) => setState(() => _terms = v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      title: Text('I accept the Eduxal terms and privacy notice', style: Ex.text(size: 14)),
      subtitle: Text('eduxal.com/terms · eduxal.com/privacy', style: Ex.mutedSmall),
    ),
    _errorLine(),
    const SizedBox(height: 16),
    FilledButton(onPressed: _busy ? null : _setup, child: Text(_busy ? 'Creating…' : 'Create account')),
  ];
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.countries, required this.value});
  final List<Json> countries;
  final String value;
  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = widget.countries.where((c) => q.isEmpty || c.str('name').toLowerCase().contains(q) || c.str('prefix').contains(q)).toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Search countries', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final c in list)
                  ListTile(
                    leading: CountryFlag.fromCountryCode(c.str('code'), theme: const ImageTheme(width: 30, height: 21, shape: RoundedRectangle(3))),
                    title: Text(c.str('name')),
                    trailing: Text(c.str('prefix'), style: Ex.mutedSmall),
                    selected: c['code'] == widget.value,
                    onTap: () => Navigator.of(context).pop(c.str('code')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
