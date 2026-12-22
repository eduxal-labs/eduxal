// A phone number field with a flag country picker, as on the web's CountryPicker + tel input.
// The countries come from the shared list (session.countries); Kenya when it has not loaded.

import 'package:country_flags/country_flags.dart';
import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

const _kenya = <String, dynamic>{'code': 'KE', 'name': 'Kenya', 'prefix': '+254'};

/// The country list to offer: the shared one, or Kenya alone until it loads.
List<Json> phoneCountries(List<Json> loaded) => loaded.isEmpty ? const [_kenya] : loaded;

/// "+254" + the local digits, leading zeros dropped (as the web builds it).
String fullPhone(List<Json> countries, String country, String local) {
  final prefix = countries.where((c) => c.str('code') == country).map((c) => c.str('prefix')).firstOrNull ?? '+254';
  return '$prefix${local.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '')}';
}

bool phoneLooksRight(String phone) => RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone);

class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.countries,
    required this.country,
    required this.onCountry,
    required this.controller,
    this.onSubmitted,
    this.autofocus = false,
  });
  final List<Json> countries;
  final String country;
  final ValueChanged<String> onCountry;
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (c) => CountrySheet(countries: countries, value: country),
    );
    if (picked != null) onCountry(picked);
  }

  @override
  Widget build(BuildContext context) {
    final prefix = countries.where((c) => c.str('code') == country).map((c) => c.str('prefix')).firstOrNull ?? '';
    return Row(
      children: [
        Tooltip(
          message: 'Country',
          child: OutlinedButton(
            onPressed: () => _pick(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: Ex.white,
              side: const BorderSide(color: Ex.line3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountryFlag.fromCountryCode(country, theme: const ImageTheme(width: 24, height: 17, shape: RoundedRectangle(3))),
                const SizedBox(width: 8),
                Text(prefix),
                const Icon(Icons.expand_more, size: 16),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(hintText: '712 345 678'),
            onSubmitted: onSubmitted,
          ),
        ),
      ],
    );
  }
}

/// Pick a country: search, flag, name and dialling prefix.
class CountrySheet extends StatefulWidget {
  const CountrySheet({super.key, required this.countries, required this.value});
  final List<Json> countries;
  final String value;
  @override
  State<CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<CountrySheet> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = widget.countries.where((c) => q.isEmpty || c.str('name').toLowerCase().contains(q) || c.str('prefix').contains(q)).toList();
    // Above the keyboard: the search field opens it straight away.
    final mq = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: SizedBox(
        height: (mq.size.height * 0.7).clamp(160.0, (mq.size.height - mq.viewInsets.bottom - mq.padding.top - 24).clamp(160.0, double.infinity)),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(autofocus: true, decoration: searchDecoration('Search countries'), onChanged: (v) => setState(() => _q = v)),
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
      ),
    );
  }
}
