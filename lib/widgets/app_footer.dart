import 'package:flutter/material.dart';
import '../i18n/app_strings.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';

class AppFooter extends StatefulWidget {
  const AppFooter({
    super.key,
    required this.lang,
    required this.onCheckUpdates,
  });

  final AppLang lang;
  final VoidCallback onCheckUpdates;

  @override
  State<AppFooter> createState() => _AppFooterState();
}

class _AppFooterState extends State<AppFooter> {
  int _tapCount = 0;

  void _handleTap() {
    _tapCount++;
    if (_tapCount >= 7) {
      _tapCount = 0;
      final bn = widget.lang == AppLang.bn;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Radix Lab 2027',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Developed by Abrar Shahrier Arnab',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              SizedBox(height: 6),
              Text('Software Engineer'),
              SizedBox(height: 4),
              Text('Built on 19th December'),
              SizedBox(height: 4),
              Text('Tech stack: Flutter and Dart'),
              SizedBox(height: 8),
              Text(
                'Version: v$kCurrentAppVersion',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onCheckUpdates();
              },
              child: Text(bn ? 'আপডেট খুঁজুন' : 'Check for Updates'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(bn ? 'বন্ধ করুন' : 'Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? RadixColors.darkBorder : RadixColors.lightBorder;
    final muted = isDark ? RadixColors.darkMuted : RadixColors.lightMuted;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Text(
            'Radix Lab 2027',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
        ),
      ),
    );
  }
}
