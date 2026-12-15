import 'package:flutter/material.dart';
import 'package:shop/constants.dart';
import 'package:shop/services/app_feedback.dart';
import 'package:shop/services/supabase_service.dart';

class UserInfoScreen extends StatefulWidget {
  const UserInfoScreen({super.key});

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _avatarController = TextEditingController();
  late Future<Map<String, Object?>?> _profile;
  bool _profileLoaded = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _profile = SupabaseService.loadMySellerProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await SupabaseService.updateMySellerProfile(
        fullName: _nameController.text,
        avatarUrl: _avatarController.text,
      );
      if (!mounted) return;
      AppFeedback.success(context, 'تم تحديث الملف الشخصي');
      setState(() => _profile = SupabaseService.loadMySellerProfile());
    } catch (error) {
      debugPrint('Updating seller profile failed: $error');
      if (mounted) AppFeedback.error(context, 'تعذر تحديث الملف الشخصي');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final canEdit = SupabaseService.isConfigured && user != null;

    return Scaffold(
      appBar: AppBar(title: const Text('بيانات الحساب')),
      body: FutureBuilder<Map<String, Object?>?>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تعذر تحميل بيانات الحساب'));
          }
          if (!snapshot.hasData && canEdit) {
            return const Center(child: CircularProgressIndicator());
          }
          final profile = snapshot.data;
          if (!_profileLoaded && profile != null) {
            _nameController.text = profile['full_name'] as String? ?? '';
            _avatarController.text = profile['avatar_url'] as String? ?? '';
            _profileLoaded = true;
          }

          final avatarUrl = _avatarController.text.trim();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: const Color(0xFFE8F3F1),
                  foregroundColor: primaryColor,
                  backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
                  child: avatarUrl.isEmpty
                      ? const Icon(Icons.person_outline, size: 42)
                      : null,
                ),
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
                      subtitle:
                          Text(user == null ? 'حساب محلي/زائر' : 'مسجل ومتصل'),
                    ),
                  ],
                ),
              ),
              if (canEdit) ...[
                const SizedBox(height: 20),
                Text(
                  'الملف العام للبائع',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameController,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'الاسم الظاهر',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (value) {
                          final name = value?.trim() ?? '';
                          if (name.length < 2) return 'أدخل اسمًا صحيحًا';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _avatarController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'رابط الصورة (اختياري)',
                          prefixIcon: Icon(Icons.image_outlined),
                        ),
                        validator: (value) {
                          final url = value?.trim() ?? '';
                          if (url.isEmpty) return null;
                          final uri = Uri.tryParse(url);
                          if (uri == null ||
                              uri.scheme != 'https' ||
                              uri.host.isEmpty) {
                            return 'أدخل رابط صورة يبدأ بـ https://';
                          }
                          return null;
                        },
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _isSaving ? null : _save,
                          child: Text(
                            _isSaving ? 'جارٍ الحفظ...' : 'حفظ الملف العام',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
