import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ManageTablesScreen extends StatefulWidget {
  const ManageTablesScreen({super.key});

  @override
  State<ManageTablesScreen> createState() => _ManageTablesScreenState();
}

class _ManageTablesScreenState extends State<ManageTablesScreen> {
  final supabase = Supabase.instance.client;

  bool _loading = true;
  bool _saving = false;

  List<Map<String, dynamic>> _tables = [];
  String? _pubId;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /* ───────── INITIALIZATION WITH DEBUG ───────── */

  Future<void> _init() async {
    debugPrint("DEBUG: [_init] Starting initialization...");
    try {
      await _loadPub();
      if (_pubId != null) {
        await _loadTables();
      } else {
        debugPrint("DEBUG: [_init] Aborting table load because _pubId is NULL");
      }
    } catch (e) {
      debugPrint("DEBUG: [_init] Unexpected Error: $e");
      _showSnack("Initialization Error: $e", error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
      debugPrint(
        "DEBUG: [_init] Initialization finished. Loading set to false.",
      );
    }
  }

  Future<void> _loadPub() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      debugPrint("DEBUG: [_loadPub] No authenticated user found.");
      _showSnack("Please log in again", error: true);
      return;
    }
    debugPrint("DEBUG: [_loadPub] Current User ID: ${user.id}");

    try {
      final profile = await supabase
          .from('profiles')
          .select('pub_id')
          .eq('id', user.id)
          .maybeSingle();

      if (profile != null) {
        _pubId = profile['pub_id'];
        debugPrint("DEBUG: [_loadPub] Successfully found Pub ID: $_pubId");
      } else {
        debugPrint(
          "DEBUG: [_loadPub] No profile row found for user ${user.id}",
        );
        _showSnack("Profile not found", error: true);
      }
    } catch (e) {
      debugPrint("DEBUG: [_loadPub] Exception: $e");
    }
  }

  Future<void> _loadTables() async {
    if (_pubId == null) {
      debugPrint("DEBUG: [_loadTables] Cannot fetch tables: _pubId is NULL");
      return;
    }

    debugPrint("DEBUG: [_loadTables] Fetching tables for pub_id: $_pubId");
    try {
      final res = await supabase
          .from('tables')
          .select()
          .eq('pub_id', _pubId!)
          .order('table_number');

      debugPrint(
        "DEBUG: [_loadTables] Found ${res.length} tables in database.",
      );

      if (mounted) {
        setState(() {
          _tables = List<Map<String, dynamic>>.from(res);
        });
      }
    } catch (e) {
      debugPrint("DEBUG: [_loadTables] Error: $e");
      _showSnack("Failed to load tables: $e", error: true);
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.redAccent : Colors.teal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /* ───────── ADD TABLE WITH DEBUG to help me trace ───────── */

  Future<void> _showAddTableDialog() async {
    final numberController = TextEditingController();
    final capacityController = TextEditingController(text: "4");

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Add New Table"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: numberController,
              decoration: const InputDecoration(labelText: "Table Number"),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: capacityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Capacity"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final number = numberController.text.trim();
              final capacity =
                  int.tryParse(capacityController.text.trim()) ?? 4;
              if (number.isEmpty) return;

              Navigator.pop(context);
              debugPrint("DEBUG: [Dialog] Create pressed for Table $number");
              await _addTable(number, capacity);
            },
            child: const Text("Create"),
          ),
        ],
      ),
    );
  }

  Future<void> _addTable(String number, int capacity) async {
    if (_pubId == null) {
      debugPrint("DEBUG: [_addTable] Failed: _pubId is NULL");
      return;
    }

    debugPrint("DEBUG: [_addTable] Starting INSERT for Table $number...");
    setState(() => _saving = true);

    try {
      final response = await supabase.from('tables').insert(
        {
          'pub_id': _pubId,
          'table_number': number,
          'capacity': capacity,
          'active': true,
        },
      ).select(); //the purpose of this it to help me verify if the in sect was successful and return the expected data

      debugPrint("DEBUG: [_addTable] INSERT Success! Data: $response");
      _showSnack("Table $number added!");

      await _loadTables();
    } catch (e) {
      debugPrint("DEBUG: [_addTable] INSERT Exception: $e");
      _showSnack("Failed to add table. Check RLS policies.", error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
      debugPrint("DEBUG: [_addTable] Saving state finished.");
    }
  }

  /* ─────────  FEATURE TOGGLE ACTIVE ───────── */

  Future<void> _toggleActive(String id, bool currentStatus) async {
    debugPrint(
      "DEBUG: [_toggleActive] Toggling table $id to ${!currentStatus}",
    );
    try {
      await supabase
          .from('tables')
          .update({'active': !currentStatus})
          .eq('id', id);
      await _loadTables();
    } catch (e) {
      debugPrint("DEBUG: [_toggleActive] Error: $e");
      _showSnack("Update failed", error: true);
    }
  }

  /* ───────── UI ───────── */

  Widget _buildSummaryHeader() {
    int activeCount = _tables.where((t) => t['active'] == true).length;
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal[700]!, Colors.teal[900]!],
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryStat("Total", _tables.length.toString()),
          _summaryStat("Active", activeCount.toString()),
          _summaryStat("Inactive", (_tables.length - activeCount).toString()),
        ],
      ),
    );
  }

  Widget _summaryStat(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(title: const Text("Manage Tables")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: (_saving || _loading) ? null : _showAddTableDialog,
        backgroundColor: Colors.teal[700],
        icon: _saving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.add, color: Colors.white),
        label: const Text("NEW TABLE", style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_tables.isNotEmpty) _buildSummaryHeader(),
                Expanded(
                  child: _tables.isEmpty
                      ? const Center(
                          child: Text("No tables found in database."),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                          itemCount: _tables.length,
                          itemBuilder: (_, i) {
                            final table = _tables[i];
                            final active = table['active'] ?? true;
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Text(table['table_number'].toString()),
                                ),
                                title: Text("Table ${table['table_number']}"),
                                trailing: Switch(
                                  value: active,
                                  onChanged: (_) =>
                                      _toggleActive(table['id'], active),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
