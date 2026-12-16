final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? validateLoginEmail(String? value) =>
    _emailPattern.hasMatch(value?.trim() ?? '')
    ? null
    : 'Please enter a valid email address';

String? validateLoginPassword(String? value) =>
    (value?.length ?? 0) < 6 ? 'Password must be at least 6 characters' : null;
