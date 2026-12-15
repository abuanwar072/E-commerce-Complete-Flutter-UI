import 'package:flutter/material.dart';
import 'package:shop/constants.dart';
import 'package:shop/services/supabase_service.dart';

class UserInfoScreen extends StatelessWidget {
  const UserInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('بيانات الحساب')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 42,
            backgroundColor: Color(0xFFE8F3F1),
            foregroundColor: primaryColor,
            child: Icon(Icons.person_outline, size: 42),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('البريد الإلكتروني'),
                  subtitle: Text(user?.email ?? 'غير مسجّل عبر Supabase'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('حالة الحساب'),
                  subtitle: Text(user == null ? 'حساب محلي/زائر' : 'مسجل ومتصل'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
