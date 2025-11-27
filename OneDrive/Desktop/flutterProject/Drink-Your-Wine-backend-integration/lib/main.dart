import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import 'config/routes.dart';
import 'config/theme.dart';
import 'providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to landscape orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await Supabase.initialize(
    url: 'https://uszmcrevlvomfzjkozpc.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVzem1jcmV2bHZvbWZ6amtvenBjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI5MTI5ODMsImV4cCI6MjA3ODQ4ODk4M30.2ys4kXc2g9oOdhWKqdCRw98TT66nPCOUhhJEHud5JRM',
  );

  runApp(ChangeNotifierProvider(
      create: (context) => AuthProvider(), child: const DrinkYourWinePOS()));
}

class DrinkYourWinePOS extends StatelessWidget {
  const DrinkYourWinePOS({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drink Your Wine POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      initialRoute: Routes.splash,
      onGenerateRoute: Routes.generateRoute,
    );
  }
}
