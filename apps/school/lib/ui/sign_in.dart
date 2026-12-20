// Sign in with a phone number and a 6-digit code (sent on WhatsApp). No password.
// A new number sets up an account. After the first sign-in the app works offline.

import 'dart:async';

import 'package:country_flags/country_flags.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../session.dart';

const fallbackCountries = [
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
  _Step _step = _Step.phone;
  String _country = 'KE';
  final _local = TextEditingController();
  final _code = GlobalKey<CodeBoxesState>();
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
    api.countries().then((c) {
      if (mounted && c.isNotEmpty) setState(() => _countries = c);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    _local.dispose();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  List<Json> get _list => _countries.isEmpty ? fallbackCountries.map((m) => Json.from(m)).toList() : _countries;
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
      setState(() => _error = 'Enter your phone number, for example 712 345 678.');
      return;
    }
    await _run(() async {
      final r = await api.login(p);
      _phone = p;
      _devCode = r.str('code');
      setState(() => _step = _Step.code);
      _startTimer();
    });
  }

  Future<void> _verify(String code) async {
    if (code.length != 6) return;
    await _run(() async {
      final r = await api.verify(_phone, code, deviceInfo());
      if (r['next'] == 'setup') {
        _setupToken = r.str('setup');
        setState(() => _step = _Step.setup);
      } else {
        await session.tokens.set(Tokens.fromJson(r));
      }
    });
    if (_error != null) _code.currentState?.clear();
  }

  Future<void> _setup() async {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Enter your name.');
    if (!_terms) return setState(() => _error = 'Accept the terms and privacy policy to continue.');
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
      builder: (c) => CountrySheet(countries: _list, value: _country),
    );
    if (picked != null) setState(() => _country = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 420, minHeight: box.maxHeight - 48),
                child: IntrinsicHeight(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Column(
                      key: ValueKey(_step),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: switch (_step) {
                        _Step.phone => _phoneStep(),
                        _Step.code => _codeStep(),
                        _Step.setup => _setupStep(),
                      },
                    ),
                  ),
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
              Expanded(child: Text(_error!, style: Ex.text(size: 14, color: Ex.redInk))),
            ],
          ),
        );

  List<Widget> _phoneStep() => [
    const SizedBox(height: 40),
    Align(
      alignment: Alignment.centerLeft,
      child: ClipRRect(borderRadius: BorderRadius.circular(18), child: const Image(image: Ex.logo, width: 72, height: 72)),
    ),
    const SizedBox(height: 28),
    Text('Welcome to Eduxal', style: Ex.heading(size: 30, weight: FontWeight.w800)),
    const SizedBox(height: 8),
    Text('Enter the phone number your school has for you. Your schools appear by themselves.', style: Ex.text(size: 16, color: Ex.muted, height: 1.5)),
    const SizedBox(height: 28),
    Text('Phone number', style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted)),
    const SizedBox(height: 6),
    Row(
      children: [
        Tooltip(
          message: 'Country',
          child: OutlinedButton(
            onPressed: _pickCountry,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 54),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountryFlag.fromCountryCode(_country, theme: const ImageTheme(width: 24, height: 17, shape: RoundedRectangle(3))),
                const SizedBox(width: 8),
                Text(_prefix, style: Ex.text(size: 17, weight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _local,
            autofocus: true,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            style: Ex.text(size: 17, weight: FontWeight.w600),
            decoration: const InputDecoration(hintText: '712 345 678'),
            onSubmitted: (_) => _sendCode(),
          ),
        ),
      ],
    ),
    const SizedBox(height: 10),
    Text('We send a 6-digit code on WhatsApp. There is no password.', style: Ex.mutedSmall),
    _errorLine(),
    const Spacer(),
    const SizedBox(height: 24),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_outline, size: 20, color: Ex.tealInk),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'After this first sign-in the app works without internet. Your school data is stored on this device.',
              style: Ex.text(size: 13.5, color: Ex.tealInk, height: 1.45),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
      onPressed: _busy ? null : _sendCode,
      child: Text(_busy ? 'Sending…' : 'Send code'),
    ),
    const SizedBox(height: 12),
    const _TermsLine(),
  ];

  List<Widget> _codeStep() => [
    Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        tooltip: 'Back',
        onPressed: () => setState(() {
          _step = _Step.phone;
          _error = null;
        }),
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    const SizedBox(height: 20),
    Text('Enter the code', style: Ex.heading(size: 28, weight: FontWeight.w800)),
    const SizedBox(height: 8),
    Text.rich(
      TextSpan(
        style: Ex.text(size: 16, color: Ex.muted, height: 1.5),
        children: [
          const TextSpan(text: 'We sent 6 digits on WhatsApp to '),
          TextSpan(text: _phone, style: Ex.text(size: 16, weight: FontWeight.w700)),
          const TextSpan(text: '.'),
        ],
      ),
    ),
    if (_devCode.isNotEmpty)
      Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Ex.amberSoft, borderRadius: BorderRadius.circular(10)),
        child: Text('Development server: your code is $_devCode', style: Ex.text(size: 14, color: Ex.amberInk)),
      ),
    const SizedBox(height: 24),
    Text('Code', style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted)),
    const SizedBox(height: 6),
    CodeBoxes(key: _code, enabled: !_busy, onComplete: _verify),
    const SizedBox(height: 10),
    Text(
      _wait > 0 ? 'Did not get it? You can ask for a new code in 0:${_wait.toString().padLeft(2, '0')}.' : 'Did not get it? Ask for a new code.',
      style: Ex.mutedSmall,
    ),
    _errorLine(),
    const SizedBox(height: 16),
    Wrap(
      spacing: 4,
      children: [
        TextButton(onPressed: _busy || _wait > 0 ? null : _sendCode, child: const Text('Send a new code')),
        TextButton(
          onPressed: () => setState(() {
            _step = _Step.phone;
            _error = null;
          }),
          child: const Text('Wrong number'),
        ),
        TextButton(onPressed: () => _lostNumber(context), child: const Text('I no longer have this number')),
      ],
    ),
    const Spacer(),
    const SizedBox(height: 24),
    FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
      onPressed: _busy ? null : () => _verify(_code.currentState?.value ?? ''),
      child: Text(_busy ? 'Checking…' : 'Verify'),
    ),
  ];

  void _lostNumber(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Lost your number?'),
        content: const Text(
          'Ask your school office to update the phone number they have for you. Once they have, sign in with the new number and your schools come back.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  List<Widget> _setupStep() => [
    const SizedBox(height: 40),
    Text('Welcome to Eduxal', style: Ex.heading(size: 28, weight: FontWeight.w800)),
    const SizedBox(height: 8),
    Text('$_phone is new here. Tell us your name so your school knows it is you.', style: Ex.text(size: 16, color: Ex.muted, height: 1.5)),
    const SizedBox(height: 24),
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
      title: Text('I accept the Eduxal terms and privacy policy', style: Ex.text(size: 14)),
    ),
    const _TermsLine(),
    _errorLine(),
    const Spacer(),
    const SizedBox(height: 24),
    FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
      onPressed: _busy ? null : _setup,
      child: Text(_busy ? 'Creating…' : 'Create account'),
    ),
  ];
}

class _TermsLine extends StatelessWidget {
  const _TermsLine();
  @override
  Widget build(BuildContext context) {
    Widget link(String label, String url) => InkWell(
      onTap: () => launchUrl(Uri.parse(url)),
      child: Text(label, style: Ex.text(size: 12.5, color: Ex.ink, weight: FontWeight.w600).copyWith(decoration: TextDecoration.underline)),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        Text('By continuing you accept the ', style: Ex.text(size: 12.5, color: Ex.muted)),
        link('Terms', 'https://eduxal.com/terms'),
        Text(' and ', style: Ex.text(size: 12.5, color: Ex.muted)),
        link('Privacy policy', 'https://eduxal.com/privacy'),
        Text('.', style: Ex.text(size: 12.5, color: Ex.muted)),
      ],
    );
  }
}

/// Six boxes, one digit each. One text field behind them takes the typing, so fast typing,
/// pasting and the one-time-code autofill all land in order; backspace removes the last digit, and
/// `onComplete` runs when the sixth digit is in.
class CodeBoxes extends StatefulWidget {
  const CodeBoxes({super.key, required this.onComplete, this.enabled = true});
  final ValueChanged<String> onComplete;
  final bool enabled;
  @override
  State<CodeBoxes> createState() => CodeBoxesState();
}

class CodeBoxesState extends State<CodeBoxes> {
  final _c = TextEditingController();
  final _f = FocusNode();

  String get value => _c.text;

  void clear() {
    _c.clear();
    _f.requestFocus();
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _f.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _f.requestFocus());
  }

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  void _changed(String v) {
    final digits = v.replaceAll(RegExp(r'\D'), '');
    final code = digits.length > 6 ? digits.substring(0, 6) : digits;
    if (code != v) {
      _c.value = TextEditingValue(text: code, selection: TextSelection.collapsed(offset: code.length));
    }
    setState(() {});
    if (code.length == 6) widget.onComplete(code);
  }

  @override
  Widget build(BuildContext context) {
    final text = _c.text;
    final focused = _f.hasFocus && widget.enabled;
    Widget box(int i) {
      final on = focused && (i == text.length || (i == 5 && text.length == 6));
      return Expanded(
        child: Container(
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.enabled ? Ex.white : const Color(0xFFF2F1EC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? Ex.teal : const Color(0xFFD5D2C8), width: on ? 2 : 1),
          ),
          child: Text(i < text.length ? text[i] : '', style: Ex.heading(size: 26, weight: FontWeight.w700)),
        ),
      );
    }

    return Semantics(
      label: 'Six-digit code',
      child: GestureDetector(
        onTap: widget.enabled ? () => _f.requestFocus() : null,
        child: Stack(
          children: [
            Row(
              children: [
                for (var i = 0; i < 6; i++) ...[if (i > 0) SizedBox(width: i == 3 ? 14 : 8), box(i)],
              ],
            ),
            // the field that takes the typing: covers the boxes, draws nothing itself
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: AutofillGroup(
                  child: TextField(
                    controller: _c,
                    focusNode: _f,
                    enabled: widget.enabled,
                    showCursor: false,
                    enableInteractiveSelection: false,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
                    onChanged: _changed,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CountrySheet extends StatefulWidget {
  const CountrySheet({required this.countries, required this.value});
  final List<Json> countries;
  final String value;
  @override
  State<CountrySheet> createState() => CountrySheetState();
}

class CountrySheetState extends State<CountrySheet> {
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
