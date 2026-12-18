<div dir="rtl">

# شرح مشروع Zoho CRM Flutter (بالعربي)

## 1) ما هو Zoho CRM؟
نظام لإدارة علاقات العملاء (CRM). أهم الوحدات (Modules) التي نستخدمها:
- **Leads**: عملاء محتملون لم يُؤهَّلوا بعد (اسم، شركة، حالة مثل New / Contacted / Qualified).
- **Contacts**: أشخاص حقيقيون مرتبطون عادةً بحساب (Account) أي شركة.

لكل Module واجهة REST. نحن نستعمل الإصدار **v8**: `https://<api_domain>/crm/v8/<Module>`.

## 2) مراكز البيانات (Data Centers)
حساب Zoho يعيش في مركز بيانات واحد، ولكل مركز نطاقان: نطاق OAuth ونطاق API.

| المركز | نطاق الحسابات (OAuth) |
|---|---|
| US | accounts.zoho.com |
| EU | accounts.zoho.eu |
| IN | accounts.zoho.in |
| AU | accounts.zoho.com.au |
| JP | accounts.zoho.jp |
| CA | accounts.zohocloud.ca |
| SA | accounts.zoho.sa |
| CN | accounts.zoho.com.cn |

استخدام مركز خاطئ هو أشهر سبب لخطأ `invalid_client` أو `INVALID_TOKEN`. الاستجابة تعيد `api_domain` الصحيح، والتطبيق يستخدمه لكل الطلبات.

## 3) تدفق OAuth 2.0
المفاهيم:
- **Client ID / Secret**: هوية تطبيقك (من api-console.zoho.com).
- **Grant Token (code)**: رمز لمرة واحدة صلاحيته دقائق قليلة.
- **Access Token**: يُرسل مع كل طلب، صلاحيته **ساعة**.
- **Refresh Token**: طويل العمر (حتى يُلغى) ويُستخدم لإنتاج Access Tokens جديدة.

الخطوات (نمط Self Client المستخدم هنا):
1. من API Console أنشئ **Self Client** وولّد Code مع النطاقات (Scopes) المطلوبة.
2. التطبيق يرسل `POST /oauth/v2/token` مع `grant_type=authorization_code&code=...&client_id=...&client_secret=...` فيحصل على `access_token` و`refresh_token` و`api_domain`.
3. يحفظ الـ refresh token في التخزين الآمن (Keychain / Keystore).
4. كل طلب API يحمل الترويسة `Authorization: Zoho-oauthtoken <access_token>`.
5. عند قرب الانتهاء (أو عند 401) يرسل `grant_type=refresh_token` ليأخذ access token جديداً **دون تدخل المستخدم**.

> الطريقة الأوسع للتطبيقات العامة هي Authorization Code (يفتح المستخدم صفحة موافقة Zoho)، والفكرة بعد الحصول على refresh token متطابقة.

النطاقات (Scopes) هنا: `ZohoCRM.modules.contacts.ALL` و`ZohoCRM.modules.leads.ALL`. مبدأ أقل صلاحية: استعمل `.READ` فقط إن لم تحتج الكتابة.

## 4) شرح الكود
| الملف | وظيفته |
|---|---|
| `core/config/app_config.dart` | قراءة الإعدادات عبر `--dart-define-from-file`؛ بدون بيانات اعتماد ⇒ وضع Mock |
| `core/auth/zoho_auth_service.dart` | دورة حياة التوكن: تخزين مؤقت في الذاكرة، تجديد قبل الانتهاء بدقيقة، **تجديد واحد مشترك** لو طلبه عدة مستدعين، استبدال Grant Code |
| `core/auth/token_store.dart` | حفظ الـ refresh token فقط في `flutter_secure_storage` |
| `core/network/zoho_api_client.dart` | Dio: يضيف الترويسة، يعيد المحاولة مرة واحدة بعد 401 مع تجديد إجباري، يتعامل مع 204 |
| `features/crm/domain` | النماذج (`CrmRecord`, `NewContact`) وواجهة `CrmRepository` |
| `features/crm/data` | `ZohoCrmRepository` (حقيقي) و`MockCrmRepository` (تجريبي) |
| `features/crm/presentation` | Riverpod controllers والصفحات (قائمة، تفاصيل، إضافة، ربط) |

نقاط API: القائمة `GET /Contacts?fields=...&page=1&per_page=20` (الوسيط `fields` إلزامي في v8)، البحث `GET /Contacts/search?word=...` (يعيد 204 عند عدم وجود نتائج)، الإنشاء `POST /Contacts` بالجسم `{"data":[{"Last_Name":"..."}]}` و`Last_Name` هو الحقل الوحيد الإلزامي.

## 5) أسئلة مقابلة محتملة مع أجوبتها

**1. لماذا استخدمت Repository pattern؟**
لعزل الواجهة عن مصدر البيانات. بدّلت بين Zoho الحقيقي والـ Mock بتغيير provider واحد، وهذا سهّل الاختبار والعرض التجريبي دون حساب.

**2. اشرح الفرق بين Access Token وRefresh Token.**
Access token قصير العمر (ساعة) يُرسل مع كل طلب فخطره أقل إن تسرب. Refresh token طويل العمر لا يُرسل إلا لخادم الحسابات لإنتاج access tokens جديدة، لذلك يُخزَّن بأمان ولا يُسجَّل في اللوغ.

**3. كيف تعاملت مع انتهاء صلاحية التوكن؟**
نخزّن الـ access token في الذاكرة مع وقت انتهائه ونجدده قبل دقيقة من الانتهاء. وإن رد الخادم بـ 401 نجدد إجبارياً ونعيد الطلب مرة واحدة فقط لتفادي حلقة لا نهائية.

**4. ماذا لو أرسل التطبيق 10 طلبات متوازية والتوكن منتهٍ؟**
مشكلة سباق (race): 10 تجديدات. حللتها بـ single-flight: نخزن الـ Future الجاري، فيشاركه كل المستدعين وينفذ طلب تجديد واحد. هذا مغطى باختبار وحدة. مهم أيضاً لأن Zoho تحدّ عدد الـ access tokens التي تُنتج لكل refresh token.

**5. أين تخزن الأسرار؟ وهل الحل آمن للإنتاج؟**
لا شيء في Git: `env.json` مُتجاهَل و`env.example.json` للتوثيق. الـ refresh token في Keychain/Keystore. لكن إدراج client secret داخل تطبيق موبايل غير آمن للإنتاج لأن الـ binary يمكن فكه؛ الحل الصحيح خادم وسيط (backend) يحتفظ بالسر، أو Authorization Code مع PKCE إن كان العميل عاماً.

**6. لماذا Riverpod؟**
اعتماديات قابلة للاختبار والتبديل (override)، بلا BuildContext، وإدارة حالة مرتبطة بدورة الحياة. استخدمت `Notifier` للقائمة (تقسيم صفحات + بحث) و`FutureProvider.family` للتفاصيل.

**7. كيف عالجت البحث؟**
Debounce 400ms لتقليل الطلبات، واستخدام `search?word=`. وأضفت "generation counter" لتجاهل الردود القديمة إن وصلت متأخرة بعد رد أحدث.

**8. ما الخطأ الشائع مع Zoho API v8؟**
نسيان `fields` في قائمة السجلات، واستخدام مركز بيانات خاطئ، وتجاهل أن خطأ التوكن قد يأتي بـ HTTP 200 وجسم `{"error":"invalid_code"}`، وأن البحث الفارغ يعيد 204 بلا جسم.

**9. كيف تختبر الكود؟**
اختبارات وحدة: محول HTTP وهمي لـ Dio لاختبار خدمة المصادقة (التخزين المؤقت، التجديد، single-flight، الأخطاء)، واختبار تحليل JSON (مثل Account_Name ككائن lookup)، واختبار الـ Mock repository. و CI يشغّل `analyze` و`test`.

**10. ما الذي ستحسّنه لاحقاً؟**
تخزين مؤقت محلي (offline cache) مثل SQLite، تعديل/حذف، البحث بالمعايير (`criteria`)، اختيار الشركة (Account lookup) عند إنشاء جهة اتصال، وPKCE.

## 6) تشغيل سريع
```bash
flutter pub get
flutter run                                        # وضع تجريبي
flutter run --dart-define-from-file=env.json       # بيانات Zoho حقيقية
```

</div>
