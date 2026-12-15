# سوقك

سوقك تطبيق إعلانات مبوبة عربي مبني بـ Flutter وSupabase، بواجهة RTL. يتيح البحث والفلترة حسب القسم والمحافظة والسعر والحالة، نشر إعلانات بصور متعددة، المراسلة الفورية، المفضلة السحابية، والتواصل المباشر مع البائع.

## تثبيت APK من GitHub

1. افتح صفحة **Releases** في مستودع GitHub.
2. نزّل ملف `soqak.apk`.
3. على هاتف Android فعّل **السماح بالتثبيت من هذا المصدر** عند طلب النظام.
4. افتح الملف وتابع التثبيت.

لإنتاج نسخة جديدة يتم إنشاء وسم Git وإرفاقه إلى GitHub:

```bash
git tag v1.0.7
git push origin v1.0.7
```

يبدأ GitHub Actions تلقائياً بناء APK ورفعـه كـ Artifact وإضافته إلى Release باسم الوسم.

يُرفع APK السحابي إلى صفحة Releases عند إنشاء وسم. يمكن أيضاً فتح **Actions → Build Android APK → Run workflow** لبناء APK كـ Artifact فقط، دون إنشاء Release. يشترط workflow وجود سرّي Supabase كي لا ينشر APK غير مربوط بالسحابة.

### إعداد أسرار GitHub

في المستودع افتح:

**Settings → Secrets and variables → Actions → New repository secret**

أسرار Supabase المطلوبة لبناء APK سحابي عبر GitHub Actions:

| الاسم | القيمة |
|---|---|
| `SUPABASE_URL` | عنوان مشروعك، مثل `https://xxxx.supabase.co` |
| `SUPABASE_ANON_KEY` | مفتاح publishable/anon فقط |

أسرار توقيع Android اختيارية لكنها موصى بها لأن فقدان الملف أو تغيره يمنع تحديث النسخة المثبتة:

| الاسم | القيمة |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | ملف JKS مشفر Base64 |
| `ANDROID_STORE_PASSWORD` | كلمة مرور متجر المفاتيح |
| `ANDROID_KEY_PASSWORD` | كلمة مرور المفتاح |
| `ANDROID_KEY_ALIAS` | اسم مفتاح التوقيع |

إذا لم تضف أسرار التوقيع، يولّد GitHub Actions مفتاحاً مؤقتاً لكل بناء. النسخة تعمل للتثبيت، لكن قد لا تقبل Android تحديثها باستخدام ملف توقيع مختلف.

لتوليد مفتاح دائم على جهازك من سطح أوامر Linux/macOS:

```bash
keytool -genkeypair -v \
  -keystore soqak-release.jks \
  -storepass 'كلمة_مرور_آمنة' \
  -keypass 'كلمة_مرور_آمنة' \
  -alias soqak \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Soqak,O=Soqak,C=SA"
base64 -w 0 soqak-release.jks
```

انسخ ناتج الأمر الأخير بالكامل إلى Secret باسم `ANDROID_KEYSTORE_BASE64`. احتفظ بالملف الأصلي `soqak-release.jks` خارج Git ولا تشاركه.

## تشغيل محلي

يتطلب Flutter. لتشغيل النسخة المحلية دون خادم:

```bash
flutter pub get
flutter run
```

تُحفظ بيانات النسخة المحلية في SQLite على الجهاز. إنشاء حساب المشرف المحلي للتجربة فقط، وليس وسيلة صلاحيات آمنة لتطبيق منشور.

عند التشغيل المحلي، تُنشأ الحسابات التجريبية تلقائياً عند أول تشغيل:

| العنصر | القيمة |
|---|---|
| المستخدم التجريبي | `buyer@soqak.app` |
| كلمة مرور المستخدم التجريبي | `SoqakBuyer!2026` |
| كلمة مرور لوحة المشرف المحلية | `SoqakDemo!2026` |

في شاشة الدخول المحلية، اضغط **تعبئة بيانات حساب التجربة** لتعبئة حساب المستخدم ثم اضغط **تسجيل الدخول**. لفتح الإدارة اختر **حسابي ← لوحة المشرف** وأدخل كلمة مرور لوحة المشرف. حساب الإدارة المحلي منفصل عن حساب المستخدم التجريبي. لا تستخدم بيانات التجربة مع بيانات حقيقية أو نسخة منشورة.

## ربط Supabase

1. أنشئ مشروع Supabase.
2. نفّذ [supabase/schema.sql](./supabase/schema.sql) في SQL Editor للمشروع.
3. أضف عنوان المشروع ومفتاح **publishable/anon** إلى إعدادات التشغيل محلياً:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

لا تضع `service_role` key أو كلمات المرور في التطبيق أو Git؛ مفتاح العميل وحده لا يمنح صلاحية المشرف، إذ تُفرض الصلاحيات بسياسات RLS ودور الحساب في قاعدة البيانات.

بعد إنشاء حسابك من التطبيق، امنحه دور الإدارة من SQL Editor، مع استبدال البريد بعنوان حسابك:

```sql
update public.profiles set role = 'admin' where email = 'owner@example.com';
```

لمنح صلاحية الإشراف بدلاً من الإدارة استخدم `supervisor`. يمكن للمشرفين والإداريين مراجعة الإعلانات والبلاغات، إدارة الإعلانات المميزة، وتغيير حالة المستخدمين.

مسار لوحة الإدارة داخل التطبيق هو **حسابي ← لوحة المشرف** (`admin_dashboard`). في وضع Supabase لا يكفي فتح المسار: يجب تسجيل الدخول بحساب فعّال ومنحه دور `admin` أو `supervisor` في `public.profiles`. تفرض قاعدة البيانات الصلاحيات أيضاً عبر RLS ودوال SQL، وليس عبر إخفاء رابط في الواجهة.

### تسجيل الدخول برقم الهاتف (OTP)

يتوفر خيار **الدخول برقم الهاتف ورمز التحقق** في شاشة الدخول عند ربط Supabase. أدخل الرقم بصيغة E.164، مثل `+9665XXXXXXXX`. لتفعيله:

1. في Supabase افتح **Authentication → Providers → Phone** وفعّل تسجيل الهاتف.
2. أضف مزود SMS مدعوماً من Supabase (مثل Twilio) وأدخل بياناته في إعدادات موفر SMS داخل لوحة Supabase، ثم اضبط قالب الرسالة وحدود الإرسال والمناطق المسموح بها.
3. اختبر بإعداد أرقام اختبار OTP من إعدادات Authentication في Supabase قبل إرسال رسائل حقيقية.
4. لا يحتاج Flutter إلى مفتاح SMS. يرسل التطبيق الطلب عبر Supabase؛ لا تضع مفاتيح Twilio أو أي `service_role` في التطبيق أو المستودع. لا يتوفر OTP عند تشغيل النسخة المحلية دون Supabase.

المصادقة الحالية تستخدم Supabase للبريد/كلمة المرور أو الهاتف/OTP؛ لا حاجة إلى Firebase. قاعدة بيانات الإنتاج هي قاعدة Supabase التي تُجهز بواسطة `supabase/schema.sql`. عند التشغيل دون Supabase يستخدم التطبيق SQLite محلية على الجهاز.

### مفاتيح الربط ومكان الإعداد

| القيمة | مكان وضعها |
|---|---|
| `SUPABASE_URL` و`SUPABASE_ANON_KEY` | محلياً مرّر `--dart-define` إلى `flutter run` كما أعلاه. يقرأهما `lib/services/supabase_service.dart` عبر `String.fromEnvironment`؛ لا تلصقهما مباشرة في ملف Dart. |
| `SUPABASE_URL` و`SUPABASE_ANON_KEY` لبناء APK | GitHub → **Settings → Secrets and variables → Actions**. يمررهما workflow في `.github/workflows/android.yml` إلى `flutter build`; لا تحفظهما في `.env` داخل Git. |
| بيانات SMS مثل Twilio Account SID/Auth Token | لوحة إعدادات موفر SMS في Supabase Authentication فقط؛ ليست أسرار Flutter ولا GitHub Actions. |
| `ANDROID_KEYSTORE_BASE64` وكلمات مرور التوقيع | GitHub Actions Secrets كما في قسم إعداد أسرار GitHub أعلاه. |

مفتاح Supabase publishable/anon مخصص للعميل ويمكن تضمينه وقت البناء، لكن أمان البيانات يعتمد على سياسات RLS. لا تستخدم أبداً مفتاح `service_role` في تطبيق الهاتف أو في `--dart-define`.

مع Supabase، تتزامن المحادثات والمفضلة والإعلانات عبر السحابة. المحادثات تستخدم Supabase Realtime، ويستطيع المستخدمون الإبلاغ عن الإعلانات لمراجعتها في لوحة المشرف. شريط التنقل يضم الرئيسية والأقسام وزر إضافة إعلان والمحادثات وحسابي؛ إدارة إعلانات المستخدم متاحة من صفحة الحساب.

تستخدم إعلانات البانر معرفات Google AdMob التجريبية الرسمية. قبل النشر استبدل معرف التطبيق في `android/app/src/main/AndroidManifest.xml` ومعرفات الوحدات في `lib/services/ad_service.dart` بمعرفات الإنتاج الخاصة بك، وأكمل إعدادات الخصوصية والإفصاح المطلوبة من Google Play.

## التحقق والبناء محلياً

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

يبني GitHub Actions باستخدام Flutter 3.38.5 وJava 17. تأكد من ضبط أسرار Supabase وتوقيع Android قبل إنشاء إصدار متجر Play.

## نموذج الربح والخدمات المدفوعة

لا يحتفظ سوقك برصيد مشتري ولا ينفذ نقل مال بين المشتري والبائع. الإيراد يأتي من خدمات البيع فقط:

- تمييز الإعلان لمدة 7 أو 30 يوماً.
- باقات البائع الاحترافية.
- شارة بائع موثوق.
- طرق دفع عالمية ومحلية ومشفرة يتم توجيهها لمزودي دفع خارجيين عبر بوابة متجر آمنة.

يشمل نظام قاعدة البيانات جداول `service_catalog` و`payment_orders` و`listing_boosts`. الدفع لا يصبح ناجحاً إلا بعد تأكيد مزود خارجي. لا تضع أي مفتاح سري في التطبيق؛ يجب أن تتحقق بوابة الخادم أو Edge Function المصرح بها مع المزود وتستدعي `activate_paid_service` بصلاحية مشرف للخادم فقط.

واجهة المزودات تتضمن بطاقات Stripe/PayPal وApple Pay وGoogle Pay والعملات المشفرة وSTC Pay ومدفوعات محلية من ون كاش وجيب وفلوسك وكاش كريمي. ربط كل مزود يحتاج حساباً تجارياً ومفاتيح وموافقات تشغيل خاصة بالدولة.

## الشعار

ملفات الهوية في [assets/logo/](./assets/logo) وأيقونات التطبيق لمنصتي Android وiOS.

تستخدم الواجهة Noto Sans Arabic المضمّن كخط احتياطي لضمان ظهور العربية بوضوح على Android وiOS، مع الاحتفاظ بخط Plus Jakarta للنصوص اللاتينية. ملف الخط ورخصة OFL موجودان في `assets/fonts/noto_sans_arabic/`.
