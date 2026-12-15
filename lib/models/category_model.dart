class CategoryModel {
  final String title;
  final String? image, svgSrc;
  final List<CategoryModel>? subCategories;

  CategoryModel({
    required this.title,
    this.image,
    this.svgSrc,
    this.subCategories,
  });
}

final List<CategoryModel> demoCategoriesWithImage = [
  CategoryModel(title: "نساء", image: "https://i.imgur.com/5M89G2P.png"),
  CategoryModel(title: "رجال", image: "https://i.imgur.com/UM3GdWg.png"),
  CategoryModel(title: "أطفال", image: "https://i.imgur.com/Lp0D6k5.png"),
  CategoryModel(title: "إكسسوارات", image: "https://i.imgur.com/3mSE5sN.png"),
];

final List<CategoryModel> demoCategories = [
  CategoryModel(
      title: "السيارات",
      svgSrc: "assets/icons/Delivery.svg",
      subCategories: [
        CategoryModel(title: "سيارات للبيع"),
        CategoryModel(title: "سيارات للإيجار"),
        CategoryModel(title: "دراجات نارية"),
        CategoryModel(title: "قطع غيار"),
      ]),
  CategoryModel(
      title: "العقارات",
      svgSrc: "assets/icons/Address.svg",
      subCategories: [
        CategoryModel(title: "شقق للإيجار"),
        CategoryModel(title: "شقق للبيع"),
        CategoryModel(title: "فلل ومنازل"),
        CategoryModel(title: "أراضي"),
      ]),
  CategoryModel(
      title: "الإلكترونيات",
      svgSrc: "assets/icons/Devices.svg",
      subCategories: [
        CategoryModel(title: "هواتف"),
        CategoryModel(title: "أجهزة كمبيوتر"),
        CategoryModel(title: "أجهزة منزلية"),
        CategoryModel(title: "كاميرات"),
      ]),
  CategoryModel(
      title: "الأثاث والديكور",
      svgSrc: "assets/icons/Product.svg",
      subCategories: [
        CategoryModel(title: "أثاث منزلي"),
        CategoryModel(title: "أجهزة المطابخ"),
        CategoryModel(title: "ديكور"),
        CategoryModel(title: "حدائق ومصايف"),
      ]),
  CategoryModel(
      title: "الموضة والجمال",
      svgSrc: "assets/icons/Man&Woman.svg",
      subCategories: [
        CategoryModel(title: "ملابس رجالية"),
        CategoryModel(title: "ملابس نسائية"),
        CategoryModel(title: "ساعات ومجوهرات"),
        CategoryModel(title: "عطور وجمال"),
      ]),
  CategoryModel(
      title: "الحيوانات",
      svgSrc: "assets/icons/Child.svg",
      subCategories: [
        CategoryModel(title: "قطط"),
        CategoryModel(title: "كلاب"),
        CategoryModel(title: "طيور"),
        CategoryModel(title: "مستلزمات الحيوانات"),
      ]),
  CategoryModel(
      title: "الوظائف",
      svgSrc: "assets/icons/User.svg",
      subCategories: [
        CategoryModel(title: "وظائف إدارية"),
        CategoryModel(title: "وظائف مبيعات"),
        CategoryModel(title: "عمل عن بُعد"),
        CategoryModel(title: "فرص تدريب"),
      ]),
  CategoryModel(
      title: "الخدمات",
      svgSrc: "assets/icons/Services.svg",
      subCategories: [
        CategoryModel(title: "خدمات منزلية"),
        CategoryModel(title: "صيانة"),
        CategoryModel(title: "تعليم وتدريب"),
        CategoryModel(title: "خدمات أعمال"),
      ]),
];
