// lib/screens/auth/auth_gate.dart
import 'package:drink_your_wine_pos/screens/dashboard/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'login_screen.dart';
// import '../../test_backend.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      // This stream listens for login/logout/restore events
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // 1. Loading State (Checking storage...)
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 2. Get the session
        final session = snapshot.data?.session;

        if (session != null) {
          // --- SESSION RESTORED! ---

          // We need to ensure the AuthProvider has the profile data.
          // We use addPostFrameCallback to safely call the provider
          // after the widget tree is built.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            // Only load if we haven't already (to avoid loops)
            if (authProvider.userProfile == null) {
              authProvider.loadUserProfile();
            }
          });

          // Navigate to your main app
          // Currently using BackendTestScreen as requested
          return const DashboardScreen();
        } else {
          // --- NO SESSION ---
          return const LoginScreen();
        }
      },
    );
  }
}
