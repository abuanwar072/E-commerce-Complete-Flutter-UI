import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shop/components/network_image_with_loader.dart';
import 'package:shop/constants.dart';
import 'package:shop/constants/locations.dart';
import 'package:shop/models/listing_model.dart';
import 'package:shop/route/route_constants.dart';
import 'package:shop/services/marketplace_state.dart';
import 'package:shop/services/supabase_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialCategory = 'الكل',
    this.initialCountryCode = 'ALL',
  });

  final String initialCategory;
  final String initialCountryCode;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  late String _category;
  String _location = 'الكل';
  String _countryCode = 'ALL';
  String _priceCurrencyLabel = 'حدد الدولة';
  String _condition = 'الكل';
  int? _minPrice;
  int? _maxPrice;
  List<ListingModel> _remoteResults = [];
  Timer? _searchTimer;
  int _requestId = 0;
  bool _isSearching = false;
  String? _searchError;
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();

  @override
  void dispose() {
    _searchTimer?.cancel();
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
    _countryCode = widget.initialCountryCode;
    if (_countryCode != 'ALL') {
      _priceCurrencyLabel = marketCountryByCode(_countryCode).currencyLabel;
    }
    _scheduleRemoteSearch(Duration.zero);
  }

  void _scheduleRemoteSearch([
    Duration delay = const Duration(milliseconds: 300),
  ]) {
    if (!SupabaseService.isConfigured) return;
    _requestId++;
    _searchTimer?.cancel();
    _searchTimer = Timer(delay, _searchRemote);
  }

  Future<void> _searchRemote() async {
    final requestId = ++_requestId;
    setState(() {
      _isSearching = true;
      _searchError = null;
    });
    try {
      final results = await SupabaseService.loadListings(
        query: _query,
        category: _category == 'الكل' ? null : _category,
        countryCode: _countryCode == 'ALL' ? null : _countryCode,
        city: _location == 'الكل' ? null : _location,
        condition: _condition == 'الكل' ? null : _condition,
        minPrice: _countryCode == 'ALL' ? null : _minPrice,
        maxPrice: _countryCode == 'ALL' ? null : _maxPrice,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _remoteResults = results;
        _isSearching = false;
      });
    } catch (error) {
      debugPrint('Cloud listing search failed: $error');
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _searchError = 'تعذر البحث الآن. تحقق من الاتصال وحاول مجددًا.';
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = MarketplaceScope.of(context);
    final normalizedQuery = _normalize(_query);
    final localResults = state.listings.where((listing) {
      final matchesQuery = normalizedQuery.isEmpty ||
          _normalize(listing.title).contains(normalizedQuery) ||
          _normalize(listing.category).contains(normalizedQuery) ||
          _normalize(listing.city).contains(normalizedQuery) ||
          _normalize(listing.location).contains(normalizedQuery) ||
          _normalize(listing.description).contains(normalizedQuery);
      final matchesCategory = _category == 'الكل' ||
          _matchesCategory(_category, listing.category);
      final matchesLocation = _location == 'الكل' || listing.city == _location;
      final matchesCountry =
          _countryCode == 'ALL' || listing.countryCode == _countryCode;
      final matchesCondition =
          _condition == 'الكل' || listing.condition == _condition;
      final matchesMin = _countryCode == 'ALL' ||
          _minPrice == null ||
          listing.price >= _minPrice!;
      final matchesMax = _countryCode == 'ALL' ||
          _maxPrice == null ||
          listing.price <= _maxPrice!;
      return matchesQuery &&
          matchesCategory &&
          matchesLocation &&
          matchesCountry &&
          matchesCondition &&
          matchesMin &&
          matchesMax;
    }).toList();
    final displayedResults = SupabaseService.isConfigured
        ? _remoteResults
        : localResults;
    if (!SupabaseService.isConfigured) {
      displayedResults.sort((a, b) {
        if (a.isFeatured != b.isFeatured) return a.isFeatured ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
    }
    final hasInvalidRange =
        _minPrice != null && _maxPrice != null && _minPrice! > _maxPrice!;
    final visibleResults =
        hasInvalidRange ? const <ListingModel>[] : displayedResults;
    final locations = _countryCode == 'ALL'
        ? marketCountries.expand((country) => country.cities).toSet().toList()
        : marketCountryByCode(_countryCode).cities;

    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث والفلاتر'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() => _query = value.trim());
                _scheduleRemoteSearch();
              },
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
                      onSelected: (_) {
                        setState(() => _category = category);
                        _scheduleRemoteSearch();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<String>(
              value: _countryCode,
              decoration: const InputDecoration(
                labelText: 'الدولة',
                prefixIcon: Icon(Icons.public_outlined),
              ),
              items: [
                const DropdownMenuItem(value: 'ALL', child: Text('كل الدول')),
                for (final country in marketCountries)
                  DropdownMenuItem(
                    value: country.code,
                    child: Text(country.name),
                  ),
              ],
              onChanged: (value) {
                setState(() {
                  _countryCode = value ?? 'ALL';
                  _location = 'الكل';
                  if (_countryCode != 'ALL') {
                    final country = marketCountryByCode(_countryCode);
                    _minPriceController.clear();
                    _maxPriceController.clear();
                    _minPrice = null;
                    _maxPrice = null;
                    _priceCurrencyLabel = country.currencyLabel;
                  } else {
                    _priceCurrencyLabel = 'حدد الدولة';
                  }
                });
                _scheduleRemoteSearch();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<String>(
              value: _location,
              decoration: const InputDecoration(
                labelText: 'المدينة / المحافظة',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              items: ['الكل', ...locations]
                  .map((location) => DropdownMenuItem(
                        value: location,
                        child: Text(location),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() => _location = value ?? 'الكل');
                _scheduleRemoteSearch();
              },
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
              onChanged: (value) {
                setState(() => _condition = value ?? 'الكل');
                _scheduleRemoteSearch();
              },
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
                      suffixText: _priceCurrencyLabel,
                    ),
                    onChanged: (value) {
                      setState(() => _minPrice = int.tryParse(value.trim()));
                      _scheduleRemoteSearch();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'أعلى سعر',
                      suffixText: _priceCurrencyLabel,
                    ),
                    onChanged: (value) {
                      setState(() => _maxPrice = int.tryParse(value.trim()));
                      _scheduleRemoteSearch();
                    },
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
                        : SupabaseService.isConfigured && _isSearching
                            ? 'جارٍ البحث...'
                            : SupabaseService.isConfigured && _searchError != null
                                ? _searchError!
                                : _countryCode == 'ALL' &&
                                        (_minPrice != null || _maxPrice != null)
                                    ? 'حدد الدولة لتطبيق نطاق السعر'
                                    : '${visibleResults.length} نتيجة',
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
                      _countryCode = 'ALL';
                      _condition = 'الكل';
                      _minPrice = null;
                      _maxPrice = null;
                      _priceCurrencyLabel = 'حدد الدولة';
                      _minPriceController.clear();
                      _maxPriceController.clear();
                    });
                    _scheduleRemoteSearch();
                  },
                  child: const Text('مسح الفلاتر'),
                ),
              ],
            ),
          ),
          Expanded(
            child: SupabaseService.isConfigured && _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _searchError != null && SupabaseService.isConfigured
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_searchError!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _searchRemote,
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      )
                    : visibleResults.isEmpty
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
                    itemCount: visibleResults.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final listing = visibleResults[index];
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

}
