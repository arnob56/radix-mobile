import 'package:flutter_test/flutter_test.dart';
import 'package:radix_mobile/engine/radix_engine.dart';
import 'package:radix_mobile/engine/types.dart';

void main() {
  group('RadixEngine — Exact Integer, Fractional, MSB/LSB & Shortcuts', () {
    test('converts fractional 25.625 across Binary, Octal, Decimal, and Hexadecimal', () {
      final res = RadixEngine.convertAllBases('25.625', RadixBase.dec, RadixBase.bin, 8);
      expect(res.ok, isTrue);
      expect(res.outputs[RadixBase.bin]!.formatted, '11001.101');
      expect(res.outputs[RadixBase.oct]!.formatted, '31.5');
      expect(res.outputs[RadixBase.dec]!.formatted, '25.625');
      expect(res.outputs[RadixBase.hex]!.formatted, '19.A');
      expect(res.outputs[RadixBase.bin]!.terminates, isTrue);

      final hexToOct = RadixEngine.convertAllBases('2F.A', RadixBase.hex, RadixBase.oct, 8);
      expect(hexToOct.ok, isTrue);
      expect(hexToOct.outputs[RadixBase.oct]!.formatted, '57.5');
      expect(hexToOct.outputs[RadixBase.dec]!.formatted, '47.625');
    });

    test('normalizes bare radix points, leading/trailing zeros, and -0', () {
      final bare = RadixEngine.parseRadixInput('.625', RadixBase.dec);
      expect(bare.ok, isTrue);
      expect(bare.intDigits, '0');
      expect(bare.fracDigits, '625');

      final negZero = RadixEngine.convertAllBases('-0', RadixBase.dec, RadixBase.bin, 8);
      expect(negZero.ok, isTrue);
      expect(negZero.outputs[RadixBase.bin]!.formatted, '0');
    });

    test('preserves exact >53-bit BigInt integer precision', () {
      final u64Max = RadixEngine.convertAllBases('FFFFFFFFFFFFFFFF', RadixBase.hex, RadixBase.dec, 8);
      expect(u64Max.ok, isTrue);
      expect(u64Max.outputs[RadixBase.dec]!.formatted, '18446744073709551615');
      expect(u64Max.register!.msb.power, 63);
      expect(u64Max.register!.lsb.power, 0);
    });

    test('detects non-terminating repeating fraction 0.1 base 10 -> base 2', () {
      final res = RadixEngine.convertAllBases('0.1', RadixBase.dec, RadixBase.bin, 8);
      expect(res.ok, isTrue);
      expect(res.outputs[RadixBase.bin]!.terminates, isFalse);
      expect(res.outputs[RadixBase.bin]!.formatted, '0.00011001');
      expect(res.outputs[RadixBase.bin]!.cycleNotation, '0.0(0011)');
      expect(res.proof!.fracMultSteps.any((s) => s.repeatedCycleHit), isTrue);
    });

    test('identifies MSB, LSB, and toggles register bit live', () {
      final res = RadixEngine.convertAllBases('25.625', RadixBase.dec, RadixBase.bin, 8);
      expect(res.ok, isTrue);
      expect(res.register!.msb.bit, '1');
      expect(res.register!.msb.power, 4);
      expect(res.register!.lsb.bit, '1');
      expect(res.register!.lsb.power, -3);

      final flipped = RadixEngine.toggleRegisterBit(res.register!.unsignedBinary, 0);
      expect(flipped, '01001.101');
      final recomputed = RadixEngine.convertAllBases(flipped, RadixBase.bin, RadixBase.dec, 8);
      expect(recomputed.outputs[RadixBase.dec]!.formatted, '9.625');
    });

    test('generates Binary Bridge shortcut for Octal <-> Hexadecimal', () {
      final octHex = RadixEngine.convertAllBases('57.5', RadixBase.oct, RadixBase.hex, 8);
      expect(octHex.ok, isTrue);
      expect(octHex.shortcut!.kind, ShortcutKind.binaryBridge);
      expect(octHex.shortcut!.sourceGroups.isNotEmpty, isTrue);
      expect(octHex.shortcut!.targetGroups.isNotEmpty, isTrue);
    });
  });
}
