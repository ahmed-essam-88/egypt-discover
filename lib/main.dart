import 'package:flutter/material.dart';
import 'core.dart';
import 'screens.dart';
import 'cloud.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (d) => Material(color: const Color(0xFFFFF3E0), child: Padding(padding: const EdgeInsets.all(8), child: Text('UI error: ${d.exceptionAsString()}', style: const TextStyle(fontSize: 10, color: Colors.black87))));
  S = AppState();
  await S.load();
  await loadData();
  await cloud.load();
  runApp(const EgyptDiscoverApp());
}

class EgyptDiscoverApp extends StatelessWidget {
  const EgyptDiscoverApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: S,
        builder: (context, _) {
          final hc = S.hiContrast;
          final scheme = ColorScheme.fromSeed(seedColor: kGold, primary: hc ? Colors.black : kNavy, secondary: kGold, surface: hc ? Colors.white : kSandLight, brightness: Brightness.light);
          return MaterialApp(
            title: 'Egypt Discover',
            debugShowCheckedModeBanner: false,
            locale: Locale(S.ar ? 'ar' : 'en'),
            supportedLocales: const [Locale('en'), Locale('ar')],
            builder: (c, child) => Directionality(
              textDirection: S.dir,
              child: MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(S.textScale)), child: child!),
            ),
            theme: ThemeData(
              useMaterial3: true, colorScheme: scheme, fontFamily: 'Tajawal',
              scaffoldBackgroundColor: hc ? Colors.white : kSandLight,
              appBarTheme: AppBarTheme(backgroundColor: hc ? Colors.black : kNavy, foregroundColor: Colors.white, centerTitle: true),
              cardTheme: CardThemeData(color: Colors.white, elevation: 1, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              navigationBarTheme: NavigationBarThemeData(indicatorColor: kGold.withValues(alpha: 0.3)),
              cardColor: Colors.white,
            ),
            home: const Gate(),
          );
        },
      );
}
