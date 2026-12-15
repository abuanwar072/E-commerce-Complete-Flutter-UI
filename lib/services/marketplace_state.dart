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
  final Map<String, int> cart = {};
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
        cart.clear();
      } else {
        await _loadLocalPreferences(db);
      }
      return;
    }

    final localFavorites = (await db.query('favorites'))
        .map((row) => row['listingId'] as String)
        .toSet();
    final localCartRows = await db.query('cart');
    final localCart = {
      for (final row in localCartRows)
        row['listingId'] as String: row['quantity'] as int,
    };

    await SupabaseService.mergeLocalPreferences(
      favoriteIds: localFavorites,
      cart: localCart,
    );
    final remoteFavorites = await SupabaseService.loadFavorites();
    final remoteCart = await SupabaseService.loadCart();
    if (SupabaseService.currentUser?.id != user.id) return;

    favoriteIds
      ..clear()
      ..addAll(remoteFavorites);
    cart
      ..clear()
      ..addAll(remoteCart);
    await db.delete('favorites');
    await db.delete('cart');
  }

  Future<void> _loadLocalPreferences(DatabaseExecutor db) async {
    final favoriteRows = await db.query('favorites');
    favoriteIds
      ..clear()
      ..addAll(favoriteRows.map((row) => row['listingId'] as String));

    final cartRows = await db.query('cart');
    cart
      ..clear()
      ..addEntries(cartRows.map(
        (row) => MapEntry(row['listingId'] as String, row['quantity'] as int),
      ));
  }

  Future<void> _seedDatabase(Database db) async {
    final demoListings = [
      ListingModel(
        id: 'demo-phone',
        title: 'آيفون بحالة ممتازة',
        category: 'هواتف',
        location: 'الرياض',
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
        price: 28000,
        imageUrl: 'assets/screens/Addresses.png',
        description: 'شقة واسعة قرب الخدمات، عقد سنوي ودعم من البائع.',
      ),
      ListingModel(
        id: 'demo-laptop',
        title: 'لابتوب للعمل والدراسة',
        category: 'الإلكترونيات',
        location: 'مكة',
        price: 2700,
        imageUrl: 'assets/screens/SEARCH_1.png',
        description: 'أداء قوي للاستخدام اليومي مع ضمان وملحقات أصلية.',
      ),
      ListingModel(
        id: 'demo-sofa',
        title: 'طقم جلسة جديد',
        category: 'اثاث',
        location: 'الرياض',
        price: 1850,
        imageUrl: 'assets/screens/Cart_1.png',
        description: 'جلسة نظيفة وفاخرة، قابل للتفاوض عند المعاينة.',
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

  int get cartCount => cart.values.fold(0, (sum, quantity) => sum + quantity);

  ListingModel? listingById(String id) {
    for (final listing in [...listings, ...myListings]) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  int get cartTotal => cart.entries.fold(
        0,
        (sum, entry) {
          final listing = listingById(entry.key);
          return sum + (listing?.price ?? 0) * entry.value;
        },
      );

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

  Future<void> addToCart(ListingModel listing) async {
    final quantity = (cart[listing.id] ?? 0) + 1;
    if (SupabaseService.isConfigured && SupabaseService.currentUser != null) {
      await SupabaseService.setCartItem(listing.id, quantity);
    } else {
      await _persistCartItem(listing.id, quantity);
    }
    cart[listing.id] = quantity;
    notifyListeners();
  }

  Future<void> removeFromCart(String id) async {
    if (SupabaseService.isConfigured && SupabaseService.currentUser != null) {
      await SupabaseService.removeCartItem(id);
    } else {
      await _persistRemoveCartItem(id);
    }
    cart.remove(id);
    notifyListeners();
  }

  Future<void> setCartQuantity(String id, int quantity) async {
    if (quantity < 1 || quantity > 99) return;
    if (SupabaseService.isConfigured && SupabaseService.currentUser != null) {
      await SupabaseService.setCartItem(id, quantity);
    } else {
      await _persistCartItem(id, quantity);
    }
    cart[id] = quantity;
    notifyListeners();
  }

  Future<void> _persistCartItem(String id, int quantity) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      'cart',
      {'listingId': id, 'quantity': quantity},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _persistRemoveCartItem(String id) async {
    final db = await LocalDatabase.instance.database;
    await db.delete('cart', where: 'listingId = ?', whereArgs: [id]);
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

  Future<void> deleteListing(String id) async {
    if (SupabaseService.isConfigured) {
      await SupabaseService.deleteListing(id);
    } else {
      final db = await LocalDatabase.instance.database;
      await db.delete('listings', where: 'id = ?', whereArgs: [id]);
      await db.delete('favorites', where: 'listingId = ?', whereArgs: [id]);
      await db.delete('cart', where: 'listingId = ?', whereArgs: [id]);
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
      cart.clear();
    } else {
      final db = await LocalDatabase.instance.database;
      await _loadLocalPreferences(db);
    }
    notifyListeners();
  }

  Future<void> placeOrder() async {
    if (cart.isEmpty) return;
    final items = [...listings, ...myListings]
        .where((listing) => cart.containsKey(listing.id))
        .toList();
    final titles = items.map((listing) => listing.title).join('، ');
    if (SupabaseService.isConfigured) {
      await SupabaseService.createOrderFromCart();
      cart.clear();
      notifyListeners();
      return;
    }

    final db = await LocalDatabase.instance.database;
    await db.insert(
      'orders',
      {
        'id': 'order-${DateTime.now().millisecondsSinceEpoch}',
        'title': titles.isEmpty ? 'طلب سوقك' : titles,
        'status': 'قيد المراجعة',
        'createdAt': DateTime.now().toIso8601String(),
        'total': cartTotal,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.delete('cart');
    cart.clear();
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
