import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/complement_engine.dart';
import '../engine/radix_engine.dart';
import '../engine/shortcut_engine.dart';
import '../engine/types.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/bit_register_strip.dart';

class ComplementScreen extends StatefulWidget {
  const ComplementScreen({
    super.key,
    required this.lang,
    this.initialDecimal,
  });

  final AppLang lang;
  final String? initialDecimal;

  @override
  State<ComplementScreen> createState() => _ComplementScreenState();
}

class _ComplementScreenState extends State<ComplementScreen> {
  late final TextEditingController _decController;
  final TextEditingController _binController = TextEditingController(text: '11010110');
  int _bitWidth = 8;
  int _fracBits = 0;
  bool _decodeMode = false;
  int _solutionTab = 0;

  @override
  void initState() {
    super.initState();
    _decController = TextEditingController(text: widget.initialDecimal ?? '-42');
  }

  @override
  void didUpdateWidget(covariant ComplementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDecimal != null &&
        widget.initialDecimal != oldWidget.initialDecimal) {
      _decController.text = widget.initialDecimal!;
      _decodeMode = false;
    }
  }

  @override
  void dispose() {
    _decController.dispose();
    _binController.dispose();
    super.dispose();
  }

  String _spaceNibbles(String formatted) {
    final parts = formatted.split('.');
    final intSpaced =
        parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{4})+(?!\d))'), (_) => ' ');
    if (parts.length == 1) return intSpaced;
    final fracSpaced =
        parts[1].replaceAllMapped(RegExp(r'(\d{4})(?=\d)'), (m) => '${m.group(1)} ');
    return '$intSpaced.$fracSpaced';
  }

  List<BitCellDescriptor> _buildCells(String bits, int fracBits) {
    final n = bits.length;
    final intCount = n - fracBits;
    return List.generate(n, (i) {
      final power = intCount - 1 - i;
      return BitCellDescriptor(
        indexFromLeft: i,
        bit: bits[i],
        power: power,
        indexLabel: '2^$power',
        weightExpr: '2^$power',
        weightDecimal: exactPowerOfTwoDecimal(power),
        isFractional: power < 0,
        isMsb: i == 0,
        isLsb: i == n - 1,
      );
    });
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.lang == AppLang.bn ? 'কপি করা হয়েছে: $text' : 'Copied: $text'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bn = widget.lang == AppLang.bn;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? RadixColors.darkAccent : RadixColors.lightAccent;
    final accentWash = isDark ? RadixColors.darkAccentWash : RadixColors.lightAccentWash;
    final well = isDark ? RadixColors.darkWell : RadixColors.lightWell;
    final border = isDark ? RadixColors.darkBorder : RadixColors.lightBorder;
    final muted = isDark ? RadixColors.darkMuted : RadixColors.lightMuted;

    final allowedFrac = _bitWidth == 4
        ? [0, 2]
        : _bitWidth == 8
            ? [0, 2, 4]
            : [0, 2, 4, 8];
    final autoFrac = !_decodeMode && _decController.text.contains('.') && _fracBits == 0
        ? (_bitWidth == 4 ? 2 : 4)
        : _fracBits;
    final effectiveFrac = allowedFrac.contains(autoFrac) ? autoFrac : 0;

    final encoded = ComplementEngine.computeFromDecimal(
      _decController.text,
      _bitWidth,
      explicitFracBits: effectiveFrac,
    );
    final decoded = ComplementEngine.decodeBinaryRegister(
      _binController.text,
      targetWidth: _bitWidth,
      fracBits: effectiveFrac,
    );

    final activeBits = !_decodeMode
        ? (encoded.ok && encoded.twosValid && encoded.twosBits != null
            ? encoded.twosBits!
            : encoded.magnitudeBits.padLeft(_bitWidth, '0').substring(0, _bitWidth))
        : (decoded.ok ? decoded.cleanedBits : '0' * _bitWidth);

    final cells = _buildCells(activeBits, effectiveFrac);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bn ? '১-এর ও ২-এর পরিপূরক নির্ণয়' : "1's & 2's Complement Calculator",
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [4, 8, 16, 32].map((w) {
                    return ChoiceChip(
                      label: Text(bn ? '${AppStrings.toBnDigits(w)}-বিট' : '$w-bit'),
                      selected: _bitWidth == w,
                      onSelected: (_) => setState(() => _bitWidth = w),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                if (!_decodeMode) ...[
                  TextField(
                    controller: _decController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      labelText: bn
                          ? 'একটি দশমিক সংখ্যা লিখুন (যেমন: -42, 19, -5.25)'
                          : 'Enter Decimal Number (e.g. -42, 19, -5.25)',
                      border: const OutlineInputBorder(),
                      errorText: !encoded.ok
                          ? encoded.error
                          : (!encoded.twosValid ? encoded.twosOverflowReason : null),
                    ),
                  ),
                  if (encoded.ok && encoded.twosValid && !encoded.onesValid) ...[
                    const SizedBox(height: 8),
                    Text(
                      encoded.onesOverflowReason ?? '',
                      style: TextStyle(fontSize: 12.5, color: RadixColors.lightDanger),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: Text(bn ? '-42 (৮-বিট)' : '-42 (8-bit)'),
                        onPressed: () {
                          setState(() {
                            _bitWidth = 8;
                            _fracBits = 0;
                          });
                          _decController.text = '-42';
                        },
                      ),
                      ActionChip(
                        label: Text(bn ? '-5.25 (ভগ্নাংশ)' : '-5.25 (Fraction)'),
                        onPressed: () {
                          setState(() {
                            _bitWidth = 8;
                            _fracBits = 4;
                          });
                          _decController.text = '-5.25';
                        },
                      ),
                      ActionChip(
                        label: Text(bn ? '-128 (৮-বিট সীমা)' : '-128 (8-bit limit)'),
                        onPressed: () {
                          setState(() {
                            _bitWidth = 8;
                            _fracBits = 0;
                          });
                          _decController.text = '-128';
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _ComplementAnswerTile(
                    title: bn ? 'ধনাত্মক মানের বাইনারি' : 'Positive Binary',
                    value: encoded.ok ? _spaceNibbles(encoded.formattedMagnitudeBits) : '—',
                    well: well,
                    border: border,
                  ),
                  const SizedBox(height: 8),
                  _ComplementAnswerTile(
                    title: bn ? '১-এর পরিপূরক (বিট উল্টে)' : "1's Complement (Flip bits)",
                    value: !encoded.ok
                        ? '—'
                        : (encoded.onesValid && encoded.formattedOnesBits != null
                            ? _spaceNibbles(encoded.formattedOnesBits!)
                            : (bn ? 'সীমার বাইরে (Overflow)' : 'Overflow')),
                    well: well,
                    border: border,
                    onCopy: encoded.ok && encoded.onesValid && encoded.formattedOnesBits != null
                        ? () => _copy(encoded.formattedOnesBits!)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  _ComplementAnswerTile(
                    title: bn ? '২-এর পরিপূরক (১-এর পরিপূরক + ১)' : "2's Complement (1's + 1)",
                    value: !encoded.ok
                        ? '—'
                        : (encoded.twosValid && encoded.formattedTwosBits != null
                            ? _spaceNibbles(encoded.formattedTwosBits!)
                            : (bn ? 'সীমার বাইরে (Overflow)' : 'Overflow')),
                    subtitle: encoded.ok && encoded.twosValid && encoded.twosHex != null
                        ? 'Hex: 0x${encoded.twosHex}'
                        : null,
                    well: accentWash,
                    border: accent,
                    titleColor: accent,
                    onCopy: encoded.ok && encoded.twosValid && encoded.formattedTwosBits != null
                        ? () => _copy(encoded.formattedTwosBits!)
                        : null,
                  ),
                ] else ...[
                  TextField(
                    controller: _binController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      labelText: bn ? 'বাইনারি বিট প্যাটার্ন লিখুন' : 'Enter Binary Pattern',
                      border: const OutlineInputBorder(),
                      errorText: decoded.ok ? null : decoded.error,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ComplementAnswerTile(
                    title: bn ? 'চিহ্নবিহীন (Unsigned)' : 'Unsigned',
                    value: decoded.ok ? decoded.unsignedDec : '—',
                    well: well,
                    border: border,
                  ),
                  const SizedBox(height: 8),
                  _ComplementAnswerTile(
                    title: bn ? '১-এর পরিপূরক মান' : "1's Complement",
                    value: decoded.ok ? decoded.onesComplementDec : '—',
                    well: well,
                    border: border,
                  ),
                  const SizedBox(height: 8),
                  _ComplementAnswerTile(
                    title: bn ? '২-এর পরিপূরক মান' : "2's Complement",
                    value: decoded.ok ? decoded.twosComplementDec : '—',
                    well: accentWash,
                    border: accent,
                    titleColor: accent,
                  ),
                ],
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    bn ? 'আরও অপশন (ডিকোড / ভগ্নাংশ বিট)' : 'More options (Decode / Fraction bits)',
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        bn ? 'বাইনারি থেকে দশমিক ডিকোড মোড' : 'Binary -> Signed Decimal Decode',
                      ),
                      value: _decodeMode,
                      onChanged: (v) => setState(() => _decodeMode = v),
                    ),
                    Wrap(
                      spacing: 8,
                      children: allowedFrac.map((f) {
                        return ChoiceChip(
                          label: Text(
                            f == 0
                                ? (bn ? 'পূর্ণসংখ্যা' : 'Integer')
                                : (bn ? '${AppStrings.toBnDigits(f)} ভগ্নাংশ বিট' : '$f frac bits'),
                          ),
                          selected: effectiveFrac == f,
                          onSelected: (_) => setState(() => _fracBits = f),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ],
            ),
          ),
        ),
        if ((!_decodeMode && encoded.ok && encoded.twosValid) || (_decodeMode && decoded.ok)) ...[
          const SizedBox(height: 14),
          BitRegisterStrip(
            lang: widget.lang,
            title: bn ? 'MSB (চিহ্ন বিট) ও LSB বিট চিত্র' : 'MSB (Sign Bit) & LSB Diagram',
            subtitle: bn
                ? '২-এর পরিপূরকে বাম প্রান্তের MSB ঋণাত্মক চিহ্ন বিট হিসেবে কাজ করে।'
                : "In 2's complement, MSB acts as the negative sign bit.",
            cells: cells,
            msb: cells.first,
            lsb: cells.last,
            hasFraction: effectiveFrac > 0,
            isSignedTwos: true,
            onToggleBit: (idx) {
              final nextBits = RadixEngine.toggleRegisterBit(activeBits, idx);
              if (_decodeMode) {
                _binController.text = nextBits;
                setState(() {});
              } else {
                final decRes = ComplementEngine.decodeBinaryRegister(
                  nextBits,
                  targetWidth: _bitWidth,
                  fracBits: effectiveFrac,
                );
                if (decRes.ok) {
                  _decController.text = decRes.twosComplementDec;
                  setState(() {});
                }
              }
            },
          ),
        ],
        if (!_decodeMode && encoded.ok && encoded.twosValid) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bn ? 'ধাপে ধাপে ব্যাখ্যা ও শর্টকাট' : 'Step-by-Step & 3-Second Shortcut',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text(bn ? 'ধাপে ধাপে' : 'Step-by-Step'),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text(bn ? '৩ সেকেন্ডের শর্টকাট' : '3-Sec Shortcut'),
                      ),
                    ],
                    selected: {_solutionTab},
                    onSelectionChanged: (s) => setState(() => _solutionTab = s.first),
                  ),
                  const SizedBox(height: 12),
                  if (_solutionTab == 0) ...[
                    Text(
                      bn
                          ? '১. ধনাত্মক মান: ${_spaceNibbles(encoded.formattedMagnitudeBits)}'
                          : '1. Positive binary: ${_spaceNibbles(encoded.formattedMagnitudeBits)}',
                      style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bn
                          ? '২. ১-এর পরিপূরক (বিট উল্টে): ${encoded.onesValid ? _spaceNibbles(encoded.formattedOnesBits!) : 'Overflow'}'
                          : "2. 1's Complement (flip): ${encoded.onesValid ? _spaceNibbles(encoded.formattedOnesBits!) : 'Overflow'}",
                      style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bn
                          ? '৩. ২-এর পরিপূরক (+১ যোগ): ${_spaceNibbles(encoded.formattedTwosBits!)}'
                          : "3. 2's Complement (+1): ${_spaceNibbles(encoded.formattedTwosBits!)}",
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ] else if (encoded.shortcut != null) ...[
                    Text(
                      bn
                          ? "ডান প্রান্ত (LSB) থেকে বামে গিয়ে প্রথম '1' পর্যন্ত বিটগুলো ঠিক রেখে তার বামের সব বিট উল্টে দিন।"
                          : encoded.shortcut!.explanation,
                    ),
                    const SizedBox(height: 8),
                    if (encoded.isNegative)
                      Text(
                        '${bn ? 'উল্টানো বাম অংশ' : 'Flip left'}: ${encoded.shortcut!.flippedPrefix}  |  ${bn ? 'অপরিবর্তিত ডান অংশ' : 'Keep right'}: ${encoded.shortcut!.keptSuffix}',
                        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ComplementAnswerTile extends StatelessWidget {
  const _ComplementAnswerTile({
    required this.title,
    required this.value,
    required this.well,
    required this.border,
    this.subtitle,
    this.titleColor,
    this.onCopy,
  });

  final String title;
  final String value;
  final String? subtitle;
  final Color well;
  final Color border;
  final Color? titleColor;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: well,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Text(subtitle!, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              onPressed: onCopy,
              icon: const Icon(Icons.copy, size: 18),
              tooltip: 'Copy',
            ),
        ],
      ),
    );
  }
}
