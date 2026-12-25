// Where Back goes inside a school. Tapping a tab (bottom bar, sidebar) starts fresh, like any tab
// bar; a jump from inside a page (a Today item, an Office area, a summary tile, search) remembers
// the screen it left, so Back returns there instead of leaving the school or landing on a parent.

typedef Spot = ({String section, String? area});

class SectionHistory {
  final _stack = <Spot>[];

  bool get canGoBack => _stack.isNotEmpty;
  int get length => _stack.length;

  /// A tab was tapped: nothing to go back to.
  void tab() => _stack.clear();

  /// A jump from [from] to [to]; jumping to where you already are adds nothing.
  void jump(Spot from, Spot to) {
    if (from == to) return;
    // coming back round to a screen already behind you: drop the loop, not stack it
    final i = _stack.indexOf(to);
    if (i >= 0) {
      _stack.removeRange(i, _stack.length);
      return;
    }
    _stack.add(from);
  }

  /// The screen to return to, or null when Back should leave the school.
  Spot? back() => _stack.isEmpty ? null : _stack.removeLast();

  /// Places no longer reachable (access changed) are dropped.
  void keepOnly(bool Function(Spot) ok) => _stack.retainWhere(ok);
}
