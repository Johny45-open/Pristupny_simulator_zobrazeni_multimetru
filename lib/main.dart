import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/app_localizations.dart';
import 'screens/multimeter_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MultimeterApp());
}

class _FocusRestoreObserver extends NavigatorObserver {
  final Map<Route<dynamic>, FocusNode?> _openers = {};
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _openers[route] = FocusManager.instance.primaryFocus;
  }
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    final opener = _openers.remove(route);
    if (opener == null) return;
    Future.delayed(const Duration(milliseconds: 150), () {
      try { if (opener.context != null) opener.requestFocus(); } catch (_) {}
    });
  }
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _openers.remove(route);
  }
}

class MultimeterApp extends StatefulWidget {
  const MultimeterApp({super.key});
  @override
  State<MultimeterApp> createState() => _MultimeterAppState();
}

class _MultimeterAppState extends State<MultimeterApp> {
  ThemeMode _themeMode = ThemeMode.system;
  final _FocusRestoreObserver _observer = _FocusRestoreObserver();

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final p = await SharedPreferences.getInstance();
    final idx = p.getInt('themeMode') ?? 0;
    setState(() => _themeMode = ThemeMode.values[idx.clamp(0, ThemeMode.values.length - 1)]);
  }

  Future<void> _updateTheme(ThemeMode m) async {
    setState(() => _themeMode = m);
    final p = await SharedPreferences.getInstance();
    await p.setInt('themeMode', m.index);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (c) => AppLocalizations.of(c)!.appTitle,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue, brightness: Brightness.light),
      darkTheme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue, brightness: Brightness.dark),
      themeMode: _themeMode,
      navigatorObservers: [_observer],
      home: MultimeterScreen(themeMode: _themeMode, onThemeModeChanged: _updateTheme),
    );
  }
}
