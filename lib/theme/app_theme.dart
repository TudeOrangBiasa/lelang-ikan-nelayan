import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.latar,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.biruUtama,
        brightness: Brightness.light,
        primary: AppColors.biruUtama,
        onPrimary: AppColors.teksDiAtasBiru,
        surface: AppColors.kartu,
        onSurface: AppColors.teksIsi,
        error: AppColors.merahTeks,
      ),
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      focusColor: AppColors.fokus.withValues(alpha: 0.22),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.teksIsi,
        displayColor: AppColors.teksUtama,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.pemisah,
        thickness: 1,
        space: 1,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.kartu,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusKartu),
        ),
        headerForegroundColor: AppColors.teksUtama,
        headerBackgroundColor: AppColors.kartu,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.teksDiAtasBiru;
          if (states.contains(WidgetState.disabled)) return AppColors.teksTersier;
          return AppColors.teksIsi;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.biruUtama;
          return Colors.transparent;
        }),
        todayBorder: const BorderSide(color: AppColors.biruUtama, width: 1.2),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.teksDiAtasBiru;
          return AppColors.teksIsi;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.biruUtama;
          return Colors.transparent;
        }),
      ),
    );
  }

  static const SystemUiOverlayStyle systemOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.kartu,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
  );
}
