import 'package:flutter/material.dart';

import '../../components/network_image_with_loader.dart';
import '../../constants.dart';
import '../../route/route_constants.dart';
import '../../services/marketplace_state.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = MarketplaceScope.of(context);
    final listings = state.myListings;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: state.refreshListings,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(defaultPadding),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'إعلاناتي',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, addListingScreenRoute),
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة إعلان'),
                ),
              ],
            ),
            if (listings.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 80),
                child: Column(
                  children: [
                    Icon(Icons.inventory_2_outlined,
                        size: 56, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('لا توجد إعلانات بعد'),
                    SizedBox(height: 4),
                    Text('أضف إعلانك الأول ليظهر هنا'),
                  ],
                ),
              )
            else
              for (final listing in listings)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(10),
                    leading: SizedBox(
                      width: 64,
                      height: 64,
                      child: NetworkImageWithLoader(
                        listing.imageUrl,
                        radius: 8,
                      ),
                    ),
                    title: Text(
                      listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${listing.category} · ${listing.city}\n${listing.formattedPrice}',
                      maxLines: 2,
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        if (action != 'delete') return;
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('حذف الإعلان؟'),
                            content: const Text(
                                'سيتم حذف الإعلان نهائيًا من حسابك.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('إلغاء'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('حذف'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                        try {
                          await state.deleteListing(listing.id);
                        } catch (_) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تعذر حذف الإعلان. حاول مجددًا.'),
                            ),
                          );
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('حذف الإعلان'),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
