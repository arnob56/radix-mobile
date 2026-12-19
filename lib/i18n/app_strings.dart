import '../engine/types.dart';

enum AppLang { en, bn }

class AppStrings {
  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  static String toBnDigits(Object value) {
    return value.toString().replaceAllMapped(
          RegExp(r'\d'),
          (m) => _bnDigits[int.parse(m.group(0)!)],
        );
  }

  static String baseLabel(RadixBase base, AppLang lang) {
    if (lang == AppLang.bn) {
      return '${base.bnName} (ভিত্তি ${toBnDigits(base.radix)})';
    }
    return '${base.enName} (Base ${base.radix})';
  }

  static String baseShortName(RadixBase base, AppLang lang) =>
      lang == AppLang.bn ? base.bnName : base.enName;

  static String formatDivisionRoleBn(String? role) {
    if (role == 'LSB (first remainder)') return 'LSB (প্রথম ভাগশেষ)';
    if (role == 'MSB (last remainder)') return 'MSB (শেষ ভাগশেষ)';
    return '';
  }

  static ({String title, String badge, String whyFaster, List<String> steps})
      shortcutCopyBn(ConversionBundle bundle) {
    final fromBase = bundle.fromBase;
    final toBase = bundle.toBase;
    final parsed = bundle.parsed!;
    final shortcut = bundle.shortcut!;
    final fromName = fromBase.bnName;
    final toName = toBase.bnName;

    switch (shortcut.kind) {
      case ShortcutKind.identity:
        return (
          title: '${baseLabel(fromBase, AppLang.bn)}-এর প্রমিত রূপ',
          badge: 'সরাসরি স্থানীয় মান যাচাই',
          whyFaster: 'উৎস ও গন্তব্য ভিত্তি একই হওয়ায় কেবল বামের ও ডানের অতিরিক্ত শূন্য বাদ দিলেই চলবে।',
          steps: [
            'পূর্ণাংশের বাম পাশের অতিরিক্ত শূন্য বাদ দেওয়া হয়েছে (${bundle.outputs[toBase]!.intStr})।',
            parsed.hasRadixPoint
                ? 'ভগ্নাংশের ডান পাশের অতিরিক্ত শূন্য বাদ দেওয়া হয়েছে।'
                : 'সংখ্যাটিতে কোনো ভগ্নাংশ নেই।',
          ],
        );
      case ShortcutKind.bitGrouping:
        final partner = fromBase == RadixBase.bin ? toBase : fromBase;
        final width = partner == RadixBase.oct ? 3 : 4;
        final wBn = toBnDigits(width);
        final pBn = toBnDigits(partner.radix);
        final code = width == 3 ? '4-2-1' : '8-4-2-1';
        if (fromBase == RadixBase.bin) {
          return (
            title: '$wBn-বিট ($code) গ্রুপিং কৌশল',
            badge: '$pBn = ২^$wBn -> প্রতি $wBn বিটে ১টি অঙ্ক',
            whyFaster:
                '$toName পদ্ধতির ভিত্তি $pBn (= ২^$wBn) হওয়ায় মাঝখানে দশমিকে না নিয়েই সরাসরি উত্তর বের করা যায়।',
            steps: [
              'বিন্দু থেকে বাম দিকে পূর্ণাংশের বিটগুলোকে $wBnটি করে গ্রুপে ভাগ করুন (কম থাকলে বামে 0 বসান)।',
              if (parsed.fracDigits.isNotEmpty)
                'বিন্দু থেকে ডান দিকে ভগ্নাংশের বিটগুলোকেও $wBnটি করে গ্রুপে ভাগ করুন (কম থাকলে ডানে 0 বসান)।',
              'প্রতিটি গ্রুপে $code মান যোগ করলেই সরাসরি $toName অঙ্ক পাওয়া যাবে।',
            ],
          );
        }
        return (
          title: '$wBn-বিট ($code) ভাঙার কৌশল',
          badge: '১টি $fromName অঙ্ক = $wBnটি বাইনারি বিট',
          whyFaster:
              '$fromName পদ্ধতির ভিত্তি $pBn (= ২^$wBn) হওয়ায় প্রতিটি অঙ্ককে আলাদাভাবে $wBn বিটে ভেঙে লেখা যায়।',
          steps: [
            'প্রতিটি $fromName অঙ্ককে $code নিয়মে $wBn-বিট বাইনারিতে ভেঙে লিখুন।',
            'বিন্দুটি একই জায়গায় রেখে প্রান্তের অপ্রয়োজনীয় শূন্য বাদ দিন।',
          ],
        );
      case ShortcutKind.binaryBridge:
        final srcW = fromBase == RadixBase.oct ? 3 : 4;
        final dstW = toBase == RadixBase.oct ? 3 : 4;
        final srcCode = srcW == 3 ? '4-2-1' : '8-4-2-1';
        final dstCode = dstW == 3 ? '4-2-1' : '8-4-2-1';
        return (
          title: 'বাইনারির মাধ্যমে সরাসরি রূপান্তর কৌশল',
          badge: '${toBnDigits(srcW)}-বিট -> বাইনারি -> ${toBnDigits(dstW)}-বিট',
          whyFaster:
              '$fromName থেকে $toName-এ যেতে দশমিকে না নিয়ে বাইনারিকে সেতু হিসেবে ব্যবহার করলে কয়েক সেকেন্ডেই উত্তর পাওয়া যায়।',
          steps: [
            '১ম ধাপ: প্রতিটি $fromName অঙ্ককে $srcCode নিয়মে ${toBnDigits(srcW)}-বিট বাইনারিতে ভেঙে লিখুন।',
            '২য় ধাপ: বিন্দুর অবস্থান ঠিক রেখে পূর্ণাংশে ডান থেকে বামে ও ভগ্নাংশে বাম থেকে ডানে ${toBnDigits(dstW)}টি করে বিটের গ্রুপ করুন।',
            '৩য় ধাপ: প্রতিটি নতুন গ্রুপকে $dstCode নিয়মে যোগ করে $toName অঙ্ক বসান।',
          ],
        );
      case ShortcutKind.powerWeights:
        return (
          title: fromBase == RadixBase.dec
              ? '২-এর ঘাতের স্থানীয় মান মিলিয়ে বের করার কৌশল'
              : 'শুধু সক্রিয় (1) বিটের স্থানীয় মান যোগ করার কৌশল',
          badge: '128 · 64 · 32 · 16 · 8 · 4 · 2 · 1 · .5 · .25',
          whyFaster: fromBase == RadixBase.dec
              ? 'পুরো ভাগ-ছক না এঁকে ২-এর ঘাতের মান মিলিয়ে মুহূর্তেই বাইনারি লেখা যায়।'
              : 'যেসব বিটের মান 1, শুধু তাদের স্থানীয় মান যোগ করলেই সরাসরি দশমিক মান পাওয়া যায়।',
          steps: [
            '২-এর ঘাতের মানগুলো (... 16, 8, 4, 2, 1 . 0.5, 0.25, 0.125) প্রতিটি ঘরের সাথে মেলান।',
            'যেসব ঘরে 1 আছে শুধু সেই মানগুলো যোগ করুন; 0 ঘরগুলো বাদ দিন।',
          ],
        );
      case ShortcutKind.hornerNested:
        final nonDec = fromBase == RadixBase.dec ? toBase : fromBase;
        final w = nonDec == RadixBase.hex ? 4 : 3;
        return (
          title: fromBase != RadixBase.dec
              ? 'ক্রমিক গুণ-যোগ (Horner) ও বাইনারি খণ্ড কৌশল'
              : 'বাইনারির মাধ্যমে দ্রুত ${nonDec.bnName} নির্ণয়',
          badge: '${toBnDigits(nonDec.radix)} ভিত্তিক দ্রুত কৌশল',
          whyFaster: fromBase != RadixBase.dec
              ? 'বড় ঘাত মুখস্থ না রেখে বাম থেকে প্রতি ধাপে ${toBnDigits(fromBase.radix)} দিয়ে গুণ করে পরের অঙ্ক যোগ করুন।'
              : 'আগে ২-এর ঘাতে বাইনারি বের করে ${toBnDigits(w)}-বিট গ্রুপে সাজানো অনেক সহজ।',
          steps: fromBase != RadixBase.dec
              ? [
                  'সর্ববামের অঙ্ক (${parsed.intDigits[0]}) দিয়ে শুরু করুন।',
                  'প্রতি ধাপে ${fromBase.radix} দিয়ে গুণ করে পরের অঙ্কটি যোগ করুন।',
                ]
              : [
                  '২-এর ঘাতের ধারা মিলিয়ে দশমিক থেকে বাইনারি লিখে নিন।',
                  'বিন্দুর বামে ও ডানে ${toBnDigits(w)}টি করে বিটের গ্রুপ তৈরি করুন।',
                ],
        );
    }
  }
}
