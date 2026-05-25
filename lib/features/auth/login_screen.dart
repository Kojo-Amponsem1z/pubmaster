import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_app/features/sales/sales_dashboard_screen.dart';

import '../../shared/widgets/input_field.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/loading_widget.dart';

import '../owner/owner_dashboard_screen.dart';
import '../manager/manager_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passwordCtrl = TextEditingController();

  bool _loading = false;
  String? _error;

  // --- PUB MASTER BRANDING COLORS ---
  static const Color kPubDark = Color(0xFF0F172A);
  static const Color kPubGold = Color(0xFFC5A059);
  static const Color kPubGlass = Color(0xFF1E293B);

  @override
  void dispose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPubDark,
      body: Stack(
        children: [
          // 1. Radial Background for depth
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topRight,
                  radius: 1.5,
                  colors: [Color(0xFF1E293B), kPubDark],
                ),
              ),
            ),
          ),

          _loading
              ? const Center(child: LoadingWidget())
              : SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // 2. BRAND LOGO
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: kPubGold.withOpacity(0.5),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: kPubGold.withOpacity(0.1),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons
                                  .sports_bar_rounded, // Master Pour LIKE WINE Icon
                              color: kPubGold,
                              size: 48,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // 3. MY PUB MASTER BRANDING
                          const Text(
                            'PUB MASTER',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'THE ART OF THE PERFECT POUR',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: kPubGold.withOpacity(0.9),
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 48),

                          // 4. CREDENTIAL SECTION
                          _buildInputLabel("ADMINISTRATOR EMAIL"),
                          InputField(controller: emailCtrl, label: 'Email'),
                          const SizedBox(height: 20),

                          _buildInputLabel("SECURITY ACCESS KEY"),
                          InputField(
                            controller: passwordCtrl,
                            label: 'Password',
                            obscureText: true,
                          ),

                          const SizedBox(height: 32),

                          // 5. ERROR DISPLAY
                          if (_error != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // 6. ACTION
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: PrimaryButton(
                              text: 'ENTER SUITE',
                              onPressed: _login,
                            ),
                          ),

                          const SizedBox(height: 48),
                          Text(
                            "EXECUTIVE MANAGEMENT PORTAL v1.0",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.1),
                              fontSize: 9,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String text) {
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: kPubGold,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  // --- SO AFTER IT DONE WITH LOGIC IT ROUTES YOU TO THE DASHBOARD LOGIC (Auth & Routing) ---
  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final supabase = Supabase.instance.client;

      final res = await supabase.auth.signInWithPassword(
        email: emailCtrl.text.trim(),
        password: passwordCtrl.text.trim(),
      );

      final session = res.session;
      final user = res.user;

      if (session == null || user == null) {
        throw 'Authentication failed';
      }

      final profile = await supabase
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();

      final role = profile['role'] as String?;

      if (role == null) {
        throw 'User role not found';
      }

      if (!mounted) return;

      switch (role) {
        case 'owner':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const OwnerDashboardScreen()),
          );
          break;
        case 'manager':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ManagerDashboardScreen()),
          );
          break;
        case 'sales':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const SalesDashboardScreen()),
          );
          break;
        default:
          throw 'Unknown role: $role';
      }
    } catch (e) {
      setState(() {
        _error = "Access Denied: ${e.toString()}";
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }
}
