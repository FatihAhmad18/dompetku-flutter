import 'package:flutter/material.dart';

/// Palet warna resmi DompetKu (Deep Navy, Emerald Mint, Slate Canvas).
class AppColors {
  AppColors._();

  static const Color navyPrimary = Color(0xFF0B1B3D);
  static const Color navyHero = Color(0xFF0A1C3C);
  static const Color navyVariant = Color(0xFF1E293B);
  static const Color emeraldSecondary = Color(0xFF00A86B);
  static const Color emeraldMint = Color(0xFF10B981);
  static const Color emeraldLight = Color(0xFFE6F7F0);
  static const Color emeraldDark = Color(0xFF059669);

  static const Color incomeGreen = Color(0xFF10B981);
  static const Color expenseRed = Color(0xFFEF4444);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color infoBlue = Color(0xFF3B82F6);

  // Category pastel tints
  static const Color categoryFoodBg = Color(0xFFFEF3C7);
  static const Color categoryFoodIcon = Color(0xFFD97706);
  static const Color categoryHousingBg = Color(0xFFEDE9FE);
  static const Color categoryHousingIcon = Color(0xFF7C3AED);
  static const Color categoryTransportBg = Color(0xFFDBEAFE);
  static const Color categoryTransportIcon = Color(0xFF2563EB);
  static const Color categorySavingsBg = Color(0xFFE6F7F0);
  static const Color categorySavingsIcon = Color(0xFF10B981);
  static const Color categoryOtherBg = Color(0xFFF1F5F9);
  static const Color categoryOtherIcon = Color(0xFF64748B);

  // Light theme neutrals
  static const Color backgroundLight = Color(0xFFF4F7FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFF1F5F9);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textPrimaryLight = Color(0xFF0B1B3D);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Dark theme neutrals
  static const Color backgroundDark = Color(0xFF0A1120);
  static const Color surfaceDark = Color(0xFF131F37);
  static const Color surfaceVariantDark = Color(0xFF1C2C4E);
  static const Color borderDark = Color(0xFF1E2E4A);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
}

/// Token warna semantik finansial yang disuntikkan ke [ThemeData.extensions].
@immutable
class DompetKuColors extends ThemeExtension<DompetKuColors> {
  const DompetKuColors({
    required this.income,
    required this.expense,
    required this.warning,
    required this.border,
    required this.surfaceMuted,
    required this.heroNavy,
    required this.emeraldMint,
    required this.emeraldLight,
  });

  final Color income;
  final Color expense;
  final Color warning;
  final Color border;
  final Color surfaceMuted;
  final Color heroNavy;
  final Color emeraldMint;
  final Color emeraldLight;

  static const DompetKuColors light = DompetKuColors(
    income: AppColors.incomeGreen,
    expense: AppColors.expenseRed,
    warning: AppColors.warningOrange,
    border: AppColors.borderLight,
    surfaceMuted: AppColors.surfaceVariantLight,
    heroNavy: AppColors.navyHero,
    emeraldMint: AppColors.emeraldMint,
    emeraldLight: AppColors.emeraldLight,
  );

  static const DompetKuColors dark = DompetKuColors(
    income: AppColors.incomeGreen,
    expense: AppColors.expenseRed,
    warning: AppColors.warningOrange,
    border: AppColors.borderDark,
    surfaceMuted: AppColors.surfaceVariantDark,
    heroNavy: AppColors.navyHero,
    emeraldMint: AppColors.emeraldMint,
    emeraldLight: Color(0xFF0F2D24),
  );

  @override
  DompetKuColors copyWith({
    Color? income,
    Color? expense,
    Color? warning,
    Color? border,
    Color? surfaceMuted,
    Color? heroNavy,
    Color? emeraldMint,
    Color? emeraldLight,
  }) {
    return DompetKuColors(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      warning: warning ?? this.warning,
      border: border ?? this.border,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      heroNavy: heroNavy ?? this.heroNavy,
      emeraldMint: emeraldMint ?? this.emeraldMint,
      emeraldLight: emeraldLight ?? this.emeraldLight,
    );
  }

  @override
  DompetKuColors lerp(ThemeExtension<DompetKuColors>? other, double t) {
    if (other is! DompetKuColors) return this;
    return DompetKuColors(
      income: Color.lerp(income, other.income, t) ?? income,
      expense: Color.lerp(expense, other.expense, t) ?? expense,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      border: Color.lerp(border, other.border, t) ?? border,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t) ?? surfaceMuted,
      heroNavy: Color.lerp(heroNavy, other.heroNavy, t) ?? heroNavy,
      emeraldMint: Color.lerp(emeraldMint, other.emeraldMint, t) ?? emeraldMint,
      emeraldLight: Color.lerp(emeraldLight, other.emeraldLight, t) ?? emeraldLight,
    );
  }
}

extension DompetKuThemeContext on BuildContext {
  DompetKuColors get dompetKuColors =>
      Theme.of(this).extension<DompetKuColors>() ?? DompetKuColors.light;
}
