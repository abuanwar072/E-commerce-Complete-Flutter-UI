import 'package:flutter/material.dart';
import 'package:shop/components/network_image_with_loader.dart';
import 'package:shop/constants.dart';
import 'package:shop/models/listing_model.dart';
import 'package:shop/route/route_constants.dart';
import 'package:shop/services/marketplace_state.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialCategory = 'الكل'});

  final String initialCategory;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  late String _category;
  String _location = 'الكل';
  String _condition = 'الكل';
  String _currency = 'الكل';
  int? _minPrice;
  int? _maxPrice;
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  String _normalize(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه');

  String _normalizeCategory(String value) {
    final normalized = _normalize(value);
    if (normalized.contains('سيارات')) return 'سيارات';
    if (normalized.contains('عقارات')) return 'عقارات';
    if (normalized.contains('الكترونيات')) return 'الكترونيات';
    if (normalized.contains('اثاث')) return 'اثاث';
    return normalized.startsWith('ال') ? normalized.substring(2) : normalized;
  }

  bool _matchesCategory(String selected, String listingCategory) {
    final selectedCategory = _normalizeCategory(selected);
    final listing = _normalizeCategory(listingCategory);
    if (listing == selectedCategory || listing.contains(selectedCategory)) {
      return true;
    }
    return selectedCategory == 'الكترونيات' &&
        (listing == 'هواتف' || listing == 'اجهزه كمبيوتر');
  }

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  Widget build(BuildContext context) {
    final state = MarketplaceScope.of(context);
    final normalizedQuery = _normalize(_query);
    final results = state.listings.where((listing) {
      final matchesQuery = normalizedQuery.isEmpty ||
          _normalize(listing.title).contains(normalizedQuery) ||
          _normalize(listing.category).contains(normalizedQuery) ||
          _normalize(listing.city).contains(normalizedQuery) ||
          _normalize(listing.location).contains(normalizedQuery) ||
          _normalize(listing.description).contains(normalizedQuery);
      final matchesCategory = _category == 'الكل' ||
          _matchesCategory(_category, listing.category);
      final matchesLocation = _location == 'الكل' || listing.city == _location;
      final matchesCondition =
          _condition == 'الكل' || listing.condition == _condition;
      final matchesCurrency =
          _currency == 'الكل' || listing.currency == _currency;
      final matchesMin = _minPrice == null || listing.price >= _minPrice!;
      final matchesMax = _maxPrice == null || listing.price <= _maxPrice!;
      return matchesQuery &&
          matchesCategory &&
          matchesLocation &&
          matchesCondition &&
          matchesCurrency &&
          matchesMin &&
          matchesMax;
    }).toList();
    results.sort((a, b) {
      if (a.isFeatured != b.isFeatured) return a.isFeatured ? -1 : 1;
      return b.price.compareTo(a.price);
    });
    final hasInvalidRange =
        _minPrice != null && _maxPrice != null && _minPrice! > _maxPrice!;
    final displayedResults = hasInvalidRange ? const <ListingModel>[] : results;
    final locations = state.listings
        .map((listing) => listing.city)
        .where((location) => location.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث والفلاتر'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: const InputDecoration(
                hintText: 'ابحث عن سيارة، هاتف، عقار...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final category in ['الكل', ...listingCategories])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<String>(
              value: _location,
              decoration: const InputDecoration(
                labelText: 'المدينة',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              items: ['الكل', ...locations]
                  .map((location) => DropdownMenuItem(
                        value: location,
                        child: Text(location),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _location = value ?? 'الكل'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String>(
              value: _condition,
              decoration: const InputDecoration(
                labelText: 'حالة المنتج',
                prefixIcon: Icon(Icons.check_circle_outline),
              ),
              items: const [
                DropdownMenuItem(value: 'الكل', child: Text('كل الحالات')),
                DropdownMenuItem(value: 'new', child: Text('جديد')),
                DropdownMenuItem(value: 'used', child: Text('مستعمل')),
              ],
              onChanged: (value) =>
                  setState(() => _condition = value ?? 'الكل'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<String>(
              value: _currency,
              decoration: const InputDecoration(
                labelText: 'العملة',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'الكل', child: Text('كل العملات')),
                DropdownMenuItem(value: 'YER', child: Text('ريال يمني')),
                DropdownMenuItem(value: 'SAR', child: Text('ريال سعودي')),
                DropdownMenuItem(value: 'USD', child: Text('دولار أمريكي')),
              ],
              onChanged: (value) => setState(() => _currency = value ?? 'الكل'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'أقل سعر',
                      suffixText: _currencyLabel,
                    ),
                    onChanged: (value) => setState(
                      () => _minPrice = int.tryParse(value.trim()),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'أعلى سعر',
                      suffixText: _currencyLabel,
                    ),
                    onChanged: (value) => setState(
                      () => _maxPrice = int.tryParse(value.trim()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hasInvalidRange
                        ? 'أقل سعر أكبر من أعلى سعر'
                        : '${displayedResults.length} نتيجة',
                    style: TextStyle(
                      color: hasInvalidRange
                          ? Theme.of(context).colorScheme.error
                          : Colors.grey,
                      fontWeight:
                          hasInvalidRange ? FontWeight.w700 : FontWeight.normal,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _query = '';
                      _category = 'الكل';
                      _location = 'الكل';
                      _condition = 'الكل';
                      _currency = 'الكل';
                      _minPrice = null;
                      _maxPrice = null;
                      _minPriceController.clear();
                      _maxPriceController.clear();
                    });
                  },
                  child: const Text('مسح الفلاتر'),
                ),
              ],
            ),
          ),
          Expanded(
            child: displayedResults.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 56,
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.45),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لا توجد نتائج مطابقة',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'جرّب قسمًا أو سعرًا مختلفًا',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: displayedResults.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final listing = displayedResults[index];
                      return ListTile(
                        tileColor: Theme.of(context).colorScheme.surface,
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            productDetailsScreenRoute,
                            arguments: listing,
                          );
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        leading: NetworkImageWithLoader(
                          listing.imageUrl,
                          radius: 8,
                          width: 64,
                          height: 64,
                        ),
                        title: Text(listing.title),
                        subtitle:
                            Text('${listing.city} • ${listing.formattedPrice}'),
                        trailing: IconButton(
                          onPressed: () async {
                            try {
                              await state.toggleFavorite(listing.id);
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
                          icon: Icon(
                            state.favoriteIds.contains(listing.id)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: Colors.red,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String get _currencyLabel => switch (_currency) {
        'SAR' => 'ر.س',
        'USD' => r'$',
        _ => 'ر.ي',
      };
}
