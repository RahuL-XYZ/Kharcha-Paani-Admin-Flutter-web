import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
final _dateTime = DateFormat('d MMM y, hh:mm a', 'en_US');
final _shortDate = DateFormat('d MMM y', 'en_US');
final trendDate = DateFormat('d MMM', 'en_US');
final countFormat = NumberFormat.decimalPattern('en_IN');

String money(num amount) => _inr.format(amount);
String dateLabel(DateTime? value, {bool short = false}) => value == null
    ? '—'
    : (short ? _shortDate : _dateTime).format(value.toLocal());

String label(String? value, [String fallback = '—']) =>
    value == null || value.trim().isEmpty ? fallback : value;

String initial(String value, String fallback) => value.trim().isEmpty
    ? fallback
    : String.fromCharCode(value.trimLeft().runes.first).toUpperCase();

String titleCase(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

List<String> stringList(Object? value) => value is Iterable
    ? value.whereType<String>().toList(growable: false)
    : const [];

String? textValue(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

num numberValue(Object? value) {
  final amount = value is num ? value : num.tryParse(value?.toString() ?? '');
  return amount != null && amount.isFinite ? amount : 0;
}

DateTime? parseDate(Object? value) => switch (value) {
  Timestamp() => value.toDate(),
  DateTime() => value,
  {'seconds': num seconds} => DateTime.fromMillisecondsSinceEpoch(
    (seconds * 1000).round(),
  ),
  num milliseconds
      when milliseconds.isFinite && milliseconds.abs() <= 8640000000000000 =>
    DateTime.fromMillisecondsSinceEpoch(milliseconds.round()),
  String date => DateTime.tryParse(date),
  _ => null,
};

bool matchesSearch(String input, Iterable<String?> fields) {
  final term = input.trim().toLowerCase();
  return term.isEmpty ||
      fields.any((field) => field?.toLowerCase().contains(term) ?? false);
}
