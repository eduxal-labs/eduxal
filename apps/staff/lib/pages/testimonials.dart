// Testimonials from school owners: nothing shows on the website until approved here.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import '../session.dart';
import 'schools_kit.dart';

const _tabs = [('0', 'Waiting', null), ('1', 'Approved', null), ('2', 'Rejected', null), ('3', 'Hidden', null), ('all', 'All', null)];

class TestimonialsPage extends StatefulWidget {
  const TestimonialsPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<TestimonialsPage> createState() => _TestimonialsPageState();
}

class _TestimonialsPageState extends State<TestimonialsPage> {
  String _status = '0';
  List<Json>? _list;
  Object? _error;
  String _busy = '';
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seq = ++_seq;
    setState(() => _error = null);
    try {
      final l = await api.testimonials(_status == 'all' ? null : int.parse(_status));
      if (mounted && seq == _seq) setState(() => _list = l);
    } catch (e) {
      if (mounted && seq == _seq) setState(() => _error = e);
    }
  }

  void _filter(String s) {
    setState(() {
      _status = s;
      _list = null;
    });
    _load();
  }

  /// Applies a review and keeps the list to the current tab.
  Future<void> _update(Json t, {int? status, bool? featured, required String done}) async {
    setState(() => _busy = t.str('id'));
    try {
      final out = await api.reviewTestimonial(t.str('id'), status: status, featured: featured);
      if (!mounted) return;
      setState(() {
        _list = [
          for (final x in _list ?? const <Json>[])
            if (x['id'] == t['id']) out else x,
        ].where((x) => _status == 'all' || x.i('status') == int.parse(_status)).toList();
      });
      toast(done);
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Future<void> _reject(Json t) => confirmAction(
    context,
    title: 'Reject this testimonial?',
    body: 'It will not show on the website. The owner can see it was rejected.',
    action: 'Reject',
    run: () => _update(t, status: 2, done: 'Rejected'),
  );

  Future<void> _hide(Json t) => confirmAction(
    context,
    title: 'Hide this testimonial?',
    body: 'It comes off the website at once.',
    action: 'Hide',
    run: () => _update(t, status: 3, done: 'Hidden'),
  );

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return PageScroll(
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHead(title: 'Testimonials', sub: 'From school owners. Nothing shows on the website until approved.'),
          FilterTabs<String>(value: _status, options: _tabs, onChanged: _filter),
          const SizedBox(height: 12),
          if (_error != null)
            ErrorState(error: _error, retry: _load)
          else if (list == null)
            const Skeleton(rows: 3, height: 110)
          else ...[
            Text('${n(list.length)} shown${list.length >= 200 ? ' (the newest 200)' : ''}', style: Ex.mutedSmall),
            const SizedBox(height: 4),
            if (list.isEmpty) EmptyState(icon: Icons.format_quote_outlined, title: _status == '0' ? 'Nothing waiting for review' : 'None here'),
            for (final t in list) _Voice(t: t, busy: _busy == t.str('id'), actions: _actions(t)),
          ],
        ],
      ),
    );
  }

  List<Widget> _actions(Json t) {
    final busy = _busy == t.str('id');
    final status = t.i('status');
    final featured = t.b('featured');
    final small = OutlinedButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16));
    return [
      if (status != 1 && session.can('testimonials', 'approve'))
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: busy ? null : () => _update(t, status: 1, done: 'Approved for the website'),
          child: const Text('Approve'),
        ),
      if (status == 1 && session.can('testimonials', 'hide or feature')) ...[
        IconButton(
          tooltip: featured ? 'Stop featuring' : 'Feature first on the website',
          isSelected: featured,
          onPressed: busy ? null : () => _update(t, featured: !featured, done: featured ? 'No longer featured' : 'Featured'),
          icon: const Icon(Icons.star_outline, size: 20),
          selectedIcon: const Icon(Icons.star, size: 20, color: Ex.tealInk),
          style: IconButton.styleFrom(
            side: const BorderSide(color: Ex.line3),
            backgroundColor: featured ? Ex.tealSoft : Ex.white,
          ),
        ),
        OutlinedButton.icon(
          style: small,
          onPressed: busy ? null : () => _hide(t),
          icon: const Icon(Icons.visibility_off_outlined, size: 16),
          label: const Text('Hide from the website'),
        ),
      ],
      if (status == 0 && session.can('testimonials', 'reject'))
        OutlinedButton(
          style: small.copyWith(foregroundColor: const WidgetStatePropertyAll(Ex.redInk)),
          onPressed: busy ? null : () => _reject(t),
          child: const Text('Reject'),
        ),
    ];
  }
}

/// One testimonial: stars, title, the words, who and where; status and actions beside (below on phones).
class _Voice extends StatelessWidget {
  const _Voice({required this.t, required this.busy, required this.actions});
  final Json t;
  final bool busy;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final rating = t.i('rating').clamp(0, 5);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: '$rating out of 5 stars',
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (var i = 0; i < 5; i++) Icon(Icons.star_rounded, size: 18, color: i < rating ? Ex.amberInk : Ex.line3)],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(t.str('title'), style: Ex.text(size: 15, weight: FontWeight.w600)),
        const SizedBox(height: 4),
        SelectableText('“${t.str('body')}”', style: Ex.text(size: 14.5, color: Ex.ink2, height: 1.45)),
        const SizedBox(height: 6),
        Text('${t.str('author')} · ${t.str('school_name')} · ${ago(t.n('created'))}', style: Ex.mutedSmall),
      ],
    );
    final chips = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        StatusChip(label(testimonialStatus, t.n('status'))),
        if (t.b('featured')) const ToneChip('Featured', tone: Tone.ok, icon: Icons.star),
      ],
    );
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: wide ? WrapAlignment.end : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: actions,
    );

    return Opacity(
      opacity: busy ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Ex.line2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SchoolMark(name: t.str('school_name'), id: t.s('school'), size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: text),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 260,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [chips, const SizedBox(height: 10), buttons]),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        chips,
                        const SizedBox(height: 8),
                        text,
                        if (actions.isNotEmpty) ...[const SizedBox(height: 12), buttons],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
