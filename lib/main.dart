import 'package:flutter/material.dart';
import 'i18n/app_strings.dart';
import 'screens/complement_screen.dart';
import 'screens/converter_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_footer.dart';

void main() {
  runApp(const RadixMobileApp());
}

class RadixMobileApp extends StatefulWidget {
  const RadixMobileApp({super.key});

  @override
  State<RadixMobileApp> createState() => _RadixMobileAppState();
}

class _RadixMobileAppState extends State<RadixMobileApp> {
  AppLang _lang = AppLang.en;
  bool _isDark = false;
  int _tabIndex = 0;
  String? _bridgedDecimal;

  @override
  Widget build(BuildContext context) {
    final bn = _lang == AppLang.bn;

    return MaterialApp(
      title: 'RadixLab Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(isDark: _isDark, lang: _lang),
      home: Scaffold(
        appBar: AppBar(
          title: const Text(
            'RadixLab',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _lang = _lang == AppLang.en ? AppLang.bn : AppLang.en;
                  });
                },
                child: Text(bn ? 'English' : 'বাংলা'),
              ),
            ),
            IconButton(
              onPressed: () => setState(() => _isDark = !_isDark),
              tooltip: _isDark ? 'Light theme' : 'Dark theme',
              icon: Icon(_isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: _tabIndex == 0
                  ? ConverterScreen(
                      lang: _lang,
                      onInspectComplement: (decVal) {
                        setState(() {
                          _bridgedDecimal = decVal;
                          _tabIndex = 1;
                        });
                      },
                    )
                  : ComplementScreen(
                      lang: _lang,
                      initialDecimal: _bridgedDecimal,
                    ),
            ),
            const AppFooter(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.calculate_outlined),
              selectedIcon: const Icon(Icons.calculate),
              label: bn ? 'সংখ্যা রূপান্তর' : 'Base Converter',
            ),
            NavigationDestination(
              icon: const Icon(Icons.memory_outlined),
              selectedIcon: const Icon(Icons.memory),
              label: bn ? '১ ও ২-এর পরিপূরক' : "1's & 2's Comp",
            ),
          ],
        ),
      ),
    );
  }
}
