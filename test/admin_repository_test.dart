import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharcha_paani_admin_flutter/shared/admin_repository.dart';
import 'package:kharcha_paani_admin_flutter/shared/models.dart';

void main() {
  test('user pages use the last visible document as the next cursor', () async {
    final documents = List.generate(11, (index) => _Record('user-$index'));
    final users = _Collection(documents: documents);
    final repository = AdminRepository(_Firestore(users: users));

    final first = await repository.users(null);
    expect(users.pageSize, 11);
    expect(
      first.rows.map((row) => row.id),
      documents.take(10).map((d) => d.id),
    );
    expect(first.next?.document, same(documents[9]));

    final last = await repository.users(first.next);
    expect(last.rows.single.id, 'user-10');
    expect(last.next, isNull);
  });

  test(
    'expense pagination keeps using the query selected by the fallback',
    () async {
      final ordered = _Collection(
        error: _firestoreError('failed-precondition'),
      );
      final expenses = _Collection(
        ordered: ordered,
        documents: List.generate(16, (index) => _Record('expense-$index')),
      );
      final repository = AdminRepository(_Firestore(expenses: expenses));

      final first = await repository.expenses(null);
      expect(first.rows, hasLength(15));
      expect(first.next?.unordered, isTrue);
      expect(first.next?.document.id, 'expense-14');

      final last = await repository.expenses(first.next);
      expect(last.rows.single.expense.id, 'expense-15');
      expect(last.next, isNull);
      expect(ordered.reads, 1);
      expect(expenses.reads, 2);
    },
  );

  test(
    'expense reads propagate permission errors without falling back',
    () async {
      final error = _firestoreError('permission-denied');
      final expenses = _Collection(ordered: _Collection(error: error));
      final repository = AdminRepository(_Firestore(expenses: expenses));

      await expectLater(repository.expenses(null), throwsA(same(error)));
      expect(expenses.reads, 0);
    },
  );

  test(
    'a missing user returns null before loading associated households',
    () async {
      final repository = AdminRepository(_Firestore(users: _Collection()));
      expect(await repository.userDetails('missing'), isNull);
    },
  );
}

FirebaseException _firestoreError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

class _Firestore extends Fake implements FirebaseFirestore {
  _Firestore({this.users, this.expenses});

  final _Collection? users;
  final _Collection? expenses;

  @override
  CollectionReference<DocumentData> collection(String collectionPath) {
    expect(collectionPath, 'users');
    return users!;
  }

  @override
  Query<DocumentData> collectionGroup(String collectionPath) {
    expect(collectionPath, 'expenses');
    return expenses!;
  }
}

// These test doubles exercise the repository without a native Firebase plugin.
// ignore: subtype_of_sealed_class
class _Collection extends Fake implements CollectionReference<DocumentData> {
  _Collection({
    this.documents = const [],
    this.ordered,
    this.error,
    List<int>? readLimits,
    this.start = 0,
    this.maxRows = 0,
  }) : _readLimits = readLimits ?? [];

  final List<_Record> documents;
  final _Collection? ordered;
  final FirebaseException? error;
  final List<int> _readLimits;
  final int start;
  final int maxRows;

  int get reads => _readLimits.length;
  int get pageSize => _readLimits.last;

  @override
  DocumentReference<DocumentData>? get parent => null;

  @override
  Query<DocumentData> orderBy(Object field, {bool descending = false}) {
    expect(field, 'createdAt');
    expect(descending, isTrue);
    return ordered ?? this;
  }

  @override
  Query<DocumentData> startAfterDocument(DocumentSnapshot documentSnapshot) {
    final start = documents.indexOf(documentSnapshot as _Record) + 1;
    expect(start, greaterThan(0));
    return _query(start: start, limit: maxRows);
  }

  @override
  Query<DocumentData> limit(int limit) => _query(start: start, limit: limit);

  _Collection _query({required int start, required int limit}) => _Collection(
    documents: documents,
    error: error,
    readLimits: _readLimits,
    start: start,
    maxRows: limit,
  );

  @override
  Future<QuerySnapshot<DocumentData>> get([GetOptions? options]) async {
    expect(options?.source, Source.server);
    _readLimits.add(maxRows);
    final failure = error;
    if (failure != null) throw failure;
    return _Results(documents.skip(start).take(maxRows).toList());
  }

  @override
  DocumentReference<DocumentData> doc([String? path]) {
    expect(path, 'missing');
    return _Reference(this);
  }
}

class _Results extends Fake implements QuerySnapshot<DocumentData> {
  _Results(this.docs);

  @override
  final List<QueryDocumentSnapshot<DocumentData>> docs;
}

// ignore: subtype_of_sealed_class
class _Record extends Fake implements QueryDocumentSnapshot<DocumentData> {
  _Record(this.id);

  @override
  final String id;

  @override
  DocumentReference<DocumentData> get reference => _Reference(_Collection());

  @override
  DocumentData data() => {};
}

// ignore: subtype_of_sealed_class
class _Reference extends Fake implements DocumentReference<DocumentData> {
  _Reference(this.parent);

  @override
  final CollectionReference<DocumentData> parent;

  @override
  Future<DocumentSnapshot<DocumentData>> get([GetOptions? options]) async {
    expect(options?.source, Source.server);
    return _MissingRecord();
  }
}

// ignore: subtype_of_sealed_class
class _MissingRecord extends Fake implements DocumentSnapshot<DocumentData> {
  @override
  DocumentData? data() => null;
}
