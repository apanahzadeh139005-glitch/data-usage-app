import 'package:flutter/material.dart';
import 'l10n.dart';
import 'period_view.dart';
import 'usage_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _index = 0;
  bool? _allowed; // null یعنی در حال بررسی

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // وقتی کاربر از تنظیمات برمی‌گردد، دوباره اجازه را بررسی می‌کنیم
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final ok = await UsageService.hasPermission();
    if (!mounted) return;
    if (_allowed != ok) setState(() => _allowed = ok);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_allowed == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_allowed == false) {
      return _PermissionView(onOpen: UsageService.openSettings);
    }

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(_index),
            child: PeriodView(period: Period.values[_index]),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: NavigationBar(
                height: 68,
                elevation: 0,
                backgroundColor: Colors.transparent,
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.today_outlined),
                    selectedIcon: const Icon(Icons.today_rounded),
                    label: tr(context, 'روزانه', 'Daily'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.view_week_outlined),
                    selectedIcon: const Icon(Icons.view_week_rounded),
                    label: tr(context, 'هفتگی', 'Weekly'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.calendar_month_outlined),
                    selectedIcon: const Icon(Icons.calendar_month_rounded),
                    label: tr(context, 'ماهانه', 'Monthly'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// صفحه‌ای که اجازه‌ی دسترسی را از کاربر می‌خواهد
class _PermissionView extends StatelessWidget {
  final VoidCallback onOpen;
  const _PermissionView({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [scheme.primary, scheme.tertiary],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                  child: Icon(
                    Icons.insights_rounded,
                    size: 54,
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  tr(context, 'یک اجازه‌ی کوچک لازم است',
                      'One small permission is needed'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Text(
                  tr(
                    context,
                    'برای نمایش مصرف اینترنت، اپ به «دسترسی به میزان استفاده» نیاز دارد. '
                        'فقط آمار حجم مصرف خوانده می‌شود و هیچ اطلاعات دیگری جمع‌آوری نمی‌شود.\n\n'
                        'روی دکمه‌ی پایین بزن، اپ «مصرف اینترنت» را پیدا کن و آن را روشن کن.',
                    'To show your data usage, the app needs "Usage access". '
                        'Only data usage statistics are read, nothing else is collected.\n\n'
                        'Tap the button below, find the "Data Usage" app and turn it on.',
                  ),
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.settings_rounded),
                  label: Text(tr(context, 'رفتن به تنظیمات', 'Open settings')),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}