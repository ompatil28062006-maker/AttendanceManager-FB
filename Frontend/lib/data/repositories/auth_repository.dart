import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';

class AuthRepository {
  final SupabaseService _supabaseService;

  AuthRepository(this._supabaseService);

  bool get isAuthenticated => _supabaseService.isAuthenticated;
  User? get currentUser => _supabaseService.currentUser;

  Future<AuthResponse> login({required String email, required String password}) async {
    return await _supabaseService.signIn(email: email, password: password);
  }

  Future<AuthResponse> signUp({required String email, required String password}) async {
    return await _supabaseService.signUp(email: email, password: password);
  }

  Future<void> resendConfirmationEmail(String email) async {
    await _supabaseService.resendConfirmationEmail(email);
  }

  Future<void> logout() async {
    await _supabaseService.signOut();
  }
}
