import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// زبان برنامه (فارسی یا انگلیسی)
class AppLang extends ChangeNotifier {
  AppLang._();
  static final AppLang instance = AppLang._();

  String code = 'fa';
  bool get isFa => code == 'fa';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      code = p.getString('lang') ?? 'fa';
    } catch (_) {}
  }

  Future<void> set(String newCode) async {
    if (newCode == code) return;
    code = newCode;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('lang', newCode);
    } catch (_) {}
  }
}

class AppLangScope extends InheritedNotifier<AppLang> {
  const AppLangScope({super.key, required AppLang lang, required super.child})
      : super(notifier: lang);
}

bool isFaOf(BuildContext context) {
  final scope = context.dependOnInheritedWidgetOfExactType<AppLangScope>();
  return scope?.notifier?.isFa ?? true;
}

/// متن فارسی یا انگلیسی بر اساس زبان انتخاب‌شده
String tr(BuildContext context, String fa, String en) =>
    isFaOf(context) ? fa : en;