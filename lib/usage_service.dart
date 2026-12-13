import 'package:flutter/services.dart';
import 'models.dart';

/// ارتباط با بخش اندرویدی برای گرفتن آمار مصرف اینترنت
class UsageService {
  static const MethodChannel _channel =
      MethodChannel('data_usage_app/native');

  /// آیا کاربر اجازه‌ی «دسترسی به میزان استفاده» را داده؟
  static Future<bool> hasPermission() async {
    try {
      final r = await _channel.invokeMethod<bool>('hasPermission');
      return r ?? false;
    } catch (_) {
      return false;
    }
  }

  /// باز کردن صفحه‌ی تنظیمات برای دادن اجازه
  static Future<void> openSettings() async {
    try {
      await _channel.invokeMethod('openSettings');
    } catch (_) {}
  }

  /// فقط مجموع مصرف (سریع، مناسب نمودارها)
  static Future<UsageSummary> getTotals(DateTime start, DateTime end) async {
    try {
      final r = await _channel.invokeMethod<Map>('getTotals', {
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      });
      return UsageSummary(
        mobile: (r?['mobile'] as num?)?.toInt() ?? 0,
        wifi: (r?['wifi'] as num?)?.toInt() ?? 0,
        apps: const [],
      );
    } catch (_) {
      return const UsageSummary(mobile: 0, wifi: 0, apps: []);
    }
  }

  /// مجموع مصرف به همراه لیست اپ‌ها
  static Future<UsageSummary> getSummary(DateTime start, DateTime end) async {
    try {
      final r = await _channel.invokeMethod<Map>('getSummary', {
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      });
      final list = (r?['apps'] as List?) ?? [];
      final apps = list.map((e) {
        final m = e as Map;
        return AppUsage(
          packageName: (m['package'] as String?) ?? '',
          name: (m['name'] as String?) ?? '',
          mobile: (m['mobile'] as num?)?.toInt() ?? 0,
          wifi: (m['wifi'] as num?)?.toInt() ?? 0,
        );
      }).toList();
      apps.sort((a, b) => b.total.compareTo(a.total));
      return UsageSummary(
        mobile: (r?['mobile'] as num?)?.toInt() ?? 0,
        wifi: (r?['wifi'] as num?)?.toInt() ?? 0,
        apps: apps,
      );
    } catch (_) {
      return const UsageSummary(mobile: 0, wifi: 0, apps: []);
    }
  }
}