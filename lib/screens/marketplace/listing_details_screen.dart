import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../components/network_image_with_loader.dart';
import '../../constants.dart';
import '../../models/listing_model.dart';
import '../../route/route_constants.dart';
import '../../services/ad_service.dart';
import '../../services/app_feedback.dart';
import '../../services/marketplace_state.dart';
import '../../services/supabase_service.dart';
import 'chat_screen.dart';

class ListingDetailsScreen extends StatelessWidget {
  const ListingDetailsScreen({super.key, required this.listing});

  final ListingModel listing;

  @override
  Widget build(BuildContext context) {
    final images = listing.imageUrls.isEmpty
        ? (listing.imageUrl.isEmpty ? <String>[] : [listing.imageUrl])
        : listing.imageUrls;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: const Text('تفاصيل الإعلان'),
            actions: [
              IconButton(
                tooltip: 'مشاركة الإعلان',
                onPressed: () => _share(context),
                icon: const Icon(Icons.share_outlined),
              ),
              IconButton(
                tooltip: 'إبلاغ عن الإعلان',
                onPressed: () => _report(context),
                icon: const Icon(Icons.flag_outlined),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: _ListingImageGallery(images: images),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(defaultPadding),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (listing.isSold)
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Chip(
                      avatar: Icon(Icons.sell_outlined, color: Colors.white),
                      label: Text(
                        'تم البيع',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      backgroundColor: Color(0xFFB42318),
                      side: BorderSide.none,
                    ),
                  ),
                if (listing.isFeatured)
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Chip(
                      avatar: Icon(Icons.workspace_premium,
                          color: Color(0xFF9A6B00), size: 18),
                      label: Text('إعلان مميز'),
                      backgroundColor: Color(0xFFFFF1C2),
                      side: BorderSide.none,
                    ),
                  ),
                Text(
                  listing.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  listing.formattedPrice,
                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      _SpecificationRow(
                        label: 'القسم',
                        value: listing.category,
                        icon: Icons.category_outlined,
                      ),
                      _SpecificationRow(
                        label: 'المحافظة',
                        value: listing.city,
                        icon: Icons.location_on_outlined,
                      ),
                      _SpecificationRow(
                        label: 'الحي / المنطقة',
                        value: listing.location,
                        icon: Icons.place_outlined,
                      ),
                      _SpecificationRow(
                        label: 'الحالة',
                        value: listing.conditionLabel,
                        icon: Icons.check_circle_outline,
                      ),
                      _SpecificationRow(
                        label: 'العملة',
                        value: listing.currencyLabel,
                        icon: Icons.payments_outlined,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                if (listing.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Text('الوصف',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          )),
                  const SizedBox(height: 8),
                  Text(listing.description,
                      style: const TextStyle(height: 1.6)),
                ],
                const SizedBox(height: 22),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8F3F1),
                    child: Icon(Icons.person_outline, color: primaryColor),
                  ),
                  title: const Text('البائع'),
                  subtitle: const Text('عرض الملف الشخصي وإعلانات البائع'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: listing.createdBy == null
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => SellerProfileScreen(
                                sellerId: listing.createdBy!,
                              ),
                            ),
                          ),
                ),
                if (listing.phoneNumber.isNotEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.call_outlined,
                          color: Color(0xFF16834A)),
                      title: const Text('رقم المعلن'),
                      subtitle: Text(listing.phoneNumber),
                      trailing: IconButton(
                        tooltip: 'نسخ الرقم',
                        icon: const Icon(Icons.copy_rounded),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: listing.phoneNumber),
                          );
                          if (context.mounted) {
                            AppFeedback.success(context, 'تم نسخ رقم المعلن');
                          }
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 84),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const AdBanner(),
          if (listing.isSold)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: null,
                  child: Text('تم البيع — التواصل غير متاح'),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16834A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _launchContact(
                      context,
                      Uri(scheme: 'tel', path: listing.phoneNumber.trim()),
                      'رقم الهاتف غير متوفر',
                    ),
                    icon: const Icon(Icons.call_outlined),
                    label: const Text('اتصال'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1E9B58),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _openWhatsApp(context),
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('واتساب'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ChatScreen(listing: listing),
                      ),
                    ),
                    icon: const Icon(Icons.forum_outlined),
                    label: const Text('دردشة'),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }

  Future<void> _share(BuildContext context) async {
    try {
      await Share.share(
        '${listing.title}\n${listing.formattedPrice} · ${listing.city}\n${listing.description}',
        subject: listing.title,
      );
    } catch (error) {
      debugPrint('Sharing listing failed: $error');
      if (context.mounted) _showMessage(context, 'تعذرت مشاركة الإعلان');
    }
  }

  Future<void> _launchContact(
    BuildContext context,
    Uri uri,
    String missingMessage,
  ) async {
    if (uri.path.trim().isEmpty) {
      _showMessage(context, missingMessage);
      return;
    }
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        _showMessage(context, 'تعذر فتح تطبيق الاتصال');
      }
    } catch (error) {
      debugPrint('Opening contact application failed: $error');
      if (context.mounted) _showMessage(context, 'تعذر فتح تطبيق الاتصال');
    }
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final number = listing.whatsappNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (number.isEmpty) {
      _showMessage(context, 'رقم واتساب غير متوفر');
      return;
    }
    final text =
        Uri.encodeComponent('مرحباً، أنا مهتم بإعلان: ${listing.title}');
    await _launchContact(
      context,
      Uri.parse('https://wa.me/$number?text=$text'),
      'رقم واتساب غير متوفر',
    );
  }

  Future<void> _report(BuildContext context) async {
    if (SupabaseService.currentUser == null) {
      if (SupabaseService.isConfigured) {
        Navigator.pushNamed(
          context,
          logInScreenRoute,
          arguments: <String, Object?>{
            'redirectRoute': productDetailsScreenRoute,
            'redirectArguments': listing,
          },
        );
      } else {
        _showMessage(context, 'تسجيل الدخول إلى سوقك للإبلاغ عن الإعلان');
      }
      return;
    }
    const reasons = [
      'معلومات مضللة',
      'إعلان مكرر',
      'محتوى غير مناسب',
      'احتيال أو نشاط مشبوه',
      'سبب آخر',
    ];
    var reason = reasons.first;
    final detailsController = TextEditingController();
    final reportDetails = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('الإبلاغ عن الإعلان'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reason,
                items: reasons
                    .map((item) =>
                        DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) =>
                    setDialogState(() => reason = value ?? reason),
                decoration: const InputDecoration(labelText: 'سبب البلاغ'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: detailsController,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'تفاصيل إضافية (اختياري)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                (reason, detailsController.text.trim()),
              ),
              child: const Text('إرسال البلاغ'),
            ),
          ],
        ),
      ),
    );
    detailsController.dispose();
    if (reportDetails == null || !context.mounted) return;
    try {
      await SupabaseService.reportListing(
        listingId: listing.id,
        reason: reportDetails.$1,
        details: reportDetails.$2,
      );
      if (context.mounted) {
        AppFeedback.success(context, 'تم إرسال البلاغ للمراجعة');
      }
    } catch (error) {
      debugPrint('Listing report failed: $error');
      if (context.mounted) {
        AppFeedback.error(context, 'تعذر إرسال البلاغ. حاول مجددًا.');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    AppFeedback.error(context, message);
  }
}

class _SpecificationRow extends StatelessWidget {
  const _SpecificationRow({
    required this.label,
    required this.value,
    required this.icon,
    this.isLast = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
              title: Text(label, style: Theme.of(context).textTheme.bodySmall),
              trailing: Text(
                value.isEmpty ? '—' : value,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (!isLast) const Divider(height: 1),
          ],
        ),
      );
}

class _ListingImageGallery extends StatefulWidget {
  const _ListingImageGallery({required this.images});

  final List<String> images;

  @override
  State<_ListingImageGallery> createState() => _ListingImageGalleryState();
}

class _ListingImageGalleryState extends State<_ListingImageGallery> {
  late final PageController _controller;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return const AspectRatio(
        aspectRatio: 1.15,
        child: ColoredBox(
          color: Color(0xFFF2F2F2),
          child: Icon(Icons.image_not_supported_outlined, size: 56),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 1.15,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.images.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => _FullScreenImageGallery(
                    images: widget.images,
                    initialIndex: index,
                  ),
                ),
              ),
              child: Hero(
                tag: 'listing-image-${widget.images[index]}',
                child: NetworkImageWithLoader(
                  widget.images[index],
                  radius: 0,
                  width: double.infinity,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_currentPage + 1} / ${widget.images.length}  ·  تكبير',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenImageGallery extends StatefulWidget {
  const _FullScreenImageGallery({
    required this.images,
    required this.initialIndex,
  });

  final List<String> images;
  final int initialIndex;

  @override
  State<_FullScreenImageGallery> createState() =>
      _FullScreenImageGalleryState();
}

class _FullScreenImageGalleryState extends State<_FullScreenImageGallery> {
  late final PageController _controller;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text('${_currentPage + 1} / ${widget.images.length}'),
        ),
        body: PageView.builder(
          controller: _controller,
          itemCount: widget.images.length,
          onPageChanged: (index) => setState(() => _currentPage = index),
          itemBuilder: (context, index) => Center(
            child: Hero(
              tag: 'listing-image-${widget.images[index]}',
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: NetworkImageWithLoader(
                  widget.images[index],
                  radius: 0,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ),
      );
}

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key, required this.sellerId});

  final String sellerId;

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  Future<_SellerProfileData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<_SellerProfileData> _load() async {
    if (SupabaseService.isConfigured) {
      final profile =
          await SupabaseService.loadSellerProfile(widget.sellerId);
      final listings =
          await SupabaseService.loadSellerListings(widget.sellerId);
      return _SellerProfileData(
        profile: profile,
        listings: listings,
      );
    }
    final listings = MarketplaceScope.of(context)
        .listings
        .where((listing) => listing.createdBy == widget.sellerId)
        .toList();
    return _SellerProfileData(
      profile: null,
      listings: listings,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ملف البائع')),
        body: FutureBuilder<_SellerProfileData>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('تعذر تحميل ملف البائع'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            final profile = data.profile ?? const <String, Object?>{};
            final name = (profile['full_name'] as String? ?? '').trim();
            final avatarUrl = profile['avatar_url'] as String? ?? '';
            final isVerified = profile['is_verified'] == true;
            final averageRating =
                (profile['average_rating'] as num?)?.toStringAsFixed(1) ??
                    '0.0';
            final reviewCount =
                (profile['review_count'] as num?)?.toInt() ?? 0;
            final firstListingId =
                data.listings.isEmpty ? null : data.listings.first.id;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 38,
                          backgroundImage: avatarUrl.isEmpty
                              ? null
                              : NetworkImage(avatarUrl),
                          child: avatarUrl.isEmpty
                              ? const Icon(Icons.person_outline, size: 38)
                              : null,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                name.isEmpty ? 'بائع سوقك' : name,
                                style: Theme.of(context).textTheme.titleLarge,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isVerified) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified,
                                color: Color(0xFF1976D2),
                                size: 20,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text('⭐ $averageRating · $reviewCount تقييم'),
                        Text('${data.listings.length} إعلان نشط'),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.pushNamed(
                            context,
                            productReviewsScreenRoute,
                            arguments: {
                              'sellerId': widget.sellerId,
                              'listingId': firstListingId,
                            },
                          ),
                          icon: const Icon(Icons.star_outline),
                          label: const Text('عرض التقييمات'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'الإعلانات النشطة',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (data.listings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(child: Text('لا توجد إعلانات منشورة')),
                  )
                else
                  for (final listing in data.listings)
                    Card(
                      child: ListTile(
                        leading: NetworkImageWithLoader(
                          listing.imageUrl,
                          radius: 8,
                          width: 56,
                          height: 56,
                        ),
                        title: Text(listing.title),
                        subtitle: Text(
                          '${listing.city} · ${listing.formattedPrice}',
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ListingDetailsScreen(listing: listing),
                          ),
                        ),
                      ),
                    ),
                const AdBanner(),
              ],
            );
          },
        ),
      );
}

class _SellerProfileData {
  const _SellerProfileData({
    required this.profile,
    required this.listings,
  });

  final Map<String, Object?>? profile;
  final List<ListingModel> listings;
}
