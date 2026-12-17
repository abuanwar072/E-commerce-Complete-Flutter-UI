import 'package:flutter/material.dart';
import 'package:shop/constants.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  bool _personalizedRecommendations = true;
  bool _listingUpdates = true;
  bool _chatNotifications = true;
  bool _marketingMessages = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("التفضيلات"),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _personalizedRecommendations = true;
                _listingUpdates = true;
                _chatNotifications = true;
                _marketingMessages = false;
              });
            },
            child: const Text("إعادة ضبط"),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: defaultPadding),
        child: Column(
          children: [
            SwitchListTile(
              value: _personalizedRecommendations,
              onChanged: (value) =>
                  setState(() => _personalizedRecommendations = value),
              title: const Text('توصيات مخصصة'),
              subtitle: const Text('تحسين اقتراحات الإعلانات حسب اهتماماتك'),
            ),
            const Divider(height: 1),
            SwitchListTile(
              value: _listingUpdates,
              onChanged: (value) => setState(() => _listingUpdates = value),
              title: const Text('تحديثات الإعلانات'),
              subtitle: const Text('إشعارات مراجعة إعلاناتك وحالتها'),
            ),
            const Divider(height: 1),
            SwitchListTile(
              value: _chatNotifications,
              onChanged: (value) => setState(() => _chatNotifications = value),
              title: const Text('إشعارات المحادثات'),
              subtitle: const Text('تنبيه عند وصول رسالة جديدة'),
            ),
            const Divider(height: 1),
            SwitchListTile(
              value: _marketingMessages,
              onChanged: (value) => setState(() => _marketingMessages = value),
              title: const Text('رسائل ترويجية'),
              subtitle: const Text('عروض الباقات والبائعين المختارين'),
            ),
          ],
        ),
      ),
    );
  }
}
