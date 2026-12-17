import 'package:flutter/material.dart';

import '../../../route/route_constants.dart';
import '../../../services/app_feedback.dart';
import '../../../services/supabase_service.dart';

class ProductReviewsScreen extends StatefulWidget {
  const ProductReviewsScreen({
    super.key,
    this.sellerId,
    this.listingId,
  });

  final String? sellerId;
  final String? listingId;

  @override
  State<ProductReviewsScreen> createState() => _ProductReviewsScreenState();
}

class _ProductReviewsScreenState extends State<ProductReviewsScreen> {
  late Future<List<Map<String, Object?>>> _reviews;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _reviews = _loadReviews();
  }

  Future<List<Map<String, Object?>>> _loadReviews() {
    final sellerId = widget.sellerId;
    if (!SupabaseService.isConfigured || sellerId == null) {
      return Future.value(<Map<String, Object?>>[]);
    }
    return SupabaseService.loadSellerReviews(sellerId);
  }

  Future<void> _addReview() async {
    if (widget.sellerId == null || widget.listingId == null) return;
    if (SupabaseService.currentUser == null) {
      await Navigator.pushNamed(
        context,
        logInScreenRoute,
        arguments: <String, Object?>{
          'redirectRoute': productReviewsScreenRoute,
          'redirectArguments': {
            'sellerId': widget.sellerId!,
            'listingId': widget.listingId!,
          },
        },
      );
      return;
    }

    var rating = 5;
    final comment = TextEditingController();
    final input = await showDialog<(int, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('قيّم البائع'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: rating,
                decoration: const InputDecoration(labelText: 'التقييم'),
                items: [
                  for (var value = 5; value >= 1; value--)
                    DropdownMenuItem(
                      value: value,
                      child: Text('$value من 5 ⭐'),
                    ),
                ],
                onChanged: (value) =>
                    setDialogState(() => rating = value ?? rating),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: comment,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'تعليق (اختياري)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                (rating, comment.text.trim()),
              ),
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );
    comment.dispose();
    if (input == null || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await SupabaseService.createSellerReview(
        sellerId: widget.sellerId!,
        listingId: widget.listingId!,
        rating: input.$1,
        comment: input.$2,
      );
      if (!mounted) return;
      setState(() => _reviews = _loadReviews());
      AppFeedback.success(context, 'تم إرسال تقييمك');
    } catch (error) {
      debugPrint('Submitting seller review failed: $error');
      if (!mounted) return;
      AppFeedback.error(
        context,
        'تعذر إرسال التقييم. قد تكون قيّمت هذا الإعلان من قبل.',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sellerId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تقييمات البائع')),
        body: const Center(
          child: Text('افتح التقييمات من ملف البائع لعرض التقييمات الحقيقية.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('تقييمات البائع')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _reviews,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تعذر تحميل التقييمات'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reviews = snapshot.data!;
          return Column(
            children: [
              Expanded(
                child: reviews.isEmpty
                    ? const Center(child: Text('لا توجد تقييمات بعد'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: reviews.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final review = reviews[index];
                          final rating = review['rating'] as int? ?? 0;
                          final comment = review['comment'] as String? ?? '';
                          return ListTile(
                            leading: CircleAvatar(
                              child: Text('$rating'),
                            ),
                            title: Text('⭐ $rating من 5'),
                            subtitle: Text(
                              comment.isEmpty ? 'بدون تعليق' : comment,
                            ),
                          );
                        },
                      ),
              ),
              if (SupabaseService.isConfigured &&
                  widget.listingId != null &&
                  SupabaseService.currentUser?.id != widget.sellerId)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isSubmitting ? null : _addReview,
                        icon: const Icon(Icons.star_outline),
                        label: Text(
                          _isSubmitting ? 'جارٍ الإرسال...' : 'أضف تقييمًا',
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
