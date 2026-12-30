// Notices: an entry of its own in the main menu, for everyone. Everyone sees the notices addressed to them (reading one marks
// it read). Those who may write or manage notices get two parts: Inbox and Sent (drafts, readers and Write).

import 'package:eduxal_core/eduxal_core.dart' show isWide;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/scope.dart';
import '../ui/tabs_row.dart';
import 'office_notices.dart';
import 'places.dart' show mayWriteNotices;
import 'school_tab.dart' show NoticesGroup;

String _lastNoticesSub = 'inbox';

class NoticesPlace extends StatefulWidget {
  const NoticesPlace({super.key, this.sub});
  final String? sub;
  @override
  State<NoticesPlace> createState() => _NoticesPlaceState();
}

class _NoticesPlaceState extends State<NoticesPlace> {
  late String _sub = widget.sub == 'sent' || widget.sub == 'inbox' ? widget.sub! : _lastNoticesSub;

  @override
  void didUpdateWidget(covariant NoticesPlace old) {
    super.didUpdateWidget(old);
    if (widget.sub != old.sub && (widget.sub == 'sent' || widget.sub == 'inbox')) _sub = widget.sub!;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final inbox = SectionPage(children: const [NoticesGroup(top: 8, all: true)]);
    if (!mayWriteNotices(s.access)) return SectionPage(children: const [NoticesGroup(top: 8, all: true)]);
    final wide = isWide(context);
    final pad = EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 22 : 12, wide ? 32 : 16, 0);
    // the filter button and (wide) the add button of the list inside share the row of the tabs, and its selection bar takes its place
    return ChromeHost(
      builder: (context, chrome) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChromeRow(
            chrome: chrome,
            barPadding: pad,
            row: (c, ch) => TabsRow(
              padding: pad,
              tabs: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 320 : double.infinity),
                child: Segments<String>(items: const [('inbox', 'Inbox'), ('sent', 'Sent')], value: _sub, onChanged: (v) => setState(() => _lastNoticesSub = _sub = v)),
              ),
              tools: ch.tools,
              filter: ch.filter,
              add: ch.add,
            ),
          ),
          Expanded(child: KeyedSubtree(key: ValueKey('notices-$_sub'), child: _sub == 'sent' ? const NoticesArea() : inbox)),
        ],
      ),
    );
  }
}
