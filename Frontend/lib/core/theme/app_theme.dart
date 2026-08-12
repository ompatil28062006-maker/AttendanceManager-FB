import 'package:flutter/material.dart';

class AppColors {
  // Brand Primary & Light Blue Tones
  static const Color primaryNavy = Color(0xFF0284C7);      // Sky / Light Blue 600
  static const Color primaryNavyDark = Color(0xFF0369A1);  // Sky / Light Blue 700
  static const Color primaryNavyLight = Color(0xFF38BDF8); // Sky / Light Blue 400
  static const Color primaryBrand = Color(0xFF0EA5E9);     // Sky / Light Blue 500

  // Brand Accent & CTAs
  static const Color accentGreen = Color(0xFF059669);      // Emerald 600
  static const Color accentGreenLight = Color(0xFFD1FAE5); // Emerald 100
  static const Color accentIndigo = Color(0xFF0284C7);     // Light Blue Accent
  static const Color accentGold = Color(0xFFF59E0B);       // Warm Amber Accent
  static const Color accentGoldLight = Color(0xFFFDE68A);  // Light Amber Accent

  // Background & Surfaces
  static const Color backgroundLight = Color(0xFFF8FAFC);  // Slate 50
  static const Color backgroundSecondary = Color(0xFFF1F5F9); // Slate 100
  static const Color cardSurface = Colors.white;
  static const Color borderLight = Color(0xFFE2E8F0);      // Slate 200

  // Text Hierarchy
  static const Color textPrimary = Color(0xFF0F172A);    // Slate 900
  static const Color textSecondary = Color(0xFF475569);  // Slate 600
  static const Color textMuted = Color(0xFF94A3B8);      // Slate 400

  // Sensitive 3-Tier Attendance Colors
  static const Color attendanceCritical = Color(0xFFE11D48);      // Rose 600 (<50%)
  static const Color attendanceCriticalBg = Color(0xFFFFF1F2);    // Rose 50
  static const Color attendanceWarning = Color(0xFFD97706);       // Amber 600 (50-65%)
  static const Color attendanceWarningBg = Color(0xFFFEF3C7);     // Amber 100
  static const Color attendanceModerate = Color(0xFFCA8A04);      // Yellow 600 (65-75%)
  static const Color attendanceModerateBg = Color(0xFFFEF9C3);    // Yellow 100

  // Action Status Colors
  static const Color statusSuccess = Color(0xFF059669);    // Emerald 600
  static const Color statusWarning = Color(0xFFD97706);    // Amber 600
  static const Color statusDanger = Color(0xFFE11D48);     // Rose 600
  static const Color statusDone = Color(0xFF059669);       // Muted Calm Emerald
  static const Color statusDoneBg = Color(0xFFECFDF5);     // Emerald 50
  static const Color statusPending = Color(0xFF64748B);    // Slate 500
  static const Color statusPendingBg = Color(0xFFF1F5F9);  // Slate 100
}

class AppStyles {
  static const String fontFamily = 'Roboto';

  // Text Styles
  static const TextStyle screenHeadline = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.4,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle statNumber = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  static const TextStyle statLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodyText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle captionText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  // Soft Consistent Card Shadow
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.02),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.08),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppStyles.fontFamily,
      primaryColor: AppColors.primaryNavy,
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryNavy,
        primary: AppColors.primaryNavy,
        secondary: AppColors.accentGreen,
        surface: AppColors.cardSurface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppStyles.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryNavy, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryNavy,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.primaryNavy, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // Attendance 3-tier helper methods
  static Color getAttendancePercentColor(double percent) {
    if (percent < 50) return AppColors.attendanceCritical;
    if (percent < 65) return AppColors.attendanceWarning;
    return AppColors.attendanceModerate;
  }

  static Color getAttendancePercentBg(double percent) {
    if (percent < 50) return AppColors.attendanceCriticalBg;
    if (percent < 65) return AppColors.attendanceWarningBg;
    return AppColors.attendanceModerateBg;
  }
}

/// Converts technical exceptions and raw server errors into simple, user-friendly text.
String getCleanErrorMessage(dynamic error, {String defaultMessage = 'Something went wrong. Please try again.'}) {
  if (error == null) return defaultMessage;
  final str = error.toString().toLowerCase();

  if (str.contains('network') ||
      str.contains('socket') ||
      str.contains('failed host lookup') ||
      str.contains('connection refused') ||
      str.contains('clientexception') ||
      str.contains('timeout')) {
    return 'Internet connection error. Please check your network and try again.';
  }

  if (str.contains('email not confirmed')) {
    return 'Your email address has not been confirmed yet. Please check your inbox for the confirmation link.';
  }
  if (str.contains('invalid login credentials') || str.contains('invalid_credentials')) {
    return 'Incorrect email or password. Please verify your login credentials.';
  }
  if (str.contains('user already registered') || str.contains('email_exists')) {
    return 'An account with this email address already exists. Please sign in instead.';
  }
  if (str.contains('session expired') || str.contains('jwt') || str.contains('401')) {
    return 'Your session has expired. Please sign in again.';
  }
  if (str.contains('prn_classroom_conflict')) {
    return 'Some students in this file are already assigned to another classroom.';
  }
  if (str.contains('storage') || str.contains('file') || str.contains('excel') || str.contains('pdf')) {
    return 'Unable to process the file. Please make sure you selected a valid Excel (.xlsx) or PDF file.';
  }

  String cleaned = error.toString()
      .replaceAll(RegExp(r'^(Exception|PostgrestException|StorageException|AuthException):\s*'), '')
      .trim();

  if (cleaned.length > 100 || cleaned.contains('{') || cleaned.contains('code:') || cleaned.contains('PostgrestException')) {
    return defaultMessage;
  }

  return cleaned.isNotEmpty ? cleaned : defaultMessage;
}
