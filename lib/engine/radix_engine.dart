import 'shortcut_engine.dart';
import 'types.dart';

class RadixEngine {
  static const String _digits = '0123456789ABCDEF';

  static BigInt _gcd(BigInt a, BigInt b) {
    var x = a.abs();
    var y = b.abs();
    while (y != BigInt.zero) {
      final t = x % y;
      x = y;
      y = t;
    }
    return x == BigInt.zero ? BigInt.one : x;
  }

  static String rationalToExactDecimalString(BigInt num, BigInt den, {int maxDigits = 24}) {
    if (num == BigInt.zero) return '0';
    final intPart = num ~/ den;
    var rem = num % den;
    if (rem == BigInt.zero) return intPart.toString();

    final buf = StringBuffer();
    var count = 0;
    while (rem != BigInt.zero && count < maxDigits) {
      rem *= BigInt.from(10);
      final q = rem ~/ den;
      buf.write(q.toString());
      rem = rem % den;
      count++;
    }
    return '$intPart.${buf.toString()}';
  }

  static ParsedRadix parseRadixInput(String raw, RadixBase base) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return ParsedRadix(
        ok: false,
        error: 'Enter a ${base.enName} (Base ${base.radix}) number.',
      );
    }

    var cursor = 0;
    var sign = 1;
    if (trimmed[0] == '-' || trimmed[0] == '+') {
      if (trimmed[0] == '-') sign = -1;
      cursor = 1;
    }

    if (cursor >= trimmed.length) {
      return ParsedRadix(
        ok: false,
        error: "Enter at least one digit after '${trimmed[0]}'.",
      );
    }

    var seenDot = false;
    final rawIntBuf = StringBuffer();
    final rawFracBuf = StringBuffer();

    for (var i = cursor; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (ch == '.') {
        if (seenDot) {
          return ParsedRadix(
            ok: false,
            error: "Multiple radix points ('.') found at position ${i + 1}.",
            invalidChar: '.',
            invalidIndex: i,
          );
        }
        seenDot = true;
        continue;
      }

      final upper = ch.toUpperCase();
      final val = _digits.indexOf(upper);
      if (val == -1 || val >= base.radix) {
        return ParsedRadix(
          ok: false,
          error:
              "Invalid character '$ch' at position ${i + 1} for ${base.enName} (Base ${base.radix}).",
          invalidChar: ch,
          invalidIndex: i,
        );
      }

      if (seenDot) {
        rawFracBuf.write(upper);
      } else {
        rawIntBuf.write(upper);
      }
    }

    final rawInt = rawIntBuf.toString();
    final rawFrac = rawFracBuf.toString();
    if (rawInt.isEmpty && rawFrac.isEmpty) {
      return ParsedRadix(
        ok: false,
        error: 'Enter at least one digit around the radix point (e.g. 0.625).',
      );
    }

    var intDigits = (rawInt.isEmpty ? '0' : rawInt).replaceFirst(RegExp(r'^0+(?=[0-9A-F])'), '');
    if (intDigits.isEmpty) intDigits = '0';
    final fracDigits = rawFrac.replaceFirst(RegExp(r'0+$'), '');

    final bigBase = BigInt.from(base.radix);
    var intValue = BigInt.zero;
    for (var i = 0; i < intDigits.length; i++) {
      intValue = intValue * bigBase + BigInt.from(_digits.indexOf(intDigits[i]));
    }

    var fracNum = BigInt.zero;
    var fracDen = BigInt.one;
    if (fracDigits.isNotEmpty) {
      for (var i = 0; i < fracDigits.length; i++) {
        fracNum = fracNum * bigBase + BigInt.from(_digits.indexOf(fracDigits[i]));
        fracDen *= bigBase;
      }
      final g = _gcd(fracNum, fracDen);
      fracNum ~/= g;
      fracDen ~/= g;
    }

    final isZero = intValue == BigInt.zero && fracNum == BigInt.zero;
    return ParsedRadix(
      ok: true,
      raw: raw,
      trimmed: trimmed,
      base: base,
      sign: isZero ? 1 : sign,
      rawIntDigits: rawInt.isEmpty ? '0' : rawInt,
      rawFracDigits: rawFrac,
      intDigits: intDigits,
      fracDigits: fracDigits,
      hasRadixPoint: seenDot,
      intValue: intValue,
      fracNum: fracNum,
      fracDen: fracDen,
      isZero: isZero,
    );
  }

  static ({String intStr, List<IntDivisionStep> steps}) _convertIntToBase(
    BigInt intValue,
    RadixBase targetBase,
  ) {
    if (intValue == BigInt.zero) {
      return (
        intStr: '0',
        steps: [
          IntDivisionStep(
            stepNumber: 1,
            dividend: '0',
            divisor: targetBase.radix,
            quotient: '0',
            remainderDec: 0,
            remainderDigit: '0',
            roleNote: 'MSB (last remainder)',
          ),
        ],
      );
    }

    final b = BigInt.from(targetBase.radix);
    final remDigits = <String>[];
    final steps = <IntDivisionStep>[];
    var current = intValue;
    var stepNum = 1;

    while (current > BigInt.zero) {
      final q = current ~/ b;
      final r = (current % b).toInt();
      final digit = _digits[r];
      remDigits.add(digit);
      steps.add(IntDivisionStep(
        stepNumber: stepNum++,
        dividend: current.toString(),
        divisor: targetBase.radix,
        quotient: q.toString(),
        remainderDec: r,
        remainderDigit: digit,
      ));
      current = q;
    }

    if (steps.isNotEmpty) {
      final first = steps.first;
      steps[0] = IntDivisionStep(
        stepNumber: first.stepNumber,
        dividend: first.dividend,
        divisor: first.divisor,
        quotient: first.quotient,
        remainderDec: first.remainderDec,
        remainderDigit: first.remainderDigit,
        roleNote: 'LSB (first remainder)',
      );
      final last = steps.last;
      steps[steps.length - 1] = IntDivisionStep(
        stepNumber: last.stepNumber,
        dividend: last.dividend,
        divisor: last.divisor,
        quotient: last.quotient,
        remainderDec: last.remainderDec,
        remainderDigit: last.remainderDigit,
        roleNote: 'MSB (last remainder)',
      );
    }

    return (intStr: remDigits.reversed.join(), steps: steps);
  }

  static ({
    String fracStr,
    bool terminates,
    String? cycleNotation,
    List<FracMultiplicationStep> steps,
  }) _convertFracToBase(
    BigInt fracNum,
    BigInt fracDen,
    RadixBase targetBase,
    int maxFracDigits,
  ) {
    if (fracNum == BigInt.zero) {
      return (fracStr: '', terminates: true, cycleNotation: null, steps: []);
    }

    final b = BigInt.from(targetBase.radix);
    final searchLimit = targetBase == RadixBase.dec
        ? (maxFracDigits > 256 ? maxFracDigits : 256)
        : (maxFracDigits > 48 ? maxFracDigits : 48);

    final allDigits = <String>[];
    final steps = <FracMultiplicationStep>[];
    final seen = <BigInt, int>{};

    var rem = fracNum;
    var terminates = false;
    int? cycleStart;
    int? cycleEnd;
    var markedCycle = false;

    for (var i = 0; i < searchLimit; i++) {
      if (rem == BigInt.zero) {
        terminates = true;
        break;
      }

      if (cycleStart == null && seen.containsKey(rem)) {
        cycleStart = seen[rem];
        cycleEnd = i;
        if (i >= maxFracDigits) break;
      } else if (cycleStart == null) {
        seen[rem] = i;
      }

      final inputDec = rationalToExactDecimalString(rem, fracDen);
      final prodNum = rem * b;
      final carryDec = (prodNum ~/ fracDen).toInt();
      final carryDigit = _digits[carryDec];
      final nextRem = prodNum % fracDen;
      final productDec = rationalToExactDecimalString(prodNum, fracDen);
      final nextRemDec = rationalToExactDecimalString(nextRem, fracDen);

      allDigits.add(carryDigit);

      final closesCycle = !markedCycle && nextRem != BigInt.zero && seen.containsKey(nextRem);
      if (closesCycle) markedCycle = true;

      if (i < maxFracDigits) {
        steps.add(FracMultiplicationStep(
          stepNumber: i + 1,
          inputFractionDec: inputDec,
          multiplier: targetBase.radix,
          productDec: productDec,
          carryDec: carryDec,
          carryDigit: carryDigit,
          remainderFractionDec: nextRemDec,
          repeatedCycleHit: closesCycle,
        ));
      }

      rem = nextRem;
      if (rem == BigInt.zero) {
        terminates = true;
        break;
      }
      if (cycleStart != null && i + 1 >= maxFracDigits) break;
    }

    final displayLimit =
        targetBase == RadixBase.dec && terminates ? allDigits.length : maxFracDigits;
    final fracStr = allDigits.take(displayLimit).join();
    final exactWithinDisplay = terminates && allDigits.length <= displayLimit;

    String? cycleNotation;
    if (!terminates && cycleStart != null && cycleEnd != null) {
      final prefix = allDigits.sublist(0, cycleStart).join();
      final cycle = allDigits.sublist(cycleStart, cycleEnd).join();
      cycleNotation = '$prefix($cycle)';
    }

    return (
      fracStr: fracStr,
      terminates: exactWithinDisplay,
      cycleNotation: cycleNotation,
      steps: steps,
    );
  }

  static List<PositionalTerm> _buildPositionalTerms(ParsedRadix parsed) {
    final terms = <PositionalTerm>[];
    final intStr = parsed.rawIntDigits;
    final fracStr = parsed.rawFracDigits;
    final b = BigInt.from(parsed.base.radix);

    for (var i = 0; i < intStr.length; i++) {
      final ch = intStr[i];
      final dVal = _digits.indexOf(ch);
      final power = intStr.length - 1 - i;
      final weight = b.pow(power);
      final term = BigInt.from(dVal) * weight;
      terms.add(PositionalTerm(
        digitChar: ch,
        digitValue: dVal,
        base: parsed.base.radix,
        power: power,
        weightDecimal: weight.toString(),
        termDecimal: term.toString(),
      ));
    }

    for (var j = 0; j < fracStr.length; j++) {
      final ch = fracStr[j];
      final dVal = _digits.indexOf(ch);
      final power = -(j + 1);
      final den = b.pow(j + 1);
      terms.add(PositionalTerm(
        digitChar: ch,
        digitValue: dVal,
        base: parsed.base.radix,
        power: power,
        weightDecimal: rationalToExactDecimalString(BigInt.one, den),
        termDecimal: rationalToExactDecimalString(BigInt.from(dVal), den),
      ));
    }

    return terms;
  }

  static BitRegisterModel _buildBitRegister(ParsedRadix parsed, BaseOutput binaryOut) {
    var intBitsFull = binaryOut.intStr;
    var fracBitsFull = binaryOut.fracStr;

    if (parsed.base == RadixBase.bin) {
      intBitsFull = parsed.rawIntDigits;
      fracBitsFull = parsed.rawFracDigits;
    } else if (parsed.base == RadixBase.oct || parsed.base == RadixBase.hex) {
      final w = parsed.base == RadixBase.oct ? 3 : 4;
      intBitsFull = parsed.intDigits
          .split('')
          .map((d) => _digits.indexOf(d).toRadixString(2).padLeft(w, '0'))
          .join()
          .replaceFirst(RegExp(r'^0+(?=\d)'), '');
      if (intBitsFull.isEmpty) intBitsFull = '0';
      fracBitsFull = parsed.fracDigits
          .split('')
          .map((d) => _digits.indexOf(d).toRadixString(2).padLeft(w, '0'))
          .join()
          .replaceFirst(RegExp(r'0+$'), '');
    }

    const maxCells = 32;
    var truncatedDisplay = false;
    var intBits = intBitsFull;
    var fracBits = fracBitsFull;

    if (intBits.length + fracBits.length > maxCells) {
      truncatedDisplay = true;
      if (intBits.length >= maxCells) {
        intBits = intBits.substring(0, maxCells);
        fracBits = '';
      } else {
        fracBits = fracBits.substring(0, maxCells - intBits.length);
      }
    }

    final cells = <BitCellDescriptor>[];
    var idx = 0;

    for (var i = 0; i < intBits.length; i++) {
      final power = intBitsFull.length - 1 - i;
      cells.add(BitCellDescriptor(
        indexFromLeft: idx++,
        bit: intBits[i],
        power: power,
        indexLabel: '2^$power',
        weightExpr: '2^$power',
        weightDecimal: exactPowerOfTwoDecimal(power),
        isFractional: false,
        isMsb: i == 0,
        isLsb: !truncatedDisplay && i == intBits.length - 1 && fracBits.isEmpty,
      ));
    }

    for (var j = 0; j < fracBits.length; j++) {
      final power = -(j + 1);
      cells.add(BitCellDescriptor(
        indexFromLeft: idx++,
        bit: fracBits[j],
        power: power,
        indexLabel: '2^$power',
        weightExpr: '2^$power',
        weightDecimal: exactPowerOfTwoDecimal(power),
        isFractional: true,
        isMsb: false,
        isLsb: !truncatedDisplay && j == fracBits.length - 1,
      ));
    }

    final trueMsbPower = intBitsFull.length - 1;
    final trueLsbPower = fracBitsFull.isNotEmpty ? -fracBitsFull.length : 0;
    final msb = BitCellDescriptor(
      indexFromLeft: 0,
      bit: intBitsFull[0],
      power: trueMsbPower,
      indexLabel: '2^$trueMsbPower',
      weightExpr: '2^$trueMsbPower',
      weightDecimal: exactPowerOfTwoDecimal(trueMsbPower),
      isFractional: false,
      isMsb: true,
      isLsb: intBitsFull.length + fracBitsFull.length == 1,
    );
    final lsb = BitCellDescriptor(
      indexFromLeft: intBitsFull.length + fracBitsFull.length - 1,
      bit: fracBitsFull.isNotEmpty
          ? fracBitsFull[fracBitsFull.length - 1]
          : intBitsFull[intBitsFull.length - 1],
      power: trueLsbPower,
      indexLabel: '2^$trueLsbPower',
      weightExpr: '2^$trueLsbPower',
      weightDecimal: exactPowerOfTwoDecimal(trueLsbPower),
      isFractional: trueLsbPower < 0,
      isMsb: intBitsFull.length + fracBitsFull.length == 1,
      isLsb: true,
    );

    final unsignedBinary =
        fracBitsFull.isNotEmpty ? '$intBitsFull.$fracBitsFull' : intBitsFull;

    return BitRegisterModel(
      unsignedBinary: unsignedBinary,
      cells: cells,
      msb: msb,
      lsb: lsb,
      hasFraction: fracBitsFull.isNotEmpty,
      truncatedDisplay: truncatedDisplay,
    );
  }

  static String toggleRegisterBit(String unsignedBinary, int bitIndexFromLeft) {
    final chars = unsignedBinary.split('');
    var seenBits = 0;
    for (var i = 0; i < chars.length; i++) {
      if (chars[i] == '0' || chars[i] == '1') {
        if (seenBits == bitIndexFromLeft) {
          chars[i] = chars[i] == '1' ? '0' : '1';
          break;
        }
        seenBits++;
      }
    }
    return chars.join();
  }

  static ConversionBundle convertAllBases(
    String raw,
    RadixBase fromBase,
    RadixBase toBase, [
    int maxFracDigits = 8,
  ]) {
    final parsed = parseRadixInput(raw, fromBase);
    if (!parsed.ok) {
      return ConversionBundle(
        ok: false,
        error: parsed.error,
        invalidChar: parsed.invalidChar,
        invalidIndex: parsed.invalidIndex,
      );
    }

    final signPrefix = parsed.sign == -1 ? '-' : '';
    final outputs = <RadixBase, BaseOutput>{};
    final divStepsByBase = <RadixBase, List<IntDivisionStep>>{};
    final multStepsByBase = <RadixBase, List<FracMultiplicationStep>>{};

    for (final b in RadixBase.values) {
      if (b == fromBase) {
        final fmt = parsed.fracDigits.isNotEmpty
            ? '${parsed.intDigits}.${parsed.fracDigits}'
            : parsed.intDigits;
        divStepsByBase[b] = [];
        multStepsByBase[b] = [];
        outputs[b] = BaseOutput(
          base: b,
          signPrefix: signPrefix,
          intStr: parsed.intDigits,
          fracStr: parsed.fracDigits,
          formatted: '$signPrefix$fmt',
          terminates: true,
        );
        continue;
      }

      final intConv = _convertIntToBase(parsed.intValue, b);
      final fracConv = _convertFracToBase(parsed.fracNum, parsed.fracDen, b, maxFracDigits);

      divStepsByBase[b] = intConv.steps;
      multStepsByBase[b] = fracConv.steps;

      final fmtUnsigned = fracConv.fracStr.isNotEmpty
          ? '${intConv.intStr}.${fracConv.fracStr}'
          : intConv.intStr;
      final cycleNote = fracConv.cycleNotation != null
          ? '$signPrefix${intConv.intStr}.${fracConv.cycleNotation}'
          : null;

      outputs[b] = BaseOutput(
        base: b,
        signPrefix: signPrefix,
        intStr: intConv.intStr,
        fracStr: fracConv.fracStr,
        formatted: '$signPrefix$fmtUnsigned',
        terminates: fracConv.terminates,
        cycleNotation: cycleNote,
      );
    }

    final positionalTerms =
        fromBase != RadixBase.dec ? _buildPositionalTerms(parsed) : <PositionalTerm>[];
    final targetOut = outputs[toBase]!;

    final proof = FormalProof(
      title: '${fromBase.enName} (Base ${fromBase.radix}) -> ${toBase.enName} (Base ${toBase.radix})',
      summary: fromBase == toBase
          ? 'Canonical positional representation in Base ${fromBase.radix}.'
          : 'Exact step-by-step conversion from ${fromBase.enName} to ${toBase.enName}.',
      positionalTerms: positionalTerms,
      intDivSteps:
          toBase != RadixBase.dec && fromBase != toBase ? divStepsByBase[toBase]! : [],
      fracMultSteps:
          toBase != RadixBase.dec && fromBase != toBase ? multStepsByBase[toBase]! : [],
      finalAssembly:
          '${parsed.trimmed} (Base ${fromBase.radix}) = ${targetOut.formatted} (Base ${toBase.radix})',
    );

    final register = _buildBitRegister(parsed, outputs[RadixBase.bin]!);
    final shortcut = buildShortcutDerivation(
      parsed: parsed,
      fromBase: fromBase,
      toBase: toBase,
      convertedTarget: targetOut,
      binaryOutput: outputs[RadixBase.bin]!,
    );

    return ConversionBundle(
      ok: true,
      parsed: parsed,
      fromBase: fromBase,
      toBase: toBase,
      maxFracDigits: maxFracDigits,
      outputs: outputs,
      register: register,
      proof: proof,
      shortcut: shortcut,
    );
  }
}
