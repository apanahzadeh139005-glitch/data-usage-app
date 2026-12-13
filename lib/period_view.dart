import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'app_icon.dart';
import 'l10n.dart';
import 'models.dart';
import 'settings_page.dart';
import 'usage_service.dart';

enum Period { daily, weekly, monthly }

class _Bucket {
  final DateTime start;
  final DateTime end;
  final String label;
  final String title;
  const _Bucket(this.start, this.end, this.label, this.title);
}

const _shortWeekFa = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const _weekEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _monthEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

// هفته‌ی ایرانی از شنبه شروع می‌شود (شنبه = ۰)
int _persianWeekOffset(DateTime d) => (d.weekday + 1) % 7;

// هفته‌ی انگلیسی از دوشنبه شروع می‌شود
int _mondayWeekOffset(DateTime d) => d.weekday - 1;

DateTime _toGregorian(Jalali j) {
  final g = j.toDateTime();
  return DateTime(g.year, g.month, g.day);
}

List<_Bucket> _buildBuckets(Period period, bool fa) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final list = <_Bucket>[];

  if (period == Period.daily) {
    for (var i = 7; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      final next = DateTime(today.year, today.month, today.day - i + 1);
      final end = i == 0 ? now : next;
      if (fa) {
        final j = Jalali.fromDateTime(day);
        final f = j.formatter;
        final dayNum = toFa('${j.day}');
        final title = i == 0
            ? 'امروز'
            : i == 1
                ? 'دیروز'
                : '${f.wN} $dayNum ${f.mN}';
        list.add(_Bucket(
          day,
          end,
          '${_shortWeekFa[_persianWeekOffset(day)]}\n$dayNum',
          title,
        ));
      } else {
        final wd = _weekEn[day.weekday - 1];
        final title = i == 0
            ? 'Today'
            : i == 1
                ? 'Yesterday'
                : '$wd, ${_monthEn[day.month - 1]} ${day.day}';
        list.add(_Bucket(day, end, '$wd\n${day.day}', title));
      }
    }
  } else if (period == Period.weekly) {
    final offset = fa ? _persianWeekOffset(today) : _mondayWeekOffset(today);
    final weekStart = DateTime(today.year, today.month, today.day - offset);
    for (var i = 7; i >= 0; i--) {
      final s = DateTime(weekStart.year, weekStart.month, weekStart.day - 7 * i);
      final e = DateTime(s.year, s.month, s.day + 7);
      final last = DateTime(s.year, s.month, s.day + 6);
      final end = i == 0 ? now : e;
      if (fa) {
        final js = Jalali.fromDateTime(s);
        final je = Jalali.fromDateTime(last);
        final title = i == 0
            ? 'این هفته'
            : '${toFa('${js.day}')} ${js.formatter.mN} تا ${toFa('${je.day}')} ${je.formatter.mN}';
        list.add(_Bucket(
          s,
          end,
          '${toFa('${js.day}')}\n${js.formatter.mN}',
          title,
        ));
      } else {
        final title = i == 0
            ? 'This week'
            : '${_monthEn[s.month - 1]} ${s.day} – ${_monthEn[last.month - 1]} ${last.day}';
        list.add(_Bucket(s, end, '${s.day}\n${_monthEn[s.month - 1]}', title));
      }
    }
  } else if (fa) {
    final jn = Jalali.fromDateTime(today);
    var y = jn.year;
    var m = jn.month;
    for (var k = 0; k < 5; k++) {
      m--;
      if (m == 0) {
        m = 12;
        y--;
      }
    }
    for (var i = 5; i >= 0; i--) {
      final js = Jalali(y, m, 1);
      var ny = y;
      var nm = m + 1;
      if (nm == 13) {
        nm = 1;
        ny++;
      }
      final s = _toGregorian(js);
      final e = _toGregorian(Jalali(ny, nm, 1));
      list.add(_Bucket(
        s,
        i == 0 ? now : e,
        js.formatter.mN,
        i == 0 ? 'این ماه' : '${js.formatter.mN} ${toFa('$y')}',
      ));
      m = nm;
      y = ny;
    }
  } else {
    var y = today.year;
    var m = today.month;
    for (var k = 0; k < 5; k++) {
      m--;
      if (m == 0) {
        m = 12;
        y--;
      }
    }
    for (var i = 5; i >= 0; i--) {
      var ny = y;
      var nm = m + 1;
      if (nm == 13) {
        nm = 1;
        ny++;
      }
      final s = DateTime(y, m, 1);
      final e = DateTime(ny, nm, 1);
      list.add(_Bucket(
        s,
        i == 0 ? now : e,
        _monthEn[m - 1],
        i == 0 ? 'This month' : '${_monthEn[m - 1]} $y',
      ));
      m = nm;
      y = ny;
    }
  }
  return list;
}

class PeriodView extends StatefulWidget {
  final Period period;
  const PeriodView({super.key, required this.period});

  @override
  State<PeriodView> createState() => _PeriodViewState();
}

class _PeriodViewState extends State<PeriodView> {
  List<_Bucket> _buckets = [];
  List<int> _totals = [];
  int _selected = 0;
  UsageSummary? _summary;
  bool _loadingChart = true;
  bool? _fa;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final fa = isFaOf(context);
    if (_fa != fa) {
      _fa = fa;
      _buckets = _buildBuckets(widget.period, fa);
      _selected = _buckets.length - 1;
      _summary = null;
      _totals = [];
      _loadingChart = true;
      _load();
    }
  }

  Future<void> _load() async {
    _buckets = _buildBuckets(widget.period, _fa ?? true);
    final results = await Future.wait(
      _buckets.map((b) => UsageService.getTotals(b.start, b.end)),
    );
    if (!mounted) return;
    setState(() {
      _totals = results.map((r) => r.total).toList();
      _loadingChart = false;
    });
    await _loadSummary(_selected);
  }

  Future<void> _loadSummary(int i) async {
    final b = _buckets[i];
    final s = await UsageService.getSummary(b.start, b.end);
    if (!mounted || _selected != i) return;
    setState(() => _summary = s);
  }

  void _select(int i) {
    if (i == _selected) return;
    setState(() {
      _selected = i;
      _summary = null;
    });
    _loadSummary(i);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fa = isFaOf(context);
    final bucket = _buckets[_selected];

    final pageTitle = switch (widget.period) {
      Period.daily => tr(context, 'مصرف روزانه', 'Daily usage'),
      Period.weekly => tr(context, 'مصرف هفتگی', 'Weekly usage'),
      Period.monthly => tr(context, 'مصرف ماهانه', 'Monthly usage'),
    };
    final hint = switch (widget.period) {
      Period.daily =>
        tr(context, 'امروز و ۷ روز قبل', 'Today and the previous 7 days'),
      Period.weekly => tr(context, '۸ هفته‌ی اخیر', 'Last 8 weeks'),
      Period.monthly => tr(context, '۶ ماه اخیر', 'Last 6 months'),
    };

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            textDirection: TextDirection.ltr,
            children: [
              IconButton.filledTonal(
                tooltip: tr(context, 'تنظیمات', 'Settings'),
                icon: const Icon(Icons.settings_rounded),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pageTitle,
                      style: text.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _SummaryCard(
              key: ValueKey('$_selected-${_summary != null}-$fa'),
              title: bucket.title,
              summary: _summary,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: _chart(scheme),
          ),
          const SizedBox(height: 24),
          Text(
            tr(context, 'مصرف برنامه‌ها', 'Apps usage'),
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _appList(scheme, text),
        ],
      ),
    );
  }

  Widget _chart(ColorScheme scheme) {
    if (_loadingChart || _buckets.isEmpty) {
      return const SizedBox(
        height: 210,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final maxVal = _totals.fold<int>(0, (a, b) => a > b ? a : b);
    final maxY = (maxVal == 0 ? 1 : maxVal) * 1.2;

    return SizedBox(
      height: 210,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: BarChart(
          BarChartData(
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 46,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= _buckets.length) {
                      return const SizedBox.shrink();
                    }
                    final sel = i == _selected;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _buckets[i].label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.3,
                          fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                          color: sel
                              ? scheme.primary
                              : scheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              handleBuiltInTouches: false,
              touchExtraThreshold:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 300),
              touchCallback: (event, response) {
                if (event is FlTapUpEvent && response?.spot != null) {
                  _select(response!.spot!.touchedBarGroupIndex);
                }
              },
            ),
            barGroups: List.generate(_buckets.length, (i) {
              final v = i < _totals.length ? _totals[i].toDouble() : 0.0;
              final sel = i == _selected;
              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: v == 0 ? maxY * 0.02 : v,
                    width: 20,
                    borderRadius: BorderRadius.circular(8),
                    gradient: sel
                        ? const LinearGradient(
                            colors: [Color(0xFF5B6CFF), Color(0xFF8E54E9)],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          )
                        : null,
                    color: sel ? null : scheme.primary.withValues(alpha: 0.28),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxY,
                      color: scheme.onSurface.withValues(alpha: 0.05),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _appList(ColorScheme scheme, TextTheme text) {
    final s = _summary;
    if (s == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final apps = s.apps.where((a) => a.total > 0).toList();
    if (apps.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            tr(context, 'مصرفی ثبت نشده است', 'No usage recorded'),
            style: text.bodyLarge?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
      );
    }
    final top = apps.first.total;
    final count = apps.length > 50 ? 50 : apps.length;
    return Column(
      children: [
        for (var i = 0; i < count; i++)
          _AppTile(
            key: ValueKey('$_selected-${apps[i].packageName}'),
            app: apps[i],
            index: i,
            fraction: apps[i].total / top,
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final UsageSummary? summary;
  const _SummaryCard({super.key, required this.title, required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final fa = isFaOf(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF5B6CFF), Color(0xFF8E54E9)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B6CFF).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s == null ? '...' : formatBytes(s.total, fa: fa),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _Pill(
                  icon: Icons.signal_cellular_alt_rounded,
                  label: tr(context, 'سیم‌کارت', 'Mobile'),
                  value: s == null ? '...' : formatBytes(s.mobile, fa: fa),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Pill(
                  icon: Icons.wifi_rounded,
                  label: tr(context, 'وای‌فای', 'Wi-Fi'),
                  value: s == null ? '...' : formatBytes(s.wifi, fa: fa),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Pill({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final AppUsage app;
  final int index;
  final double fraction;
  const _AppTile({
    super.key,
    required this.app,
    required this.index,
    required this.fraction,
  });

  static const _colors = [
    Color(0xFF5B6CFF),
    Color(0xFF8E54E9),
    Color(0xFF00B894),
    Color(0xFFFF7675),
    Color(0xFFFDA85A),
    Color(0xFF0984E3),
    Color(0xFFE84393),
  ];

  String _displayName(BuildContext context) {
    final pkg = app.packageName;
    if (pkg == 'removed') {
      return tr(context, 'برنامه‌های حذف‌شده', 'Removed apps');
    }
    if (pkg == 'tethering') {
      return tr(context, 'اشتراک‌گذاری اینترنت (هات‌اسپات)', 'Hotspot (tethering)');
    }
    if (pkg.startsWith('uid_')) {
      return '${tr(context, 'سیستم', 'System')} (${pkg.substring(4)})';
    }
    return app.name.isEmpty ? pkg : app.name;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fa = isFaOf(context);
    final color = _colors[app.packageName.hashCode.abs() % _colors.length];
    final name = _displayName(context);
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final delay = (index * 40).clamp(0, 400);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              foregroundImage: AppIconProvider(app.packageName),
              backgroundColor: color.withValues(alpha: 0.15),
              child: Text(
                letter,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatBytes(app.total, fa: fa),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: fraction),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '${tr(context, 'سیم‌کارت', 'Mobile')}: ${formatBytes(app.mobile, fa: fa)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${tr(context, 'وای‌فای', 'Wi-Fi')}: ${formatBytes(app.wifi, fa: fa)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}