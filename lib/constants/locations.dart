class MarketCountry {
  const MarketCountry({
    required this.code,
    required this.name,
    required this.currencyCode,
    required this.currencyLabel,
    required this.phoneCode,
    required this.cities,
    required this.phonePattern,
  });

  final String code;
  final String name;
  final String currencyCode;
  final String currencyLabel;
  final String phoneCode;
  final List<String> cities;
  final String phonePattern;

  bool isValidPhone(String value) => RegExp(phonePattern).hasMatch(value.trim());
}

const marketCountries = <MarketCountry>[
  MarketCountry(
    code: 'YE',
    name: 'اليمن',
    currencyCode: 'YER',
    currencyLabel: 'ر.ي',
    phoneCode: '+967',
    phonePattern: r'^\+9677\d{8}$',
    cities: [
      'صنعاء',
      'عدن',
      'تعز',
      'الحديدة',
      'إب',
      'حضرموت',
      'المكلا',
      'ذمار',
      'مأرب',
      'لحج',
      'أبين',
      'شبوة',
      'صعدة',
      'عمران',
      'البيضاء',
      'الجوف',
      'المحويت',
      'ريمة',
      'الضالع',
      'حجة',
      'المهرة',
      'سقطرى',
    ],
  ),
  MarketCountry(
    code: 'SA',
    name: 'السعودية',
    currencyCode: 'SAR',
    currencyLabel: 'ر.س',
    phoneCode: '+966',
    phonePattern: r'^\+9665\d{8}$',
    cities: [
      'الرياض',
      'جدة',
      'مكة المكرمة',
      'المدينة المنورة',
      'الدمام',
      'الخبر',
      'الطائف',
      'أبها',
      'تبوك',
      'بريدة',
      'القصيم',
      'حائل',
      'جازان',
      'نجران',
      'ينبع',
      'الأحساء',
      'الجبيل',
      'عرعر',
      'سكاكا',
      'الباحة',
    ],
  ),
];

MarketCountry marketCountryByCode(String code) =>
    marketCountries.firstWhere((country) => country.code == code);
