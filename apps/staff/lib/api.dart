// Every System API endpoint the staff app uses (mirrors landing-page dashboard/src/api.ts).
// Answers are plain JSON maps; field names and status numbers are documented next to each group
// and in format_labels.dart. Ids are 24-char hex; times are Unix ms; money is integer cents.

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart';

late final StaffApi api;

class StaffApi {
  StaffApi(this.c);
  final _media = <String, Future<Uint8List>>{};

  /// Forgets what was read in memory (sign-out): the next account starts clean.
  void forget() => _media.clear();
  final ApiClient c;

  // ---------- auth (no access token) ----------
  /// { sent: true, code? } (code only from a development API)
  Future<Json> login(String phone) async => await c.request<Json>('POST', '/auth/login', auth: false, body: {'phone': phone});

  /// { next: 'signed_in', access, refresh, expires, user, session } or { next: 'setup', setup }
  Future<Json> verify(String phone, String code, Json device) async =>
      await c.request<Json>('POST', '/auth/verify', auth: false, body: {'phone': phone, 'code': code, 'device': device});
  Future<Json> setup(String setupToken, {required String name, String? email, required Json device}) async =>
      await c.request<Json>('POST', '/auth/setup', bearer: setupToken, body: {'name': name, 'email': ?email, 'terms': true, 'device': device});
  Future<void> logout() => c.request<Object?>('POST', '/auth/logout');

  // ---------- public ----------
  /// Country: { code, name, currency, timezone, prefix }
  Future<List<Json>> countries() async => listOf((await c.request<Json>('GET', '/public/countries', auth: false))['items']);

  /// { id, name, description, countries }
  Future<List<Json>> publicCurriculums() async => listOf((await c.request<Json>('GET', '/public/curriculums', auth: false))['items']);

  // ---------- account ----------
  /// User + staff: { title, status } | null
  Future<Json> account() => c.get('/account');
  Future<Json> updateAccount({String? name, Object? email = _keep}) => c.patch('/account', {'name': ?name, if (email != _keep) 'email': email});
  Future<Json> uploadPhoto(Uint8List bytes, String mime) async => await c.request<Json>('PUT', '/account/photo', raw: bytes, rawType: mime);
  Future<Json> deletePhoto() => c.delete('/account/photo');

  /// Session: { id, name, platform, status, expires, created, current? }
  Future<List<Json>> sessions() => c.items('/account/sessions');
  Future<Json> revokeSession(String id) => c.delete('/account/sessions/$id');

  /// ?v= is the upload stamp, so a new photo never comes from the browser's cache (as the web).
  Future<Uint8List> photo(String user, [int? stamp]) => c.bytes('/users/$user/photo${stamp == null ? '' : '?v=$stamp'}');

  // ---------- access ----------
  /// { roles: [{role, scope, object}], can: { resource: { action: [{scope, object}] } } }
  Future<Json> me() => c.get('/system/me');

  /// { resources: [{id, name, actions: [{id, name}]}], scopes: {name: n}, holders: {name: n} }
  Future<Json> catalogue() => c.get('/system/catalogue');

  /// Every "only where" a resource takes: [{relationship, of, of_name, label, routes: [{path, label, links}]}],
  /// routes shortest first, the last "*" (while they have it anywhere).
  Future<List<Json>> wheres(int resource) async => listOf((await c.get('/system/catalogue/wheres/$resource'))['wheres']);

  /// Only totals the caller may list: schools, trials, users, staff, curriculums, lessons, suspensions, testimonials
  Future<Json> counts() => c.get('/system/counts');

  /// Role: { id, name, description, locked, enabled, parent, source (0 manual, 3 department heads), created }
  Future<List<Json>> roles() => c.items('/system/roles');

  /// Role + permissions: [{resource, action}]
  Future<Json> role(String id) => c.get('/system/roles/$id');
  Future<Json> createRole(String name, {String? description}) => c.post('/system/roles', {'name': name, 'description': ?description});
  Future<Json> cloneRole(String id, String name) => c.post('/system/roles/$id/clone', {'name': name});
  Future<Json> updateRole(String id, {String? name, Object? description = _keep, bool? enabled}) =>
      c.patch('/system/roles/$id', {'name': ?name, if (description != _keep) 'description': description, 'enabled': ?enabled});
  Future<Json> deleteRole(String id) => c.delete('/system/roles/$id');
  Future<void> removeCountry(String code) => c.delete('/system/countries/$code');
  Future<void> deleteDepartment(String id) => c.delete('/system/departments/$id');
  Future<void> deleteOpening(String id) => c.delete('/system/openings/$id');
  Future<Json> removeTrial(String id) => c.delete('/system/trials/$id');
  Future<void> deletePlan(String id) => c.delete('/system/plans/$id');
  Future<void> deleteInvoice(String id) => c.delete('/system/invoices/$id');
  Future<Json> removeInvoiceLine(String id, String item) => c.delete('/system/invoices/$id/items/$item');

  /// add/remove: [{resource, action}] (catalogue ids)
  Future<Json> rolePermissions(String id, {List<Json> add = const [], List<Json> remove = const []}) =>
      c.patch('/system/roles/$id/permissions', {if (add.isNotEmpty) 'add': add, if (remove.isNotEmpty) 'remove': remove});

  /// Add a resource to a role or replace its line: actions [{action, guard?, where?}] (guard null = whole scope);
  /// [where] {relationship, of, path?} is the line's "only where" condition (an action's own where overrides it).
  /// These answer { permissions, resources } like GET /system/roles/{id}.
  Future<Json> setRoleResource(String id, int resource, List<Json> actions, {Json? where}) =>
      c.put('/system/roles/$id/permissions/$resource', {'actions': actions, 'where': where});

  /// Add one action, or change its guard and condition. Both are always sent: null removes them.
  Future<Json> setRoleAction(String id, int resource, int action, {int? guard, Json? where}) =>
      c.put('/system/roles/$id/permissions/$resource/$action', {'guard': guard, 'where': where});
  Future<Json> removeRoleAction(String id, int resource, int action) => c.delete('/system/roles/$id/permissions/$resource/$action');

  /// { everyone: bool, holders: [relations rows; kind 2 = all staff, holder null, holder_name "All staff"] }
  Future<Json> roleAssignments(String id) => c.get('/system/roles/$id/assignments');

  /// Gives the role to every staff member (on the platform), or takes that away.
  Future<Json> grantEveryone(String role) => c.post('/system/relations', {'role': role, 'scope': 5, 'kind': 2});
  Future<Json> revokeEveryone(String role) => c.delete('/system/relations', {'role': role, 'scope': 5, 'kind': 2});

  /// People on a curriculum node ([level]: curriculums, grades, subjects, topics):
  /// [{ user, name, photo, title, relation, relationship, grantor_name, expires, created }].
  Future<List<Json>> nodeMembers(String level, String id) => c.items('/system/$level/$id/members');

  // Curriculum source files (books, past papers, syllabuses, marking schemes) on a node and those above it.
  Future<List<Json>> nodeFiles(String level, String id) => c.items('/system/$level/$id/files');
  Future<Json> uploadNodeFile(String level, String id, Uint8List bytes, String mime, {required String name, required int kind}) async =>
      await c.request<Json>('POST', '/system/$level/$id/files', query: {'name': name, 'kind': kind}, raw: bytes, rawType: mime);
  Future<Json> editFile(String id, {String? name, int? kind}) => c.patch('/system/files/$id', {'name': ?name, 'kind': ?kind});
  Future<void> deleteFile(String id) => c.delete('/system/files/$id');
  Future<Uint8List> fileBytes(String id) => c.bytes('/system/files/$id/download');

  /// Adds a staff member to a node or changes their relationship (0 member, 1 head, …). Answers the member row.
  Future<Json> setNodeMember(String level, String id, String user, {int? relationship, int? expires}) =>
      c.put('/system/$level/$id/members/$user', {'relationship': ?relationship, 'expires': ?expires});
  Future<void> removeNodeMember(String level, String id, String user) => c.delete('/system/$level/$id/members/$user');

  /// Invites someone by phone; resolves the user row (status 0 invited) plus notified.
  Future<Json> inviteUser({required String phone, required String name, String? email}) =>
      c.post('/system/users/invite', {'phone': phone, 'name': name, 'email': ?email});

  Future<Json> removeRoleResource(String id, int resource) => c.delete('/system/roles/$id/permissions/$resource');

  /// Relation: { role, role_name, scope, object, kind (0 user, 1 department, 2 all staff), holder, holder_name, grantor, expires, created, object_name }
  Future<List<Json>> relations({String? role, String? holder, int? scope, String? object}) =>
      c.items('/system/relations', {'role': role, 'holder': holder, 'scope': scope, 'object': object});
  Future<Json> grant({required String role, required int scope, String? object, required int kind, required String holder, int? expires}) =>
      c.post('/system/relations', {'role': role, 'scope': scope, 'object': ?object, 'kind': kind, 'holder': holder, 'expires': ?expires});
  Future<Json> revoke({required String role, required int scope, required String object, required int kind, required String holder}) =>
      c.delete('/system/relations', {'role': role, 'scope': scope, 'object': object, 'kind': kind, 'holder': holder});

  // ---------- schools ----------
  /// Page { items: School[], next }. School: { id, name, slug, kind (0 Offline, 1 Online), test (0 or 1), country, county, status (0 trial,1 active,2 suspended,3 closed), agreed, created, updated }
  /// [kind] and [test] filter independently. Rows from an older server, or saved before the Test flag (kind 2, previous_kind), come back
  /// in the new shape, and an older server that ignores the filters is filtered here too.
  Future<Json> schools({String? before, int? limit, int? status, String? country, String? q, int? kind, int? test}) async {
    final page = await c.get('/system/schools', {'before': before, 'limit': limit, 'status': status, 'country': country, 'q': q, 'kind': kind, 'test': test});
    final items = [
      for (final r in (page['items'] as List? ?? const []))
        if (r is Map) normalizeSchool(r),
    ].where((r) => (kind == null || r['kind'] == kind) && (test == null || r['test'] == test)).toList();
    return {...page, 'items': items};
  }

  /// School + owners [{id,name,phone,status}], settings {residency, replica}|null, curriculums [{id,name}], members (count)
  Future<Json> school(String id) async => normalizeSchool(await c.get('/system/schools/$id'));

  /// body: { name, slug, country, county?, kind?, test?, owner: { phone, name? } }
  Future<Json> registerSchool(Json b) => c.post('/system/schools', b);

  /// any of name, slug, county, country, kind, status
  Future<Json> updateSchool(String id, Json b) => c.patch('/system/schools/$id', b);

  /// Switches Test on for a school of either type; [name] is the school's name, typed to confirm. The type stays; nothing is deleted.
  Future<Json> makeTestSchool(String id, String name) => c.post('/system/schools/$id/test', {'confirm': name});

  /// Switches Test off; the server refuses while generated data exists. The type stays.
  Future<Json> revertTestSchool(String id) => c.post('/system/schools/$id/test/revert', {});

  /// Member: { id, name, phone, user_status, owner, status (0 invited,1 active,2 declined,3 revoked,4 left), created }
  Future<List<Json>> schoolMembers(String id) => c.items('/system/schools/$id/members');
  Future<Json> addOwner(String id, {required String phone, String? name}) => c.post('/system/schools/$id/owners', {'phone': phone, 'name': ?name});

  /// 409 last_owner when they are the only owner left. They stay a member.
  Future<Json> removeOwner(String id, String user) => c.delete('/system/schools/$id/owners/$user');

  /// residency: 0 default, 1 eu, 2 us. Upsert: always answers the row.
  Future<Json> schoolSettings(String id, {int? residency, Object? replica = _keep}) =>
      c.patch('/system/schools/$id/settings', {'residency': ?residency, if (replica != _keep) 'replica': replica});
  Future<Json> adopt(String school, String curriculum) => c.put('/system/schools/$school/curriculums/$curriculum');
  Future<Json> drop(String school, String curriculum) => c.delete('/system/schools/$school/curriculums/$curriculum');

  // ---------- users and support ----------
  /// Page { items: User[], next }. User: { id, name, phone, email, photo, terms, verified, status (0 invited,1 pending,2 active,3 suspended,4 deleted), created, updated }
  Future<Json> users({String? before, int? limit, String? q, String? phone, int? status}) =>
      c.get('/system/users', {'before': before, 'limit': limit, 'q': q, 'phone': phone, 'status': status});

  /// User + memberships [{id,name,owner,status}], staff {...}|null, suspensions [...], sessions [...]
  Future<Json> user(String id) => c.get('/system/users/$id');
  Future<Json> updateUser(String id, {String? name, Object? email = _keep}) =>
      c.patch('/system/users/$id', {'name': ?name, if (email != _keep) 'email': email});
  Future<Json> revokeUserSessions(String id) => c.delete('/system/users/$id/sessions');
  Future<Json> revokeUserSession(String id, String session) => c.delete('/system/users/$id/sessions/$session');

  /// Suspension: { id, user, name, phone, staff, reason, dispute, status (0 active,1 disputed,2 review,3 revoked), ends, created }
  Future<List<Json>> suspensions([int? status]) => c.items('/system/suspensions', {'status': status});
  Future<Json> suspend(String user, {required String reason, int? ends}) => c.post('/system/users/$user/suspensions', {'reason': reason, 'ends': ?ends});

  /// status 2 = in review, 3 = lift
  Future<Json> resolveSuspension(String id, int status) => c.patch('/system/suspensions/$id', {'status': status});

  // ---------- tickets ----------
  /// Page { items: Ticket[], next }. Without status: open and waiting. status may be 0..3 or 'all'.
  /// Ticket: { id, user, user_name, phone, school, school_name, kind (0 recovery,1 billing,2 bug,3 question,4 complaint),
  /// status (0 open,1 waiting on user,2 resolved,3 closed), staff, staff_name, staff_photo, department, department_name, created, updated, last }
  Future<Json> tickets({Object? status, int? kind, String? department, bool mine = false, String? q, int? limit, String? before}) =>
      c.get('/system/tickets', {'status': status, 'kind': kind, 'department': department, 'mine': mine ? 1 : null, 'q': q, 'limit': limit, 'before': before});

  /// Ticket + messages [{id, author, author_name, channel (0 app,1 WhatsApp,2 email), body, files, created}],
  /// people (assign picker) [{id,name,photo,title}], departments [{id,name,parent}]. `staff` is the assignee id (or null).
  Future<Json> ticket(String id, {String? assignee}) async {
    final r = await c.get('/system/tickets/$id');
    final raw = r['staff'];
    final people = listOf(r['assignable'] ?? (raw is List ? raw : r['people']));
    String? staff;
    if (raw is! List) {
      staff = raw as String?;
    } else if (r['staff_name'] != null) {
      staff = assignee ?? people.where((p) => p['name'] == r['staff_name']).map((p) => p['id'] as String).firstOrNull;
    }
    return {...r, 'staff': staff, 'people': people, 'departments': r['departments'] ?? const []};
  }

  /// The ticket then waits on the user, and is assigned to the caller if it had nobody. Answers { messages }.
  Future<Json> replyTicket(String id, String body) => c.post('/system/tickets/$id/messages', {'body': body});

  /// staff (null unassigns) and department need tickets.assign; status 2/3 needs close, 0 needs reopen.
  Future<Json> updateTicket(String id, Json b) => c.patch('/system/tickets/$id', b);

  // ---------- staff and departments ----------
  /// Staff: { id, name, phone, photo, title, license, issuer, status (0 trial,1 active,2 paused,3 left), created }
  Future<List<Json>> staff([String? department]) => c.items('/system/staff', {'department': department});

  /// Staff + email, departments [{id,name,head}], employments [{id,kind (0 hired,1 let go,2 quit),actor,reason,effective,created}], roles [{role,name,scope,object,expires}]
  Future<Json> staffMember(String id) => c.get('/system/staff/$id');

  /// { phone, name?, title, license?, issuer?, department? } -> { id }
  Future<Json> hire(Json b) => c.post('/system/staff', b);

  /// title and/or status (1 active, 2 paused)
  Future<Json> updateStaff(String id, Json b) => c.patch('/system/staff/$id', b);

  /// kind 1 let go, 2 quit
  Future<Json> leave(String id, {required int kind, String? reason, int? effective}) =>
      c.post('/system/staff/$id/leave', {'kind': kind, 'reason': ?reason, 'effective': ?effective});

  /// Department: { id, name, description, parent, created, members (count) }
  Future<List<Json>> departments() => c.items('/system/departments');

  /// { id, name, description, parent, created, members: [{id,name,phone,title,head}] }
  Future<Json> department(String id) => c.get('/system/departments/$id');
  Future<Json> createDepartment({required String name, String? description, String? parent}) =>
      c.post('/system/departments', {'name': name, 'description': ?description, 'parent': ?parent});
  Future<Json> updateDepartment(String id, Json b) => c.patch('/system/departments/$id', b);
  Future<Json> setMember(String department, String staff, {bool? head}) => c.put('/system/departments/$department/members/$staff', {'head': ?head});
  Future<Json> removeMember(String department, String staff) => c.delete('/system/departments/$department/members/$staff');

  // ---------- curriculum tree ----------
  // levels: curriculums > grades > subjects > topics > lessons
  /// Curriculum: { id, name, description, created, updated, countries: [code] }
  Future<List<Json>> curriculums() => c.items('/system/curriculums');

  /// Grade/Subject: { id, `parent`, name, position, created }; Topic adds description, updated;
  /// Lesson: { id, topic, name, minutes, position, status (0 draft,1 review,2 approved,3 retired), content, created, updated }
  Future<List<Json>> children(String parentLevel, String parent, String level) => c.items('/system/$parentLevel/$parent/$level');

  /// Node + path: [{scope, object, name}] root first
  Future<Json> node(String level, String id) => c.get('/system/$level/$id');
  Future<Json> createNode(String level, ({String level, String id})? parent, Json b) =>
      c.post(parent == null ? '/system/$level' : '/system/${parent.level}/${parent.id}/$level', b);
  Future<Json> updateNode(String level, String id, Json b) => c.patch('/system/$level/$id', b);

  // ---------- exam papers and grading scales (design/exams-api.md, Dec 26) ----------
  /// { items: [{id, subject, code, name, marks, weight, term, position, status}], weight }
  Future<Json> formats(String subject) => c.get('/system/subjects/$subject/formats');
  Future<Json> addFormat(String subject, Json b) => c.post('/system/subjects/$subject/formats', b);
  Future<Json> updateFormat(String id, Json b) => c.patch('/system/formats/$id', b);
  Future<Json> deleteFormat(String id) => c.delete('/system/formats/$id');

  /// Curriculum: { items }. Subject: { own, items (the scale in use), curriculum, curriculum_name }.
  /// Band: { id, label, min, max, points, position } with scores in hundredths of a percent.
  Future<Json> bands(String level, String id) => c.get('/system/$level/$id/bands');
  Future<Json> putBands(String level, String id, List<Json> items) => c.put('/system/$level/$id/bands', {'items': items});
  Future<Json> addBand(String level, String id, Json b) => c.post('/system/$level/$id/bands', b);
  Future<Json> ownScale(String subject) => c.post('/system/subjects/$subject/bands', {'copy': true});
  Future<Json> curriculumScale(String subject) => c.delete('/system/subjects/$subject/bands');
  Future<Json> updateBand(String id, Json b) => c.patch('/system/bands/$id', b);
  Future<Json> deleteBand(String id) => c.delete('/system/bands/$id');

  /// Deletes a node and, with [all], everything under it (409 not_empty / in_use carry `contents`).
  /// A lesson is deleted for good only with forever=1 (a bare DELETE retires it, for older builds).
  Future<Json> deleteNode(String level, String id, {bool all = false}) =>
      c.delete('/system/$level/$id', level == 'lessons' ? {'forever': '1'} : (all ? {'all': '1'} : null));

  /// What deleting a node removes: { grades, subjects, topics, lessons, questions, versions, media, files, members, roles,
  /// reviews, runs, used: { schools, plans, subscriptions, trials }, blocked }. Counts include the node at its own level.
  Future<Json> nodeContents(String level, String id) => c.get('/system/$level/$id/contents');

  /// Retire a lesson: schools stop getting it; its history is kept.
  Future<Json> retireLesson(String id) => c.post('/system/lessons/$id/retire', {});
  Future<Json> offer(String curriculum, String code) => c.put('/system/curriculums/$curriculum/countries/$code');
  Future<Json> withdraw(String curriculum, String code) => c.delete('/system/curriculums/$curriculum/countries/$code');

  /// Country + schools, curriculums (counts)
  Future<List<Json>> staffCountries() => c.items('/system/countries');
  Future<Json> addCountry(Json b) => c.post('/system/countries', b);
  Future<Json> updateCountry(String code, Json b) => c.patch('/system/countries/$code', b);

  // ---------- testimonials ----------
  /// Testimonial: { id, school, school_name, user, author, title, rating, body, status (0 submitted,1 approved,2 rejected,3 hidden), featured, created, updated }
  Future<List<Json>> testimonials([int? status]) => c.items('/system/testimonials', {'status': status});
  Future<Json> reviewTestimonial(String id, {int? status, bool? featured}) => c.patch('/system/testimonials/$id', {'status': ?status, 'featured': ?featured});

  // ---------- billing (amounts in cents; discount a whole percent) ----------
  /// Plan: { id, name, price, currency, unit (0 per learner,1 per school), months, status (0 active,1 retired), created, subscriptions, grades [{id,name,curriculum}] }
  Future<List<Json>> plans() => c.items('/system/plans');
  Future<Json> plan(String id) => c.get('/system/plans/$id');
  Future<Json> createPlan(Json b) => c.post('/system/plans', b);
  Future<Json> updatePlan(String id, Json b) => c.patch('/system/plans/$id', b);

  /// Subscription: { id, school, school_name, plan, plan_name, price, currency, unit, months, seats, discount, status (0 trial,1 active,2 past due,3 cancelled), starts, ends, created, updated }
  Future<List<Json>> subscriptions({String? school, int? status}) => c.items('/system/subscriptions', {'school': school, 'status': status});

  /// A school's payment channels: [{id, provider 0 M-Pesa, kind 0 paybill|1 till, number, name, account, primary, status, created, updated}].
  /// Credentials are never read back.
  Future<List<Json>> channels(String school) => c.items('/system/schools/$school/channels');

  /// {kind, number, name, account?, key, secret, passkey, sandbox?, store?, primary?} -> {items, id, callbacks, confirm, validate}
  Future<Json> addChannel(String school, Map<String, Object?> body) => c.post('/system/schools/$school/channels', body);

  /// {name?, account?, primary?, status? 2|3, key+secret+passkey to rotate} -> {items}
  Future<Json> updateChannel(String school, String id, Map<String, Object?> body) => c.patch('/system/schools/$school/channels/$id', body);
  Future<Json> removeChannel(String school, String id) => c.delete('/system/schools/$school/channels/$id');

  /// + grades [{id,name}], usage [{month, learners, updated}]
  Future<Json> subscription(String id) => c.get('/system/subscriptions/$id');
  Future<Json> subscribe(Json b) => c.post('/system/subscriptions', b);
  Future<Json> updateSubscription(String id, Json b) => c.patch('/system/subscriptions/$id', b);

  /// Keeps the highest count for the month; correct: true replaces it.
  Future<Json> setUsage(String id, {required String month, required int learners, bool correct = false}) =>
      c.put('/system/subscriptions/$id/usage', {'month': month, 'learners': learners, if (correct) 'correct': true});

  /// Invoice: { id, school, school_name, amount, currency, status (0 draft,1 issued,2 paid,3 overdue,4 void), due, created, paid }
  Future<List<Json>> invoices({String? school, int? status}) => c.items('/system/invoices', {'school': school, 'status': status});

  /// + items [{id, subscription, plan_name, kind (0 seats,1 extra seats,2 adjustment), quantity, price, discount, amount}],
  /// payments [{id, amount, currency, method (0 STK,1 paybill,2 bank,3 card), status (0 pending,1 completed,2 failed,3 reversed), reference, receipt, phone, created, updated}]
  Future<Json> invoice(String id) => c.get('/system/invoices/$id');

  /// 409 draft_exists, duplicate_invoice, no_subscriptions, mixed_currencies
  Future<Json> draftInvoice({required String school, required int due, List<String>? months}) =>
      c.post('/system/invoices', {'school': school, 'due': due, 'months': ?months});
  Future<Json> addAdjustment(String id, {required String subscription, required int amount}) =>
      c.post('/system/invoices/$id/items', {'subscription': subscription, 'amount': amount});

  /// Moves: 0 -> 1|4, 1 -> 3|4, 3 -> 1|4
  Future<Json> setInvoiceStatus(String id, int status) => c.patch('/system/invoices/$id', {'status': status});

  /// 409 overpayment above the balance
  Future<Json> recordPayment(String id, {required int amount, required int method, required String receipt, String? phone}) =>
      c.post('/system/invoices/$id/payments', {'amount': amount, 'method': method, 'receipt': receipt, 'phone': ?phone});
  Future<Json> refundPayment(String id) => c.delete('/system/payments/$id');

  // ---------- reviews and content (kind: 'lessons' | 'questions'; review resource 7 lesson, 8 question) ----------
  /// { current, review: {version, by, submitted}|null, needed, items: [{version, author, author_name, source, job, size, created, current, in_review, approvals, changes, rejections}] }
  Future<Json> versions(String kind, String id) => c.get('/system/$kind/$id/versions');

  /// { version, author, source, created, content: {...}, reviews: [{id, staff, staff_name, verdict (0 approve,1 changes,2 reject), comment, created}] }
  Future<Json> version(String kind, String id, String version) => c.get('/system/$kind/$id/versions/$version');
  Future<Json> saveVersion(String kind, String id, Json content) => c.post('/system/$kind/$id/versions', {'content': content});
  Future<Json> submit(String kind, String id, [String? version]) => c.post('/system/$kind/$id/submit', {'version': ?version});
  Future<Json> publish(String kind, String id, [String? version]) => c.post('/system/$kind/$id/publish', {'version': ?version});

  /// Uploads an image or video for a lesson and its questions: { id, kind, type, size }.
  Future<Json> uploadMedia(String lesson, Uint8List bytes, String mime) async =>
      await c.request<Json>('POST', '/system/lessons/$lesson/media', raw: bytes, rawType: mime);

  /// A lesson's image or video. Files never change, so they are kept in memory once fetched.
  Future<Uint8List> media(String lesson, String id) {
    final f = _media.putIfAbsent('$lesson/$id', () => c.bytes('/system/lessons/$lesson/media/$id'));
    f.catchError((Object _) {
      _media.remove('$lesson/$id');
      return Uint8List(0);
    });
    return f;
  }

  /// Question: { id, lesson, kind, marks, difficulty, source, status, content, created, updated, stem }
  Future<List<Json>> questions(String lesson) => c.items('/system/lessons/$lesson/questions');

  /// { kind, marks, difficulty, content }
  Future<Json> createQuestion(String lesson, Json b) => c.post('/system/lessons/$lesson/questions', b);
  Future<Json> question(String id) => c.get('/system/questions/$id');
  Future<Json> updateQuestion(String id, Json b) => c.patch('/system/questions/$id', b);
  Future<Json> retireQuestion(String id) => c.delete('/system/questions/$id');

  // ---------- AI content mode, content published without review, comments from schools (Dec 29) ----------
  /// { mode: 'review'|'direct', updated (ms)|null, by: {id, name}|null, can_change, connector }
  Future<Json> aiContent() => c.get('/system/ai-content');

  /// 400 confirm_required, 403, 409 connector_not_ready. -> { mode, changed }
  /// [mode] 'review' | 'ai' (AI decides) | 'direct'; [hourlyLimit] 1..100000 (how many items the AI may publish in an hour).
  Future<Json> setAiContent(String mode, {int? hourlyLimit}) => c.put('/system/ai-content', {'mode': mode, 'confirm': true, 'hourly_limit': ?hourlyLimit});

  /// What the AI published (AI decides or Direct), newest first: { items: [{ type, id, version, previous, lesson, name, path, stem, by, at,
  /// mode, via, reason, checks: {claimed, verified}, live, undone: null|{how, at} }], next }. [mode] 'ai'|'direct', [state] 'live'|'undone'|'all'.
  Future<Json> aiPublished({String? mode, String state = 'live', String? type, int? since, String? before, int limit = 50}) =>
      c.get('/system/ai/published', {'mode': mode, 'state': state, 'type': type, 'since': since, 'before': before, 'limit': limit});

  /// Takes back [items] ({type, id}) or everything since [since] (ms). -> { undone, skipped, results: [{type, id, result: 'undone'|'skipped', code, message}] }
  Future<Json> undoAi({List<Json>? items, int? since, String to = 'review'}) => c.post('/system/ai/undo', {'items': ?items, 'since': ?since, 'to': to});

  /// [{ id, staff, name, at (ms), from, to }], newest first (those who may publish).
  Future<List<Json>> aiContentAudit() => c.items('/system/ai-content/audit');

  /// The live version was published without review: [to] 'review' (back into review) or 'earlier' (left as a draft).
  /// 409 not_direct. -> { status, content, version }
  Future<Json> undoDirect(String kind, String id, String to) => c.post('/system/$kind/$id/direct/undo', {'to': to});

  /// One entry per lesson or question: { kind, id, lesson, name, path, curriculum, subject, stem, count, schools, test, states, latest, comments: [...] }.
  /// A comment: { id, school, school_name, test, kind, object, version, part, reason, text, sender, state, state_n, reply, replied_at, created, updated }.
  Future<List<Json>> commentGroups({String? curriculum, String? subject, int? state, int? test, int? ai}) => c.items('/system/comments', {
    'group': 1,
    'curriculum': curriculum,
    'subject': subject,
    'state': state,
    'test': test,
    'ai': ai,
  });

  /// state 1 seen | 2 accepted | 3 fixed | 4 declined; a reply (needed to decline). Up to 100 ids. -> { changed }
  Future<Json> decideComments(List<String> ids, {int? state, String? reply}) => c.post('/system/comments/decide', {'ids': ids, 'state': ?state, 'reply': ?reply});

  /// Marks the accepted comments of an item fixed (resource 7 lesson, 8 question). -> { fixed }
  Future<Json> fixComments(int resource, String object) => c.post('/system/comments/fix', {'resource': resource, 'object': object});

  /// Review feedback waiting for a fix: { kind, id, lesson, name, stem, path, curriculum, version, source, reviews, hold, held, school_comments: [{id, version, part, reason, text, test, origin}] }
  Future<List<Json>> reviewFeedback() => c.items('/system/reviews/feedback');

  // ---------- holds (Geek, Dec 26): 3 review places per version, one fixer of a sent-back item ----------
  /// Takes or renews a hold (24 h): kind 0 review, 1 fix. -> { version, kind, staff, name, source, expires, holders }.
  /// 409 full {holders} (review: three are on it) or held {holder} (fix: someone else is fixing).
  Future<Json> hold(String kind, String object, int hold) => c.post('/system/holds', {'resource': kind == 'lessons' ? 7 : 8, 'object': object, 'kind': hold});

  /// { review: [holder], fix: [holder] }, holder = { staff, name, source 'person'|'ai', expires }
  Future<Json> holds(String kind, String object) => c.get('/system/holds', {'resource': kind == 'lessons' ? 7 : 8, 'object': object});

  /// Lets go of your hold, or someone else's with reviews.release holds.
  Future<Json> release(String kind, String object, int hold, {String? staff}) =>
      c.delete('/system/holds/${kind == 'lessons' ? 7 : 8}/$object', {'kind': hold, 'staff': staff});

  /// Queue item: { kind, id, name, stem, path, curriculum, version, submitted, approvals, needed, held (mine), places (left), holders }
  Future<List<Json>> reviewQueue() => c.items('/system/reviews/queue');

  /// Review row: { id, resource, object, version, staff, staff_name, verdict, comment, created, lesson, name, path, stem }
  Future<List<Json>> reviews({int? resource, String? object, String? staff}) =>
      c.items('/system/reviews', {'resource': resource, 'object': object, 'staff': staff});
  Future<Json> review({required int resource, required String object, required String version, required int verdict, String? comment}) =>
      c.post('/system/reviews', {'resource': resource, 'object': object, 'version': version, 'verdict': verdict, 'comment': ?comment});

  /// { month, items: [{rank, staff, name, points, reviews, authored, me}], mine }
  Future<Json> tallies(String curriculum, [int? month]) => c.get('/system/tallies', {'curriculum': curriculum, 'month': month});

  // ---------- hiring ----------
  /// Opening: { id, title, description, department, department_name, subject, subject_name, grade_name, seats, status (0 draft,1 open,2 paused,3 closed), staff, staff_name, closes, created, updated }
  Future<List<Json>> openings({int? status, String? department}) => c.items('/system/openings', {'status': status, 'department': department});

  /// + stages [{stage, n}]
  Future<Json> opening(String id) => c.get('/system/openings/$id');
  Future<Json> createOpening(Json b) => c.post('/system/openings', b);
  Future<Json> updateOpening(String id, Json b) => c.patch('/system/openings/$id', b);

  /// move: publish | pause | close
  Future<Json> moveOpening(String id, String move) => c.post('/system/openings/$id/$move');

  /// Application: { id, opening, opening_title, user, user_name, phone, photo, stage (0 applied,1 screened,2 interview,3 offered,4 hired,5 rejected,6 withdrawn), license, issuer, created, updated }
  Future<List<Json>> applications({String? opening, int? stage}) => c.items('/system/applications', {'opening': opening, 'stage': stage});

  /// + cv, interviews [{id, kind, starts, minutes, link, status, created, panel: [{staff, staff_name, staff_photo, scores {knowledge,pedagogy,communication}|null, verdict, notes, submitted}]}],
  /// trials [{id, question, planted [{where,error}], found, score, created, submitted}], offer {id,title,pay,currency,unit,starts,status,staff,staff_name,created,updated}|null
  Future<Json> application(String id) => c.get('/system/applications/$id');

  /// Interview row: { id, application, opening, opening_title, user, user_name, photo, kind, starts, minutes, link, status, ... }
  Future<List<Json>> interviews({bool mine = false, int? from, int? to, int? status, String? opening}) =>
      c.items('/system/interviews', {'mine': mine ? 1 : null, 'from': from, 'to': to, 'status': status, 'opening': opening});

  /// The applicant's CV file (PDF) bytes.
  Future<Uint8List> cv(String id) => c.bytes('/system/applications/$id/cv');
  Future<Json> shortlist(String id) => c.post('/system/applications/$id/shortlist');
  Future<Json> reject(String id) => c.post('/system/applications/$id/reject');

  /// { kind, starts, minutes, link, panel?: [staff ids] }
  Future<Json> scheduleInterview(String id, Json b) => c.post('/system/applications/$id/interviews', b);
  Future<Json> updateInterview(String id, Json b) => c.patch('/system/interviews/$id', b);
  Future<Json> scorecard(String interview, {required Json scores, required int verdict, String? notes}) =>
      c.put('/system/interviews/$interview/scorecard', {'scores': scores, 'verdict': verdict, 'notes': notes});
  Future<Json> assignTrial(String id, Json b) => c.post('/system/applications/$id/trials', b);
  Future<Json> gradeTrial(String trial, int score) => c.post('/system/trials/$trial/grade', {'score': score});

  /// { title, pay, currency, unit (0 month,1 hour,2 reviewed item), starts }
  Future<Json> makeOffer(String id, Json b) => c.post('/system/applications/$id/offer', b);
  Future<Json> withdrawOffer(String offer) => c.post('/system/offers/$offer/withdraw');

  // ---------- AI runs (Gemini Decisions API; cost in micro-USD) ----------
  /// Page { items: Job[], next, totals: {runs, input, cost} }.
  /// Job: { id, kind, lesson, lesson_name, model, prompt, status, staff, staff_name, error, created, finished }
  Future<Json> jobs({int? status, int? kind, String? lesson, int? limit, String? before}) =>
      c.get('/system/jobs', {'status': status, 'kind': kind, 'lesson': lesson, 'limit': limit, 'before': before});

  /// + result { request {model, input, questions}, answers, usage } | null
  Future<Json> job(String id) => c.get('/system/jobs/$id');
  Future<Json> startJob(String lesson, int kind) => c.post('/system/lessons/$lesson/jobs', {'kind': kind});

  /// body: { answer } or { image (base64), mime }
  Future<Json> mark(String question, Json b) => c.post('/system/questions/$question/mark', b);
  Future<Json> cancelJob(String id) => c.post('/system/jobs/$id/cancel');
  Future<Json> retryJob(String id) => c.post('/system/jobs/$id/retry');
}

/// Marks an optional argument as "not given" so that null can mean "clear it".
const Object _keep = _Keep();

class _Keep {
  const _Keep();
}

// ---------- add staff by phone (hire dialog) ----------

/// Looks a phone up before adding staff: { phone (E.164), found, user, staff, remaining, resets }.
/// Rate limited per caller (429 lookup_limit); call it on Continue only.
extension StaffLookup on StaffApi {
  Future<Json> lookupStaff(String phone) => c.post('/system/staff/lookup', {'phone': phone});
}
