enum RadixBase {
  bin(2, 'Binary', 'বাইনারি'),
  oct(8, 'Octal', 'অক্টাল'),
  dec(10, 'Decimal', 'দশমিক'),
  hex(16, 'Hexadecimal', 'হেক্সাডেসিমেল');

  const RadixBase(this.radix, this.enName, this.bnName);
  final int radix;
  final String enName;
  final String bnName;

  static RadixBase fromRadix(int r) =>
      RadixBase.values.firstWhere((e) => e.radix == r, orElse: () => RadixBase.dec);
}

enum ShortcutKind {
  bitGrouping,
  binaryBridge,
  powerWeights,
  hornerNested,
  identity,
}

class ParsedRadix {
  ParsedRadix({
    required this.ok,
    this.error,
    this.invalidChar,
    this.invalidIndex,
    this.raw = '',
    this.trimmed = '',
    this.base = RadixBase.dec,
    this.sign = 1,
    this.rawIntDigits = '0',
    this.rawFracDigits = '',
    this.intDigits = '0',
    this.fracDigits = '',
    this.hasRadixPoint = false,
    BigInt? intValue,
    BigInt? fracNum,
    BigInt? fracDen,
    this.isZero = false,
  })  : intValue = intValue ?? BigInt.zero,
        fracNum = fracNum ?? BigInt.zero,
        fracDen = fracDen ?? BigInt.one;

  final bool ok;
  final String? error;
  final String? invalidChar;
  final int? invalidIndex;
  final String raw;
  final String trimmed;
  final RadixBase base;
  final int sign;
  final String rawIntDigits;
  final String rawFracDigits;
  final String intDigits;
  final String fracDigits;
  final bool hasRadixPoint;
  final BigInt intValue;
  final BigInt fracNum;
  final BigInt fracDen;
  final bool isZero;
}

class BaseOutput {
  const BaseOutput({
    required this.base,
    required this.signPrefix,
    required this.intStr,
    required this.fracStr,
    required this.formatted,
    required this.terminates,
    this.cycleNotation,
  });

  final RadixBase base;
  final String signPrefix;
  final String intStr;
  final String fracStr;
  final String formatted;
  final bool terminates;
  final String? cycleNotation;
}

class PositionalTerm {
  const PositionalTerm({
    required this.digitChar,
    required this.digitValue,
    required this.base,
    required this.power,
    required this.weightDecimal,
    required this.termDecimal,
  });

  final String digitChar;
  final int digitValue;
  final int base;
  final int power;
  final String weightDecimal;
  final String termDecimal;
}

class IntDivisionStep {
  const IntDivisionStep({
    required this.stepNumber,
    required this.dividend,
    required this.divisor,
    required this.quotient,
    required this.remainderDec,
    required this.remainderDigit,
    this.roleNote,
  });

  final int stepNumber;
  final String dividend;
  final int divisor;
  final String quotient;
  final int remainderDec;
  final String remainderDigit;
  final String? roleNote;
}

class FracMultiplicationStep {
  const FracMultiplicationStep({
    required this.stepNumber,
    required this.inputFractionDec,
    required this.multiplier,
    required this.productDec,
    required this.carryDec,
    required this.carryDigit,
    required this.remainderFractionDec,
    this.repeatedCycleHit = false,
  });

  final int stepNumber;
  final String inputFractionDec;
  final int multiplier;
  final String productDec;
  final int carryDec;
  final String carryDigit;
  final String remainderFractionDec;
  final bool repeatedCycleHit;
}

class FormalProof {
  const FormalProof({
    required this.title,
    required this.summary,
    required this.positionalTerms,
    required this.intDivSteps,
    required this.fracMultSteps,
    required this.finalAssembly,
  });

  final String title;
  final String summary;
  final List<PositionalTerm> positionalTerms;
  final List<IntDivisionStep> intDivSteps;
  final List<FracMultiplicationStep> fracMultSteps;
  final String finalAssembly;
}

class BitGroupBlock {
  const BitGroupBlock({
    required this.bits,
    required this.weightsLabel,
    required this.activeWeightsSum,
    required this.digit,
    required this.isFractional,
  });

  final String bits;
  final String weightsLabel;
  final String activeWeightsSum;
  final String digit;
  final bool isFractional;
}

class PowerWeightItem {
  const PowerWeightItem({
    required this.power,
    required this.bit,
    required this.weightStr,
  });

  final int power;
  final String bit;
  final String weightStr;
}

class ShortcutDerivation {
  const ShortcutDerivation({
    required this.kind,
    required this.title,
    required this.badge,
    required this.whyFaster,
    required this.steps,
    this.groupWidth,
    this.sourceGroups = const [],
    this.targetGroups = const [],
    this.powerWeights = const [],
    this.hornerSteps = const [],
  });

  final ShortcutKind kind;
  final String title;
  final String badge;
  final String whyFaster;
  final List<String> steps;
  final int? groupWidth;
  final List<BitGroupBlock> sourceGroups;
  final List<BitGroupBlock> targetGroups;
  final List<PowerWeightItem> powerWeights;
  final List<String> hornerSteps;
}

class BitCellDescriptor {
  const BitCellDescriptor({
    required this.indexFromLeft,
    required this.bit,
    required this.power,
    required this.indexLabel,
    required this.weightExpr,
    required this.weightDecimal,
    required this.isFractional,
    required this.isMsb,
    required this.isLsb,
  });

  final int indexFromLeft;
  final String bit;
  final int power;
  final String indexLabel;
  final String weightExpr;
  final String weightDecimal;
  final bool isFractional;
  final bool isMsb;
  final bool isLsb;
}

class BitRegisterModel {
  const BitRegisterModel({
    required this.unsignedBinary,
    required this.cells,
    required this.msb,
    required this.lsb,
    required this.hasFraction,
    required this.truncatedDisplay,
  });

  final String unsignedBinary;
  final List<BitCellDescriptor> cells;
  final BitCellDescriptor msb;
  final BitCellDescriptor lsb;
  final bool hasFraction;
  final bool truncatedDisplay;
}

class ConversionBundle {
  const ConversionBundle({
    required this.ok,
    this.error,
    this.invalidChar,
    this.invalidIndex,
    this.parsed,
    this.fromBase = RadixBase.dec,
    this.toBase = RadixBase.bin,
    this.maxFracDigits = 8,
    this.outputs = const {},
    this.register,
    this.proof,
    this.shortcut,
  });

  final bool ok;
  final String? error;
  final String? invalidChar;
  final int? invalidIndex;
  final ParsedRadix? parsed;
  final RadixBase fromBase;
  final RadixBase toBase;
  final int maxFracDigits;
  final Map<RadixBase, BaseOutput> outputs;
  final BitRegisterModel? register;
  final FormalProof? proof;
  final ShortcutDerivation? shortcut;
}

class CarryBitTrace {
  const CarryBitTrace({
    required this.power,
    required this.onesBit,
    required this.addBit,
    required this.carryIn,
    required this.resultBit,
    required this.carryOut,
  });

  final int power;
  final String onesBit;
  final String addBit;
  final String carryIn;
  final String resultBit;
  final String carryOut;
}

class FirstOneShortcut {
  const FirstOneShortcut({
    required this.firstOneIndexFromRight,
    required this.keptSuffix,
    required this.flippedPrefix,
    required this.explanation,
  });

  final int firstOneIndexFromRight;
  final String keptSuffix;
  final String flippedPrefix;
  final String explanation;
}

class ComplementResult {
  const ComplementResult({
    required this.ok,
    this.error,
    required this.width,
    required this.fracBits,
    required this.isFixedPoint,
    required this.isNegative,
    required this.isZero,
    required this.formattedDecimal,
    required this.twosMinDec,
    required this.twosMaxDec,
    required this.onesMinDec,
    required this.onesMaxDec,
    required this.onesValid,
    this.onesOverflowReason,
    required this.twosValid,
    this.twosOverflowReason,
    required this.magnitudeBits,
    required this.formattedMagnitudeBits,
    this.onesBits,
    this.formattedOnesBits,
    required this.hasNegativeZeroNote,
    this.twosBits,
    this.formattedTwosBits,
    this.twosHex,
    this.carryTrace = const [],
    this.shortcut,
    required this.lsbWeightDec,
  });

  final bool ok;
  final String? error;
  final int width;
  final int fracBits;
  final bool isFixedPoint;
  final bool isNegative;
  final bool isZero;
  final String formattedDecimal;
  final String twosMinDec;
  final String twosMaxDec;
  final String onesMinDec;
  final String onesMaxDec;
  final bool onesValid;
  final String? onesOverflowReason;
  final bool twosValid;
  final String? twosOverflowReason;
  final String magnitudeBits;
  final String formattedMagnitudeBits;
  final String? onesBits;
  final String? formattedOnesBits;
  final bool hasNegativeZeroNote;
  final String? twosBits;
  final String? formattedTwosBits;
  final String? twosHex;
  final List<CarryBitTrace> carryTrace;
  final FirstOneShortcut? shortcut;
  final String lsbWeightDec;
}

class RegisterDecodeResult {
  const RegisterDecodeResult({
    required this.ok,
    this.error,
    required this.cleanedBits,
    required this.formattedBits,
    required this.width,
    required this.fracBits,
    required this.msb,
    required this.lsb,
    required this.unsignedDec,
    required this.onesComplementDec,
    required this.isOnesNegativeZero,
    required this.twosComplementDec,
  });

  final bool ok;
  final String? error;
  final String cleanedBits;
  final String formattedBits;
  final int width;
  final int fracBits;
  final String msb;
  final String lsb;
  final String unsignedDec;
  final String onesComplementDec;
  final bool isOnesNegativeZero;
  final String twosComplementDec;
}
