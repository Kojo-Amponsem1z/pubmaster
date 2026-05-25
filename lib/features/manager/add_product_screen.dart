import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'barcode_scanner_screen.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final supabase = Supabase.instance.client;

  // Controllers
  final _nameController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _costController = TextEditingController();
  final _sellController = TextEditingController();
  final _stockController = TextEditingController();
  final _minStockController = TextEditingController(text: '5');

  String _selectedCategory = 'Drinks';
  bool _isLoading = false;

  final Color kPrimary = const Color(0xFF0F172A);
  final Color kAccent = const Color(0xFF6366F1);

  @override
  void initState() {
    super.initState();
    // Listen to price changes to update the Profit Margin UI live
    _costController.addListener(() => setState(() {}));
    _sellController.addListener(() => setState(() {}));
  }

  /* ────────────────────────────────────────────────────────── 
      SMART BARCODE SCANNER (With Auto-Naming Lookup)
  ────────────────────────────────────────────────────────── */
  Future<void> _scanBarcode() async {
    final String? scannedCode = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const BarcodeScannerScreen()),
    );

    if (scannedCode != null && mounted) {
      setState(() {
        _barcodeController.text = scannedCode;
        _isLoading = true;
      });

      try {
        // Look for existing product to avoid double-typing
        final existingProduct = await supabase
            .from('products')
            .select()
            .eq('barcode', scannedCode)
            .maybeSingle();

        if (existingProduct != null && mounted) {
          setState(() {
            _nameController.text = existingProduct['name'] ?? '';
            _selectedCategory = existingProduct['category'] ?? 'Drinks';
            _sellController.text = existingProduct['selling_price'].toString();
            _minStockController.text = existingProduct['min_stock'].toString();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Existing product found! Details filled."),
            ),
          );
        }
      } catch (e) {
        debugPrint("New product: $e");
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  /* ────────────────────────────────────────────────────────── 
      SAVE TO DATABASE (Upsert + Procurement Log)
  ────────────────────────────────────────────────────────── */
  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = supabase.auth.currentUser;

      // 1. Fetch the pub_id from user profile
      final profile = await supabase
          .from('profiles')
          .select('pub_id')
          .eq('id', user!.id)
          .single();

      final pubId = profile['pub_id'];

      // 2. Financial Calculations
      final double costPerItem = double.parse(_costController.text);
      final int newQuantity = int.parse(_stockController.text);
      final double sellingPrice = double.parse(_sellController.text);

      final double totalSpentOnThisBatch = costPerItem * newQuantity;
      final double totalExpectedRevenue = sellingPrice * newQuantity;

      // 3. UPSERT Product (Updates stock if exists, else creates)
      await supabase.from('products').upsert({
        'pub_id': pubId,
        'barcode': _barcodeController.text.trim(),
        'name': _nameController.text.trim(),
        'category': _selectedCategory,
        'cost_price': costPerItem,
        'selling_price': sellingPrice,
        'stock': newQuantity,
        'min_stock': int.parse(_minStockController.text),
      }, onConflict: 'barcode');

      // 4. LOG PROCUREMENT (For the Owner's 20k Tracker)
      await supabase.from('procurement_logs').insert({
        'pub_id': pubId,
        'manager_id': user.id,
        'product_name': _nameController.text.trim(),
        'amount_spent': totalSpentOnThisBatch,
        'expected_revenue': totalExpectedRevenue,
        'quantity_added': newQuantity,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Logged: Spent GH₵ ${totalSpentOnThisBatch.toStringAsFixed(2)}",
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Live Profit Logic
    double cost = double.tryParse(_costController.text) ?? 0;
    double sell = double.tryParse(_sellController.text) ?? 0;
    double profit = sell - cost;
    double margin = sell > 0 ? (profit / sell) * 100 : 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Stock & Procurement",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: kPrimary,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: kAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel("Identity"),
                    _buildTextField(
                      controller: _barcodeController,
                      label: "Barcode",
                      hint: "Scan product",
                      icon: Icons.qr_code_rounded,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        onPressed: _scanBarcode,
                        color: kAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _nameController,
                      label: "Product Name",
                      hint: "e.g. Guinness Large",
                      icon: Icons.inventory_2_outlined,
                    ),
                    const SizedBox(height: 16),
                    _buildCategoryDropdown(),
                    const SizedBox(height: 24),
                    _buildSectionLabel("Financials"),

                    // Live Profit Margin Badge
                    if (cost > 0 && sell > 0)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: margin > 15
                              ? Colors.green[50]
                              : Colors.orange[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.analytics,
                              color: margin > 15 ? Colors.green : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "Profit GH₵ ${profit.toStringAsFixed(2)} (${margin.toStringAsFixed(1)}% Margin)",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: margin > 15
                                    ? Colors.green[800]
                                    : Colors.orange[800],
                              ),
                            ),
                          ],
                        ),
                      ),

                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _costController,
                            label: "Unit Cost",
                            hint: "0.00",
                            isNumber: true,
                            icon: Icons.shopping_cart_outlined,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            controller: _sellController,
                            label: "Sell Price",
                            hint: "0.00",
                            isNumber: true,
                            icon: Icons.sell_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _stockController,
                            label: "Qty Added",
                            hint: "0",
                            isNumber: true,
                            icon: Icons.add_box_outlined,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            controller: _minStockController,
                            label: "Alert At",
                            hint: "5",
                            isNumber: true,
                            icon: Icons.warning_amber_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _saveProduct,
                        child: const Text(
                          "LOG PURCHASE & UPDATE STOCK",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // UI Helper Widgets below... (Same as your previous build Section/TextField helpers)
  Widget _buildSectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w900,
        color: Colors.grey[400],
        letterSpacing: 1.2,
      ),
    ),
  );

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          isExpanded: true,
          items: [
            'Drinks',
            'Food',
            'Snacks',
            'Other',
          ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _selectedCategory = v!),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isNumber = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      validator: (val) => val == null || val.isEmpty ? "Required" : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
      ),
    );
  }
}
