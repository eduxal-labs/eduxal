// What a page gets from its route: path parameters and the query string.
// Pages change the address with context.go('/schools/$id') or context.go('/billing/invoices?status=3').

class RouteArgs {
  const RouteArgs({this.params = const {}, this.query = const {}});
  final Map<String, String> params;
  final Map<String, String> query;
  String? p(String k) => params[k];
  String? q(String k) => query[k];
}
