import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_app/core/constants/env.dart';

class ManagerRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> createManager({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final session =
        _supabase.auth.currentSession ??
        (await _supabase.auth.refreshSession()).session;

    if (session == null) {
      throw Exception('Not authenticated');
    }

    final response = await http.post(
      Uri.parse(
        'https://cttcfjdtefheyruoblrj.functions.supabase.co/create-manager',
      ),
      headers: {
        'Authorization': 'Bearer ${session.accessToken}',
        'apikey': Env.supabaseAnonKey,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'email': email.trim(),
        'password': password.trim(),
        'full_name': fullName.trim(),
      }),
    );

    if (response.statusCode != 200) {
      throw Exception(response.body);
    }
  }
}
