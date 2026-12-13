/// مصرف یک اپ (همه‌ی مقادیر بر حسب بایت)
class AppUsage {
  final String packageName;
  final String name;
  final int mobile;
  final int wifi;

  const AppUsage({
    required this.packageName,
    required this.name,
    required this.mobile,
    required this.wifi,
  });

  int get total => mobile + wifi;
}

/// خلاصه‌ی مصرف در یک بازه (یک روز، یک هفته یا یک ماه)
class UsageSummary {
  final int mobile;
  final int wifi;
  final List<AppUsage> apps;

  const UsageSummary({
    required this.mobile,
    required this.wifi,
    required this.apps,
  });

  int get total => mobile + wifi;
}

/// تبدیل عدد انگلیسی به فارسی
String toFa(String input) {
  const en = '0123456789';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  var out = input;
  for (var i = 0; i < en.length; i++) {
    out = out.replaceAll(en[i], fa[i]);
  }
  return out;
}

/// نوشتن حجم به شکل خوانا (فارسی یا انگلیسی)
String formatBytes(int bytes, {bool fa = true}) {
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;

  String number;
  String unit;
  if (bytes >= gb) {
    number = (bytes / gb).toStringAsFixed(2);
    unit = fa ? 'گیگابایت' : 'GB';
  } else if (bytes >= mb) {
    number = (bytes / mb).toStringAsFixed(1);
    unit = fa ? 'مگابایت' : 'MB';
  } else if (bytes >= kb) {
    number = (bytes / kb).toStringAsFixed(0);
    unit = fa ? 'کیلوبایت' : 'KB';
  } else {
    number = '$bytes';
    unit = fa ? 'بایت' : 'B';
  }

  if (fa) {
    return '${toFa(number).replaceAll('.', '٫')} $unit';
  }
  return '$number $unit';
}