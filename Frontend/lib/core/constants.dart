export 'theme/app_theme.dart';

class AppConstants {
  // Supabase Credentials
  static const String supabaseUrl = 'https://nparlizyvdqataubaouo.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_M9yOZTKV8pBZHfCi5_p9yQ_-LSU0yIz';
  static const String storageBucket = 'app-data';

  // Backend API URL
  static const String backendUrl = 'https://attendancemanager-ydav.vercel.app';
  static const String parseDetailsEndpoint = '$backendUrl/api/parse-details';
  static const String parseAttendanceEndpoint = '$backendUrl/api/parse-attendance';

  // Default Threshold
  static const double defaultThreshold = 75.0;
}
