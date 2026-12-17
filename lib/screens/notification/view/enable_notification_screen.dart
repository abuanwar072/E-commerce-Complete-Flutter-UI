import 'package:flutter/material.dart';
import 'package:shop/constants.dart';
import 'package:shop/services/local_database.dart';

class EnableNotificationScreen extends StatefulWidget {
  const EnableNotificationScreen({super.key});

  @override
  State<EnableNotificationScreen> createState() =>
      _EnableNotificationScreenState();
}

class _EnableNotificationScreenState extends State<EnableNotificationScreen> {
  bool _messages = true;
  bool _listingStatus = true;
  bool _marketing = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final db = LocalDatabase.instance;
    final messages =
        await db.getSettingBool('notifications.messages', defaultValue: true);
    final oldStatusPreference =
        await db.getSettingBool('notifications.orders', defaultValue: true);
    final listingStatus = await db.getSettingBool(
      'notifications.listings',
      defaultValue: oldStatusPreference,
    );
    final marketing =
        await db.getSettingBool('notifications.marketing', defaultValue: false);
    if (!mounted) return;
    setState(() {
      _messages = messages;
      _listingStatus = listingStatus;
      _marketing = marketing;
      _loaded = true;
    });
  }

  Future<void> _savePreferences() async {
    final db = LocalDatabase.instance;
    await db.setSettingBool('notifications.messages', _messages);
    await db.setSettingBool('notifications.listings', _listingStatus);
    await db.setSettingBool('notifications.marketing', _marketing);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.notifications_active_outlined,
                            color: primaryColor, size: 32),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'اختر التحديثات التي تريد استلامها من سوقك.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('رسائل المحادثات'),
                  subtitle: const Text('تنبيه عند وصول رسالة جديدة'),
                  value: _messages,
                  onChanged: (value) => setState(() => _messages = value),
                ),
                SwitchListTile(
                  title: const Text('حالة الإعلانات'),
                  subtitle: const Text('التنبيه عند مراجعة إعلاناتك'),
                  value: _listingStatus,
                  onChanged: (value) =>
                      setState(() => _listingStatus = value),
                ),
                SwitchListTile(
                  title: const Text('العروض والأخبار'),
                  subtitle: const Text('عروض سوقك والخدمات الجديدة'),
                  value: _marketing,
                  onChanged: (value) => setState(() => _marketing = value),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    await _savePreferences();
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('تم حفظ تفضيلات الإشعارات على هذا الجهاز'),
                      ),
                    );
                  },
                  child: const Text('حفظ التفضيلات'),
                ),
              ],
            ),
    );
  }
}
