import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../route/route_constants.dart';
import '../../services/supabase_service.dart';

class PaidServicesScreen extends StatefulWidget {
  const PaidServicesScreen({super.key, this.listingId});

  final String? listingId;

  @override
  State<PaidServicesScreen> createState() => _PaidServicesScreenState();
}

class _PaidServicesScreenState extends State<PaidServicesScreen> {
  late Future<List<Map<String, Object?>>> _services;
  late Future<List<Map<String, Object?>>> _payments;
  String _provider = 'checkout';
  bool _busy = false;

  final _providers = const [
    ('checkout', 'بوابة دفع آمنة'),
    ('stripe', 'بطاقات Stripe'),
    ('paypal', 'PayPal'),
    ('apple_pay', 'Apple Pay'),
    ('google_pay', 'Google Pay'),
    ('cryptocurrency', 'عملات مشفرة'),
    ('stc_pay', 'STC Pay'),
    ('onecash', 'ون كاش'),
    ('jeeb', 'جيب'),
    ('flousak', 'فلوسك'),
    ('cash_krimee', 'كاش كريمي'),
  ];

  @override
  void initState() {
    super.initState();
    _services = _loadServices();
    _payments = _loadPayments();
  }

  Future<List<Map<String, Object?>>> _loadServices() async {
    if (!SupabaseService.isConfigured) return [];
    return SupabaseService.loadPaidServices();
  }

  Future<List<Map<String, Object?>>> _loadPayments() async {
    if (!SupabaseService.isConfigured || SupabaseService.currentUser == null) {
      return [];
    }
    return SupabaseService.loadPaymentOrders();
  }

  String _providerLabel(String provider) {
    for (final item in _providers) {
      if (item.$1 == provider) return item.$2;
    }
    return 'مزود دفع';
  }

  Future<void> _buy(Map<String, Object?> service) async {
    if (!SupabaseService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تتطلب خدمات سوقك مشروع Supabase ومزود دفع مفعلًا.'),
        ),
      );
      return;
    }
    if (SupabaseService.currentUser == null) {
      Navigator.pushNamed(context, logInScreenRoute);
      return;
    }
    setState(() => _busy = true);
    try {
      final paymentId = await SupabaseService.createServicePayment(
        serviceId: service['id'] as String,
        listingId: widget.listingId,
        provider: _provider,
      );
      if (!mounted) return;
      setState(() => _payments = _loadPayments());
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('تم إنشاء طلب الدفع'),
          content: Text(
            'رقم الطلب $paymentId\n\n'
            'الدفع لم يتم استلامه بعد. يتطلب الربط الفعلي بمزود الدفع '
            'وتأكيد الإشعار الآمن من الخادم.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('حسناً'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('تعذر إنشاء طلب الدفع. تحقق من صلاحية الخدمة والإعلان.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('خدمات سوقك المدفوعة'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [primaryColor, Color(0xFF315D80)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'زد وصول إعلانك',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'ميزات بريميوم مدفوعة للبائع فقط: تمييز الإعلان، شارة موثوقة، وباقات احترافية. لا يوجد دفع بين المشتري والبائع داخل التطبيق.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'وسيلة الدفع',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _provider,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
            items: _providers
                .map(
                  (provider) => DropdownMenuItem(
                    value: provider.$1,
                    child: Text(provider.$2),
                  ),
                )
                .toList(),
            onChanged: _busy
                ? null
                : (value) => setState(() => _provider = value ?? 'checkout'),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _services,
            builder: (context, snapshot) {
              if (!SupabaseService.isConfigured) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'الخدمات المدفوعة تحتاج إلى إعداد Supabase وتشغيل SQL وخدمات مزود الدفع.',
                    ),
                  ),
                );
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              if (snapshot.hasError) {
                return const Text('تعذر تحميل باقات الخدمات');
              }
              final services = snapshot.data ?? [];
              if (services.isEmpty) {
                return const Text('لا توجد باقات متاحة حالياً');
              }
              return Column(
                children: [
                  for (final service in services)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service['title'] as String,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(service['description'] as String),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${service['price']} ${service['currency']}',
                                    style: const TextStyle(
                                      color: primaryColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: _busy ? null : () => _buy(service),
                                  child: const Text('متابعة الدفع'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          if (SupabaseService.isConfigured) ...[
            const SizedBox(height: 8),
            const Text(
              'سجل المدفوعات',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, Object?>>>(
              future: _payments,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return const Text('تعذر تحميل سجل المدفوعات');
                }
                final payments = snapshot.data ?? [];
                if (payments.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('لا توجد طلبات دفع بعد'),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final payment in payments)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFE8F3F1),
                            foregroundColor: primaryColor,
                            child: Icon(
                              payment['status'] == 'paid'
                                  ? Icons.check_rounded
                                  : payment['status'] == 'cancelled'
                                      ? Icons.close_rounded
                                      : Icons.schedule_rounded,
                            ),
                          ),
                          title: Text(
                            _providerLabel(payment['provider'] as String),
                          ),
                          subtitle: Text(
                            '${payment['amount']} ${payment['currency']} · ${payment['status']}',
                          ),
                          trailing: payment['status'] == 'pending'
                              ? TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          setState(() => _busy = true);
                                          try {
                                            await SupabaseService
                                                .cancelPaymentOrder(
                                              payment['id'] as String,
                                            );
                                            if (!mounted) return;
                                            setState(
                                              () => _payments = _loadPayments(),
                                            );
                                          } catch (_) {
                                            if (!mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'تعذر إلغاء طلب الدفع',
                                                ),
                                              ),
                                            );
                                          } finally {
                                            if (mounted) {
                                              setState(() => _busy = false);
                                            }
                                          }
                                        },
                                  child: const Text('إلغاء'),
                                )
                              : null,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
