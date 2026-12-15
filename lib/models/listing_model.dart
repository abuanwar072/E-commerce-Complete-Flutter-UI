class ListingModel {
  ListingModel({
    required this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.price,
    required this.imageUrl,
    this.city = '',
    this.currency = 'YER',
    this.condition = 'used',
    this.phoneNumber = '',
    this.whatsappNumber = '',
    this.imageUrls = const [],
    this.description = '',
    this.isFeatured = false,
    this.createdBy,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;
  final String category;
  final String location;
  final int price;
  final String city;
  final String currency;
  final String condition;
  final String phoneNumber;
  final String whatsappNumber;
  final String imageUrl;
  final List<String> imageUrls;
  final String description;
  final bool isFeatured;
  final String? createdBy;
  final DateTime createdAt;

  String get currencyLabel => switch (currency) {
        'SAR' => 'ر.س',
        'USD' => r'$',
        _ => 'ر.ي',
      };

  String get conditionLabel => condition == 'new' ? 'جديد' : 'مستعمل';

  String get formattedPrice => '$price $currencyLabel';
}
