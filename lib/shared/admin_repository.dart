import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth.dart';
import 'models.dart';

class PageCursor {
  const PageCursor(this.document, {required this.unordered});

  final DocumentSnapshot<DocumentData> document;
  final bool unordered;
}

typedef RecordPage<T> = ({List<T> rows, PageCursor? next});

class AdminRepository {
  AdminRepository(this._db);

  final FirebaseFirestore _db;
  final _householdNames = <String, Future<String>>{};
  static const _server = GetOptions(source: Source.server);

  CollectionReference<DocumentData> get _users => _db.collection('users');
  CollectionReference<DocumentData> get _households =>
      _db.collection('households');
  Query<DocumentData> get _expenses => _db.collectionGroup('expenses');

  Query<DocumentData> _newest(Query<DocumentData> query) =>
      query.orderBy('createdAt', descending: true);

  Future<List<QueryDocumentSnapshot<DocumentData>>> _read(
    Query<DocumentData> query,
  ) async => (await query.get(_server)).docs;

  Future<RecordPage<QueryDocumentSnapshot<DocumentData>>> _page(
    Query<DocumentData> query,
    int size,
    PageCursor? cursor, {
    bool unordered = false,
  }) async {
    final start = cursor == null
        ? query
        : query.startAfterDocument(cursor.document);
    final docs = await _read(start.limit(size + 1));
    final rows = docs.take(size).toList(growable: false);
    return (
      rows: rows,
      next: docs.length > size
          ? PageCursor(rows.last, unordered: unordered)
          : null,
    );
  }

  UserRecord _user(QueryDocumentSnapshot<DocumentData> doc) =>
      UserRecord(doc.id, doc.data());
  Household _household(QueryDocumentSnapshot<DocumentData> doc) =>
      Household(doc.id, doc.data());
  Expense _expense(QueryDocumentSnapshot<DocumentData> doc) =>
      Expense(doc.id, doc.reference.parent.parent?.id, doc.data());

  Future<RecordPage<UserRecord>> users(PageCursor? cursor) async {
    final page = await _page(_newest(_users), 10, cursor);
    return (rows: page.rows.map(_user).toList(), next: page.next);
  }

  Future<RecordPage<Household>> households(PageCursor? cursor) async {
    final page = await _page(_newest(_households), 10, cursor);
    return (rows: page.rows.map(_household).toList(), next: page.next);
  }

  Future<RecordPage<AuditExpense>> expenses(PageCursor? cursor) async {
    final RecordPage<QueryDocumentSnapshot<DocumentData>> page;
    if (cursor == null) {
      page = await _firstExpensePage();
    } else {
      // Continue in the same server ordering used to obtain the cursor.
      page = await _page(
        cursor.unordered ? _expenses : _newest(_expenses),
        15,
        cursor,
        unordered: cursor.unordered,
      );
    }
    final records = page.rows.map(_expense).toList()
      ..sort(
        (a, b) => (b.auditDate?.millisecondsSinceEpoch ?? 0).compareTo(
          a.auditDate?.millisecondsSinceEpoch ?? 0,
        ),
      );
    final rows = await Future.wait(
      records.map(
        (expense) async => (
          expense: expense,
          householdName: await _householdName(expense.householdId),
        ),
      ),
    );
    return (rows: rows, next: page.next);
  }

  Future<RecordPage<QueryDocumentSnapshot<DocumentData>>>
  _firstExpensePage() async {
    try {
      return await _page(_newest(_expenses), 15, null);
    } on FirebaseException catch (error) {
      if (error.code != 'failed-precondition') rethrow;
      return _page(_expenses, 15, null, unordered: true);
    }
  }

  Future<String> _householdName(String? id) async {
    if (id == null) return 'Unknown Household';
    try {
      return await _householdNames.putIfAbsent(id, () async {
        final snapshot = await _households.doc(id).get(_server);
        return snapshot.data()?['name'] as String? ?? id;
      });
    } on Object {
      _householdNames.remove(id);
      return id;
    }
  }

  void clearHouseholdNames() => _householdNames.clear();

  Future<UserDetails?> userDetails(String id) async {
    final snapshot = await _users.doc(id).get(_server);
    final data = snapshot.data();
    if (data == null) return null;
    final groups = await _read(
      _households.where('memberIds', arrayContains: id),
    );
    return (
      user: UserRecord(snapshot.id, data),
      households: groups.map(_household).toList(),
    );
  }

  Future<HouseholdDetails?> householdDetails(String id) async {
    final ref = _households.doc(id);
    final data = (await ref.get(_server)).data();
    if (data == null) return null;
    final (members, expenses, settlements) = await (
      _read(ref.collection('members')),
      _read(_newest(ref.collection('expenses')).limit(50)),
      _read(_newest(ref.collection('settlements')).limit(50)),
    ).wait;
    return (
      household: Household(ref.id, data),
      members: members
          .map((doc) => HouseholdMember(doc.id, doc.data()))
          .toList(),
      expenses: expenses.map(_expense).toList(),
      settlements: settlements.map((doc) => Settlement(doc.data())).toList(),
    );
  }

  Future<Expense?> expenseDetails(ExpenseKey key) async {
    final snapshot = await _households
        .doc(key.householdId)
        .collection('expenses')
        .doc(key.expenseId)
        .get(_server);
    final data = snapshot.data();
    return data == null ? null : Expense(snapshot.id, key.householdId, data);
  }

  Future<int> _count(Query<DocumentData> query) async =>
      (await query.count().get()).count ?? 0;

  Future<({List<Expense> rows, bool latest})> _expenseSample() async {
    try {
      final docs = await _read(_newest(_expenses).limit(25));
      return (rows: docs.map(_expense).toList(), latest: true);
    } on FirebaseException catch (error) {
      if (error.code != 'failed-precondition') rethrow;
      final docs = await _read(_expenses.limit(50));
      return (rows: docs.map(_expense).toList(), latest: false);
    }
  }

  Future<DashboardSummary> dashboard() async {
    final (
      users,
      households,
      expenses,
      sample,
      newUsers,
      newHouseholds,
    ) = await (
      _count(_users),
      _count(_households),
      _count(_expenses),
      _expenseSample(),
      _read(_newest(_users).limit(5)),
      _read(_newest(_households).limit(5)),
    ).wait;
    return DashboardSummary(
      users: users,
      households: households,
      expenses: expenses,
      recentUsers: newUsers.map(_user).toList(),
      recentHouseholds: newHouseholds.map(_household).toList(),
      sample: sample.rows,
      latestSample: sample.latest,
    );
  }
}

final repositoryProvider = Provider.autoDispose<AdminRepository>((ref) {
  final adminId = ref.watch(
    sessionProvider.select((session) {
      final user = session.asData?.value;
      return user?.isAdmin == true ? user!.uid : null;
    }),
  );
  if (adminId == null) throw StateError('Administrator access required.');
  return AdminRepository(FirebaseFirestore.instance);
});

final dashboardProvider = FutureProvider.autoDispose<DashboardSummary>(
  (ref) => ref.watch(repositoryProvider).dashboard(),
);

final usersProvider = FutureProvider.autoDispose
    .family<RecordPage<UserRecord>, PageCursor?>(
      (ref, cursor) => ref.watch(repositoryProvider).users(cursor),
    );

final householdsProvider = FutureProvider.autoDispose
    .family<RecordPage<Household>, PageCursor?>(
      (ref, cursor) => ref.watch(repositoryProvider).households(cursor),
    );

final expensesProvider = FutureProvider.autoDispose
    .family<RecordPage<AuditExpense>, PageCursor?>(
      (ref, cursor) => ref.watch(repositoryProvider).expenses(cursor),
    );

final userDetailsProvider = FutureProvider.autoDispose
    .family<UserDetails?, String>(
      (ref, id) => ref.watch(repositoryProvider).userDetails(id),
    );

final householdDetailsProvider = FutureProvider.autoDispose
    .family<HouseholdDetails?, String>(
      (ref, id) => ref.watch(repositoryProvider).householdDetails(id),
    );

final expenseDetailsProvider = FutureProvider.autoDispose
    .family<Expense?, ExpenseKey>(
      (ref, key) => ref.watch(repositoryProvider).expenseDetails(key),
    );
