import 'package:web/web.dart' as web;

String? readThemePreference(String key) => web.window.localStorage.getItem(key);
void writeThemePreference(String key, String value) =>
    web.window.localStorage.setItem(key, value);
