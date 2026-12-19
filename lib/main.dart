import 'package:flutter/material.dart';
import 'i18n/app_strings.dart';
import 'screens/complement_screen.dart';
import 'screens/converter_screen.dart';
import 'services/update_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_footer.dart';

void main() {
  runApp(const RadixMobileApp());
}

class RadixMobileApp extends StatefulWidget {
  const RadixMobileApp({
    super.key,
    this.enableAutoUpdateCheck = true,
  });

  final bool enableAutoUpdateCheck;

  @override
  State<RadixMobileApp> createState() => _RadixMobileAppState();
}

class _RadixMobileAppState extends State<RadixMobileApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  AppLang _lang = AppLang.en;
  bool _isDark = false;
  int _tabIndex = 0;
  String? _bridgedDecimal;

  @override
  void initState() {
    super.initState();
    if (widget.enableAutoUpdateCheck) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdates(silent: true));
    }
  }

  Future<void> _checkUpdates({required bool silent}) async {
    final info = await UpdateService.checkForUpdate();
    final ctx = _navKey.currentContext;
    if (!mounted || ctx == null || !ctx.mounted) return;

    final bn = _lang == AppLang.bn;
    if (info == null) {
      if (!silent) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(
              bn
                  ? 'আপনি সর্বশেষ ভার্সন (v$kCurrentAppVersion) ব্যবহার করছেন।'
                  : 'You are on the latest version (v$kCurrentAppVersion).',
            ),
          ),
        );
      }
      return;
    }

    showDialog<void>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          bn
              ? 'নতুন আপডেট পাওয়া গেছে (v${info.latestVersion})'
              : 'Update Available (v${info.latestVersion})',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          bn
              ? 'বর্তমান ভার্সন: v$kCurrentAppVersion -> নতুন ভার্সন: v${info.latestVersion}\n\nনতুন আপডেটটি ডাউনলোড করে ইনস্টল করুন।'
              : 'Current: v$kCurrentAppVersion -> Latest: v${info.latestVersion}\n\nTap Download Update to install the latest APK.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(bn ? 'পরে' : 'Later'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              UpdateService.launchDownload(info.downloadUrl);
            },
            child: Text(bn ? 'আপডেট ডাউনলোড করুন' : 'Download Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bn = _lang == AppLang.bn;

    return MaterialApp(
      navigatorKey: _navKey,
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
            AppFooter(
              lang: _lang,
              onCheckUpdates: () => _checkUpdates(silent: false),
            ),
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
