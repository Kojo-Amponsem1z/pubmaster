import 'package:flutter/material.dart';
import 'package:mobile_app/features/sales/sales_dashboard_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import 'create_sales_screen.dart';
import 'manage_tables_screen.dart';
import 'inventory_screen.dart';
import 'add_product_screen.dart';
import 'stock_history_screen.dart'; // to do my Audit

class ManagerDashboardScreen extends StatelessWidget {
  const ManagerDashboardScreen({super.key});

  // Professional Color Palette
  static const Color kPrimarySlate = Color(0xFF1E293B);
  static const Color kAccentIndigo = Color(0xFF6366F1);
  static const Color kSuccessEmerald = Color(0xFF10B981);
  static const Color kBackground = Color(0xFFF8FAFC);

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();

    return Scaffold(
      backgroundColor: kBackground,
      appBar: _buildAppBar(context, authController),

      // new products yes
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddProductModal(context),
        backgroundColor: kPrimarySlate,
        icon: const Icon(Icons.add_box_rounded, color: Colors.white),
        label: const Text(
          "New Product",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),

      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// 👔 WELCOME HEADER
            _buildHeader(),
            const SizedBox(height: 20),

            /// 📍 PUB INFO CARD (Hero Section with Live Revenue)
            FutureBuilder<Map<String, dynamic>>(
              future: _getDashboardData(),
              builder: (context, snapshot) {
                final data = snapshot.data;
                return _buildPubHeroCard(
                  pubName: data?['pub_name'] ?? "...",
                  todaySales: data?['today_sales'] ?? 0.0,
                );
              },
            ),

            const SizedBox(height: 32),

            /// 🛠 QUICK ACTIONS GRID
            const _SectionTitle(title: 'Operations & Management'),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                _ActionCard(
                  icon: Icons.inventory_2_outlined,
                  label: "Inventory",
                  color: Colors.orange,
                  onTap: () => _navigate(context, const InventoryScreen()),
                ),
                _ActionCard(
                  icon: Icons.table_bar_outlined,
                  label: "Manage Tables",
                  color: Colors.blue,
                  onTap: () => _navigate(context, const ManageTablesScreen()),
                ),
                _ActionCard(
                  icon: Icons.point_of_sale_rounded,
                  label: "Sales Floor",
                  color: kSuccessEmerald,
                  onTap: () => _navigate(context, const SalesDashboardScreen()),
                ),
                _ActionCard(
                  icon: Icons.person_add_alt_1_outlined,
                  label: "Add Staff",
                  color: kAccentIndigo,
                  onTap: () => _navigate(context, const CreateSalesScreen()),
                ),
                _ActionCard(
                  icon: Icons.history_rounded,
                  label: "Stock History",
                  color: Colors.purple,
                  onTap: () => _navigate(context, const StockHistoryScreen()),
                ),
              ],
            ),

            const SizedBox(height: 32),

            /// 📈 PERFORMANCE STATS
            const _SectionTitle(title: 'Live Insights'),
            const SizedBox(height: 16),
            _buildStatRow("Active Tables", "Live", Icons.chair_outlined),
            const SizedBox(height: 12),
            _buildStatRow(
              "Inventory Health",
              "Good",
              Icons.check_circle_outline,
            ),
          ],
        ),
      ),
    );
  }

  /* ────────────────────────────────────────────────────────── 
       Widgets
  ────────────────────────────────────────────────────────── */

  PreferredSizeWidget _buildAppBar(BuildContext context, AuthController auth) {
    return AppBar(
      title: const Text(
        'Dashboard',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      backgroundColor: kBackground,
      foregroundColor: kPrimarySlate,
      elevation: 0,
      actions: [
        IconButton(
          icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
          onPressed: () => _handleLogout(context, auth),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome back,',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          'Operations Manager 👔',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: kPrimarySlate,
            letterSpacing: -1,
          ),
        ),
      ],
    );
  }

  Widget _buildPubHeroCard({
    required String pubName,
    required double todaySales,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kPrimarySlate, Color(0xFF334155)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: kPrimarySlate.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                pubName.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const Icon(Icons.sensors, color: kSuccessEmerald, size: 18),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            "Today's Revenue",
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          Text(
            "GH¢ ${NumberFormat('#,###.00').format(todaySales)}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.trending_up, color: kSuccessEmerald, size: 16),
                SizedBox(width: 6),
                Text(
                  "Real-time Tracking",
                  style: TextStyle(
                    color: kSuccessEmerald,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Row(
        children: [
          Icon(icon, color: kPrimarySlate.withOpacity(0.4)),
          const SizedBox(width: 16),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: kPrimarySlate,
            ),
          ),
        ],
      ),
    );
  }

  /* ────────────────────────────────────────────────────────── 
      Pubs LOGIC & DATA FETCHING TO MAKE IT EFFECTIVE
  ────────────────────────────────────────────────────────── */

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _handleLogout(BuildContext context, AuthController auth) async {
    await auth.logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<Map<String, dynamic>> _getDashboardData() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return {'pub_name': 'Unknown', 'today_sales': 0.0};

    final profile = await supabase
        .from('profiles')
        .select('pub_id')
        .eq('id', user.id)
        .single();
    final pubId = profile['pub_id'];

    final pub = await supabase
        .from('pubs')
        .select('name')
        .eq('id', pubId)
        .single();

    final String today = DateTime.now().toIso8601String().substring(0, 10);
    final salesRes = await supabase
        .from('orders')
        .select('total_amount')
        .eq('pub_id', pubId)
        .gte('created_at', today);

    double total = 0;
    for (var row in (salesRes as List)) {
      total += (row['total_amount'] ?? 0).toDouble();
    }

    return {'pub_name': pub['name'], 'today_sales': total};
  }

  void _showAddProductModal(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddProductScreen()),
    );
  }
}

/* ────────────────────────────────────────────────────────── 
    SUB-WIDGETS
────────────────────────────────────────────────────────── */

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: Color(0xFF475569),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
