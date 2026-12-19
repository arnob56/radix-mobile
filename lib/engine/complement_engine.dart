import 'radix_engine.dart';
import 'shortcut_engine.dart';
import 'types.dart';

class ComplementEngine {
  static String _formatFixedPointBits(String bits, int fracBits) {
    if (fracBits <= 0 || fracBits >= bits.length) return bits;
    final splitAt = bits.length - fracBits;
    return '${bits.substring(0, splitAt)}.${bits.substring(splitAt)}';
  }

  static String _scaledToDecimalString(BigInt scaled, int fracBits) {
    if (scaled == BigInt.zero) return '0';
    final neg = scaled < BigInt.zero;
    final abs = scaled.abs();
    final den = BigInt.one << fracBits;
    final str = RadixEngine.rationalToExactDecimalString(abs, den);
    return neg ? '-$str' : str;
  }

  static String _invertBits(String bits) {
    final buf = StringBuffer();
    for (var i = 0; i < bits.length; i++) {
      buf.write(bits[i] == '1' ? '0' : '1');
    }
    return buf.toString();
  }

  static String _bitsToHex(String bits) {
    final paddedLen = ((bits.length + 3) ~/ 4) * 4;
    final padded = bits.padLeft(paddedLen, '0');
    final buf = StringBuffer();
    for (var i = 0; i < padded.length; i += 4) {
      final nibble = int.parse(padded.substring(i, i + 4), radix: 2);
      buf.write(nibble.toRadixString(16).toUpperCase());
    }
    return buf.toString();
  }

  static ComplementResult computeFromDecimal(
    String raw,
    int width, {
    int? explicitFracBits,
  }) {
    final parsed = RadixEngine.parseRadixInput(raw, RadixBase.dec);
    final defaultFrac = explicitFracBits ??
        (parsed.ok && parsed.fracDigits.isNotEmpty ? (width == 4 ? 2 : 4) : 0);

    final lsbWeightDec = exactPowerOfTwoDecimal(-defaultFrac);
    final half = BigInt.one << (width - 1);
    final twosMinScaled = -half;
    final twosMaxScaled = half - BigInt.one;
    final onesMinScaled = -(half - BigInt.one);
    final onesMaxScaled = half - BigInt.one;

    final twosMinDec = _scaledToDecimalString(twosMinScaled, defaultFrac);
    final twosMaxDec = _scaledToDecimalString(twosMaxScaled, defaultFrac);
    final onesMinDec = _scaledToDecimalString(onesMinScaled, defaultFrac);
    final onesMaxDec = _scaledToDecimalString(onesMaxScaled, defaultFrac);

    if (!parsed.ok) {
      final zeros = '0' * width;
      return ComplementResult(
        ok: false,
        error: parsed.error,
        width: width,
        fracBits: defaultFrac,
        isFixedPoint: defaultFrac > 0,
        isNegative: false,
        isZero: false,
        formattedDecimal: '',
        twosMinDec: twosMinDec,
        twosMaxDec: twosMaxDec,
        onesMinDec: onesMinDec,
        onesMaxDec: onesMaxDec,
        onesValid: false,
        twosValid: false,
        magnitudeBits: zeros,
        formattedMagnitudeBits: _formatFixedPointBits(zeros, defaultFrac),
        hasNegativeZeroNote: false,
        lsbWeightDec: lsbWeightDec,
      );
    }

    final scale = BigInt.one << defaultFrac;
    final totalNum = (parsed.intValue * parsed.fracDen + parsed.fracNum) * scale;
    if (totalNum % parsed.fracDen != BigInt.zero) {
      final zeros = '0' * width;
      return ComplementResult(
        ok: false,
        error:
            'Fractional part does not terminate within $defaultFrac binary fractional bits (step $lsbWeightDec).',
        width: width,
        fracBits: defaultFrac,
        isFixedPoint: defaultFrac > 0,
        isNegative: parsed.sign == -1,
        isZero: false,
        formattedDecimal: '',
        twosMinDec: twosMinDec,
        twosMaxDec: twosMaxDec,
        onesMinDec: onesMinDec,
        onesMaxDec: onesMaxDec,
        onesValid: false,
        twosValid: false,
        magnitudeBits: zeros,
        formattedMagnitudeBits: _formatFixedPointBits(zeros, defaultFrac),
        hasNegativeZeroNote: false,
        lsbWeightDec: lsbWeightDec,
      );
    }

    final absScaled = totalNum ~/ parsed.fracDen;
    final scaledValue = parsed.sign == -1 ? -absScaled : absScaled;
    final isNegative = scaledValue < BigInt.zero;
    final isZero = scaledValue == BigInt.zero;
    final formattedDecimal = _scaledToDecimalString(scaledValue, defaultFrac);

    final rawMag = absScaled.toRadixString(2);
    final magnitudeBits = rawMag.length <= width ? rawMag.padLeft(width, '0') : rawMag;
    final formattedMagnitudeBits = _formatFixedPointBits(magnitudeBits, defaultFrac);

    final onesValid = scaledValue >= onesMinScaled && scaledValue <= onesMaxScaled;
    final twosValid = scaledValue >= twosMinScaled && scaledValue <= twosMaxScaled;

    String? onesOverflowReason;
    if (!onesValid) {
      if (twosValid && scaledValue == twosMinScaled) {
        onesOverflowReason =
            "$width-bit 1's complement spans $onesMinDec to +$onesMaxDec (because ${'1' * width} represents -0). $formattedDecimal fits in 2's complement (1${'0' * (width - 1)}) but overflows 1's complement.";
      } else {
        onesOverflowReason =
            "$formattedDecimal is outside the $width-bit 1's complement range [$onesMinDec, +$onesMaxDec].";
      }
    }

    String? twosOverflowReason;
    if (!twosValid) {
      twosOverflowReason =
          "$formattedDecimal is outside the $width-bit 2's complement range [$twosMinDec, +$twosMaxDec]. Select 16-bit or 32-bit.";
    }

    String? onesBits;
    String? formattedOnesBits;
    if (onesValid) {
      onesBits = isNegative ? _invertBits(magnitudeBits) : magnitudeBits;
      formattedOnesBits = _formatFixedPointBits(onesBits, defaultFrac);
    }

    String? twosBits;
    String? formattedTwosBits;
    String? twosHex;
    final carryTrace = <CarryBitTrace>[];
    FirstOneShortcut? shortcut;

    if (twosValid) {
      if (!isNegative) {
        twosBits = magnitudeBits;
        final lastOne = magnitudeBits.lastIndexOf('1');
        shortcut = FirstOneShortcut(
          firstOneIndexFromRight: lastOne == -1 ? -1 : width - 1 - lastOne,
          keptSuffix: magnitudeBits,
          flippedPrefix: '',
          explanation: lastOne == -1
              ? "Value is 0: all bits are 0."
              : "Value is positive (MSB = 0): 1's and 2's complement match the positive binary.",
        );
      } else {
        final inverted = _invertBits(magnitudeBits);
        var carry = 0;
        final resChars = <String>[];

        for (var i = width - 1; i >= 0; i--) {
          final addBit = i == width - 1 ? 1 : 0;
          final carryIn = carry;
          final oBit = inverted[i] == '1' ? 1 : 0;
          final sum = oBit + addBit + carryIn;
          final rBit = sum % 2;
          final cOut = sum >= 2 ? 1 : 0;
          carry = cOut;

          resChars.insert(0, '$rBit');
          carryTrace.insert(
            0,
            CarryBitTrace(
              power: width - 1 - i - defaultFrac,
              onesBit: '$oBit',
              addBit: '$addBit',
              carryIn: '$carryIn',
              resultBit: '$rBit',
              carryOut: '$cOut',
            ),
          );
        }

        twosBits = resChars.join();
        final lastOne = magnitudeBits.lastIndexOf('1');
        final idxFromRight = lastOne == -1 ? -1 : width - 1 - lastOne;
        final keptSuffix = lastOne == -1 ? magnitudeBits : magnitudeBits.substring(lastOne);
        final flippedPrefix =
            lastOne <= 0 ? '' : _invertBits(magnitudeBits.substring(0, lastOne));

        shortcut = FirstOneShortcut(
          firstOneIndexFromRight: idxFromRight,
          keptSuffix: keptSuffix,
          flippedPrefix: flippedPrefix,
          explanation: lastOne == 0
              ? "Scan right-to-left: the first '1' is at the MSB, so keep '$keptSuffix' unchanged."
              : "Scan right-to-left: keep '$keptSuffix' up to the first '1', flip all bits left -> '$flippedPrefix'.",
        );
      }

      formattedTwosBits = _formatFixedPointBits(twosBits, defaultFrac);
      twosHex = _bitsToHex(twosBits);
    }

    return ComplementResult(
      ok: true,
      width: width,
      fracBits: defaultFrac,
      isFixedPoint: defaultFrac > 0,
      isNegative: isNegative,
      isZero: isZero,
      formattedDecimal: formattedDecimal,
      twosMinDec: twosMinDec,
      twosMaxDec: twosMaxDec,
      onesMinDec: onesMinDec,
      onesMaxDec: onesMaxDec,
      onesValid: onesValid,
      onesOverflowReason: onesOverflowReason,
      twosValid: twosValid,
      twosOverflowReason: twosOverflowReason,
      magnitudeBits: magnitudeBits,
      formattedMagnitudeBits: formattedMagnitudeBits,
      onesBits: onesBits,
      formattedOnesBits: formattedOnesBits,
      hasNegativeZeroNote: isZero,
      twosBits: twosBits,
      formattedTwosBits: formattedTwosBits,
      twosHex: twosHex,
      carryTrace: carryTrace,
      shortcut: shortcut,
      lsbWeightDec: lsbWeightDec,
    );
  }

  static RegisterDecodeResult decodeBinaryRegister(
    String rawBits, {
    int? targetWidth,
    int fracBits = 0,
  }) {
    final stripped = rawBits.trim().replaceAll(RegExp(r'[\s_.]'), '');
    if (stripped.isEmpty) {
      return RegisterDecodeResult(
        ok: false,
        error: 'Enter a binary pattern of 0 and 1 bits.',
        cleanedBits: '',
        formattedBits: '',
        width: 0,
        fracBits: fracBits,
        msb: '0',
        lsb: '0',
        unsignedDec: '0',
        onesComplementDec: '0',
        isOnesNegativeZero: false,
        twosComplementDec: '0',
      );
    }

    for (var i = 0; i < stripped.length; i++) {
      if (stripped[i] != '0' && stripped[i] != '1') {
        return RegisterDecodeResult(
          ok: false,
          error: "Invalid bit '${stripped[i]}' at position ${i + 1}. Only 0 and 1 allowed.",
          cleanedBits: '',
          formattedBits: '',
          width: 0,
          fracBits: fracBits,
          msb: '0',
          lsb: '0',
          unsignedDec: '0',
          onesComplementDec: '0',
          isOnesNegativeZero: false,
          twosComplementDec: '0',
        );
      }
    }

    final cleanedBits = (targetWidth != null && stripped.length < targetWidth)
        ? stripped.padLeft(targetWidth, '0')
        : stripped;
    final n = cleanedBits.length;
    final msb = cleanedBits[0];
    final lsb = cleanedBits[n - 1];

    var unsignedScaled = BigInt.zero;
    for (var i = 0; i < n; i++) {
      unsignedScaled = (unsignedScaled << 1) + (cleanedBits[i] == '1' ? BigInt.one : BigInt.zero);
    }

    final unsignedDec = _scaledToDecimalString(unsignedScaled, fracBits);
    final allOnes = (BigInt.one << n) - BigInt.one;

    String onesComplementDec;
    var isOnesNegativeZero = false;
    if (msb == '0') {
      onesComplementDec = unsignedDec;
    } else if (unsignedScaled == allOnes) {
      isOnesNegativeZero = true;
      onesComplementDec = '-0';
    } else {
      onesComplementDec = _scaledToDecimalString(-(allOnes - unsignedScaled), fracBits);
    }

    final twosScaled = msb == '1' ? unsignedScaled - (BigInt.one << n) : unsignedScaled;
    final twosComplementDec = _scaledToDecimalString(twosScaled, fracBits);

    return RegisterDecodeResult(
      ok: true,
      cleanedBits: cleanedBits,
      formattedBits: _formatFixedPointBits(cleanedBits, fracBits),
      width: n,
      fracBits: fracBits,
      msb: msb,
      lsb: lsb,
      unsignedDec: unsignedDec,
      onesComplementDec: onesComplementDec,
      isOnesNegativeZero: isOnesNegativeZero,
      twosComplementDec: twosComplementDec,
    );
  }
}
