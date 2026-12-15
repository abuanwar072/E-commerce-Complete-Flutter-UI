import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../models/listing_model.dart';
import '../../route/route_constants.dart';
import '../../services/app_feedback.dart';
import '../../services/marketplace_state.dart';
import '../../services/supabase_service.dart';

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _location = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _description = TextEditingController();
  String _category = 'هواتف';
  String _city = 'صنعاء';
  String _currency = 'YER';
  String _condition = 'used';
  String _imageUrl = '';
  final List<XFile> _pickedImages = [];
  final List<Uint8List> _imageBytes = [];
  bool _isPickingImage = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _location.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إضافة إعلان'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            InkWell(
              onTap: _isPickingImage
                  ? null
                  : () async {
                      if (_pickedImages.length >= 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('الحد الأقصى 6 صور للإعلان'),
                          ),
                        );
                        return;
                      }
                      setState(() => _isPickingImage = true);
                      try {
                        final files = await ImagePicker().pickMultiImage(
                          imageQuality: 78,
                          maxWidth: 1600,
                          maxHeight: 1600,
                        );
                        if (!mounted) return;
                        final available =
                            files.take(6 - _pickedImages.length).toList();
                        final bytes = <Uint8List>[];
                        for (final file in available) {
                          bytes.add(await file.readAsBytes());
                        }
                        if (!mounted) return;
                        setState(() {
                          _pickedImages.addAll(available);
                          _imageBytes.addAll(bytes);
                          if (_pickedImages.isNotEmpty) {
                            _imageUrl = _pickedImages.first.path;
                          }
                        });
                      } catch (error) {
                        debugPrint('Picking listing images failed: $error');
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تعذر فتح معرض الصور. حاول مجددًا.'),
                          ),
                        );
                      } finally {
                        if (mounted) {
                          setState(() => _isPickingImage = false);
                        }
                      }
                    },
              child: Container(
                height: 170,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _isPickingImage
                    ? const Center(child: CircularProgressIndicator())
                    : _imageBytes.isEmpty
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 40),
                              SizedBox(height: 8),
                              Text('إضافة صور الإعلان'),
                            ],
                          )
                        : ReorderableListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.all(10),
                            itemCount: _imageBytes.length,
                            onReorder: (oldIndex, newIndex) {
                              setState(() {
                                if (newIndex > oldIndex) newIndex--;
                                final picked = _pickedImages.removeAt(oldIndex);
                                final bytes = _imageBytes.removeAt(oldIndex);
                                _pickedImages.insert(newIndex, picked);
                                _imageBytes.insert(newIndex, bytes);
                                _imageUrl = _pickedImages.first.path;
                              });
                            },
                            itemBuilder: (context, index) => Stack(
                              key: ValueKey(
                                  '${_pickedImages[index].path}-$index'),
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    _imageBytes[index],
                                    width: 150,
                                    height: 150,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  bottom: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(
                                      Icons.drag_indicator_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  left: 4,
                                  child: Material(
                                    color: Colors.black54,
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'حذف الصورة',
                                      onPressed: () => setState(() {
                                        _pickedImages.removeAt(index);
                                        _imageBytes.removeAt(index);
                                        _imageUrl = _pickedImages.isEmpty
                                            ? ''
                                            : _pickedImages.first.path;
                                      }),
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(height: 10),
            Text(
              'اسحب الصور لترتيبها حسب رغبتك',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            const _FormSectionTitle(
              title: 'معلومات الإعلان',
              subtitle: 'أضف التفاصيل التي تساعد المشتري على الاختيار',
              icon: Icons.description_outlined,
            ),
            TextFormField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'عنوان الإعلان',
                hintText: 'مثال: آيفون بحالة ممتازة',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'أدخل العنوان';
                if (text.length < 5) return 'العنوان قصير جدًا';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'القسم'),
              items: const [
                'السيارات',
                'العقارات',
                'الإلكترونيات',
                'هواتف',
                'أجهزة كمبيوتر',
                'الأثاث والديكور',
                'الموضة والجمال',
                'الحيوانات',
                'الوظائف',
                'الخدمات',
                'ساعات',
              ]
                  .map((category) =>
                      DropdownMenuItem(value: category, child: Text(category)))
                  .toList(),
              onChanged: (value) =>
                  setState(() => _category = value ?? _category),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _city,
              decoration: const InputDecoration(labelText: 'المحافظة'),
              items: const [
                'صنعاء',
                'عدن',
                'تعز',
                'حضرموت',
                'إب',
                'الحديدة',
                'مأرب',
                'ذمار',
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
              ]
                  .map((city) =>
                      DropdownMenuItem(value: city, child: Text(city)))
                  .toList(),
              onChanged: (value) => setState(() => _city = value ?? _city),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _currency,
              decoration: const InputDecoration(labelText: 'العملة'),
              items: const [
                DropdownMenuItem(value: 'YER', child: Text('ريال يمني (YER)')),
                DropdownMenuItem(value: 'SAR', child: Text('ريال سعودي (SAR)')),
                DropdownMenuItem(
                    value: 'USD', child: Text('دولار أمريكي (USD)')),
              ],
              onChanged: (value) =>
                  setState(() => _currency = value ?? _currency),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _condition,
              decoration: const InputDecoration(labelText: 'حالة المنتج'),
              items: const [
                DropdownMenuItem(value: 'new', child: Text('جديد')),
                DropdownMenuItem(value: 'used', child: Text('مستعمل')),
              ],
              onChanged: (value) =>
                  setState(() => _condition = value ?? _condition),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'السعر',
                suffixText: switch (_currency) {
                  'SAR' => 'ر.س',
                  'USD' => r'$',
                  _ => 'ر.ي',
                },
              ),
              validator: (value) {
                final price = int.tryParse(value?.trim() ?? '');
                if (price == null) return 'أدخل سعراً صحيحاً';
                if (price < 0) return 'السعر لا يمكن أن يكون سالباً';
                if (price > 100000000) return 'السعر أكبر من الحد المسموح';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _location,
              maxLength: 60,
              decoration:
                  const InputDecoration(labelText: 'الحي أو المنطقة (اختياري)'),
            ),
            const SizedBox(height: 16),
            const _FormSectionTitle(
              title: 'التواصل معك',
              subtitle: 'ستظهر هذه الأرقام للمشترين المهتمين',
              icon: Icons.contact_phone_outlined,
            ),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف للتواصل',
                prefixIcon: Icon(Icons.call_outlined),
              ),
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'أدخل رقم الهاتف' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _whatsapp,
              keyboardType: TextInputType.phone,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: 'رقم واتساب (اختياري)',
                prefixIcon: Icon(Icons.chat_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'تفاصيل الإعلان',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'أضف تفاصيل الإعلان';
                if (text.length < 20) {
                  return 'اكتب وصفاً أوضح (20 حرفاً على الأقل)';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSubmitting
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      if (SupabaseService.isConfigured &&
                          SupabaseService.currentUser == null) {
                        Navigator.pushNamed(context, logInScreenRoute,
                            arguments: <String, Object?>{
                              'redirectRoute': addListingScreenRoute,
                            });
                        return;
                      }

                      if (_imageUrl.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('أضف صورة للإعلان قبل الإرسال'),
                          ),
                        );
                        return;
                      }
                      final marketplace = MarketplaceScope.of(context);
                      setState(() => _isSubmitting = true);
                      try {
                        final imageUrls = <String>[];
                        for (final image in _pickedImages) {
                          if (SupabaseService.isConfigured) {
                            imageUrls.add(
                                await SupabaseService.uploadListingImageBytes(
                              await image.readAsBytes(),
                              fileName: image.name,
                            ));
                          } else if (kIsWeb) {
                            imageUrls.add(
                              'data:image/jpeg;base64,${base64Encode(await image.readAsBytes())}',
                            );
                          } else {
                            imageUrls.add(await _saveImageLocally(image.path));
                          }
                        }

                        final imageUrl =
                            imageUrls.isEmpty ? _imageUrl : imageUrls.first;
                        final listing = ListingModel(
                          id: 'listing-${DateTime.now().microsecondsSinceEpoch}',
                          title: _title.text.trim(),
                          category: _category,
                          location: _location.text.trim().isEmpty
                              ? _city
                              : _location.text.trim(),
                          city: _city,
                          price: int.parse(_price.text),
                          currency: _currency,
                          condition: _condition,
                          phoneNumber: _phone.text.trim(),
                          whatsappNumber: _whatsapp.text.trim().isEmpty
                              ? _phone.text.trim()
                              : _whatsapp.text.trim(),
                          description: _description.text.trim(),
                          imageUrl: imageUrl,
                          imageUrls: imageUrls,
                        );
                        await marketplace.addListing(listing);
                      } catch (error) {
                        debugPrint('Creating listing failed: $error');
                        if (!mounted) return;
                        AppFeedback.error(
                          context,
                          'تعذر إرسال الإعلان. تحقق من اتصالك وحاول مجددًا.',
                        );
                        return;
                      } finally {
                        if (mounted) setState(() => _isSubmitting = false);
                      }
                      if (!mounted) return;
                      Navigator.pop(context);
                      AppFeedback.success(context, 'تم إرسال إعلانك للمراجعة');
                    },
              child: Text(_isSubmitting ? 'جارٍ الإرسال...' : 'إرسال للمراجعة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _saveImageLocally(String sourcePath) async {
    final documents = await getApplicationDocumentsDirectory();
    final images = Directory(path.join(documents.path, 'listing-images'));
    await images.create(recursive: true);
    final extension = path.extension(sourcePath);
    final fileName =
        '${DateTime.now().microsecondsSinceEpoch}${extension.isEmpty ? '.jpg' : extension}';
    return (await File(sourcePath).copy(path.join(images.path, fileName))).path;
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
}
