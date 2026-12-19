import 'package:flutter/material.dart';
import '../engine/types.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';

class BitRegisterStrip extends StatelessWidget {
  const BitRegisterStrip({
    super.key,
    required this.lang,
    required this.title,
    required this.subtitle,
    required this.cells,
    required this.msb,
    required this.lsb,
    required this.hasFraction,
    this.isSignedTwos = false,
    this.truncatedDisplay = false,
    this.onToggleBit,
  });

  final AppLang lang;
  final String title;
  final String subtitle;
  final List<BitCellDescriptor> cells;
  final BitCellDescriptor msb;
  final BitCellDescriptor lsb;
  final bool hasFraction;
  final bool isSignedTwos;
  final bool truncatedDisplay;
  final ValueChanged<int>? onToggleBit;

  String _compactWeight(BitCellDescriptor cell, bool signedMsb) {
    final prefix = signedMsb ? '-' : '';
    if (cell.power >= -4 && cell.power <= 12) {
      return '$prefix${cell.weightDecimal}';
    }
    return '${prefix}2^${cell.power}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bn = lang == AppLang.bn;

    final msbColor = isDark ? RadixColors.darkMsb : RadixColors.lightMsb;
    final msbWash = isDark ? RadixColors.darkMsbWash : RadixColors.lightMsbWash;
    final lsbColor = isDark ? RadixColors.darkLsb : RadixColors.lightLsb;
    final lsbWash = isDark ? RadixColors.darkLsbWash : RadixColors.lightLsbWash;
    final accent = isDark ? RadixColors.darkAccent : RadixColors.lightAccent;
    final well = isDark ? RadixColors.darkWell : RadixColors.lightWell;
    final border = isDark ? RadixColors.darkBorder : RadixColors.lightBorder;
    final muted = isDark ? RadixColors.darkMuted : RadixColors.lightMuted;

    final intCells = cells.where((c) => !c.isFractional).toList();
    final fracCells = cells.where((c) => c.isFractional).toList();

    Widget buildCell(BitCellDescriptor cell) {
      final signedMsb = isSignedTwos && cell.isMsb;
      final bg = cell.isMsb
          ? msbWash
          : cell.isLsb
              ? lsbWash
              : cell.bit == '1'
                  ? Theme.of(context).cardTheme.color ?? well
                  : well;
      final borderColor = cell.isMsb
          ? msbColor
          : cell.isLsb
              ? lsbColor
              : (cell.bit == '1' ? accent : border);

      final label = cell.isMsb && cell.isLsb
          ? 'MSB/LSB'
          : cell.isMsb
              ? 'MSB'
              : cell.isLsb
                  ? 'LSB'
                  : '2^${cell.power}';

      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: InkWell(
          onTap: onToggleBit == null ? null : () => onToggleBit!(cell.indexFromLeft),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(minWidth: 50, minHeight: 74),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: borderColor,
                width: (cell.isMsb || cell.isLsb) ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: cell.isMsb
                        ? msbColor
                        : cell.isLsb
                            ? lsbColor
                            : muted,
                  ),
                ),
                Text(
                  cell.bit,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _compactWeight(cell, signedMsb),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 13, color: muted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _BadgePill(
                  text:
                      'MSB = ${msb.bit} (${bn ? 'স্থানীয় মান' : 'value'} ${isSignedTwos ? '-${msb.weightDecimal}' : msb.weightDecimal})',
                  fg: msbColor,
                  bg: msbWash,
                ),
                _BadgePill(
                  text:
                      'LSB = ${lsb.bit} (${bn ? 'স্থানীয় মান' : 'value'} ${lsb.weightDecimal})',
                  fg: lsbColor,
                  bg: lsbWash,
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (var i = 0; i < intCells.length; i++) ...[
                    buildCell(intCells[i]),
                    if (intCells.length - 1 - i > 0 && (intCells.length - 1 - i) % 4 == 0)
                      Container(
                        width: 1,
                        height: 48,
                        margin: const EdgeInsets.only(right: 6),
                        color: border,
                      ),
                  ],
                  if (fracCells.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '.',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                    for (var j = 0; j < fracCells.length; j++) ...[
                      buildCell(fracCells[j]),
                      if (j < fracCells.length - 1 && (j + 1) % 4 == 0)
                        Container(
                          width: 1,
                          height: 48,
                          margin: const EdgeInsets.only(right: 6),
                          color: border,
                        ),
                    ],
                  ],
                ],
              ),
            ),
            if (truncatedDisplay) ...[
              const SizedBox(height: 8),
              Text(
                bn
                    ? 'পড়ার সুবিধার জন্য প্রথম ৩২টি বিট দেখানো হচ্ছে।'
                    : 'Showing the first 32 bits for compact display.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ],
            const Divider(height: 24),
            Text(
              bn
                  ? 'MSB (সর্বোচ্চ গুরুত্বের বিট): বাম প্রান্তের বিট, যার স্থানীয় মান সবচেয়ে বেশি। ${isSignedTwos ? '২-এর পরিপূরকে এটি চিহ্ন বিট (1 = ঋণাত্মক)।' : ''}'
                  : "MSB (Most Significant Bit): Leftmost bit with the largest place value.${isSignedTwos ? " Acts as the negative sign bit in 2's complement." : ''}",
              style: TextStyle(fontSize: 12.5, color: muted),
            ),
            const SizedBox(height: 4),
            Text(
              bn
                  ? 'LSB (সর্বনিম্ন গুরুত্বের বিট): ডান প্রান্তের বিট, যার স্থানীয় মান সবচেয়ে কম (${lsb.weightDecimal})।'
                  : 'LSB (Least Significant Bit): Rightmost bit with the smallest place value (${lsb.weightDecimal}).',
              style: TextStyle(fontSize: 12.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.text, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
