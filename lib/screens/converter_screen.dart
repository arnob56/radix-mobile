import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/radix_engine.dart';
import '../engine/types.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/bit_register_strip.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({
    super.key,
    required this.lang,
    required this.onInspectComplement,
  });

  final AppLang lang;
  final ValueChanged<String> onInspectComplement;

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final TextEditingController _controller = TextEditingController(text: '25.625');
  RadixBase _fromBase = RadixBase.dec;
  RadixBase _toBase = RadixBase.bin;
  int _precision = 8;
  int _solutionTab = 0; // 0 = Steps, 1 = Shortcut

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setInput(String val) {
    _controller.value = TextEditingValue(
      text: val,
      selection: TextSelection.collapsed(offset: val.length),
    );
    setState(() {});
  }

  void _copyText(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.lang == AppLang.bn ? 'কপি করা হয়েছে: $text' : 'Copied: $text'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _handleBitToggle(ConversionBundle bundle, int bitIndexFromLeft) {
    if (!bundle.ok || bundle.register == null) return;
    final toggled = RadixEngine.toggleRegisterBit(bundle.register!.unsignedBinary, bitIndexFromLeft);
    final signedBin = bundle.parsed!.sign == -1 ? '-$toggled' : toggled;
    if (_fromBase == RadixBase.bin) {
      _setInput(signedBin);
    } else {
      final reconv = RadixEngine.convertAllBases(signedBin, RadixBase.bin, _fromBase, 12);
      if (reconv.ok) {
        _setInput(reconv.outputs[_fromBase]!.formatted);
      }
    }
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

    final bundle = RadixEngine.convertAllBases(_controller.text, _fromBase, _toBase, _precision);
    final bnShortcut = bundle.ok ? AppStrings.shortcutCopyBn(bundle) : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<RadixBase>(
                        initialValue: _fromBase,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: bn ? 'যে পদ্ধতি থেকে' : 'Convert From',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: RadixBase.values
                            .map((b) => DropdownMenuItem(
                                  value: b,
                                  child: Text(
                                    AppStrings.baseLabel(b, widget.lang),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _fromBase = v);
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: IconButton.outlined(
                        onPressed: () {
                          setState(() {
                            final tmp = _fromBase;
                            _fromBase = _toBase;
                            _toBase = tmp;
                          });
                        },
                        tooltip: bn ? 'অদলবদল করুন' : 'Swap bases',
                        icon: const Icon(Icons.swap_horiz),
                      ),
                    ),
                    Expanded(
                      child: DropdownButtonFormField<RadixBase>(
                        initialValue: _toBase,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: bn ? 'যে পদ্ধতিতে' : 'Convert To',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: RadixBase.values
                            .map((b) => DropdownMenuItem(
                                  value: b,
                                  child: Text(
                                    AppStrings.baseLabel(b, widget.lang),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _toBase = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _controller,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: bn
                        ? '${AppStrings.baseShortName(_fromBase, widget.lang)} সংখ্যা লিখুন (পূর্ণসংখ্যা বা ভগ্নাংশ)'
                        : 'Enter ${_fromBase.enName} Number (integer or fraction)',
                    border: const OutlineInputBorder(),
                    errorText: bundle.ok ? null : bundle.error,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: Text(bn ? '25.625 (দশমিক -> বাইনারি)' : '25.625 (Dec -> Bin)'),
                      onPressed: () {
                        setState(() {
                          _fromBase = RadixBase.dec;
                          _toBase = RadixBase.bin;
                        });
                        _setInput('25.625');
                      },
                    ),
                    ActionChip(
                      label: Text(bn ? '2F.A (হেক্সা -> অক্টাল)' : '2F.A (Hex -> Oct)'),
                      onPressed: () {
                        setState(() {
                          _fromBase = RadixBase.hex;
                          _toBase = RadixBase.oct;
                        });
                        _setInput('2F.A');
                      },
                    ),
                    ActionChip(
                      label: Text(bn ? '0.1 (পৌনঃপুনিক)' : '0.1 (Repeating)'),
                      onPressed: () {
                        setState(() {
                          _fromBase = RadixBase.dec;
                          _toBase = RadixBase.bin;
                        });
                        _setInput('0.1');
                      },
                    ),
                  ],
                ),
                if (bundle.ok) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: accentWash,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bn
                                    ? '${AppStrings.baseShortName(_toBase, widget.lang)} ফলাফল'
                                    : '${_toBase.enName} Result (Base ${_toBase.radix})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                bundle.outputs[_toBase]!.formatted,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (!bundle.outputs[_toBase]!.terminates &&
                                  bundle.outputs[_toBase]!.cycleNotation != null)
                                Text(
                                  '${bn ? 'পৌনঃপুনিক: ' : 'Repeating: '}${bundle.outputs[_toBase]!.cycleNotation}',
                                  style: TextStyle(fontSize: 12, color: muted),
                                ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _copyText(bundle.outputs[_toBase]!.formatted),
                          icon: const Icon(Icons.copy, size: 16),
                          label: Text(bn ? 'কপি' : 'Copy'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.35,
                    children: RadixBase.values.map((b) {
                      final out = bundle.outputs[b]!;
                      final active = b == _toBase;
                      return InkWell(
                        onTap: () => setState(() => _toBase = b),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? Theme.of(context).cardTheme.color : well,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: active ? accent : border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                AppStrings.baseLabel(b, widget.lang),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                              Text(
                                out.formatted,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (bundle.parsed!.sign == -1) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () =>
                          widget.onInspectComplement(bundle.outputs[RadixBase.dec]!.formatted),
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: Text(
                        bn
                            ? '১-এর ও ২-এর পরিপূরকে ${bundle.outputs[RadixBase.dec]!.formatted} দেখুন'
                            : "Inspect ${bundle.outputs[RadixBase.dec]!.formatted} in 1's & 2's Complement",
                      ),
                    ),
                  ],
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      bn
                          ? 'ভগ্নাংশের ঘর সংখ্যা (${AppStrings.toBnDigits(_precision)})'
                          : 'Fraction precision ($_precision digits)',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                    children: [
                      Wrap(
                        spacing: 8,
                        children: [4, 8, 12, 16].map((p) {
                          return ChoiceChip(
                            label: Text(bn ? '${AppStrings.toBnDigits(p)} ঘর' : '$p digits'),
                            selected: _precision == p,
                            onSelected: (_) => setState(() => _precision = p),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (bundle.ok && bundle.register != null) ...[
          const SizedBox(height: 14),
          BitRegisterStrip(
            lang: widget.lang,
            title: bn ? 'MSB ও LSB বিট চিত্র' : 'MSB & LSB Bit Diagram',
            subtitle: bn
                ? 'যেকোনো 0 বা 1 ঘরে ট্যাপ করে বিট পরিবর্তন করে দেখুন।'
                : 'Tap any 0 or 1 box to flip that bit and see the value change.',
            cells: bundle.register!.cells,
            msb: bundle.register!.msb,
            lsb: bundle.register!.lsb,
            hasFraction: bundle.register!.hasFraction,
            truncatedDisplay: bundle.register!.truncatedDisplay,
            onToggleBit: (idx) => _handleBitToggle(bundle, idx),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bn ? 'রূপান্তরের নিয়ম ও ব্যাখ্যা' : 'How to Solve This Conversion',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text(bn ? 'ধাপে ধাপে সমাধান' : 'Step-by-Step'),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text(bn ? 'সহজ শর্টকাট নিয়ম' : 'Fast Shortcut'),
                      ),
                    ],
                    selected: {_solutionTab},
                    onSelectionChanged: (s) => setState(() => _solutionTab = s.first),
                  ),
                  const SizedBox(height: 14),
                  if (_solutionTab == 0)
                    ..._buildProofBlocks(bundle, bn, well, border, accent)
                  else
                    ..._buildShortcutBlocks(bundle, bn, bnShortcut!, well, border, accent),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildProofBlocks(
    ConversionBundle bundle,
    bool bn,
    Color well,
    Color border,
    Color accent,
  ) {
    final proof = bundle.proof!;
    final widgets = <Widget>[];

    if (proof.positionalTerms.isNotEmpty) {
      widgets.add(_StepCard(
        well: well,
        border: border,
        title: bn
            ? 'ধাপ ১: প্রতিটি অঙ্ককে স্থানীয় মান (${bundle.fromBase.radix}^n) দিয়ে গুণ'
            : 'Step 1: Multiply each digit by its place value (${bundle.fromBase.radix}^n)',
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 36,
            dataRowMinHeight: 34,
            dataRowMaxHeight: 38,
            columns: [
              DataColumn(label: Text(bn ? 'অঙ্ক' : 'Digit')),
              DataColumn(label: Text(bn ? 'স্থানীয় ঘাত' : 'Power')),
              DataColumn(label: Text(bn ? 'স্থানীয় মান' : 'Worth')),
              DataColumn(label: Text(bn ? 'গুণফল' : 'Product')),
            ],
            rows: proof.positionalTerms
                .map((t) => DataRow(cells: [
                      DataCell(Text(t.digitChar)),
                      DataCell(Text('${t.base}^${t.power}')),
                      DataCell(Text(t.weightDecimal)),
                      DataCell(Text(
                        t.termDecimal,
                        style: TextStyle(fontWeight: FontWeight.w700, color: accent),
                      )),
                    ]))
                .toList(),
          ),
        ),
      ));
    }

    if (proof.intDivSteps.isNotEmpty) {
      widgets.add(_StepCard(
        well: well,
        border: border,
        title: bn
            ? 'পূর্ণাংশকে বারবার ${bundle.toBase.radix} দিয়ে ভাগ (নিচ থেকে ওপরে ↑)'
            : 'Divide whole number by ${bundle.toBase.radix} (read bottom-up ↑)',
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 36,
            dataRowMinHeight: 34,
            dataRowMaxHeight: 38,
            columns: [
              DataColumn(label: Text(bn ? 'ভাগ' : 'Divide')),
              DataColumn(label: Text(bn ? 'ভাগফল' : 'Quotient')),
              DataColumn(label: Text(bn ? 'ভাগশেষ' : 'Remainder')),
              DataColumn(label: Text(bn ? 'অবস্থান' : 'Role')),
            ],
            rows: proof.intDivSteps
                .map((s) => DataRow(cells: [
                      DataCell(Text('${s.dividend} ÷ ${s.divisor}')),
                      DataCell(Text(s.quotient)),
                      DataCell(Text(
                        s.remainderDigit,
                        style: TextStyle(fontWeight: FontWeight.w700, color: accent),
                      )),
                      DataCell(Text(
                          bn ? AppStrings.formatDivisionRoleBn(s.roleNote) : (s.roleNote ?? ''))),
                    ]))
                .toList(),
          ),
        ),
      ));
    }

    if (proof.fracMultSteps.isNotEmpty) {
      widgets.add(_StepCard(
        well: well,
        border: border,
        title: bn
            ? 'ভগ্নাংশকে বারবার ${bundle.toBase.radix} দিয়ে গুণ (ওপর থেকে নিচে ↓)'
            : 'Multiply fraction by ${bundle.toBase.radix} (read top-down ↓)',
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 36,
            dataRowMinHeight: 34,
            dataRowMaxHeight: 38,
            columns: [
              DataColumn(label: Text(bn ? 'গুণ' : 'Multiply')),
              DataColumn(label: Text(bn ? 'গুণফল' : 'Result')),
              DataColumn(label: Text(bn ? 'গৃহীত অঙ্ক' : 'Digit')),
              DataColumn(label: Text(bn ? 'অবশিষ্ট' : 'Leftover')),
            ],
            rows: proof.fracMultSteps
                .map((m) => DataRow(cells: [
                      DataCell(Text('${m.inputFractionDec} × ${m.multiplier}')),
                      DataCell(Text(m.productDec)),
                      DataCell(Text(
                        m.carryDigit,
                        style: TextStyle(fontWeight: FontWeight.w700, color: accent),
                      )),
                      DataCell(Text(m.remainderFractionDec)),
                    ]))
                .toList(),
          ),
        ),
      ));
    }

    widgets.add(_StepCard(
      well: well,
      border: border,
      title: bn ? 'চূড়ান্ত ফলাফল' : 'Final Answer',
      child: Text(
        proof.finalAssembly,
        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700),
      ),
    ));

    return widgets;
  }

  List<Widget> _buildShortcutBlocks(
    ConversionBundle bundle,
    bool bn,
    ({String title, String badge, String whyFaster, List<String> steps}) bnShortcut,
    Color well,
    Color border,
    Color accent,
  ) {
    final sc = bundle.shortcut!;
    final title = bn ? bnShortcut.title : sc.title;
    final why = bn ? bnShortcut.whyFaster : sc.whyFaster;
    final steps = bn ? bnShortcut.steps : sc.steps;

    return [
      _StepCard(
        well: well,
        border: border,
        title: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(why),
            const SizedBox(height: 8),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${i + 1}. ${steps[i]}'),
              ),
          ],
        ),
      ),
      if (sc.sourceGroups.isNotEmpty)
        _StepCard(
          well: well,
          border: border,
          title: bn ? 'বিট-গ্রুপ রূপান্তর' : 'Bit-Group Blocks',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: sc.sourceGroups.map((g) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Text(g.weightsLabel, style: const TextStyle(fontSize: 11)),
                    Text(
                      '${g.isFractional ? '.' : ''}${g.bits}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      g.digit,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      if (sc.targetGroups.isNotEmpty)
        _StepCard(
          well: well,
          border: border,
          title: bn ? 'পুনরায় সাজানো বিট-গ্রুপ' : 'Regrouped Target Blocks',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: sc.targetGroups.map((g) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Text(g.weightsLabel, style: const TextStyle(fontSize: 11)),
                    Text(
                      '${g.isFractional ? '.' : ''}${g.bits}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      g.digit,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
    ];
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.well,
    required this.border,
    required this.title,
    required this.child,
  });

  final Color well;
  final Color border;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: well,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
