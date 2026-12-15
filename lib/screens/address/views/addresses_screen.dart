import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../../../constants.dart';
import '../../../services/local_database.dart';
import '../../../services/supabase_service.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  late Future<List<Map<String, Object?>>> _addresses;

  @override
  void initState() {
    super.initState();
    _addresses = _load();
  }

  Future<List<Map<String, Object?>>> _load() async {
    if (SupabaseService.isConfigured) {
      return SupabaseService.loadAddresses();
    }
    final db = await LocalDatabase.instance.database;
    return db.query('addresses', orderBy: 'isDefault DESC, createdAt DESC');
  }

  Future<void> _setDefault(String id) async {
    if (SupabaseService.isConfigured) {
      await SupabaseService.setDefaultAddress(id);
      setState(() => _addresses = _load());
      return;
    }
    final db = await LocalDatabase.instance.database;
    await db.transaction((txn) async {
      await txn.update('addresses', {'isDefault': 0});
      await txn.update('addresses', {'isDefault': 1},
          where: 'id = ?', whereArgs: [id]);
    });
    setState(() => _addresses = _load());
  }

  Future<void> _delete(String id) async {
    if (SupabaseService.isConfigured) {
      await SupabaseService.deleteAddress(id);
      setState(() => _addresses = _load());
      return;
    }
    final db = await LocalDatabase.instance.database;
    await db.delete('addresses', where: 'id = ?', whereArgs: [id]);
    setState(() => _addresses = _load());
  }

  Future<void> _addAddress() async {
    final label = TextEditingController();
    final recipient = TextEditingController();
    final phone = TextEditingController();
    final details = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('إضافة عنوان',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: label,
                  decoration: const InputDecoration(
                      hintText: 'اسم العنوان (البيت/العمل)'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'أدخل اسم العنوان'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: recipient,
                  decoration: const InputDecoration(hintText: 'اسم المستلم'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'أدخل اسم المستلم'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: 'رقم الجوال'),
                  validator: (value) {
                    final phone = value?.trim() ?? '';
                    if (phone.isEmpty) return 'أدخل رقم الجوال';
                    final normalized =
                        phone.replaceAll(RegExp(r'[\s\-()]'), '');
                    if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(normalized)) {
                      return 'أدخل رقم جوال صحيحاً';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: details,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      hintText: 'الحي، المدينة، وصف الموقع'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'أدخل تفاصيل العنوان'
                      : null,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: const Text('حفظ العنوان'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved != true) {
      label.dispose();
      recipient.dispose();
      phone.dispose();
      details.dispose();
      return;
    }

    final id = 'address-${DateTime.now().microsecondsSinceEpoch}';
    if (SupabaseService.isConfigured) {
      await SupabaseService.saveAddress(
        id: id,
        label: label.text.trim(),
        recipient: recipient.text.trim(),
        phone: phone.text.trim(),
        details: details.text.trim(),
      );
    } else {
      final db = await LocalDatabase.instance.database;
      await db.insert(
        'addresses',
        {
          'id': id,
          'label': label.text.trim(),
          'recipient': recipient.text.trim(),
          'phone': phone.text.trim(),
          'details': details.text.trim(),
          'isDefault': 0,
          'createdAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    label.dispose();
    recipient.dispose();
    phone.dispose();
    details.dispose();
    setState(() => _addresses = _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('العناوين')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAddress,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('إضافة عنوان'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _addresses,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final addresses = snapshot.data ?? [];
          if (addresses.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لا توجد عناوين محفوظة بعد',
                    textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: addresses.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final address = addresses[index];
              final isDefault = SupabaseService.isConfigured
                  ? address['is_default'] == true
                  : address['isDefault'] == 1;
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor: isDefault
                        ? primaryColor
                        : const Color(0xFFE8F3F1),
                    foregroundColor:
                        isDefault ? Colors.white : primaryColor,
                    child: const Icon(Icons.location_on_outlined),
                  ),
                  title: Text(address['label'] as String),
                  subtitle: Text(
                    '${address['recipient']} · ${address['phone']}\n${address['details']}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'default') {
                        _setDefault(address['id'] as String);
                      }
                      if (action == 'delete') {
                        _delete(address['id'] as String);
                      }
                    },
                    itemBuilder: (_) => [
                      if (!isDefault)
                        const PopupMenuItem(
                            value: 'default', child: Text('جعله افتراضياً')),
                      const PopupMenuItem(
                          value: 'delete', child: Text('حذف العنوان')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
