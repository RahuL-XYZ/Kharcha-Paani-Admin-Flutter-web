import '../core/formatting.dart';

typedef DocumentData = Map<String, dynamic>;

class UserRecord {
  UserRecord(this.id, DocumentData data)
    : name = textValue(data['name']),
      email = textValue(data['email']),
      isAdmin = data['isAdmin'] == true,
      createdAt = parseDate(data['createdAt']);

  final String id;
  final String? name;
  final String? email;
  final bool isAdmin;
  final DateTime? createdAt;

  String get displayName => label(name, 'Anonymous User');
}

class Household {
  Household(this.id, DocumentData data)
    : name = textValue(data['name']),
      category = textValue(data['category']),
      inviteCode = textValue(data['inviteCode']),
      memberCount = _memberCount(data),
      createdAt = parseDate(data['createdAt']);

  final String id;
  final String? name;
  final String? category;
  final String? inviteCode;
  final int memberCount;
  final DateTime? createdAt;

  String get displayName => label(name, 'Unnamed Household');

  static int _memberCount(DocumentData data) {
    final ids = stringList(data['memberIds']);
    final stored = numberValue(data['memberCount']).toInt();
    if (ids.isNotEmpty) return ids.length;
    return stored > 0 ? stored : 1;
  }
}

class HouseholdMember {
  HouseholdMember(this.id, DocumentData data)
    : name = textValue(data['name']),
      email = textValue(data['email']),
      role = label(textValue(data['role']), 'member');

  final String id;
  final String? name;
  final String? email;
  final String role;
}

typedef ExpenseKey = ({String householdId, String expenseId});

class Expense {
  Expense(this.id, this.householdId, DocumentData data)
    : title = textValue(data['title']),
      amount = numberValue(data['amount']),
      category = textValue(data['category']),
      splitType = textValue(data['splitType']),
      paidBy = textValue(data['paidBy']),
      notes = textValue(data['notes']),
      participants = stringList(data['participants']),
      date = parseDate(data['date']),
      createdAt = parseDate(data['createdAt']);

  final String id;
  final String? householdId;
  final String? title;
  final num amount;
  final String? category;
  final String? splitType;
  final String? paidBy;
  final String? notes;
  final List<String> participants;
  final DateTime? date;
  final DateTime? createdAt;

  String get displayTitle => label(title, 'Untitled Expense');
  String get splitLabel => titleCase(label(splitType, 'Equal'));
  String get filterCategory => label(category, 'Other');
  DateTime? get transactionDate => date ?? createdAt;
  DateTime? get auditDate => createdAt ?? date;
}

class Settlement {
  Settlement(DocumentData data)
    : amount = numberValue(data['amount']),
      fromUser = textValue(data['fromUser']),
      toUser = textValue(data['toUser']),
      createdAt = parseDate(data['createdAt']);

  final num amount;
  final String? fromUser;
  final String? toUser;
  final DateTime? createdAt;
}

typedef AuditExpense = ({Expense expense, String householdName});
typedef UserDetails = ({UserRecord user, List<Household> households});
typedef HouseholdDetails = ({
  Household household,
  List<HouseholdMember> members,
  List<Expense> expenses,
  List<Settlement> settlements,
});

typedef TrendPoint = ({String label, num amount});

class DashboardSummary {
  DashboardSummary({
    required this.users,
    required this.households,
    required this.expenses,
    required this.recentUsers,
    required this.recentHouseholds,
    required List<Expense> sample,
    required this.latestSample,
  }) : volume = sample.fold<num>(0, (total, expense) => total + expense.amount),
       trend = _trend(sample);

  final int users;
  final int households;
  final int expenses;
  final List<UserRecord> recentUsers;
  final List<Household> recentHouseholds;
  final num volume;
  final List<TrendPoint> trend;
  final bool latestSample;

  static List<TrendPoint> _trend(List<Expense> expenses) {
    final daily = <DateTime, num>{};
    num undated = 0;
    var hasUndated = false;
    for (final expense in expenses) {
      final date = expense.date?.toLocal();
      if (date == null) {
        undated += expense.amount;
        hasUndated = true;
        continue;
      }
      final day = DateTime(date.year, date.month, date.day);
      daily.update(
        day,
        (amount) => amount + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }
    final days = daily.keys.toList()..sort();
    return [
      for (final day in days)
        (label: trendDate.format(day), amount: daily[day]!),
      if (hasUndated) (label: 'Recent', amount: undated),
    ];
  }
}
