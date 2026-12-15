import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shop/components/skleton/skelton.dart';
import 'package:shop/components/network_image_with_loader.dart';
import 'package:shop/constants.dart';
import 'package:shop/constants/locations.dart';
import 'package:shop/models/listing_model.dart';
import 'package:shop/route/route_constants.dart';
import 'package:shop/services/ad_service.dart';
import 'package:shop/services/marketplace_state.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedFilter = 0;
  String _selectedCountryCode = 'ALL';
  final _heroController = PageController(viewportFraction: 0.94);
  Timer? _heroTimer;

  static const _filters = ['الكل', 'المميزة VIP', 'الأحدث', 'الأقل سعراً'];

  @override
  void initState() {
    super.initState();
    _heroTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_heroController.hasClients) return;
      final next = ((_heroController.page ?? 0).round() + 1) % 3;
      _heroController.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = MarketplaceScope.of(context);
    final visibleListings = state.listings
        .where((listing) =>
            _selectedCountryCode == 'ALL' ||
            listing.countryCode == _selectedCountryCode)
        .toList();
    switch (_selectedFilter) {
      case 1:
        visibleListings.removeWhere((listing) => !listing.isFeatured);
      case 2:
        visibleListings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case 3:
        if (_selectedCountryCode != 'ALL') {
          visibleListings.sort((a, b) => a.price.compareTo(b.price));
        } else {
          visibleListings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }
    }
    if (_selectedFilter == 0) {
      visibleListings.sort((a, b) {
        if (a.isFeatured != b.isFeatured) return a.isFeatured ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
    }
    final categories = [
      (listingCategories[0], Icons.directions_car_filled_outlined),
      (listingCategories[1], Icons.home_work_outlined),
      (listingCategories[3], Icons.phone_android_outlined),
      (listingCategories[5], Icons.weekend_outlined),
      (listingCategories[2], Icons.devices_outlined),
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: state.refreshListings,
        color: primaryColor,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _HeroCarousel(controller: _heroController),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ('ALL', 'الكل'),
                    for (final country in marketCountries)
                      (country.code, country.name),
                  ]
                      .map(
                        (country) => Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(country.$2),
                            selected: _selectedCountryCode == country.$1,
                            onSelected: (_) => setState(
                              () => _selectedCountryCode = country.$1,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 104,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: defaultPadding),
                  children: [
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.pushNamed(
                            context,
                            searchScreenRoute,
                            arguments: {
                              'category': category.$1,
                              'countryCode': _selectedCountryCode,
                            },
                          ),
                          child: SizedBox(
                            width: 76,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(category.$2, color: primaryColor),
                                ),
                                const SizedBox(height: 5),
                                Text(category.$1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 46,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => ChoiceChip(
                    label: Text(_filters[index]),
                    selected: _selectedFilter == index,
                    selectedColor: index == 1
                        ? accentColor.withValues(alpha: 0.22)
                        : primaryColor.withValues(alpha: 0.12),
                    onSelected: (_) => setState(() => _selectedFilter = index),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedFilter == 3 && _selectedCountryCode == 'ALL'
                            ? 'حدد الدولة لترتيب السعر'
                            : _filters[_selectedFilter],
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                    Text(
                      '${visibleListings.length} إعلان',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
              sliver: state.isLoading
                  ? SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _ListingCardSkeleton(
                          key: ValueKey('listing-skeleton-$index'),
                        ),
                        childCount: 4,
                      ),
                    )
                  : visibleListings.isEmpty
                      ? const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Column(
                              children: [
                                Icon(Icons.inventory_2_outlined,
                                    size: 52, color: Colors.grey),
                                SizedBox(height: 10),
                                Text('لا توجد إعلانات متاحة حاليًا'),
                              ],
                            ),
                          ),
                        )
                      : SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                _ListingCard(listing: visibleListings[index]),
                            childCount: visibleListings.length,
                          ),
                        ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 12),
                child: Center(child: AdBanner()),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }
}

class _HeroCarousel extends StatelessWidget {
  const _HeroCarousel({required this.controller});

  final PageController controller;

  @override
  Widget build(BuildContext context) {
    const offers = [
      (
        'فرصتك تبدأ هنا',
        'أضف إعلانك واجعل آلاف المشترين يشاهدونه',
        Icons.campaign_rounded,
        [Color(0xFF0F2942), Color(0xFF315D80)],
      ),
      (
        'تميّز عن الجميع',
        'ارفع إعلانك إلى الواجهة مع باقات VIP',
        Icons.workspace_premium_rounded,
        [Color(0xFF5C3A06), Color(0xFFF59E0B)],
      ),
      (
        'صفقة جديدة بانتظارك',
        'تصفّح الإعلانات القريبة منك اليوم',
        Icons.local_offer_rounded,
        [Color(0xFF183D57), Color(0xFF47799B)],
      ),
    ];
    return SizedBox(
      height: 184,
      child: PageView.builder(
        controller: controller,
        itemCount: offers.length,
        itemBuilder: (context, index) {
          final offer = offers[index];
          return Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: InkWell(
              onTap: () => Navigator.pushNamed(
                context,
                index == 1 ? paidServicesScreenRoute : addListingScreenRoute,
              ),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: offer.$4,
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            offer.$1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            offer.$2,
                            maxLines: 2,
                            style: const TextStyle(
                              color: Colors.white70,
                              height: 1.5,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'اكتشف المزيد  ←',
                            style: TextStyle(
                              color: Color(0xFFFFD88A),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(offer.$3, size: 58, color: Colors.white70),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ListingCard extends StatefulWidget {
  const _ListingCard({required this.listing});

  final ListingModel listing;

  @override
  State<_ListingCard> createState() => _ListingCardState();
}

class _ListingCardState extends State<_ListingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heartController;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      lowerBound: 0.85,
      upperBound: 1,
      value: 1,
    );
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = MarketplaceScope.of(context);
    final listing = widget.listing;
    final isFavorite = state.favoriteIds.contains(listing.id);

    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        productDetailsScreenRoute,
        arguments: listing,
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetworkImageWithLoader(
                    listing.imageUrl,
                    radius: 0,
                  ),
                  if (listing.isFeatured)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1C2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.workspace_premium,
                                size: 14, color: Color(0xFF9A6B00)),
                            SizedBox(width: 3),
                            Text(
                              'مميز',
                              style: TextStyle(
                                color: Color(0xFF765000),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (listing.condition == 'new' && !listing.isFeatured)
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F8EE),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'جديد',
                          style: TextStyle(
                            color: Color(0xFF187044),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  PositionedDirectional(
                    bottom: 8,
                    end: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.56),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.photo_library_outlined,
                              color: Colors.white, size: 12),
                          const SizedBox(width: 3),
                          Text(
                            '${listing.imageUrls.isEmpty ? (listing.imageUrl.isEmpty ? 0 : 1) : listing.imageUrls.length}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Material(
                      color: Theme.of(context).colorScheme.surface,
                      shape: const CircleBorder(),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () async {
                          try {
                            await _heartController.reverse();
                            await state.toggleFavorite(listing.id);
                            await _heartController.forward();
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('تعذر تحديث المفضلة. حاول مجددًا.'),
                              ),
                            );
                          }
                        },
                        icon: ScaleTransition(
                          scale: _heartController,
                          child: Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFavorite
                                ? const Color(0xFFE24B5B)
                                : Colors.black54,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.formattedPrice,
                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          '${listing.city.isEmpty ? listing.location : listing.city}${listing.location != listing.city && listing.location.isNotEmpty ? ' · ${listing.location}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingCardSkeleton extends StatelessWidget {
  const _ListingCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Skeleton(radious: 0)),
            Padding(
              padding: EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(height: 14, width: 84),
                  SizedBox(height: 8),
                  Skeleton(height: 12, width: 120),
                  SizedBox(height: 8),
                  Skeleton(height: 10, width: 72),
                ],
              ),
            ),
          ],
        ),
      );
}
