import 'package:flutter/material.dart';
import 'package:mobile_app/data/repositories/manager_repository.dart';

class CreateManagerScreen extends StatefulWidget {
  const CreateManagerScreen({super.key});

  @override
  State<CreateManagerScreen> createState() => _CreateManagerScreenState();
}

class _CreateManagerScreenState extends State<CreateManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  final ManagerRepository _repo = ManagerRepository();

  bool _loading = false;
  bool _obscurePassword = true;

  // Matching Dashboard Brand Colors
  static const Color kOwnerDeepSlate = Color(0xFF0F172A);
  static const Color kAccentGold = Color(0xFFF59E0B);

  Future<void> _createManager() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await _repo.createManager(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        fullName: _nameCtrl.text.trim(),
      );

      if (!mounted) return;

      _showFeedback(
        "Manager account established successfully!",
        isError: false,
      );

      _emailCtrl.clear();
      _passwordCtrl.clear();
      _nameCtrl.clear();
    } catch (e) {
      _showFeedback(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showFeedback(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: kOwnerDeepSlate,
        title: const Text(
          "ACCESS CONTROL",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "New Manager",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: kOwnerDeepSlate,
                  letterSpacing: -1,
                ),
              ),
              Text(
                "Assign executive privileges to a new user.",
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),

              const SizedBox(height: 40),

              // Form Container
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: kOwnerDeepSlate.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildInputField(
                      controller: _nameCtrl,
                      label: "Full Name",
                      icon: Icons.person_outline_rounded,
                      validator: (v) => v!.isEmpty ? "Enter full name" : null,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      controller: _emailCtrl,
                      label: "Email Address",
                      icon: Icons.alternate_email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) =>
                          !v!.contains('@') ? "Enter a valid email" : null,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      controller: _passwordCtrl,
                      label: "Secure Password",
                      icon: Icons.lock_open_rounded,
                      obscureText: _obscurePassword,
                      suffix: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.grey,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      validator: (v) =>
                          v!.length < 6 ? "Password too short" : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Action Button
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _loading ? null : _createManager,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kOwnerDeepSlate,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "PROVISION ACCOUNT",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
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

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF64748B),
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: kOwnerDeepSlate,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: kOwnerDeepSlate),
            suffixIcon: suffix,
            filled: true,
            fillColor: const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ],
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:mobile_app/data/repositories/manager_repository.dart';

// class CreateManagerScreen extends StatefulWidget {
//   const CreateManagerScreen({super.key});

//   @override
//   State<CreateManagerScreen> createState() => _CreateManagerScreenState();
// }

// class _CreateManagerScreenState extends State<CreateManagerScreen> {
//   final _emailCtrl = TextEditingController();
//   final _passwordCtrl = TextEditingController();
//   final _nameCtrl = TextEditingController();

//   final ManagerRepository _repo = ManagerRepository();

//   bool _loading = false;
//   String? _error;
//   String? _success;

//   Future<void> _createManager() async {
//     setState(() {
//       _loading = true;
//       _error = null;
//       _success = null;
//     });

//     try {
//       await _repo.createManager(
//         email: _emailCtrl.text,
//         password: _passwordCtrl.text,
//         fullName: _nameCtrl.text,
//       );

//       setState(() {
//         _success = 'Manager created successfully';
//         _emailCtrl.clear();
//         _passwordCtrl.clear();
//         _nameCtrl.clear();
//       });
//     } catch (e) {
//       setState(() {
//         _error = e.toString().replaceFirst('Exception: ', '');
//       });
//     } finally {
//       setState(() {
//         _loading = false;
//       });
//     }
//   }

//   @override
//   void dispose() {
//     _emailCtrl.dispose();
//     _passwordCtrl.dispose();
//     _nameCtrl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Create Manager')),
//       body: Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           children: [
//             TextField(
//               controller: _nameCtrl,
//               decoration: const InputDecoration(labelText: 'Full Name'),
//             ),
//             TextField(
//               controller: _emailCtrl,
//               decoration: const InputDecoration(labelText: 'Email'),
//             ),
//             TextField(
//               controller: _passwordCtrl,
//               decoration: const InputDecoration(labelText: 'Password'),
//               obscureText: true,
//             ),
//             const SizedBox(height: 16),
//             if (_error != null)
//               Text(_error!, style: const TextStyle(color: Colors.red)),
//             if (_success != null)
//               Text(_success!, style: const TextStyle(color: Colors.green)),
//             const SizedBox(height: 16),
//             ElevatedButton(
//               onPressed: _loading ? null : _createManager,
//               child: _loading
//                   ? const CircularProgressIndicator()
//                   : const Text('Create Manager'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
