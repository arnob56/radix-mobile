import 'package:flutter_test/flutter_test.dart';
import 'package:radix_mobile/engine/complement_engine.dart';

void main() {
  group("ComplementEngine — 1's & 2's Complement, Fixed-Point & First-1 Shortcut", () {
    test('computes 8-bit 1s and 2s complement for -42 with carry trace and first-1 shortcut', () {
      final res = ComplementEngine.computeFromDecimal('-42', 8);
      expect(res.ok, isTrue);
      expect(res.onesValid, isTrue);
      expect(res.twosValid, isTrue);
      expect(res.magnitudeBits, '00101010');
      expect(res.onesBits, '11010101');
      expect(res.twosBits, '11010110');
      expect(res.twosHex, 'D6');
      expect(res.shortcut!.firstOneIndexFromRight, 1);
      expect(res.shortcut!.keptSuffix, '10');
      expect(res.shortcut!.flippedPrefix, '110101');
    });

    test('handles fixed-point fractional -5.25 in 8-bit Q4.4', () {
      final res = ComplementEngine.computeFromDecimal('-5.25', 8, explicitFracBits: 4);
      expect(res.ok, isTrue);
      expect(res.formattedMagnitudeBits, '0101.0100');
      expect(res.formattedOnesBits, '1010.1011');
      expect(res.formattedTwosBits, '1010.1100');
    });

    test('handles asymmetric -128 boundary in 8-bit', () {
      final res = ComplementEngine.computeFromDecimal('-128', 8);
      expect(res.ok, isTrue);
      expect(res.twosValid, isTrue);
      expect(res.twosBits, '10000000');
      expect(res.onesValid, isFalse);
    });

    test('handles 0 gracefully and decodes 11010110 / 11111111', () {
      final zero = ComplementEngine.computeFromDecimal('0', 8);
      expect(zero.ok, isTrue);
      expect(zero.twosBits, '00000000');
      expect(zero.shortcut!.firstOneIndexFromRight, -1);

      final dec42 = ComplementEngine.decodeBinaryRegister('11010110', targetWidth: 8);
      expect(dec42.ok, isTrue);
      expect(dec42.unsignedDec, '214');
      expect(dec42.onesComplementDec, '-41');
      expect(dec42.twosComplementDec, '-42');

      final negZero = ComplementEngine.decodeBinaryRegister('11111111', targetWidth: 8);
      expect(negZero.isOnesNegativeZero, isTrue);
      expect(negZero.onesComplementDec, '-0');
    });
  });
}
