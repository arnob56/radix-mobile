import 'types.dart';

const String _digits = '0123456789ABCDEF';

String digitToFixedBits(String digitChar, int width) {
  final val = _digits.indexOf(digitChar.toUpperCase());
  return val.toRadixString(2).padLeft(width, '0');
}

String exactPowerOfTwoDecimal(int power) {
  if (power >= 0) {
    return (BigInt.one << power).toString();
  }
  final k = -power;
  final num = BigInt.from(5).pow(k);
  final raw = num.toString().padLeft(k, '0');
  return '0.$raw';
}

List<BitGroupBlock> _buildBitGroups(String intBitsRaw, String fracBitsRaw, int width) {
  final weights = width == 3 ? [4, 2, 1] : [8, 4, 2, 1];
  final weightsLabel = width == 3 ? '4-2-1' : '8-4-2-1';
  final groups = <BitGroupBlock>[];

  var cleanInt = intBitsRaw.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (cleanInt.isEmpty) cleanInt = '0';
  final intRem = cleanInt.length % width;
  final intPad = intRem == 0 ? 0 : width - intRem;
  final paddedInt = '${'0' * intPad}$cleanInt';

  for (var i = 0; i < paddedInt.length; i += width) {
    final chunk = paddedInt.substring(i, i + width);
    var val = 0;
    final active = <int>[];
    for (var j = 0; j < width; j++) {
      if (chunk[j] == '1') {
        val += weights[j];
        active.add(weights[j]);
      }
    }
    groups.add(BitGroupBlock(
      bits: chunk,
      weightsLabel: weightsLabel,
      activeWeightsSum: active.isNotEmpty ? '${active.join(' + ')} = $val' : '0',
      digit: _digits[val],
      isFractional: false,
    ));
  }

  if (fracBitsRaw.isNotEmpty) {
    final fracRem = fracBitsRaw.length % width;
    final fracPad = fracRem == 0 ? 0 : width - fracRem;
    final paddedFrac = '$fracBitsRaw${'0' * fracPad}';

    for (var i = 0; i < paddedFrac.length; i += width) {
      final chunk = paddedFrac.substring(i, i + width);
      var val = 0;
      final active = <int>[];
      for (var j = 0; j < width; j++) {
        if (chunk[j] == '1') {
          val += weights[j];
          active.add(weights[j]);
        }
      }
      groups.add(BitGroupBlock(
        bits: chunk,
        weightsLabel: weightsLabel,
        activeWeightsSum: active.isNotEmpty ? '${active.join(' + ')} = $val' : '0',
        digit: _digits[val],
        isFractional: true,
      ));
    }
  }

  return groups;
}

ShortcutDerivation buildShortcutDerivation({
  required ParsedRadix parsed,
  required RadixBase fromBase,
  required RadixBase toBase,
  required BaseOutput convertedTarget,
  required BaseOutput binaryOutput,
}) {
  if (fromBase == toBase) {
    return ShortcutDerivation(
      kind: ShortcutKind.identity,
      title: 'Base ${fromBase.radix} Canonical Normalization',
      badge: 'Direct Place-Value Check',
      whyFaster: 'Source and target bases are identical — only outer zeros are trimmed.',
      steps: [
        'Strip extra leading zeros from the whole number (${convertedTarget.intStr}).',
        if (parsed.hasRadixPoint)
          'Normalize fractional digits (${convertedTarget.fracStr.isEmpty ? 'none' : convertedTarget.fracStr}).',
      ],
    );
  }

  if ((fromBase == RadixBase.bin && (toBase == RadixBase.oct || toBase == RadixBase.hex)) ||
      ((fromBase == RadixBase.oct || fromBase == RadixBase.hex) && toBase == RadixBase.bin)) {
    final partner = fromBase == RadixBase.bin ? toBase : fromBase;
    final width = partner == RadixBase.oct ? 3 : 4;
    final codeLabel = width == 3 ? '4-2-1 Triad' : '8-4-2-1 Nibble';

    String intBits;
    String fracBits;
    if (fromBase == RadixBase.bin) {
      intBits = parsed.intDigits;
      fracBits = convertedTarget.terminates
          ? parsed.fracDigits
          : parsed.fracDigits.substring(
              0,
              (width * convertedTarget.fracStr.length).clamp(0, parsed.fracDigits.length),
            );
    } else {
      intBits = parsed.intDigits.split('').map((d) => digitToFixedBits(d, width)).join();
      fracBits = parsed.fracDigits.split('').map((d) => digitToFixedBits(d, width)).join();
    }

    final groups = _buildBitGroups(intBits, fracBits, width);
    return ShortcutDerivation(
      kind: ShortcutKind.bitGrouping,
      title: '$codeLabel Grouping Shortcut',
      badge: '${partner.radix} = 2^$width -> Direct $width-Bit Map',
      whyFaster:
          'Bypasses Base-10 math completely because Base ${partner.radix} is an exact power of 2 (2^$width).',
      groupWidth: width,
      sourceGroups: groups,
      steps: fromBase == RadixBase.bin
          ? [
              'Group whole-number bits into blocks of $width moving LEFT from the dot.',
              if (fracBits.isNotEmpty)
                'Group fractional bits into blocks of $width moving RIGHT from the dot.',
              'Add the $codeLabel weights inside each block to read the ${partner.enName} digits directly.',
            ]
          : [
              'Expand each ${fromBase.enName} digit into its $width-bit $codeLabel binary pattern.',
              'Keep the radix point in place and trim outer zeros.',
            ],
    );
  }

  if ((fromBase == RadixBase.oct && toBase == RadixBase.hex) ||
      (fromBase == RadixBase.hex && toBase == RadixBase.oct)) {
    final srcWidth = fromBase == RadixBase.oct ? 3 : 4;
    final dstWidth = toBase == RadixBase.oct ? 3 : 4;
    final expInt = parsed.intDigits.split('').map((d) => digitToFixedBits(d, srcWidth)).join();
    final expFrac = parsed.fracDigits.split('').map((d) => digitToFixedBits(d, srcWidth)).join();

    final srcGroups = <BitGroupBlock>[
      for (final d in parsed.intDigits.split(''))
        BitGroupBlock(
          bits: digitToFixedBits(d, srcWidth),
          weightsLabel: srcWidth == 3 ? '4-2-1' : '8-4-2-1',
          activeWeightsSum: '$d (Base ${fromBase.radix})',
          digit: d,
          isFractional: false,
        ),
      for (final d in parsed.fracDigits.split(''))
        BitGroupBlock(
          bits: digitToFixedBits(d, srcWidth),
          weightsLabel: srcWidth == 3 ? '4-2-1' : '8-4-2-1',
          activeWeightsSum: '.$d (Base ${fromBase.radix})',
          digit: d,
          isFractional: true,
        ),
    ];

    return ShortcutDerivation(
      kind: ShortcutKind.binaryBridge,
      title: 'Binary Bridge Regrouping Shortcut',
      badge: '$srcWidth-Bit -> Binary -> $dstWidth-Bit',
      whyFaster:
          'Skips Decimal completely by expanding each digit into Binary and regrouping outward from the dot.',
      groupWidth: dstWidth,
      sourceGroups: srcGroups,
      targetGroups: _buildBitGroups(expInt, expFrac, dstWidth),
      steps: [
        'Expand each ${fromBase.enName} digit into $srcWidth binary bits.',
        'Re-group the bits outward from the radix point into $dstWidth-bit blocks.',
        'Convert each $dstWidth-bit block to its ${toBase.enName} digit.',
      ],
    );
  }

  if ((fromBase == RadixBase.bin && toBase == RadixBase.dec) ||
      (fromBase == RadixBase.dec && toBase == RadixBase.bin)) {
    final intBits = fromBase == RadixBase.bin ? parsed.intDigits : binaryOutput.intStr;
    final fracBits = fromBase == RadixBase.bin ? parsed.fracDigits : binaryOutput.fracStr;
    final totalLen = intBits.length + fracBits.length;
    final totalOnes = '$intBits$fracBits'.split('').where((c) => c == '1').length;

    final weights = <PowerWeightItem>[];
    if (totalLen <= 24) {
      for (var i = 0; i < intBits.length; i++) {
        final p = intBits.length - 1 - i;
        weights.add(PowerWeightItem(
          power: p,
          bit: intBits[i],
          weightStr: exactPowerOfTwoDecimal(p),
        ));
      }
      for (var j = 0; j < fracBits.length; j++) {
        final p = -(j + 1);
        weights.add(PowerWeightItem(
          power: p,
          bit: fracBits[j],
          weightStr: exactPowerOfTwoDecimal(p),
        ));
      }
    }

    final activeList = weights.where((w) => w.bit == '1').map((w) => w.weightStr).toList();
    final activeSummary = activeList.isNotEmpty
        ? '${activeList.join(' + ')}${fromBase == RadixBase.dec && !binaryOutput.terminates ? ' + ...' : ''}'
        : totalOnes > 0
            ? '$totalOnes active 1-bit weights summed across $totalLen positions'
            : '';

    return ShortcutDerivation(
      kind: ShortcutKind.powerWeights,
      title: 'Direct Power-of-Two Weight Sum',
      badge: '128 · 64 · 32 · 16 · 8 · 4 · 2 · 1 · .5 · .25',
      whyFaster: fromBase == RadixBase.dec
          ? 'Subtracting the largest powers of 2 that fit avoids writing a full division table.'
          : 'Add only the place values where the bit equals 1 and skip every 0 bit.',
      powerWeights: weights,
      steps: [
        'Match powers of 2 (... 16, 8, 4, 2, 1 . 0.5, 0.25, 0.125) to each bit position.',
        activeSummary.isNotEmpty
            ? 'Active 1-bit weights: $activeSummary.'
            : 'No 1 bits are active; total is 0.',
      ],
    );
  }

  final nonDec = fromBase == RadixBase.dec ? toBase : fromBase;
  final width = nonDec == RadixBase.hex ? 4 : 3;
  final intDigits = fromBase != RadixBase.dec ? parsed.intDigits : convertedTarget.intStr;
  final fracDigits = fromBase != RadixBase.dec ? parsed.fracDigits : convertedTarget.fracStr;
  final intBits = intDigits.split('').map((d) => digitToFixedBits(d, width)).join();
  final fracBits = fracDigits.split('').map((d) => digitToFixedBits(d, width)).join();

  final horner = <String>[];
  if (fromBase != RadixBase.dec && parsed.intDigits.length > 1) {
    var acc = BigInt.from(_digits.indexOf(parsed.intDigits[0]));
    for (var i = 1; i < parsed.intDigits.length; i++) {
      final d = _digits.indexOf(parsed.intDigits[i]);
      final next = acc * BigInt.from(fromBase.radix) + BigInt.from(d);
      horner.add('$acc x ${fromBase.radix} + $d (${parsed.intDigits[i]}) = $next');
      acc = next;
    }
  }

  return ShortcutDerivation(
    kind: ShortcutKind.hornerNested,
    title: fromBase != RadixBase.dec
        ? "Horner's Multiply-Add & Binary-Chunk Trick"
        : 'Binary-Chunk Shortcut (Dec -> Bin -> ${nonDec.enName})',
    badge: width == 4 ? '8-4-2-1 Nibble / Horner' : '4-2-1 Triad / Horner',
    whyFaster: fromBase != RadixBase.dec
        ? 'Evaluates left-to-right using only x${fromBase.radix} and addition — no large powers needed.'
        : 'Convert to Binary using powers of 2 first, then group by $width bits.',
    sourceGroups: _buildBitGroups(intBits, fracBits, width),
    hornerSteps: horner,
    steps: fromBase != RadixBase.dec
        ? [
            'Start with the leftmost digit (${parsed.intDigits[0]}).',
            'Multiply the running total by ${fromBase.radix} and add the next digit.',
          ]
        : [
            'Convert Decimal to Binary using power-of-two weights.',
            'Group the binary bits into $width-bit blocks around the radix point.',
          ],
  );
}
