import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';

import '../models/listing_model.dart';
import 'local_database.dart';
import 'supabase_service.dart';

class MarketplaceState extends ChangeNotifier {
  MarketplaceState() {
    _load();
  }

  bool isLoading = true;
  String? loadError;
  int _loadGeneration = 0;

  final List<ListingModel> listings = [];

  final Set<String> favoriteIds = {};
  final List<ListingModel> myListings = [];

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    try {
      if (SupabaseService.isConfigured) {
        final cloudListings = await SupabaseService.loadListings();
        final cloudMyListings = await SupabaseService.loadMyListings();
        final db = await LocalDatabase.instance.database;
        await _loadUserPreferences(db);
        if (generation != _loadGeneration) return;
        listings.clear();
        myListings.clear();
        listings.addAll(cloudListings);
        myListings.addAll(cloudMyListings);
        loadError = null;
        return;
      }

      final db = await LocalDatabase.instance.database;
      final rows = await db.query('listings', orderBy: 'isFeatured DESC');
      if (generation != _loadGeneration) return;

      if (rows.isEmpty) {
        await _seedDatabase(db);
        listings
          ..clear()
          ..addAll(await _readListings(db));
      } else {
        listings
          ..clear()
          ..addAll(await _readListings(db));
      }

      myListings
        ..clear()
        ..addAll(await _readListings(db, mineOnly: true));

      await _loadLocalPreferences(db);
      if (generation != _loadGeneration) return;
      loadError = null;
    } catch (error) {
      if (generation != _loadGeneration) return;
      if (SupabaseService.isConfigured) {
        listings.clear();
        myListings.clear();
        loadError = 'تعذر الاتصال بسوقك السحابي';
      } else {
        loadError = 'تعذر تحميل البيانات المحفوظة';
      }
      debugPrint('Marketplace data load failed: $error');
    } finally {
      if (generation == _loadGeneration) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadUserPreferences(DatabaseExecutor db) async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      if (SupabaseService.isConfigured) {
        favoriteIds.clear();
      } else {
        await _loadLocalPreferences(db);
      }
      return;
    }

    final localFavorites = (await db.query('favorites'))
        .map((row) => row['listingId'] as String)
        .toSet();
    await SupabaseService.mergeLocalPreferences(
      favoriteIds: localFavorites,
    );
    final remoteFavorites = await SupabaseService.loadFavorites();
    if (SupabaseService.currentUser?.id != user.id) return;

    favoriteIds
      ..clear()
      ..addAll(remoteFavorites);
    await db.delete('favorites');
  }

  Future<void> _loadLocalPreferences(DatabaseExecutor db) async {
    final favoriteRows = await db.query('favorites');
    favoriteIds
      ..clear()
      ..addAll(favoriteRows.map((row) => row['listingId'] as String));

  }

  Future<void> _seedDatabase(Database db) async {
    final demoListings = [
      ListingModel(
        id: 'demo-phone',
        title: 'آيفون بحالة ممتازة',
        category: 'هواتف',
        location: 'الرياض',
        countryCode: 'SA',
        city: 'الرياض',
        currency: 'SAR',
        price: 3200,
        imageUrl: 'assets/screens/Product detail.png',
        description: 'جهاز مختبر ونظيف مع علبة الشاحن، الاستخدام خفيف.',
        isFeatured: true,
      ),
      ListingModel(
        id: 'demo-car',
        title: 'تويوتا موديل حديث',
        category: 'السيارات',
        location: 'جدة',
        countryCode: 'SA',
        city: 'جدة',
        currency: 'SAR',
        price: 98000,
        imageUrl: 'assets/screens/Cart_2.png',
        description: 'سيارة بحالة جيدة، صيانة دورية وكل الأوراق مكتملة.',
        isFeatured: true,
      ),
      ListingModel(
        id: 'demo-apartment',
        title: 'شقة مؤثثة للإيجار',
        category: 'العقارات',
        location: 'الدمام',
        countryCode: 'SA',
        city: 'الدمام',
        currency: 'SAR',
        price: 28000,
        imageUrl: 'assets/screens/Addresses.png',
        description: 'شقة واسعة قرب الخدمات، عقد سنوي ودعم من البائع.',
      ),
      ListingModel(
        id: 'demo-laptop',
        title: 'لابتوب للعمل والدراسة',
        category: 'الإلكترونيات',
        location: 'مكة',
        countryCode: 'SA',
        city: 'مكة المكرمة',
        currency: 'SAR',
        price: 2700,
        imageUrl: 'assets/screens/SEARCH_1.png',
        description: 'أداء قوي للاستخدام اليومي مع ضمان وملحقات أصلية.',
      ),
      ListingModel(
        id: 'demo-sofa',
        title: 'طقم جلسة جديد',
        category: 'اثاث',
        location: 'الرياض',
        countryCode: 'SA',
        city: 'الرياض',
        currency: 'SAR',
        price: 1850,
        imageUrl: 'assets/screens/Cart_1.png',
        description: 'جلسة نظيفة وفاخرة، قابل للتفاوض عند المعاينة.',
      ),
      ListingModel(
        id: 'demo-yemen-car',
        title: 'سيارة عائلية للبيع',
        category: 'السيارات',
        location: 'صنعاء',
        countryCode: 'YE',
        city: 'صنعاء',
        currency: 'YER',
        price: 8500000,
        imageUrl: 'assets/screens/Cart_2.png',
        description: 'إعلان تجريبي من سوقك في اليمن.',
      ),
    ];

    await db.transaction((txn) async {
      for (final listing in demoListings) {
        await txn.insert('listings', _listingRow(listing, isMine: false));
      }
    });
  }

  Future<List<ListingModel>> _readListings(DatabaseExecutor db,
      {bool mineOnly = false}) async {
    final rows = await db.query(
      'listings',
      where: mineOnly ? 'isMine = 1' : "status = 'approved'",
      orderBy: 'isFeatured DESC',
    );
    return rows.map((row) => _listingFromRow(row)).toList();
  }

  Map<String, Object?> _listingRow(ListingModel listing,
          {required bool isMine, String status = 'approved'}) =>
      {
        'id': listing.id,
        'title': listing.title,
        'category': listing.category,
        'location': listing.location,
        'countryCode': listing.countryCode,
        'city': listing.city.isEmpty ? listing.location : listing.city,
        'price': listing.price,
        'currency': listing.currency,
        'condition': listing.condition,
        'phoneNumber': listing.phoneNumber,
        'whatsappNumber': listing.whatsappNumber,
        'imageUrl': listing.imageUrl,
        'imageUrls': jsonEncode(
          listing.imageUrls.isEmpty
              ? (listing.imageUrl.isEmpty ? <String>[] : [listing.imageUrl])
              : listing.imageUrls,
        ),
        'description': listing.description,
        'isFeatured': listing.isFeatured ? 1 : 0,
        'isMine': isMine ? 1 : 0,
        'status': status,
      };

  ListingModel _listingFromRow(Map<String, Object?> row) {
    final rawUrls = row['imageUrls'];
    final imageUrls = rawUrls is String
        ? (jsonDecode(rawUrls) as List<dynamic>)
            .map((value) => value.toString())
            .where((value) => value.isNotEmpty)
            .toList()
        : <String>[];
    final primaryImage = row['imageUrl'] as String;
    if (imageUrls.isEmpty && primaryImage.isNotEmpty) {
      imageUrls.add(primaryImage);
    }
    return ListingModel(
      id: row['id'] as String,
      title: row['title'] as String,
      category: row['category'] as String,
      location: row['location'] as String,
      countryCode: row['countryCode'] as String? ?? 'YE',
      city: (row['city'] as String? ?? '').isEmpty
          ? row['location'] as String? ?? ''
          : row['city'] as String,
      price: row['price'] as int,
      currency: row['currency'] as String? ?? 'YER',
      condition: row['condition'] as String? ?? 'used',
      phoneNumber: row['phoneNumber'] as String? ?? '',
      whatsappNumber: row['whatsappNumber'] as String? ?? '',
      imageUrl: primaryImage,
      imageUrls: imageUrls,
      description: row['description'] as String,
      isFeatured: row['isFeatured'] == 1,
      status: row['status'] as String? ?? 'approved',
    );
  }

  List<ListingModel> get favorites {
    final result = <ListingModel>[];
    for (final listing in [...myListings, ...listings]) {
      if (favoriteIds.contains(listing.id) &&
          result.every((item) => item.id != listing.id)) {
        result.add(listing);
      }
    }
    return result;
  }

  ListingModel? listingById(String id) {
    for (final listing in [...listings, ...myListings]) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  Future<void> toggleFavorite(String id) async {
    final shouldFavorite = !favoriteIds.contains(id);
    if (SupabaseService.isConfigured) {
      await SupabaseService.setFavorite(id, shouldFavorite);
    } else {
      await _persistFavorite(id, shouldFavorite);
    }

    if (shouldFavorite) {
      favoriteIds.add(id);
    } else {
      favoriteIds.remove(id);
    }
    notifyListeners();
  }

  Future<void> _persistFavorite(String id, bool isFavorite) async {
    final db = await LocalDatabase.instance.database;
    if (isFavorite) {
      await db.insert('favorites', {'listingId': id},
          conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.delete('favorites', where: 'listingId = ?', whereArgs: [id]);
    }
  }

  Future<void> addListing(ListingModel listing) async {
    if (SupabaseService.isConfigured) {
      await SupabaseService.createListing(listing);
      myListings.insert(0, listing);
      notifyListeners();
      return;
    }
    await _persistListing(listing);
    myListings.insert(0, listing);
    notifyListeners();
  }

  Future<void> updateListing(ListingModel listing) async {
    if (SupabaseService.isConfigured) {
      await SupabaseService.updateMyPendingListing(listing);
    } else {
      final db = await LocalDatabase.instance.database;
      await db.update(
        'listings',
        _listingRow(listing, isMine: true, status: 'pending'),
        where: 'id = ?',
        whereArgs: [listing.id],
      );
    }
    await refreshListings();
  }

  Future<void> markListingSold(String id) async {
    final listing = listingById(id);
    if (listing == null || listing.status != 'approved') {
      throw StateError('Only an active listing can be marked as sold.');
    }
    if (SupabaseService.isConfigured) {
      await SupabaseService.markListingSold(id);
    } else {
      final db = await LocalDatabase.instance.database;
      final updated = await db.update(
        'listings',
        {'status': 'sold'},
        where: 'id = ? AND isMine = 1 AND status = ?',
        whereArgs: [id, 'approved'],
      );
      if (updated != 1) throw StateError('Listing could not be marked sold.');
    }
    await refreshListings();
  }

  Future<void> deleteListing(String id) async {
    if (SupabaseService.isConfigured) {
      await SupabaseService.deleteListing(id);
    } else {
      final db = await LocalDatabase.instance.database;
      await db.delete('listings', where: 'id = ?', whereArgs: [id]);
      await db.delete('favorites', where: 'listingId = ?', whereArgs: [id]);
    }
    await refreshListings();
  }

  Future<void> _persistListing(ListingModel listing) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      'listings',
      _listingRow(listing, isMine: true, status: 'pending'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> refreshListings() async {
    if (SupabaseService.isConfigured) {
      listings
        ..clear()
        ..addAll(await SupabaseService.loadListings());
      myListings
        ..clear()
        ..addAll(await SupabaseService.loadMyListings());
      loadError = null;
      notifyListeners();
      return;
    }

    final db = await LocalDatabase.instance.database;
    final approvedListings = await _readListings(db);
    listings
      ..clear()
      ..addAll(approvedListings);
    myListings
      ..clear()
      ..addAll(await _readListings(db, mineOnly: true));
    loadError = null;
    notifyListeners();
  }

  Future<void> retryLoading() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    await _load();
  }

  Future<void> refreshUserData() => _load();

  Future<void> clearSignedInUserData() async {
    myListings.clear();
    if (SupabaseService.isConfigured) {
      favoriteIds.clear();
    } else {
      final db = await LocalDatabase.instance.database;
      await _loadLocalPreferences(db);
    }
    notifyListeners();
  }

}

class MarketplaceScope extends InheritedNotifier<MarketplaceState> {
  const MarketplaceScope({
    super.key,
    required super.notifier,
    required super.child,
  });

  static MarketplaceState of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MarketplaceScope>()!
        .notifier!;
  }
}
