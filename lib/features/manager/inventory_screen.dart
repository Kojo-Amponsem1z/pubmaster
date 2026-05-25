import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final supabase = Supabase.instance.client;

  bool _loading = true;
  bool _mutating = false;
  List<Map<String, dynamic>> _products = [];
  String _searchQuery = '';

  // Theme Colors - Professional Enterprise Palette
  final Color kPrimary = const Color(0xFF0F172A); // Deep Slate
  final Color kAccent = const Color(0xFF6366F1); // Electric Indigo
  final Color kSuccess = const Color(0xFF10B981); // Emerald
  final Color kWarning = const Color(0xFFF59E0B); // Amber
  final Color kBg = const Color(0xFFF8FAFC); // Off White

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  /* ───────────────── CALCULATIONS ───────────────── */

  double get _totalWarehouseValue {
    return _products.fold(0, (sum, item) {
      final stock = item['stock'] ?? 0;
      final cost = (item['cost_price'] ?? 0).toDouble();
      return sum + (stock * cost);
    });
  }

  /* ───────────────── BUSINESS LOGIC ───────────────── */

  Future<void> _loadProducts() async {
    try {
      if (mounted) setState(() => _loading = true);
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final profile = await supabase
          .from('profiles')
          .select('pub_id')
          .eq('id', user.id)
          .single();

      final res = await supabase
          .from('products')
          .select('*')
          .eq('pub_id', profile['pub_id'])
          .order('name');

      if (mounted) {
        setState(() {
          _products = List<Map<String, dynamic>>.from(res);
          _loading = false;
        });
      }
    } catch (e) {
      _notify("Sync Error: $e", isError: true);
    }
  }

  Future<void> _updateStock(Map product, int amount, String type) async {
    setState(() => _mutating = true);
    try {
      final newStock = (product['stock'] as int) + amount;
      if (newStock < 0) throw "Stock cannot be negative";

      await supabase
          .from('products')
          .update({'stock': newStock})
          .eq('id', product['id']);

      await supabase.from('stock_movements').insert({
        'pub_id': product['pub_id'],
        'product_id': product['id'],
        'type': type,
        'quantity': amount,
      });

      _notify(type == 'restock' ? "Stock Replenished" : "Inventory Adjusted");
      _loadProducts();
    } catch (e) {
      _notify(e.toString(), isError: true);
    } finally {
      setState(() => _mutating = false);
    }
  }

  /* ───────────────── UI BUILDERS ───────────────── */

  @override
  Widget build(BuildContext context) {
    final filtered = _products
        .where(
          (p) => p['name'].toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: kBg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildHeroHeader(),
          _buildSearchAndFilter(),
          if (_loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filtered.isEmpty)
            const SliverFillRemaining(
              child: Center(child: Text("No items found in warehouse")),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildProductCard(filtered[index]),
                  childCount: filtered.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader() {
    int lowStockCount = _products
        .where((p) => (p['stock'] ?? 0) <= (p['min_stock'] ?? 5))
        .length;

    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: kPrimary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      centerTitle: false,
      title: const Text(
        "Inventory Management",
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kAccent.withOpacity(0.6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 120, 24, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _headerStat(
                  "ITEMS",
                  _products.length.toString(),
                  Icons.layers_outlined,
                ),
                _headerStat(
                  "LOW STOCK",
                  lowStockCount.toString(),
                  Icons.emergency_outlined,
                  color: kWarning,
                ),
                _headerStat(
                  "VALUATION",
                  "GH¢ ${_totalWarehouseValue.toStringAsFixed(0)}",
                  Icons.account_balance_wallet_outlined,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerStat(
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white30, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color ?? Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: "Search your warehouse...",
            prefixIcon: Icon(
              Icons.search_rounded,
              color: kPrimary.withOpacity(0.5),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard(Map product) {
    final int stock = product['stock'] ?? 0;
    final bool isLow = stock <= (product['min_stock'] ?? 5);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (isLow ? kWarning : kAccent).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isLow
                      ? Icons.warning_amber_rounded
                      : Icons.inventory_2_outlined,
                  color: isLow ? kWarning : kAccent,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      "Sale Price: GH¢ ${product['selling_price']}",
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "$stock",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: isLow ? Colors.redAccent : kPrimary,
                    ),
                  ),
                  const Text(
                    "UNITS",
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "UNIT COST",
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    "GH¢ ${product['cost_price']}",
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _actionIcon(
                    Icons.add_box_rounded,
                    kSuccess,
                    () => _showQuantitySheet(product, 'restock'),
                  ),
                  const SizedBox(width: 12),
                  _actionIcon(
                    Icons.tune_rounded,
                    const Color(0xFF64748B),
                    () => _showQuantitySheet(product, 'adjustment'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionIcon(IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _mutating ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 22, color: color),
        ),
      ),
    );
  }

  void _notify(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? Colors.redAccent : kPrimary,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showQuantitySheet(Map product, String type) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 30,
          left: 24,
          right: 24,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 25),
            Text(
              "${type == 'restock' ? 'Restock' : 'Adjust'} ${product['name']}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "Quantity to ${type == 'restock' ? 'add' : 'adjust'}",
                filled: true,
                fillColor: kBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  final val = int.tryParse(ctrl.text);
                  if (val != null) {
                    Navigator.pop(ctx);
                    _updateStock(product, val, type);
                  }
                },
                child: const Text(
                  "CONFIRM CHANGES",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
