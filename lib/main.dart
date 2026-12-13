import 'package:flutter/material.dart';
import 'home_page.dart';
import 'l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLang.instance.load();
  runApp(const DataUsageApp());
}

class DataUsageApp extends StatelessWidget {
  const DataUsageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppLangScope(
      lang: AppLang.instance,
      child: Builder(
        builder: (context) {
          final fa = isFaOf(context);
          return MaterialApp(
            onGenerateTitle: (ctx) => tr(ctx, 'مصرف اینترنت', 'Data Usage'),
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF5B6CFF),
                brightness: Brightness.light,
              ),
              scaffoldBackgroundColor: const Color(0xFFF4F6FB),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF5B6CFF),
                brightness: Brightness.dark,
              ),
              scaffoldBackgroundColor: const Color(0xFF0F1220),
            ),
            themeMode: ThemeMode.system,
            builder: (context, child) {
              return Directionality(
                textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              );
            },
            home: const HomePage(),
          );
        },
      ),
    );
  }
}