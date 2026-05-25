import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Ensure this file exists and the constructor accepts a String orderId
import 'open_table_screen.dart'; 
import '../kitchen/kitchen_view_screen.dart';

class SalesDashboardScreen extends StatefulWidget {
  const SalesDashboardScreen({super.key});

  @override
  State<SalesDashboardScreen> createState() => _SalesDashboardScreenState();
}

class _SalesDashboardScreenState extends State<SalesDashboardScreen> {
  bool _loading = true;
  bool _creatingOrder = false;
  String? _error;
  List<Map<String, dynamic>> _tables = [];

  @override
  void initState() {
    super.initState();
    _loadTables();
  }

  /* ───────────── LOAD TABLES ───────────── */
  Future<void> _loadTables() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final res = await Supabase.instance.client
          .from('tables_with_open_orders')
          .select()
          .order('table_number');

      setState(() {
        _tables = List<Map<String, dynamic>>.from(res);
      });
    } catch (e) {
      debugPrint('❌ LOAD TABLES ERROR: $e');
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  /* ───────────── CREATE ORDER ───────────── */
  Future<String> _createOrder(String tableId) async {
    final res = await Supabase.instance.client.functions.invoke(
      'create-order',
      body: {'table_id': tableId},
    );

    final dynamic responseData = res.data;
    if (responseData is! Map) {
      throw 'Invalid server response: Expected a Map but got ${responseData.runtimeType}';
    }

    final data = Map<String, dynamic>.from(responseData);
    if (data['order_id'] == null) {
      throw data['error'] ?? 'Failed to create order';
    }

    return data['order_id'].toString();
  }

  /* ───────────── TABLE TAP logic ───────────── */
  Future<void> _onTableTap(Map<String, dynamic> table) async {
    if (_creatingOrder) return;

    try {
      setState(() {
        _creatingOrder = true;
      });

      final String? existingOrderId = table['order_id']?.toString();
      final String tableId = table['table_id'].toString();

      final String orderId = (existingOrderId != null && existingOrderId.isNotEmpty)
          ? existingOrderId
          : await _createOrder(tableId);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OpenTableScreen(orderId: orderId),
        ),
      );

      await _loadTables();
    } catch (e) {
      debugPrint('❌ TABLE TAP ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          _creatingOrder = false;
        });
      }
    }
  }

  /* ───────────── UI COMPONENTS ───────────── */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Dashboard'),
        actions: [
          IconButton(
            onPressed: _loadTables,
            icon: const Icon(Icons.refresh),
          )
        ],
      ),

      /* ───────────── ADDED: NAVIGATION DRAWER ───────────── */
      drawer: Drawer(
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.blueGrey[900]),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.local_bar, color: Colors.white, size: 40),
                    SizedBox(height: 10),
                    Text(
                      'PUB MANAGEMENT',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.table_restaurant),
              title: const Text('Table Grid'),
              onTap: () => Navigator.pop(context), // Close drawer
            ),
            ListTile(
              leading: const Icon(Icons.kitchen, color: Colors.orange),
              title: const Text('Kitchen Display'),
              onTap: () {
                Navigator.pop(context); // Close drawer
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const KitchenViewScreen()),
                );
              },
            ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: () async {
                await Supabase.instance.client.auth.signOut();
                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),

      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                  : _buildTableGrid(),
          
          if (_creatingOrder)
            Container(
              color: Colors.black26,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text("Initializing Order..."),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTableGrid() {
    if (_tables.isEmpty) {
      return const Center(child: Text("No tables found."));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tables.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.2,
      ),
      itemBuilder: (context, index) {
        final table = _tables[index];
        final bool isOccupied = table['order_id'] != null;

        return Material(
          borderRadius: BorderRadius.circular(16),
          color: isOccupied ? Colors.orange.shade700 : Colors.teal.shade600,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _onTableTap(table),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.table_restaurant, color: Colors.white, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    'Table ${table['table_number']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isOccupied ? 'OCCUPIED' : 'FREE',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}