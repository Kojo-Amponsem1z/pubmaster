import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KitchenViewScreen extends StatefulWidget {
  const KitchenViewScreen({super.key});

  @override
  State<KitchenViewScreen> createState() => _KitchenViewScreenState();
}

class _KitchenViewScreenState extends State<KitchenViewScreen> {
  List<Map<String, dynamic>> _activeOrders = [];
  bool _isLoading = true;
  late RealtimeChannel _channel;

  @override
  void initState() {
    super.initState();
    _fetchConfirmedOrders();
    _subscribeToOrders();
  }

  /* ───────── FETCH WITH TABLE JOINS ───────── */
  Future<void> _fetchConfirmedOrders() async {
    try {
      final data = await Supabase.instance.client
          .from('orders')
          .select('*, tables(table_number), order_items(quantity, products(name))')
          .eq('status', 'confirmed')
          .order('created_at', ascending: true);

      if (mounted) {
        setState(() {
          _activeOrders = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Kitchen Fetch Error: $e');
    }
  }

  /* ───────── REALTIME SUBSCRIPTION ───────── */
  void _subscribeToOrders() {
    _channel = Supabase.instance.client
        .channel('kitchen_orders')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (payload) {
            _fetchConfirmedOrders();
          },
        )
        .subscribe();
  }

  /* ───────── CHEF ACTIONS ───────── */
  Future<void> _markAsReady(String orderId) async {
    try {
      await Supabase.instance.client
          .from('orders')
          .update({'status': 'ready'})
          .eq('id', orderId);
      // Realtime will auto-refresh the list
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    Supabase.instance.client.removeChannel(_channel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('KITCHEN DISPLAY (LIVE)', 
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        backgroundColor: Colors.orange[800],
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : _activeOrders.isEmpty
              ? const Center(
                  child: Text('No orders yet. Keep up the good work!', 
                  style: TextStyle(color: Colors.white54)))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75, // Adjusted to fit the button better
                  ),
                  itemCount: _activeOrders.length,
                  itemBuilder: (context, index) {
                    final order = _activeOrders[index];
                    final items = order['order_items'] as List;
                    return _buildOrderCard(order, items);
                  },
                ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order, List items) {
    // Correct Time Calculation
    final created = DateTime.parse(order['created_at']);
    final diff = DateTime.now().difference(created).inMinutes;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: diff > 15 ? Colors.redAccent : Colors.orange.withOpacity(0.5), 
          width: 2
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: diff > 15 ? Colors.redAccent.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Accessing nested Table Number from the Join
                Text('TBL: ${order['tables']?['table_number'] ?? '??'}', 
                  style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 18)),
                Text('$diff min ago', 
                  style: TextStyle(
                    color: diff > 15 ? Colors.redAccent : Colors.white54,
                    fontWeight: diff > 15 ? FontWeight.bold : FontWeight.normal
                  )),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (context, i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Text('${items[i]['quantity']}x ', 
                        style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 16)),
                      Expanded(
                        child: Text(items[i]['products']['name'], 
                          style: const TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => _markAsReady(order['id']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('READY / SERVE', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          )
        ],
      ),
    );
  }
}