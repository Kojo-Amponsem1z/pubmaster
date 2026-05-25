import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/auth/login_screen.dart';
import 'features/owner/owner_dashboard_screen.dart';
import 'features/manager/manager_dashboard_screen.dart';
import 'features/sales/sales_dashboard_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PUB MASTER', // Updated name
      debugShowCheckedModeBanner: false,

      // --- 🎨 THEME FIX STARTS HERE ---
      themeMode: ThemeMode.dark, // Forces Dark Mode
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A), // Deep Navy
        primaryColor: const Color(0xFFC5A059), // PAB Gold
        // This ensures all InputFields across the app have white text
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(color: Color(0xFFC5A059)),
          filled: true,
          fillColor: const Color(0xFF1E293B),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),

      // --- 🎨 THEME FIX ENDS HERE ---
      home: const SessionGate(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/sales': (_) => const SalesDashboardScreen(),
        '/owner': (_) => const OwnerDashboardScreen(),
        '/manager': (_) => const ManagerDashboardScreen(),
      },
    );
  }
}

/// 🔐 DEV MODE SESSION GATE
/// - Clears any persisted Supabase session on app start
/// - Forces login screen every time the app restarts
class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _clearSession();
  }

  Future<void> _clearSession() async {
    final supabase = Supabase.instance.client;

    // 🔥 THIS REMOVES STORED SESSION COMPLETELY
    await supabase.auth.signOut();

    setState(() {
      _ready = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // 🚪 Always go to login after restart
    return const LoginScreen();
  }
}
