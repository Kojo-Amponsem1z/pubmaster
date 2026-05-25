import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class OpenTableScreen extends StatefulWidget {
  final String orderId;
  const OpenTableScreen({super.key, required this.orderId});

  @override
  State<OpenTableScreen> createState() => _OpenTableScreenState();
}

class _OpenTableScreenState extends State<OpenTableScreen> {
  bool _loading = true;
  bool _mutating = false;
  List<Map<String, dynamic>> _items = [];
  double _total = 0;

  @override
  void initState() {
    super.initState();
    _loadOrderItems();
  }

  /* ───────── UI FEEDBACK ───────── */

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.blueGrey[900],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  /* ───────── DATA ACTIONS ───────── */

  Future<void> _loadOrderItems() async {
    try {
      if (mounted) setState(() => _loading = true);
      final res = await Supabase.instance.client
          .from('order_items')
          .select('id, quantity, price, products(id, name)')
          .eq('order_id', widget.orderId)
          .order('created_at');

      _items = List<Map<String, dynamic>>.from(res);
      _total = _items.fold(0.0, (sum, i) => sum + ((i['quantity'] as num) * (i['price'] as num)));
    } catch (e) {
      _showSnackBar('Load Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateQuantity(String itemId, int newQty) async {
    setState(() => _mutating = true);
    try {
      if (newQty <= 0) {
        await Supabase.instance.client.from('order_items').delete().eq('id', itemId);
      } else {
        await Supabase.instance.client.from('order_items').update({'quantity': newQty}).eq('id', itemId);
      }
      await _loadOrderItems();
    } catch (e) {
      _showSnackBar('Update failed', isError: true);
    } finally {
      setState(() => _mutating = false);
    }
  }

  Future<void> _addItem(String productId, double price) async {
    setState(() => _mutating = true);
    try {
      final existingIndex = _items.indexWhere((i) => i['products']['id'] == productId);
      if (existingIndex != -1) {
        await _updateQuantity(_items[existingIndex]['id'], _items[existingIndex]['quantity'] + 1);
      } else {
        await Supabase.instance.client.from('order_items').insert({
          'order_id': widget.orderId,
          'product_id': productId,
          'quantity': 1,
          'price': price,
        });
        await _loadOrderItems();
      }
    } catch (e) {
      _showSnackBar('Add failed', isError: true);
    } finally {
      setState(() => _mutating = false);
    }
  }

  /* ───────── BARCODE SCANNER ───────── */

  Future<void> _scanBarcode() async {
    final String? code = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Scan Product')),
          body: MobileScanner(
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                Navigator.pop(context, barcodes.first.rawValue);
              }
            },
          ),
        ),
      ),
    );

    if (code != null) {
      final product = await Supabase.instance.client
          .from('products')
          .select('id, selling_price')
          .eq('barcode', code)
          .maybeSingle();

      if (product != null) {
        _addItem(product['id'], (product['selling_price'] as num).toDouble());
      } else {
        _showSnackBar('Product not found for barcode: $code', isError: true);
      }
    }
  }

  /* ───────── EDGE FUNCTION: CLOSE ORDER ───────── */

  Future<void> _closeOrder(String method) async {
    setState(() => _mutating = true);
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'close-order',
        body: {'p_order_id': widget.orderId, 'p_payment_method': method},
      );

      if (response.status != 200) throw response.data['error'];

      if (mounted) {
        _showReceiptModal(method, response.data['total']);
      }
    } catch (e) {
      _showSnackBar('Checkout Failed: $e', isError: true);
    } finally {
      setState(() => _mutating = false);
    }
  }

  /* ───────── UI COMPONENTS ───────── */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Order Details', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey[900],
        elevation: 0,
        actions: [
          if (_items.isNotEmpty) ...[
            IconButton(
              icon: const Icon(Icons.move_up, color: Colors.orange),
              onPressed: _showTableTransferPicker,
              tooltip: 'Transfer Table',
            ),
            IconButton(
              icon: const Icon(Icons.receipt_long, color: Colors.teal),
              onPressed: _showPaymentPicker,
            ),
          ]
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(child: _buildItemList()),
                _buildReceiptSection(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _mutating ? null : _openProductPicker,
        backgroundColor: Colors.blueGrey[900],
        icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
        label: const Text('Add Items', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildItemList() {
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 10),
            Text('No items in this order', style: TextStyle(color: Colors.grey[500])),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      itemBuilder: (context, i) {
        final item = _items[i];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey[200]!)),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text(item['products']['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('GH¢ ${item['price'].toStringAsFixed(2)}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _qtyBtn(Icons.remove, () => _updateQuantity(item['id'], item['quantity'] - 1)),
                SizedBox(width: 40, child: Center(child: Text('${item['quantity']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
                _qtyBtn(Icons.add, () => _updateQuantity(item['id'], item['quantity'] + 1)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback tap) {
    return Container(
      decoration: BoxDecoration(color: Colors.blueGrey[50], borderRadius: BorderRadius.circular(8)),
      child: IconButton(
        onPressed: _mutating ? null : tap,
        icon: Icon(icon, size: 18, color: Colors.blueGrey[900]),
      ),
    );
  }

  Widget _buildReceiptSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal', style: TextStyle(fontSize: 16, color: Colors.grey)),
                Text('GH¢ ${_total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.teal)),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: (_mutating || _items.isEmpty) ? null : _confirmOrder,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal[800], shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: _mutating 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('SEND TO KITCHEN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              ),
            )
          ],
        ),
      ),
    );
  }

  /* ───────── MODALS ───────── */

  void _showPaymentPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Select Payment Method', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ListTile(leading: const Icon(Icons.money), title: const Text('Cash'), onTap: () { Navigator.pop(context); _closeOrder('cash'); }),
            ListTile(leading: const Icon(Icons.phone_android), title: const Text('Mobile Money'), onTap: () { Navigator.pop(context); _closeOrder('momo'); }),
            ListTile(leading: const Icon(Icons.credit_card), title: const Text('Bank Card'), onTap: () { Navigator.pop(context); _closeOrder('card'); }),
          ],
        ),
      ),
    );
  }

  void _showReceiptModal(String method, dynamic finalTotal) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 60),
            const SizedBox(height: 16),
            const Text('Payment Successful', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(height: 30),
            _receiptRow('Order ID', widget.orderId.substring(0, 8)),
            _receiptRow('Method', method.toUpperCase()),
            _receiptRow('Total', 'GH¢ ${finalTotal.toStringAsFixed(2)}'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () { Navigator.pop(ctx); Navigator.pop(context); },
              child: const Text('CLOSE'),
            )
          ],
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: const TextStyle(color: Colors.grey)), Text(value, style: const TextStyle(fontWeight: FontWeight.bold))],
      ),
    );
  }

  /* ───────── HELPERS ───────── */

  Future<void> _confirmOrder() async {
    setState(() => _mutating = true);
    try {
      await Supabase.instance.client.rpc('confirm_order', params: {'p_order_id': widget.orderId});
      _showSnackBar('Sent to kitchen!');
      if (mounted) Navigator.pop(context); 
    } catch (e) {
      _showSnackBar(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  /* ───────── TABLE TRANSFER ───────── */

  Future<void> _showTableTransferPicker() async {
    try {
      final allTablesRes = await Supabase.instance.client
          .from('tables')
          .select('id, table_number')
          .order('table_number');

      final occupiedTablesRes = await Supabase.instance.client
          .from('orders')
          .select('table_id')
          .eq('status', 'open');

      final occupiedIds = Set<String>.from(
        (occupiedTablesRes as List).map((row) => row['table_id'].toString())
      );

      final List freeTables = (allTablesRes as List).where((table) {
        return !occupiedIds.contains(table['id'].toString());
      }).toList();

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Transfer Order to Free Table:', 
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              freeTables.isEmpty 
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Text("All tables are occupied!"),
                  )
                : Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: freeTables.length,
                      itemBuilder: (_, i) => ListTile(
                        leading: const Icon(Icons.table_bar, color: Colors.teal),
                        title: Text('Table ${freeTables[i]['table_number']}'),
                        onTap: () {
                          Navigator.pop(ctx);
                          _transferTable(freeTables[i]['id'].toString());
                        },
                      ),
                    ),
                  ),
            ],
          ),
        ),
      );
    } catch (e) {
      _showSnackBar('Error filtering tables: $e', isError: true);
    }
  }

  Future<void> _transferTable(String newTableId) async {
    setState(() => _mutating = true);
    try {
      await Supabase.instance.client
          .from('orders')
          .update({'table_id': newTableId})
          .eq('id', widget.orderId);

      _showSnackBar('Order moved successfully!');
      if (mounted) Navigator.pop(context); 
    } catch (e) {
      _showSnackBar('Transfer failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  /* ───────── PRODUCT PICKER ───────── */

  Future<void> _openProductPicker() async {
    final supabase = Supabase.instance.client;
    List<Map<String, dynamic>> products = [];

    Future<void> fetch([String q = '']) async {
      var query = supabase.from('products').select('id, name, selling_price, stock').gt('stock', 0);
      if (q.isNotEmpty) query = query.ilike('name', '%$q%');
      products = List<Map<String, dynamic>>.from(await query.order('name'));
    }

    await fetch();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(hintText: 'Search products...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)),
                      onChanged: (v) async { await fetch(v); setModal(() {}); },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: () { Navigator.pop(context); _scanBarcode(); },
                    icon: const Icon(Icons.qr_code_scanner),
                    style: IconButton.styleFrom(backgroundColor: Colors.blueGrey[900]),
                  )
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, i) {
                    final p = products[i];
                    return ListTile(
                      title: Text(p['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: Text('GH¢ ${p['selling_price'].toStringAsFixed(2)}', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                      onTap: () { Navigator.pop(context); _addItem(p['id'], (p['selling_price'] as num).toDouble()); },
                    );
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}