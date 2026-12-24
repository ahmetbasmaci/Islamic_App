<div dir="rtl">

# برومبت تجهيز حساب Apple Developer و App Store Connect (لربط Codemagic)

> **تعليمات قبل الإرسال:** استبدل `[إيميلك هنا]` بإيميل حساب Apple المجاني الخاص بالمطور (إن أردت دعوته كـ App Manager)، ثم انسخ المحتوى أدناه وأعطه للـ Agent الخاص بصاحب حساب Apple Developer.

---

## المهمة

أريد منك تجهيز حساب **Apple Developer** و **App Store Connect** الخاص بي لربط تطبيق Flutter باسم **"زاد المؤمن جامع القراءات"** (`Zad Al-Mumin`) مع منصة **Codemagic CI/CD**، ليتمكن المطور من البناء والتوقيع التلقائي والرفع على **TestFlight / App Store** بدون مشاركة كلمة سر حسابي.

---

## قواعد التحقق والربط المسبق (إلزامي قبل البدء)

1. افحص أولاً هل لديك وصول/اتصال جاهز بـ `developer.apple.com` و `appstoreconnect.apple.com` (عبر المتصفح أو أي أداة/MCP مربوطة لديك).
2. **إذا كان هناك أي شيء غير مربوط أو غير مسجّل الدخول** — مثل:
   - عدم تسجيل الدخول لحساب Apple Developer / App Store Connect
   - طلب تحقق بخطوتين (2FA)
   - عدم ربط المتصفح أو أداة الأتمتة
   - وجود اتفاقيات معلّقة (Pending Agreements) أو بيانات ضريبية/بنكية تمنع إنشاء التطبيق أو المفاتيح
   - عدم تفعيل صلاحية API Access لأول مرة من قِبل صاحب الحساب (Account Holder)

   **توقف فوراً عند تلك النقطة واطلب مني أن أربطه أو أسجّل الدخول أو أوافق عليه بنفسي**، ثم أكمل باقي الخطوات بعد أن أؤكد لك.
3. إذا لم تستطع تنفيذ خطوة معينة آلياً، وجّهني لتنفيذها يدوياً خطوة بخطوة وتابع بعدها.

---

## الخطوات المطلوب تنفيذها بالترتيب

### 1) إنشاء App Store Connect API Key
- انتقل إلى: `https://appstoreconnect.apple.com/access/integrations/api` (تبويب **Team Keys**).
- إذا لم تكن خدمة الـ API مفعّلة بعد، اطلب مني الضغط على **Request Access** والموافقة على الشروط.
- أنشئ مفتاح API جديد بالإعدادات التالية:
  - **Name:** `Codemagic-ZadAlMumin`
  - **Access (Role):** `Admin` *(مطلوب لعمل التوقيع التلقائي Automatic Code Signing في Codemagic)*.
- حمّل ملف المفتاح بصيغة `.p8` فوراً *(ملاحظة مهمة: يُحمَّل مرة واحدة فقط من Apple)* واحفظ مساره، وانسخ كلاً من:
  - `Key ID`
  - `Issuer ID`

### 2) تسجيل App ID (Bundle ID) واستخراج Team ID
- انتقل إلى: `https://developer.apple.com/account/resources/identifiers/list`
- أنشئ **App ID** جديد من نوع **App** (`Explicit`):
  - **Description:** `Zad Al-Mumin`
  - **Bundle ID:** `com.ahmet.zadalmumin`
    - *ملاحظة تقنية مهمة:* Apple تمنع استخدام الشرطة السفلية `_` في الـ Bundle ID. إذا كان `com.ahmet.zadalmumin` محجوزاً، استخدم بديلاً متاحاً مثل `com.ahmet.zad-almumin` أو معرّفاً بنطاق حسابي، وسجّل القيمة النهائية.
  - **Capabilities:** اترك الافتراضي، وفعّل **App Attest** إن كان متاحاً (لدعم Firebase App Check على iOS).
- انتقل إلى: `https://developer.apple.com/account` ← **Membership details**، واستخرج **Team ID** (المكوّن من 10 أحرف/أرقام).

### 3) إنشاء سجل التطبيق في App Store Connect
- انتقل إلى: `https://appstoreconnect.apple.com/apps` ← اضغط `+` ← **New App**:
  - **Platforms:** `iOS`
  - **Name:** `زاد المؤمن جامع القراءات` *(إذا كان الاسم محجوزاً، اقترح عليّ تعديلاً بسيطاً قبل الحفظ)*
  - **Primary Language:** `Arabic`
  - **Bundle ID:** اختر المعرّف الذي أنشأته في الخطوة (2)
  - **SKU:** `zad-almumin-ios-01`
  - **User Access:** `Full Access`
- بعد إنشاء التطبيق، ادخل إلى **App Information** واستخرج **Apple ID** الخاص بالتطبيق (الرقم التعريفي للتطبيق في App Store Connect).

### 4) دعوة المطور كـ App Manager (لإدارة صفحة المتجر والرفع للمراجعة)
- انتقل إلى: `https://appstoreconnect.apple.com/access/users` ← اضغط `+`
- ادعُ البريد الإلكتروني التالي: `[إيميلك هنا]` بصلاحية **App Manager** مع تفعيل الوصول للتطبيق.
- إذا كان الإيميل غير محدد هنا، اسألني عنه أولاً أو تخطَّ هذه الخطوة مؤقتاً واذكر حالتها في الملخص.

---

## المخرجات المطلوبة في النهاية

بعد إتمام جميع الخطوات، أعطني **ملخصاً منظماً وجاهزاً للإرسال للمطور** يحتوي بالضبط على:

- مسار ملف `.p8` الذي تم تحميله (لإرساله للمطور بشكل خاص وآمن)
- `Key ID`
- `Issuer ID`
- `Team ID`
- `Bundle ID` النهائي المسجّل
- `App Apple ID` (رقم التطبيق في App Store Connect)
- حالة دعوة الـ `App Manager` (تمت / بانتظار الإيميل)

> **تنبيه أمني:** لا تطلب ولا تعرض كلمة سر حساب Apple في أي مخرجات، وتأكد من تنبيهي لحفظ ملف `.p8` في مكان خاص وعدم رفعه على أي مستودع عام.

</div>
