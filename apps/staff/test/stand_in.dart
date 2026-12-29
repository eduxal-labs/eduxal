// A signed-in Console whose System is a stand-in: requests are logged, answers come from `routes`.
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/api.dart';
import 'package:eduxal_staff/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers a request: return a body, or throw/return [Reply] for an error status.
typedef Handler = Object? Function(String method, Uri url, Object? body);

class Reply {
  const Reply(this.status, this.body);
  final int status;
  final Object body;
}

class StandIn {
  final log = <String>[];
  final bodies = <String, Object?>{};
  Handler handler = (m, u, b) => <String, Object?>{};

  /// What the signed-in person may do: { resource: [actions] } held everywhere.
  void can(Map<String, List<String>> held) {
    session.me = {
      'roles': [],
      'can': {
        for (final e in held.entries)
          e.key: {
            for (final a in e.value) a: [
              {'scope': 5},
            ],
          },
      },
    };
  }

  Future<void> start() async {
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('standin.tokens');
    String b(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await tokens.set(
      Tokens(
        access: '${b({'alg': 'none'})}.${b({'sub': 'u1', 'sid': 'dddddddddddddddddddddddd'})}.sig',
        refresh: 'r',
        expires: DateTime.now().millisecondsSinceEpoch + 3600000,
      ),
    );
    session = Session(tokens);
    api = StaffApi(
      ApiClient(
        base: 'https://api.test',
        tokens: tokens,
        client: MockClient((req) async {
          final q = req.url.query.isEmpty ? '' : '?${req.url.query}';
          log.add('${req.method} ${req.url.path}$q');
          Object? body;
          if (req.body.isNotEmpty) {
            body = jsonDecode(req.body);
            bodies['${req.method} ${req.url.path}'] = body;
          }
          if (req.url.path == '/system/me') return _ok(session.me ?? {});
          final r = handler(req.method, req.url, body);
          if (r is Reply) return http.Response(jsonEncode(r.body), r.status, headers: {'content-type': 'application/json'});
          return _ok(r ?? {});
        }),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  http.Response _ok(Object body) => http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
}
