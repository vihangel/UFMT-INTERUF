import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppStyles {
  static const String fontFamily = 'HostGrotesk';

  static TextTheme get textTheme => const TextTheme(
    displayLarge: TextStyle(fontFamily: fontFamily),
    displayMedium: TextStyle(fontFamily: fontFamily),
    displaySmall: TextStyle(fontFamily: fontFamily),
    headlineLarge: TextStyle(fontFamily: fontFamily),
    headlineMedium: TextStyle(fontFamily: fontFamily),
    headlineSmall: TextStyle(fontFamily: fontFamily),
    titleLarge: TextStyle(fontFamily: fontFamily),
    titleMedium: TextStyle(fontFamily: fontFamily),
    titleSmall: TextStyle(fontFamily: fontFamily),
    bodyLarge: TextStyle(fontFamily: fontFamily),
    bodyMedium: TextStyle(fontFamily: fontFamily),
    bodySmall: TextStyle(fontFamily: fontFamily),
    labelLarge: TextStyle(fontFamily: fontFamily),
    labelMedium: TextStyle(fontFamily: fontFamily),
    labelSmall: TextStyle(fontFamily: fontFamily),
  );

  static TextStyle get title => textTheme.headlineLarge!.copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static TextStyle get title2 => textTheme.headlineMedium!.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static TextStyle get body => textTheme.bodyMedium!.copyWith(
    fontSize: 16,
    color: AppColors.primaryText,
  );

  static TextStyle get labelButtonSmall => textTheme.bodyMedium!.copyWith(
    fontSize: 16,
    color: AppColors.primaryText,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get button => textTheme.labelLarge!.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static TextStyle get buttonText => textTheme.labelLarge!.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    decoration: TextDecoration.underline,
    color: AppColors.primary,
  );

  static TextStyle get link => textTheme.bodyMedium!.copyWith(
    fontSize: 14,
    color: AppColors.primary,
    decoration: TextDecoration.underline,
  );

  static TextStyle get buttonPrimary => textTheme.labelLarge!.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );
}
