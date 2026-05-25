import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import 'create_manager_screen.dart';
import 'package:mobile_app/features/manager/procurement_history_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  final AuthController _authController = AuthController();
  final supabase = Supabase.instance.client;
  bool _isLoading = true;

  // Data State
  double _todayRevenue = 0.0;
  double _monthlyProfit = 0.0;
  int _activeOrders = 0;
  int _staffCount = 0;

  // Capital Tracking State
  double _totalSpentCapital = 0.0;
  double _initialBudget = 20000.0;

  // Theme Colors
  static const Color kOwnerDeepSlate = Color(0xFF0F172A);
  static const Color kSuccessEmerald = Color(0xFF10B981);
  static const Color kAccentGold = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    _loadExecutiveData();
  }

  /// 🧠 EXECUTIVE DATA LOGIC - INTEGRATED WITH DYNAMIC BUDGET & PROCUREMENT
  Future<void> _loadExecutiveData() async {
    setState(() => _isLoading = true);
    try {
      final now = DateTime.now();
      final todayStart = DateTime(
        now.year,
        now.month,
        now.day,
      ).toIso8601String();
      final monthStart = DateTime(now.year, now.month, 1).toIso8601String();

      // 1. Fetch Dynamic Budget from 'business_settings' table
      final settingsRes = await supabase
          .from('business_settings')
          .select('value')
          .eq('key', 'seed_capital')
          .maybeSingle();

      if (settingsRes != null) {
        _initialBudget = (settingsRes['value'] ?? 20000.0).toDouble();
      }

      // 2. Today's Revenue
      final salesData = await supabase
          .from('orders')
          .select('total_amount')
          .gte('created_at', todayStart);

      double todaySum = 0;
      for (var item in (salesData as List)) {
        todaySum += (item['total_amount'] ?? 0).toDouble();
      }

      // 3. Active Orders Count
      final activeOrdersRes = await supabase
          .from('orders')
          .select()
          .eq('status', 'pending')
          .count(CountOption.exact);

      // 4. Monthly Profit calculation
      final monthlyItems = await supabase
          .from('order_items')
          .select(
            'quantity, products(cost_price, selling_price), orders!inner(created_at)',
          )
          .gte('orders.created_at', monthStart);

      double totalProfit = 0;
      for (var item in (monthlyItems as List)) {
        final productData = item['products'];
        final Map<String, dynamic> product = (productData is List)
            ? productData.first
            : productData;
        double sellingPrice = (product['selling_price'] ?? 0).toDouble();
        double costPrice = (product['cost_price'] ?? 0).toDouble();
        int qty = item['quantity'] ?? 0;
        totalProfit += (sellingPrice - costPrice) * qty;
      }

      // 5. Total Staff Count
      final staffRes = await supabase
          .from('profiles')
          .select()
          .count(CountOption.exact);

      // 6. Procurement Calculation
      final procurementData = await supabase
          .from('procurement_logs')
          .select('amount_spent');
      double spentSum = 0;
      for (var item in (procurementData as List)) {
        spentSum += (item['amount_spent'] ?? 0).toDouble();
      }

      setState(() {
        _todayRevenue = todaySum;
        _activeOrders = activeOrdersRes.count;
        _staffCount = staffRes.count;
        _monthlyProfit = totalProfit;
        _totalSpentCapital = spentSum;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Dashboard Error: $e");
      setState(() => _isLoading = false);
    }
  }

  /// 💰 ADJUST CAPITAL LOGIC
  Future<void> _adjustBudget(double changeAmount) async {
    if (changeAmount == 0) return;
    final double newTotal = _initialBudget + changeAmount;

    if (newTotal < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error: Total capital cannot be negative"),
        ),
      );
      return;
    }

    try {
      await supabase
          .from('business_settings')
          .update({'value': newTotal})
          .eq('key', 'seed_capital');

      // Reload data to reflect changes
      await _loadExecutiveData();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: kSuccessEmerald,
            content: Text(
              "Capital updated to GH₵ ${NumberFormat('#,###').format(newTotal)}",
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  /// 🎨 CAPITAL ADJUSTMENT DIALOG
  void _showBudgetDialog() {
    final TextEditingController amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: kOwnerDeepSlate,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "ADJUST CAPITAL",
          style: TextStyle(
            color: kAccentGold,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Enter amount",
            hintStyle: TextStyle(color: Colors.white24),
            prefixText: "GH₵ ",
            prefixStyle: TextStyle(color: kAccentGold),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.white24),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                _adjustBudget(-(double.tryParse(amountCtrl.text) ?? 0)),
            child: const Text(
              "DECREASE",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          ElevatedButton(
            onPressed: () =>
                _adjustBudget(double.tryParse(amountCtrl.text) ?? 0),
            style: ElevatedButton.styleFrom(backgroundColor: kAccentGold),
            child: const Text(
              "TOP UP",
              style: TextStyle(
                color: kOwnerDeepSlate,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: kOwnerDeepSlate),
            )
          : RefreshIndicator(
              onRefresh: _loadExecutiveData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildSeedCapitalCard(),
                    const SizedBox(height: 24),
                    const _SectionTitle(title: "Financial Performance"),
                    const SizedBox(height: 12),
                    _buildKPIGrid(),
                    const SizedBox(height: 32),
                    const _SectionTitle(title: "Business Controls"),
                    const SizedBox(height: 12),
                    _buildActionGrid(context),
                    const SizedBox(height: 32),
                    _buildInsightCard(),
                  ],
                ),
              ),
            ),
    );
  }

  /* ────────────────────────────────────────────────────────── 
      BUILDER METHODS
  ────────────────────────────────────────────────────────── */
  Widget _buildSeedCapitalCard() {
    double remaining = _initialBudget - _totalSpentCapital;
    double progress = (_totalSpentCapital / _initialBudget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kOwnerDeepSlate,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: kOwnerDeepSlate.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "SEED CAPITAL STATUS",
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              IconButton(
                onPressed: _showBudgetDialog,
                icon: const Icon(
                  Icons.edit_note_rounded,
                  color: kAccentGold,
                  size: 22,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white10,
            color: progress > 0.9 ? Colors.redAccent : kSuccessEmerald,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProcurementHistoryScreen(),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "GH₵ ${NumberFormat('#,###').format(_totalSpentCapital)}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      "DEPLOYED (HISTORY)",
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "GH₵ ${NumberFormat('#,###').format(remaining)}",
                    style: const TextStyle(
                      color: kAccentGold,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    "REMAINING",
                    style: TextStyle(
                      color: kAccentGold.withOpacity(
                        0.6,
                      ), // <--- Use .withOpacity() on the color instead
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'EXECUTIVE SUITE',
        style: TextStyle(
          letterSpacing: 1.2,
          fontWeight: FontWeight.w900,
          fontSize: 14,
        ),
      ),
      centerTitle: true,
      backgroundColor: Colors.white,
      foregroundColor: kOwnerDeepSlate,
      elevation: 0,
      actions: [
        IconButton(
          icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
          onPressed: () => _handleLogout(),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Management Dashboard",
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        const Text(
          "Business Overview 👑",
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: kOwnerDeepSlate,
          ),
        ),
      ],
    );
  }

  Widget _buildKPIGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.4,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      children: [
        _buildStatCard(
          "Today's Sales",
          "GH₵ ${NumberFormat('#,###').format(_todayRevenue)}",
          Icons.payments_rounded,
          kSuccessEmerald,
        ),
        _buildStatCard(
          "Monthly Profit",
          "GH₵ ${NumberFormat('#,###').format(_monthlyProfit)}",
          Icons.trending_up_rounded,
          Colors.blueAccent,
        ),
        _buildStatCard(
          "Active Orders",
          _activeOrders.toString(),
          Icons.receipt_long_rounded,
          Colors.orange,
        ),
        _buildStatCard(
          "Total Staff",
          _staffCount.toString(),
          Icons.people_alt_rounded,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: kOwnerDeepSlate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    return Column(
      children: [
        _buildMenuTile(
          context,
          title: "Manager Management",
          subtitle: "Register and audit managers",
          icon: Icons.person_add_alt_1_rounded,
          color: kOwnerDeepSlate,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateManagerScreen()),
          ),
        ),
        _buildMenuTile(
          context,
          title: "Sales Reports",
          subtitle: "Export CSV and detailed trends",
          icon: Icons.bar_chart_rounded,
          color: Colors.indigo,
          onTap: null,
        ),
      ],
    );
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        enabled: onTap != null,
        tileColor: onTap == null ? (Colors.grey[50]) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: onTap != null
            ? const Icon(Icons.chevron_right)
            : const Text("Soon", style: TextStyle(fontSize: 10)),
      ),
    );
  }

  Widget _buildInsightCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kOwnerDeepSlate, Color(0xFF1E293B)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_graph_rounded, color: kAccentGold, size: 30),
          const SizedBox(height: 12),
          const Text(
            "Live System Monitoring",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          Text(
            "Tracking $_staffCount staff across all operations.",
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout() async {
    await _authController.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) => Text(
    title.toUpperCase(),
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: Color(0xFF64748B),
      letterSpacing: 1.5,
    ),
  );
}
