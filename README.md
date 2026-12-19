# RadixLab Mobile (Flutter)

A cross-platform **Android & iOS** mobile application built with **Flutter** for step-by-step number system conversions, **MSB / LSB** bit inspection, **1's & 2's Complement** derivations, and fast exam shortcut techniques — supporting both **English** and native **Bangla** (with Bijoy 52 `SutonnyOMJ` typography).

> Companion web application: [radix-lab](https://github.com/arnob56/radix-lab) · Live at https://radix-lab-arnob56.netlify.app

---

## Core Features

- **All-Direction Base Conversion (`Binary ↔ Octal ↔ Decimal ↔ Hexadecimal`):**
  - Supports both **whole numbers** and **fractional numbers** (e.g., `25.625₁₀ ↔ 11001.101₂ ↔ 31.5₈ ↔ 19.A₁₆`).
  - Arbitrary-precision integer (`BigInt`) and exact rational (`num / den`) fractional math — zero IEEE-754 floating-point rounding drift.
  - Automatic detection of repeating/non-terminating fractions (e.g., `0.1₁₀ → 0.0(0011)₂`).
- **Interactive MSB & LSB Bit Diagram:**
  - Tap individual `0` / `1` bit cells to flip bits live and watch all four bases update immediately.
  - Clear visual badges and plain-language explanations for **MSB (Most Significant Bit)** and **LSB (Least Significant Bit)**, including positional power-of-two weights.
- **1's & 2's Complement Solver:**
  - Supports `4-bit`, `8-bit`, `16-bit`, and `32-bit` signed registers plus fixed-point fractional (`Qm.n`) mode (e.g., `-5.25` in `Q4.4`).
  - Handles the asymmetric `-2^(N-1)` boundary (such as `-128` in 8-bit) and `±0` in 1's complement.
  - Bidirectional: convert Signed Decimal → 1's & 2's Complement, or decode any Binary register pattern → Signed Decimal.
- **Step-by-Step Proofs & Fast Exam Shortcuts:**
  - **Standard Method:** Positional expansion, repeated integer division tables (read bottom-up), and repeated fractional multiplication tables (read top-down).
  - **Shortcut Techniques:** `4-2-1` octal triads, `8-4-2-1` hex nibbles, **Binary Bridge** (`Octal ↔ Hex` skipping Decimal), power-of-two weight sums, Horner's method, and the **Right-to-Left First-`1` Scan** for 2's complement.
- **Dual Language (English & বাংলা):**
  - Instant `English | বাংলা` toggle using authentic Bangladeshi ICT terminology (`পূর্ণাংশ`, `ভগ্নাংশ`, `স্থানীয় মান`, `ভাগফল`, `ভাগশেষ`, `১-এর ও ২-এর পরিপূরক`) rendered with **Bijoy 52 `SutonnyOMJ`**.

---

## Planned Flutter Architecture

```text
radix-mobile/
├── assets/
│   └── fonts/
│       └── SutonnyOMJ.ttf          # Bijoy 52 Unicode Bangla font
├── lib/
│   ├── engine/
│   │   ├── radix_engine.dart       # Exact BigInt + Rational base converter & proof tables
│   │   ├── shortcut_engine.dart    # 4-2-1, 8-4-2-1, Binary Bridge & power-weight shortcuts
│   │   └── complement_engine.dart  # 1's & 2's complement, fixed-point & first-1 scan
│   ├── i18n/
│   │   └── app_strings.dart        # English & native Bangladeshi ICT Bangla strings
│   ├── theme/
│   │   └── app_theme.dart          # Clean white Material 3 theme + Plus Jakarta Sans / IBM Plex Mono
│   ├── screens/
│   │   ├── converter_screen.dart   # Base converter, MSB/LSB strip, tabbed proof/shortcut
│   │   └── complement_screen.dart  # 1's & 2's complement calculator & bit-carry breakdown
│   └── main.dart
├── test/
│   ├── radix_engine_test.dart
│   └── complement_engine_test.dart
└── pubspec.yaml
```

---

## Getting Started (Once Scaffolded)

```bash
flutter pub get
flutter test
flutter run
```
