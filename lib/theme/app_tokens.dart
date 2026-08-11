import 'package:flutter/material.dart';

/// Design tokens for the wellness journal.
///
/// Spacing follows a 4pt base scale; radii, elevation, motion, and the
/// semantic color palette all live here so the whole app speaks one visual
/// language. Colors are exposed through [AppColors] — a [ThemeExtension] — so
/// light and dark are two instances of the same contract, read anywhere via
/// `context.colors`.

// ── Spacing (4pt scale) ──────────────────────────────────────────────
const double space2 = 2;
const double space4 = 4;
const double space8 = 8;
const double space12 = 12;
const double space16 = 16;
const double space20 = 20;
const double space24 = 24;
const double space32 = 32;
const double space40 = 40;

// ── Radii ────────────────────────────────────────────────────────────
const double radiusSm = 10;
const double radiusMd = 16;
const double radiusLg = 22;
const double radiusXl = 28;
const double radiusPill = 999;

// ── Motion ───────────────────────────────────────────────────────────
const Duration motionFast = Duration(milliseconds: 160);
const Duration motionBase = Duration(milliseconds: 260);
const Duration motionSlow = Duration(milliseconds: 420);

/// Calm, confident easing — a soft settle, never bouncy.
const Curve motionEase = Curves.easeOutCubic;
const Curve motionEmphasized = Cubic(0.2, 0.0, 0.0, 1.0);

/// Minimum comfortable touch target. Below this, controls are hard to hit and
/// fail accessibility guidance (WCAG 2.5.5 / platform minimums ≈ 44–48pt).
const double kMinTapTarget = 48;

/// Motion that honours the OS "reduce motion" setting. When the user has asked
/// for less movement, animated durations collapse to zero so transitions cut
/// instantly instead of sliding — the layout is identical, only the motion is
/// removed. Read via `context.motion(motionBase)`.
extension MotionX on BuildContext {
  bool get reduceMotion => MediaQuery.maybeOf(this)?.disableAnimations ?? false;
  Duration motion(Duration d) => reduceMotion ? Duration.zero : d;
}

/// Semantic color palette. Two instances ([light]/[dark]) express the same
/// roles; widgets never hard-code a hex value. Per-kind accents are muted on
/// purpose — this is a calm space, not a dashboard of alarms.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.event,
    required this.sleep,
    required this.feeling,
    required this.energy,
    required this.medication,
    required this.note,
    required this.danger,
  });

  final Color bg;
  final Color surface;
  final Color surfaceHigh;
  final Color hairline;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color accent;
  final Color accentSoft;

  // Per-kind accents.
  final Color event;
  final Color sleep;
  final Color feeling;
  final Color energy;
  final Color medication;
  final Color note;

  final Color danger;

  static const AppColors light = AppColors(
    bg: Color(0xFFF6F7FA),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFFFFFFF),
    hairline: Color(0xFFE7E9EF),
    textPrimary: Color(0xFF171B22),
    textSecondary: Color(0xFF545C6B),
    // Darkened from 0xFF8A929F so small label text clears WCAG AA (4.5:1) on
    // both the surface *and* the slightly-tinted bg — the old value measured
    // 3.14:1 on white, and 0xFF6B7280 dipped to 4.43:1 on bg.
    textMuted: Color(0xFF616C7A),
    accent: Color(0xFF5566E6),
    accentSoft: Color(0x1A5566E6),
    event: Color(0xFFE06B57),
    sleep: Color(0xFF7C6CF0),
    feeling: Color(0xFF2FA98C),
    energy: Color(0xFFE0952F),
    medication: Color(0xFF3E8FD6),
    note: Color(0xFF6D7686),
    danger: Color(0xFFD0554A),
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF0E1116),
    surface: Color(0xFF161B23),
    surfaceHigh: Color(0xFF1E242F),
    hairline: Color(0xFF272E3A),
    textPrimary: Color(0xFFECEFF4),
    textSecondary: Color(0xFFA4AEBD),
    // Lightened from 0xFF6C7683 so small label text clears WCAG AA on the dark
    // background (the old value measured ~4.0:1).
    textMuted: Color(0xFF7E8899),
    accent: Color(0xFF8A97FF),
    accentSoft: Color(0x1F8A97FF),
    event: Color(0xFFF08573),
    sleep: Color(0xFF9E90FF),
    feeling: Color(0xFF54C7AC),
    energy: Color(0xFFF0B25E),
    medication: Color(0xFF6BB0EE),
    note: Color(0xFF98A2B2),
    danger: Color(0xFFE87468),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceHigh,
    Color? hairline,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? event,
    Color? sleep,
    Color? feeling,
    Color? energy,
    Color? medication,
    Color? note,
    Color? danger,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      hairline: hairline ?? this.hairline,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      event: event ?? this.event,
      sleep: sleep ?? this.sleep,
      feeling: feeling ?? this.feeling,
      energy: energy ?? this.energy,
      medication: medication ?? this.medication,
      note: note ?? this.note,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      event: Color.lerp(event, other.event, t)!,
      sleep: Color.lerp(sleep, other.sleep, t)!,
      feeling: Color.lerp(feeling, other.feeling, t)!,
      energy: Color.lerp(energy, other.energy, t)!,
      medication: Color.lerp(medication, other.medication, t)!,
      note: Color.lerp(note, other.note, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

/// Ergonomic access: `context.colors.accent`.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
