// A school's payment setup (M-Pesa paybills and tills parents pay fees into), kept in System (channels).
import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import '../api.dart';
import '../labels.dart';
import '../session.dart';
import 'schools_kit.dart';

/// Payments section of the school page: list, add, edit, activate/disable, set primary, rotate keys, remove.
class SchoolPayments extends StatefulWidget {
  const SchoolPayments({super.key, required this.school, this.count});
  final String school;

  /// Told how many channels there are once they load (the page's Needs attention).
  final ValueNotifier<int?>? count;
  @override
  State<SchoolPayments> createState() => _SchoolPaymentsState();
}

class _SchoolPaymentsState extends State<SchoolPayments> {
  List<Json>? _items;
  Object? _error;
  bool may(String action) => session.can('channels', action);

  @override
  void initState() {
    super.initState();
    if (may('list')) _load();
  }

  Future<void> _load() async {
    try {
      final l = await api.channels(widget.school);
      if (mounted) {
        widget.count?.value = l.length;
        setState(() {
          _items = l;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _take(Json r) {
    if (r['items'] is List && mounted) {
      final l = listOf(r['items']);
      widget.count?.value = l.length;
      setState(() => _items = l);
    }
  }

  static const _keyFields = [
    FieldSpec('key', 'Consumer key', required: true, hint: 'From the Daraja app on the Safaricom developer portal.'),
    FieldSpec('secret', 'Consumer secret', required: true),
    FieldSpec('passkey', 'Passkey', required: true, hint: 'Sent by Safaricom when the shortcode went live.'),
  ];

  Future<void> _add() => openForm(
    context,
    title: 'Add a paybill or till',
    intro: 'Parents pay fees into it. Its keys are stored encrypted and never shown again.',
    submit: 'Add',
    fields: [
      FieldSpec('kind', 'Kind', type: FieldType.select, options: const [('0', 'Paybill'), ('1', 'Till')], value: '0', required: true),
      const FieldSpec('number', 'Number', required: true, placeholder: '400200', hint: 'The paybill business number or the till number.'),
      const FieldSpec('store', 'Store number', placeholder: 'Tills only', hint: 'For a till: the head office (store) number it belongs to.'),
      const FieldSpec('name', 'Name parents see', required: true, max: 80, placeholder: 'School fees'),
      const FieldSpec('account', 'Account to type', max: 80, placeholder: 'Admission number', hint: 'What parents put as the account number.'),
      ..._keyFields,
      if (may('set primary')) const FieldSpec('primary', 'Make it the main one', type: FieldType.checkbox, value: true),
      const FieldSpec('sandbox', 'Test keys (Daraja sandbox)', type: FieldType.checkbox, value: false),
    ],
    onSubmit: (v) async {
      final r = await api.addChannel(widget.school, {
        'kind': int.parse(v['kind'] as String? ?? '0'),
        'number': v.text('number'),
        if (v.text('store') != null) 'store': v.text('store'),
        'name': v.text('name'),
        if (v.text('account') != null) 'account': v.text('account'),
        'key': v.text('key'),
        'secret': v.text('secret'),
        'passkey': v.text('passkey'),
        if (may('set primary')) 'primary': v.flag('primary'),
        if (v.flag('sandbox')) 'sandbox': true,
      });
      _take(r);
      toast('${v.text('name')} added');
    },
  );

  /// A payout account (provider 3, M-Pesa B2C): the school pays its staff from it. Nothing typed here is shown again.
  static const _payoutFields = [
    FieldSpec('key', 'Consumer key', required: true, hint: 'From the Daraja app on the Safaricom developer portal.'),
    FieldSpec('secret', 'Consumer secret', required: true),
    FieldSpec('initiator', 'Initiator name', required: true, max: 100, hint: 'The M-Pesa API operator.'),
    FieldSpec('password', 'Initiator password', required: true),
    FieldSpec('cert', 'Safaricom certificate', required: true, type: FieldType.textarea, hint: 'The public certificate for sandbox or production, from the Daraja portal.'),
  ];

  Future<void> _addPayout() => openForm(
    context,
    title: 'Add a payout account',
    intro: 'The M-Pesa B2C short code the school pays staff from. Paying through M-Pesa stays off until the school\'s owner switches it on in the app. Nothing here is shown again after saving.',
    submit: 'Add',
    fields: [
      const FieldSpec('number', 'Short code', required: true, placeholder: '600000'),
      const FieldSpec('name', 'Name', required: true, max: 80, placeholder: 'Staff payouts'),
      ..._payoutFields,
      const FieldSpec('sandbox', 'Test keys (Daraja sandbox)', type: FieldType.checkbox, value: false),
    ],
    onSubmit: (v) async {
      final r = await api.addChannel(widget.school, {
        'payout': true,
        'number': v.text('number'),
        'name': v.text('name'),
        'key': v.text('key'),
        'secret': v.text('secret'),
        'initiator': v.text('initiator'),
        'password': v.text('password'),
        'cert': v.text('cert'),
        if (v.flag('sandbox')) 'sandbox': true,
      });
      _take(r);
      toast('${v.text('name')} added');
    },
  );

  Future<void> _rotatePayout(Json c) => openForm(
    context,
    title: 'New details for ${c.str('name')}',
    intro: 'The old details stop being used as soon as these are saved.',
    submit: 'Save',
    fields: _payoutFields,
    onSubmit: (v) async {
      _take(await api.updateChannel(widget.school, c.str('id'), {'key': v.text('key'), 'secret': v.text('secret'), 'initiator': v.text('initiator'), 'password': v.text('password'), 'cert': v.text('cert')}));
      toast('Details replaced');
    },
  );

  Future<void> _edit(Json c) => openForm(
    context,
    title: 'Edit ${c.str('name')}',
    submit: 'Update',
    fields: [
      FieldSpec('name', 'Name parents see', required: true, max: 80, value: c.str('name')),
      FieldSpec('account', 'Account to type', max: 80, value: c.s('account') ?? '', placeholder: 'Admission number'),
    ],
    onSubmit: (v) async {
      final body = <String, Object?>{};
      if (v.text('name') != c.str('name')) body['name'] = v.text('name');
      if (v.text('account') != c.s('account')) body['account'] = v.text('account');
      if (body.isEmpty) return;
      _take(await api.updateChannel(widget.school, c.str('id'), body));
      toast('Saved');
    },
  );

  Future<void> _rotate(Json c) => openForm(
    context,
    title: 'New keys for ${c.str('name')}',
    intro: 'The old keys stop being used as soon as these are saved.',
    submit: 'Save',
    fields: _keyFields,
    onSubmit: (v) async {
      _take(await api.updateChannel(widget.school, c.str('id'), {'key': v.text('key'), 'secret': v.text('secret'), 'passkey': v.text('passkey')}));
      toast('Keys replaced');
    },
  );

  Future<void> _patch(Json c, Map<String, Object?> body, String done) async {
    try {
      _take(await api.updateChannel(widget.school, c.str('id'), body));
      toast(done);
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _disable(Json c) => confirmAction(
    context,
    title: 'Disable ${c.str('name')}?',
    body: c.i('provider') == 3 ? 'The school can no longer pay staff through it. It can be turned back on.' : 'Parents can no longer pay into it through Eduxal. It can be turned back on.',
    action: 'Disable',
    run: () async {
      _take(await api.updateChannel(widget.school, c.str('id'), {'status': 3}));
      toast('Disabled');
    },
  );

  Future<void> _remove(Json c) => confirmAction(
    context,
    title: 'Remove ${c.str('name')}?',
    body: 'It and its keys are deleted. Payments already received stay in the school\'s records.',
    action: 'Remove',
    run: () async {
      _take(await api.removeChannel(widget.school, c.str('id')));
      toast('Removed');
    },
  );

  @override
  Widget build(BuildContext context) {
    if (!may('list')) return const SizedBox.shrink();
    final items = _items;
    return DetailBlock(
      title: 'Payments',
      count: items?.length,
      trailing: may('add')
          ? Row(mainAxisSize: MainAxisSize.min, children: [Tip(icon: LucideIcons.send, label: 'Add a payout account', size: 18, onPressed: _addPayout), Tip(icon: LucideIcons.creditCardPlus, label: 'Add', size: 18, onPressed: _add)])
          : null,
      children: [
        if (_error != null && items == null)
          ErrorState(error: _error, retry: _load)
        else if (items == null)
          const Skeleton(rows: 1, height: 44)
        else if (items.isEmpty)
          const Muted('No paybill or till yet. Parents can only pay fees through Eduxal once one is added.')
        else
          for (final c in items) _row(c),
      ],
    );
  }

  Widget _row(Json c) {
    final status = c.i('status');
    final tips = <Tip>[
      if (may('edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(c)),
      if (may('set primary') && c.i('primary') != 1 && status != 3 && c.i('provider') != 3)
        Tip(icon: LucideIcons.star, label: 'Main', onPressed: () => _patch(c, {'primary': true}, '${c.str('name')} is the main one')),
      if (may('activate') && status != 2) Tip(icon: LucideIcons.circleCheck, label: 'Activate', onPressed: () => _patch(c, {'status': 2}, 'Active')),
      if (may('disable') && status != 3) Tip(icon: LucideIcons.circleOff, label: 'Disable', onPressed: () => _disable(c)),
      if (may('rotate credentials')) Tip(icon: LucideIcons.keyRound, label: 'Keys', onPressed: () => c.i('provider') == 3 ? _rotatePayout(c) : _rotate(c)),
      if (may('remove')) Tip(icon: LucideIcons.trash2, label: 'Remove', danger: true, onPressed: () => _remove(c)),
    ];
    return ItemLine(
      title: Row(
        children: [
          Flexible(
            child: Text(
              c.str('name'),
              overflow: TextOverflow.ellipsis,
              style: Ex.text(size: 14.5, weight: FontWeight.w600),
            ),
          ),
          if (c.i('primary') == 1) ...[const SizedBox(width: 6), const ToneChip('Main', tone: Tone.info)],
        ],
      ),
      sub: Text(
        [
          if (c.i('provider') == 3) 'M-Pesa payouts · Short code ${c.str('number')}' else 'M-Pesa ${channelKind[c.i('kind')] ?? ''} ${c.str('number')}'.replaceAll('  ', ' '),
          if ((c.s('account') ?? '').isNotEmpty) 'Account: ${c.s('account')}',
          if (c.i('provider') == 3) 'Details set' else 'Keys set',
        ].join(' · '),
      ),
      trailing: [
        StatusChip(label(channelStatus, status)),
        if (tips.isNotEmpty) MoreTips(tips: tips, small: true),
      ],
    );
  }
}
