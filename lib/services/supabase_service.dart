import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/listing_model.dart';

class SupabaseService {
  SupabaseService._();

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => _url.isNotEmpty && _anonKey.isNotEmpty;
  static bool get isPartiallyConfigured =>
      _url.isNotEmpty != _anonKey.isNotEmpty;

  static Future<void> initialize() async {
    if (_url.isEmpty && _anonKey.isEmpty) return;
    if (_url.isEmpty || _anonKey.isEmpty) {
      throw StateError(
        'Set both SUPABASE_URL and SUPABASE_ANON_KEY to enable Supabase.',
      );
    }
    final uri = Uri.tryParse(_url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.host == 'localhost') {
      throw StateError(
        'SUPABASE_URL must be a valid HTTPS project URL.',
      );
    }
    if (_anonKey.trim().length < 20 ||
        _anonKey.contains('YOUR_') ||
        _anonKey.toLowerCase().contains('service_role')) {
      throw StateError(
        'SUPABASE_ANON_KEY must contain a publishable/anon client key.',
      );
    }

    await Supabase.initialize(url: _url, publishableKey: _anonKey);
  }

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => isConfigured ? client.auth.currentUser : null;

  static Future<void> verifyConnection() async {
    if (!isConfigured) throw StateError('Supabase is not configured.');
    await client.from('listings').select('id').limit(1);
  }

  static Future<void> signOut() async {
    if (!isConfigured) return;
    await client.auth.signOut();
  }

  static Future<bool> signIn(String email, String password) async {
    final response = await client.auth
        .signInWithPassword(email: email.trim(), password: password);
    final user = response.user;
    if (user == null) return false;
    return _isCurrentUserActive(user.id);
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    await client.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> updatePassword(String password) async {
    await client.auth.updateUser(
      UserAttributes(password: password),
    );
  }

  static Future<void> resendSignUpConfirmation(String email) async {
    await client.auth.resend(
      type: OtpType.email,
      email: email.trim(),
    );
  }

  static Future<void> sendPhoneOtp(String phone) async {
    await client.auth.signInWithOtp(phone: phone.trim());
  }

  static Future<bool> verifyPhoneOtp(String phone, String token) async {
    final response = await client.auth.verifyOTP(
      phone: phone.trim(),
      token: token.trim(),
      type: OtpType.sms,
    );
    final user = response.user;
    if (user == null) return false;
    return _isCurrentUserActive(user.id);
  }

  static Future<bool> _isCurrentUserActive(String userId) async {
    final profile = await client
        .from('profiles')
        .select('is_active')
        .eq('id', userId)
        .maybeSingle();
    if (profile == null || profile['is_active'] != true) {
      await client.auth.signOut();
      return false;
    }
    return true;
  }

  static Future<bool> signUp(String email, String password) async {
    final response =
        await client.auth.signUp(email: email.trim(), password: password);
    return response.user != null && response.session != null;
  }

  static Future<bool> get hasStaffAccess async {
    final user = currentUser;
    if (user == null) return false;
    final profile = await client
        .from('profiles')
        .select('role,is_active')
        .eq('id', user.id)
        .maybeSingle();
    return profile != null &&
        profile['is_active'] == true &&
        const {'admin', 'supervisor'}.contains(profile['role']);
  }

  static Future<Set<String>> loadFavorites() async {
    final user = currentUser;
    if (user == null) return {};
    final rows = await client
        .from('favorites')
        .select('listing_id')
        .eq('user_id', user.id);
    return rows.map((row) => row['listing_id'] as String).toSet();
  }

  static Future<Map<String, int>> loadCart() async {
    final user = currentUser;
    if (user == null) return {};
    final rows = await client
        .from('cart_items')
        .select('listing_id,quantity')
        .eq('user_id', user.id);
    return {
      for (final row in rows)
        row['listing_id'] as String: (row['quantity'] as num).toInt(),
    };
  }

  static Future<void> mergeLocalPreferences({
    required Set<String> favoriteIds,
    required Map<String, int> cart,
  }) async {
    final user = currentUser;
    if (user == null) return;

    if (favoriteIds.isNotEmpty) {
      await client.from('favorites').upsert(
            favoriteIds
                .map((id) => {'user_id': user.id, 'listing_id': id})
                .toList(),
            onConflict: 'user_id,listing_id',
            ignoreDuplicates: true,
          );
    }

    if (cart.isNotEmpty) {
      final remoteCart = await loadCart();
      await client.from('cart_items').upsert(
            cart.entries
                .map((item) => {
                      'user_id': user.id,
                      'listing_id': item.key,
                      'quantity':
                          math.max(item.value, remoteCart[item.key] ?? 0),
                      'updated_at': DateTime.now().toIso8601String(),
                    })
                .toList(),
            onConflict: 'user_id,listing_id',
          );
    }
  }

  static Future<void> setFavorite(String listingId, bool isFavorite) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in to sync favorites.');
    if (isFavorite) {
      await client.from('favorites').upsert(
        {'user_id': user.id, 'listing_id': listingId},
        onConflict: 'user_id,listing_id',
        ignoreDuplicates: true,
      );
    } else {
      await client
          .from('favorites')
          .delete()
          .eq('user_id', user.id)
          .eq('listing_id', listingId);
    }
  }

  static Future<void> setCartItem(String listingId, int quantity) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in to sync your cart.');
    await client.from('cart_items').upsert(
      {
        'user_id': user.id,
        'listing_id': listingId,
        'quantity': quantity,
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_id,listing_id',
    );
  }

  static Future<void> removeCartItem(String listingId) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in to sync your cart.');
    await client
        .from('cart_items')
        .delete()
        .eq('user_id', user.id)
        .eq('listing_id', listingId);
  }

  static Future<void> clearCart() async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in to sync your cart.');
    await client.from('cart_items').delete().eq('user_id', user.id);
  }

  static Future<List<Map<String, Object?>>> loadAddresses() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('addresses')
        .select()
        .eq('user_id', user.id)
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);
    return rows.cast<Map<String, Object?>>();
  }

  static Future<void> saveAddress({
    required String id,
    required String label,
    required String recipient,
    required String phone,
    required String details,
  }) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before saving an address.');
    await client.from('addresses').insert({
      'id': id,
      'user_id': user.id,
      'label': label,
      'recipient': recipient,
      'phone': phone,
      'details': details,
      'is_default': false,
    });
  }

  static Future<void> setDefaultAddress(String id) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before updating an address.');
    await client
        .from('addresses')
        .update({'is_default': false}).eq('user_id', user.id);
    await client
        .from('addresses')
        .update({'is_default': true})
        .eq('user_id', user.id)
        .eq('id', id);
  }

  static Future<void> deleteAddress(String id) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before deleting an address.');
    await client.from('addresses').delete().eq('user_id', user.id).eq('id', id);
  }

  static Future<List<Map<String, dynamic>>> loadConversations() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('conversations')
        .select('id,listing_id,buyer_id,seller_id,created_at,listings(title)')
        .order('created_at', ascending: false);
    return rows.cast<Map<String, dynamic>>();
  }

  static Future<List<ListingModel>> loadSellerListings(String sellerId) async {
    final rows = await client
        .from('listings')
        .select()
        .eq('created_by', sellerId)
        .eq('status', 'approved')
        .order('created_at', ascending: false);
    return rows.map(_listingFromRow).toList();
  }

  static Future<String> createOrGetConversation(String listingId) async {
    final response = await client.rpc(
      'get_or_create_conversation',
      params: {'target_listing_id': listingId},
    );
    if (response is! String) {
      throw StateError('Supabase returned an invalid conversation identifier.');
    }
    return response;
  }

  static Stream<List<Map<String, dynamic>>> watchMessages(
    String conversationId,
  ) {
    return client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at')
        .map((rows) => rows);
  }

  static Future<void> sendChatMessage(
    String conversationId,
    String body,
  ) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before sending a message.');
    await client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': user.id,
      'body': body.trim(),
    });
  }

  static Future<List<ListingModel>> loadListings({
    String? query,
    String? category,
    String? location,
    String? condition,
    String? currency,
    int? minPrice,
    int? maxPrice,
  }) async {
    var request = client.from('listings').select().eq('status', 'approved');
    if (query != null && query.trim().isNotEmpty) {
      request = request.ilike('title', '%${query.trim()}%');
    }
    if (category != null && category != 'الكل') {
      request = request.eq('category', category);
    }
    if (location != null && location != 'الكل') {
      request = request.eq('city', location);
    }
    if (condition != null && condition != 'الكل') {
      request = request.eq('condition', condition);
    }
    if (currency != null && currency != 'الكل') {
      request = request.eq('currency', currency);
    }
    if (minPrice != null) {
      request = request.gte('price', minPrice);
    }
    if (maxPrice != null) {
      request = request.lte('price', maxPrice);
    }
    final rows = await request.order('is_featured', ascending: false).order(
          'created_at',
          ascending: false,
        );
    return rows.map(_listingFromRow).toList();
  }

  static Future<List<ListingModel>> loadMyListings() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('listings')
        .select()
        .eq('created_by', user.id)
        .order('created_at', ascending: false);
    return rows.map(_listingFromRow).toList();
  }

  static Future<List<Map<String, Object?>>> loadAdminListings() async {
    final rows = await client
        .from('listings')
        .select()
        .order('created_at', ascending: false);
    return rows.cast<Map<String, Object?>>();
  }

  static Future<void> createListing(ListingModel listing) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before creating a listing.');
    await client.from('listings').insert({
      'id': listing.id,
      'title': listing.title,
      'category': listing.category,
      'location': listing.location,
      'city': listing.city.isEmpty ? listing.location : listing.city,
      'price': listing.price,
      'currency': listing.currency,
      'condition': listing.condition,
      'phone_number': listing.phoneNumber,
      'whatsapp_number': listing.whatsappNumber,
      'image_url': listing.imageUrl,
      'image_urls': listing.imageUrls.isEmpty
          ? (listing.imageUrl.isEmpty ? <String>[] : [listing.imageUrl])
          : listing.imageUrls,
      'description': listing.description,
      'created_by': user.id,
      'status': 'pending',
    });
  }

  static Future<void> updateMyPendingListing(ListingModel listing) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before editing a listing.');
    await client
        .from('listings')
        .update({
          'title': listing.title,
          'category': listing.category,
          'location': listing.location,
          'city': listing.city.isEmpty ? listing.location : listing.city,
          'price': listing.price,
          'currency': listing.currency,
          'condition': listing.condition,
          'phone_number': listing.phoneNumber,
          'whatsapp_number': listing.whatsappNumber,
          'image_url': listing.imageUrl,
          'image_urls': listing.imageUrls.isEmpty
              ? (listing.imageUrl.isEmpty ? <String>[] : [listing.imageUrl])
              : listing.imageUrls,
          'description': listing.description,
        })
        .eq('id', listing.id)
        .eq('created_by', user.id)
        .eq('status', 'pending');
  }

  static Future<String> uploadListingImage(String filePath) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before uploading an image.');
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    return uploadListingImageBytes(
      bytes,
      fileName: filePath.split(Platform.pathSeparator).last,
    );
  }

  static Future<String> uploadListingImageBytes(
    Uint8List bytes, {
    String fileName = 'listing.jpg',
  }) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before uploading an image.');
    if (bytes.isEmpty) throw ArgumentError('Listing image cannot be empty.');
    if (bytes.lengthInBytes > 10 * 1024 * 1024) {
      throw ArgumentError('Listing image must be smaller than 10 MB.');
    }

    final extension = fileName.contains('.')
        ? fileName.substring(fileName.lastIndexOf('.') + 1).toLowerCase()
        : 'jpg';
    final safeExtension =
        const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)
            ? extension
            : 'jpg';
    final objectPath =
        '${user.id}/${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    await client.storage.from('listing-images').uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(
            contentType: safeExtension == 'png'
                ? 'image/png'
                : safeExtension == 'webp'
                    ? 'image/webp'
                    : 'image/jpeg',
          ),
        );
    return client.storage.from('listing-images').getPublicUrl(objectPath);
  }

  static Future<void> moderateListing(String id, String status) async {
    await client.rpc('moderate_listing', params: {
      'target_listing_id': id,
      'target_status': status,
    });
  }

  static Future<void> setListingFeatured(String id, bool isFeatured) async {
    await client.rpc('set_listing_featured', params: {
      'target_listing_id': id,
      'featured': isFeatured,
    });
  }

  static Future<void> reportListing({
    required String listingId,
    required String reason,
    String details = '',
  }) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before reporting a listing.');
    await client.from('reports').insert({
      'listing_id': listingId,
      'reporter_id': user.id,
      'reason': reason,
      'details': details.trim(),
    });
  }

  static Future<List<Map<String, Object?>>> loadReports() async {
    if (!isConfigured) return [];
    final rows = await client
        .from('reports')
        .select(
            'id,listing_id,reporter_id,reason,details,status,created_at,listings(title)')
        .order('created_at', ascending: false);
    return rows.cast<Map<String, Object?>>();
  }

  static Future<void> updateReportStatus(String id, String status) async {
    await client.rpc('set_report_status', params: {
      'target_report_id': id,
      'target_status': status,
    });
  }

  static Future<void> deleteListing(String id) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before deleting a listing.');
    final listing = await client
        .from('listings')
        .select('image_url,image_urls')
        .eq('id', id)
        .eq('created_by', user.id)
        .maybeSingle();
    final objectPaths = _listingImageObjectPaths(listing);
    if (objectPaths.isNotEmpty) {
      await client.storage.from('listing-images').remove(objectPaths);
    }
    await client
        .from('listings')
        .delete()
        .eq('id', id)
        .eq('created_by', user.id);
  }

  static Future<void> deleteListingAsStaff(String id) async {
    if (currentUser == null || !await hasStaffAccess) {
      throw StateError('Staff access is required to delete this listing.');
    }
    final listing = await client
        .from('listings')
        .select('image_url,image_urls')
        .eq('id', id)
        .maybeSingle();
    if (listing == null) throw StateError('Listing not found.');
    final objectPaths = _listingImageObjectPaths(listing);
    if (objectPaths.isNotEmpty) {
      await client.storage.from('listing-images').remove(objectPaths);
    }
    await client.from('listings').delete().eq('id', id);
  }

  static List<String> _listingImageObjectPaths(
    Map<String, dynamic>? listing,
  ) {
    final imageUrls = <String>[
      if (listing?['image_url'] is String &&
          (listing!['image_url'] as String).isNotEmpty)
        listing['image_url'] as String,
      if (listing?['image_urls'] is List)
        for (final value in listing!['image_urls'] as List) value.toString(),
    ].toSet();
    const marker = '/storage/v1/object/public/listing-images/';
    return [
      for (final imageUrl in imageUrls)
        if (imageUrl.isNotEmpty && imageUrl.contains(marker))
          Uri.decodeFull(
            imageUrl.substring(imageUrl.indexOf(marker) + marker.length),
          ),
    ];
  }

  static Future<List<Map<String, Object?>>> loadProfiles() async {
    final rows = await client
        .from('profiles')
        .select('id,email,role,is_active,created_at')
        .order('created_at', ascending: false);
    return rows.cast<Map<String, Object?>>();
  }

  static Future<void> setProfileActive(String id, bool isActive) async {
    await client.rpc('set_profile_active', params: {
      'target_user_id': id,
      'active': isActive,
    });
  }

  static Future<List<Map<String, Object?>>> loadOrders() async {
    final rows = await client
        .from('orders')
        .select()
        .order('created_at', ascending: false);
    return rows.cast<Map<String, Object?>>();
  }

  static Future<void> setOrderStatus(String id, String status) async {
    await client.rpc('set_order_status', params: {
      'target_order_id': id,
      'target_status': status,
    });
  }

  static Future<List<Map<String, Object?>>> loadPaidServices() async {
    final rows = await client
        .from('service_catalog')
        .select()
        .eq('is_active', true)
        .order('price');
    return rows.cast<Map<String, Object?>>();
  }

  static Future<String> createServicePayment({
    required String serviceId,
    String? listingId,
    required String provider,
  }) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before buying a paid service.');
    final response = await client.rpc(
      'create_service_payment',
      params: {
        'target_service_id': serviceId,
        'target_listing_id': listingId,
        'target_provider': provider,
      },
    );
    if (response is! String) {
      throw StateError('Supabase returned an invalid payment identifier.');
    }
    return response;
  }

  static Future<List<Map<String, Object?>>> loadPaymentOrders() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('payment_orders')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return rows.cast<Map<String, Object?>>();
  }

  static Future<void> cancelPaymentOrder(String paymentId) async {
    final response = await client.rpc(
      'cancel_service_payment',
      params: {'target_payment_id': paymentId},
    );
    if (response != null) {
      throw StateError('Supabase returned an unexpected payment response.');
    }
  }

  static Future<void> createOrderFromCart() async {
    final response = await client.rpc('create_order_from_cart');
    if (response is! String) {
      throw StateError('Supabase returned an invalid order identifier.');
    }
  }

  static ListingModel _listingFromRow(Map<String, dynamic> row) => ListingModel(
        id: row['id'] as String,
        title: row['title'] as String,
        category: row['category'] as String,
        location: row['location'] as String,
        city: (row['city'] as String? ?? '').isEmpty
            ? row['location'] as String? ?? ''
            : row['city'] as String,
        price: (row['price'] as num).toInt(),
        currency: row['currency'] as String? ?? 'YER',
        condition: row['condition'] as String? ?? 'used',
        phoneNumber: row['phone_number'] as String? ?? '',
        whatsappNumber: row['whatsapp_number'] as String? ?? '',
        imageUrl: row['image_url'] as String? ?? '',
        imageUrls: (row['image_urls'] is List)
            ? (row['image_urls'] as List)
                .map((value) => value.toString())
                .where((value) => value.isNotEmpty)
                .toList()
            : (row['image_url'] as String? ?? '').isEmpty
                ? const <String>[]
                : [row['image_url'] as String],
        description: row['description'] as String? ?? '',
        isFeatured: row['is_featured'] as bool? ?? false,
        createdBy: row['created_by'] as String?,
        createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
      );
}
