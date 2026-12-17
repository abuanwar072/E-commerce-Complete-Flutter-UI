import 'package:flutter/material.dart';

import '../../components/network_image_with_loader.dart';
import '../../constants.dart';
import '../../models/listing_model.dart';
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
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        if (action == 'edit') {
                          await Navigator.pushNamed(
                            context,
                            addListingScreenRoute,
                            arguments: listing,
                          );
                          return;
                        }
                        if (action == 'sold') {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('تحديد الإعلان كمباع؟'),
                              content: const Text(
                                'سيظهر الإعلان بحالة تم البيع ولن يتمكن المشترون من التواصل.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('إلغاء'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text('تم البيع'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          try {
                            await state.markListingSold(listing.id);
                          } catch (error) {
                            debugPrint('Marking listing sold failed: $error');
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('تعذر تحديث حالة الإعلان. حاول مجددًا.'),
                              ),
                            );
                          }
                          return;
                        }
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
                      itemBuilder: (_) => [
                        if (listing.status == 'pending' ||
                            listing.status == 'approved')
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('تعديل الإعلان'),
                          ),
                        if (listing.status == 'approved')
                          const PopupMenuItem(
                            value: 'sold',
                            child: Text('تحديد كـ تم البيع'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('حذف الإعلان'),
                        ),
                      ],
                    ),
                    onTap: () => Navigator.pushNamed(
                      context,
                      productDetailsScreenRoute,
                      arguments: listing,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${listing.category} · ${listing.city}\n'
                          '${listing.formattedPrice}',
                          maxLines: 2,
                        ),
                        const SizedBox(height: 4),
                        Chip(
                          label: Text(_statusLabel(listing)),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: listing.isSold
                              ? const Color(0xFFB42318)
                              : listing.status == 'approved'
                                  ? const Color(0xFFE7F4EA)
                                  : const Color(0xFFFFF1C2),
                          labelStyle: TextStyle(
                            color: listing.isSold
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                ),
          ],
        ),
      ),
    );
  }

  static String _statusLabel(ListingModel listing) {
    if (listing.isSold) return 'تم البيع';
    if (listing.status == 'pending') return 'قيد المراجعة';
    if (listing.status == 'rejected') return 'مرفوض';
    return 'نشط';
  }
}
