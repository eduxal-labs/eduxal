// The System API calls this app makes (https://api.eduxal.com). School data does not come from
// here: it syncs with each school's Durable Object (see sync/).

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;

late final SchoolApi api;

const _keep = Object();

class SchoolApi {
  SchoolApi(this.c);
  final ApiClient c;

  // sign-in
  Future<Json> login(String phone) async => await c.request<Json>('POST', '/auth/login', auth: false, body: {'phone': phone});
  Future<Json> verify(String phone, String code, Json device) async =>
      await c.request<Json>('POST', '/auth/verify', auth: false, body: {'phone': phone, 'code': code, 'device': device});
  Future<Json> setup(String setupToken, {required String name, String? email, required Json device}) async =>
      await c.request<Json>('POST', '/auth/setup', bearer: setupToken, body: {'name': name, 'email': ?email, 'terms': true, 'device': device});
  Future<void> logout() => c.request<Object?>('POST', '/auth/logout');
  /// The open "only where" choices for one resource (public, the same for every school).
  Future<Json> wheres(String table) async => await c.request<Json>('GET', '/schools/catalogue/wheres/$table', auth: false);
  Future<List<Json>> countries() async => listOf((await c.request<Json>('GET', '/public/countries', auth: false))['items']);

  /// The school protocol the server speaks now (its catalogue's version).
  Future<int> serverProtocol() async => ((await c.request<Json>('GET', '/schools/catalogue', auth: false))['version'] as num?)?.toInt() ?? 1;

  // account
  Future<Json> account() => c.get('/account');
  Future<Json> updateAccount({String? name, Object? email = _keep}) => c.patch('/account', {'name': ?name, if (email != _keep) 'email': email});
  Future<Json> uploadPhoto(Uint8List bytes, String mime) async => await c.request<Json>('PUT', '/account/photo', raw: bytes, rawType: mime);
  Future<Json> deletePhoto() => c.delete('/account/photo');
  Future<Json> changePhone(String phone) => c.post('/account/phone', {'phone': phone});
  Future<Json> verifyPhone(String phone, String code) => c.post('/account/phone/verify', {'phone': phone, 'code': code});
  Future<List<Json>> sessions() => c.items('/account/sessions');
  Future<Json> revokeSession(String id) => c.delete('/account/sessions/$id');
  /// This device's push token, and the kinds of news it does not want (server skips them).
  Future<Json> setPush(String? token, {List<String> mute = const []}) => c.patch('/account/sessions/current', {'push': token, 'mute': mute});
  Future<Uint8List> photo(String user) => c.bytes('/users/$user/photo');
  Future<Json> exportData() => c.get('/account/export');
  Future<Json> deleteAccount() => c.post('/account/delete');
  Future<Json> confirmDelete(String code) => c.post('/account/delete/confirm', {'code': code});

  // schools I belong to (status 0 invited, 1 active)
  Future<List<Json>> memberships() => c.items('/account/memberships');
  // these three are answered by the school itself
  Future<Json> leave(String school) => c.post('/schools/$school/memberships/leave');
  Future<Json> accept(String school) => c.post('/schools/$school/memberships/accept');
  Future<Json> decline(String school) => c.post('/schools/$school/memberships/decline');
  Future<Uint8List> logo(String school) => c.bytes('/logos/schools/$school');

  // school files (HTTP, not the socket): photos, scans, notice files
  // published lessons and questions (content format Dec 22 2026); versions and media never change
  Future<Json> topicContent(String school, String topic) => c.get('/schools/$school/content/topics/$topic', {'content': '1'});
  Future<Json> contentVersion(String school, String kind, String id, String version) => c.get('/schools/$school/content/$kind/$id/$version');
  Future<Uint8List> contentMedia(String school, String lesson, String media) => c.bytes('/schools/$school/content/lessons/$lesson/media/$media');
  Future<Uint8List> studentPhoto(String school, String student) => c.bytes('/schools/$school/files/students/$student/photo');
  Future<void> putStudentPhoto(String school, String student, Uint8List bytes, String mime) =>
      c.request<Object?>('PUT', '/schools/$school/files/students/$student/photo', raw: bytes, rawType: mime);
  Future<void> deleteStudentPhoto(String school, String student) => c.request<Object?>('DELETE', '/schools/$school/files/students/$student/photo');
  Future<void> putNoticeFile(String school, String notice, String file, Uint8List bytes, String mime) =>
      c.request<Object?>('PUT', '/schools/$school/files/notices/$notice/$file', raw: bytes, rawType: mime);
  Future<Uint8List> noticeFile(String school, String notice, String file) => c.bytes('/schools/$school/files/notices/$notice/$file');
  /// A school file by its path under files/ (receipts, case evidence).
  Future<void> putFile(String school, String path, Uint8List bytes, String mime) => c.request<Object?>('PUT', '/schools/$school/files/$path', raw: bytes, rawType: mime);
  Future<Uint8List> getFile(String school, String path) => c.bytes('/schools/$school/files/$path');
  Future<Uint8List> scan(String school, String scan) => c.bytes('/schools/$school/files/scans/$scan');

  /// Scanned papers of one piece of work: any pages of any students, in any order. The school reads the
  /// codes on them and marks them; what it finds comes back as `sheets`.
  Future<void> putScan(String school, String scan, Uint8List bytes, String mime, {required String item}) => c.request<Object?>('PUT', '/schools/$school/files/scans/$scan?item=$item', raw: bytes, rawType: mime);

  /// The picture of a written answer in a student's practice.
  Future<void> putAnswer(String school, String task, String question, Uint8List jpeg) => c.request<Object?>('PUT', '/schools/$school/files/answers/$task/$question', raw: jpeg, rawType: 'image/jpeg');
  Future<void> deleteAnswer(String school, String task, String question) => c.request<Object?>('DELETE', '/schools/$school/files/answers/$task/$question');
  Future<Uint8List> answerPhoto(String school, String task, String question) => c.bytes('/schools/$school/files/answers/$task/$question');

  /// A Test school's tools (owners only, and only in a Test school: the school decides). [path] may carry a query.
  Future<Json> testCall(String school, String method, String path, [Json? body]) async {
    final i = path.indexOf('?');
    final r = await c.request<Json?>(method, '/schools/$school/test/${i < 0 ? path : path.substring(0, i)}', query: i < 0 ? null : Uri.splitQueryString(path.substring(i + 1)), body: method == 'GET' ? null : (body ?? const {}));
    return r ?? {};
  }

  /// A question with its right answer, once the student's task it was in is marked.
  Future<Json> solvedQuestion(String school, String id, String version, String task) => c.get('/schools/$school/content/questions/$id/$version', {'task': task});

  /// A transfer's package (the student's records as the new school receives them), from either school.
  Future<Json> transferPackage(String school, String transfer) => c.get('/schools/$school/files/transfers/$transfer/package');

  // M-Pesa channels (paybill or till), managed over HTTP; credentials go in and never come back
  Future<List<Json>> channels(String school) => c.items('/schools/$school/channels');
  Future<Json> addChannel(String school, Json body) => c.post('/schools/$school/channels', body);
  Future<Json> updateChannel(String school, String channel, Json body) => c.patch('/schools/$school/channels/$channel', body);
  Future<Json> removeChannel(String school, String channel) => c.delete('/schools/$school/channels/$channel');

  // Staff payouts: sending is two calls with the person's own sign-in, never queued. The code goes to the sender's own phone.
  Future<Json> payoutCode(String school, List<String> ids) => c.post('/schools/$school/payouts/code', {'ids': ids});
  Future<Json> payoutSend(String school, List<String> ids, String code) => c.post('/schools/$school/payouts/send', {'ids': ids, 'code': code});
  /// Finance agrees to pay a number that was changed in the last 7 days, or that differs from the one shown when the payout was prepared.
  Future<Json> payoutConfirm(String school, String id) => c.post('/schools/$school/payouts/confirm', {'id': id});

  /// Who has this phone number, before adding them (limited: see Lookup).
  Future<Json> lookup(String school, String phone) => c.post('/schools/$school/lookup', {'phone': phone});

  /// The online schools anyone may join, and joining one: { self: true, gender, born } or a child's details.
  Future<List<Json>> onlineSchools() async => listOf((await c.request<Json>('GET', '/schools/online', auth: false))['items']);
  Future<Json> joinOnline(String school, Json body) => c.post('/schools/$school/join', body);

  /// The school's history of changes (audit.view), newest first; `before` is the last item's id.
  Future<Json> audit(String school, Map<String, Object?> query) => c.get('/schools/$school/audit', query);

  /// The history between two times as CSV (audit.export).
  Future<Uint8List> auditExport(String school, int from, int to) => c.bytes('/schools/$school/audit/export?from=$from&to=$to');
}
