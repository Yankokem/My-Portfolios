// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart'; // Adjust path if needed

class AuthProvider extends ChangeNotifier {
  // Get our SupabaseService instance
  final SupabaseService _supabaseService = SupabaseService.instance;

  // Internal storage for the user's profile
  Map<String, dynamic>? _userProfile;

  // Public getter for the profile
  Map<String, dynamic>? get userProfile => _userProfile;

  bool get isAdmin {
    if (_userProfile == null) {
      return false;
    }
    return _userProfile?['role'] == 'admin';
  }

  Future<void> loadUserProfile() async {
    try {
      _userProfile = await _supabaseService.getMyProfile();

      print('AUTH_PROVIDER: Profile loaded. Role is: ${_userProfile?['role']}');

      notifyListeners();
    } catch (e) {
      print('Error loading user profile in AuthProvider: $e');
    }
  }

  void clearOnLogout() {
    _userProfile = null;
    notifyListeners();
  }

  // --- Auth State Change Listener ---
  // We can also make this provider listen to auth changes automatically.

  // This is a more advanced (but better) way to do it.
  // For now, we will call loadUserProfile() manually from the login screen.
}
