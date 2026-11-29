# Almar — الواجهات المؤقتة والأوامر داخل الدردشة (ملف التسليم)

آخر تحديث: 2026-11-28. هذا الملف يلخص كل ما اتُفق عليه لنكمل في محادثة جديدة بدون إعادة الشرح.
آخر كود Flutter مرفوع على GitHub (almar-code/smart_store فرع master) — اقرأه من هناك قبل أي تعديل.

## طريقة العمل المطلوبة
- خطوة صغيرة في كل رد، ولا كود قبل الاتفاق.
- الكلام بالعربي دائماً، والتعليقات في الكود عربية قصيرة بدون أيقونات.
- الالتزام بالهوية والترجمة (ar.json و en.json) والهيكلية الحالية، وكل الواجهات تعمل على الجوال والآيباد والشاشات الكبيرة.
- يفضّل الملفات كاملة جاهزة، ومع التنبيه إذا كان الملف مبنياً على نسخة GitHub.
- المفاتيح السرية لا تُكتب في Flutter ولا يدخلها Claude في الحقول، المستخدم يلصقها بنفسه في n8n.
- متصفح المستخدم في أدوات Chrome هو Browser 2 (deviceId 847aa51f-...). لا تستخدم أي متصفح آخر بدون تأكيد.
- تعديلات n8n: عبر /rest/workflows بالجلسة في المتصفح، ثم الحفظ يكون مسودة ويلزم زر Publish (يظهر activeVersionId). المستخدم يجرب التطبيق من Android Studio على SM-S908U1 ويحتاج إيقاف وتشغيل كامل وليس Hot Reload.

## الوضع الحالي للوكيل (n8n)
- Workflow واحد منشور: "Smart Store - Abaya AI Agent (Unified)" id GJxk2pMGmnCXfSEY على smartstroe.app.n8n.cloud.
  - Webhook نصي abaya-chat و Webhook صوتي abaya-voice، ذاكرة واحدة، تحقق من توكن Supabase، Gemini أساسي و Groq gpt-oss-120b احتياطي.
  - المسار: Normalize → Verify Token → Find Customer → Context → Has Speech? → Store Agent → Reply → Is Voice? → (Orpheus/Gemini/Azure → Build WAV → Respond to App | Respond Text).
  - سلسلة الصوت: Orpheus (lulwa سعودي) ثم Gemini Sola ثم Azure Zariyah (germanywestcentral) كخيار أخير.
- الرد الآن (نسخة 9e41a8b4): { message, ui, auto, similar_products: [] } للنص والصوت، ويضاف transcript, audio, audio_mime, voice_source للصوت.
- الـ workflow النصي القديم ajkqz1rCcKk6hHhi ما زال نشطاً — يوقف بعد التأكد.
- تصنيف التعليقات ما زال على حساب n8n القديم almar33 — يحتاج نقل.

## الفكرة المتفق عليها
الوكيل يرجع JSON، والتطبيق يركّب منه مكوّنات جاهزة بهوية التطبيق داخل المحادثة (نص وصوت معاً، وفوق المساعد الصوتي أيضاً).
أوامر تنقّل، أوامر إعدادات، وأوامر تغيّر بيانات بتأكيد العميل. للمناقشة ولعملاء حقيقيين.

## شكل الرد
```json
{ "message": "نص يكتب وينطق", "ui": [ {"type": "..."} ], "auto": [ {"action": "..."} ] }
```
- message إلزامي، ui و auto اختياريان. similar_products يبقى مدعوماً ويحوّل داخلياً إلى products.
- المكوّنات ترسل أرقاماً (ids) والتطبيق يأخذ البيانات من الكتالوج المحلي ProductCatalog، ويجلب من السيرفر إن لم يجد.
- إن وصل الرد كنص JSON داخل message أو output فالتطبيق يفكّه.

## المكوّنات (ui)
| النوع | الحقول | الشكل |
|---|---|---|
| products | title, ids, layout carousel/grid, source اختياري مثل new أو discounts | بطاقات المنتج الحالية، حد 12 مع زر عرض الكل |
| product | id | بطاقة كبيرة مع أزرار أضف للسلة، جرّبيها، افتح |
| categories | ids أو all | بطاقات أقسام، الضغط يفتح المنتجات |
| subcategories | category_id, ids أو all | شرائح أفقية |
| cart | لا شيء (من CartCubit) | ملخص السلة وزر فتحها |
| order | id أو last | حالة الطلب بخط زمني وزر تفاصيل وزر إلغاء إن كان مسموحاً |
| profile | لا شيء (من بيانات العميل في التطبيق) | بيانات العميل: الاسم، الإيميل، الجوال، العنوان الافتراضي، مع أزرار تعديل |
| buttons | items [{label, action, ...}] | أزرار بتدرّج الهوية |
| chips | items [نصوص] | اقتراحات ترسل كرسالة |
| confirm | text, action | بطاقة تأكيد وإلغاء |
| notice | level info/warning, text, action اختياري | تنبيه صغير |

## الأوامر (action)
| الأمر | البيانات | تأكيد | دخول |
|---|---|---|---|
| open_page | page: home,new,cart,favorites,orders,addresses,profile,notifications,reels,discounts | لا | لبعضها |
| open_product | id | لا | لا |
| open_category | category_id أو subcategory_id | لا | لا |
| set_theme | value: dark/light/toggle | لا | لا |
| set_language | value: ar/en | لا | لا |
| send | text | لا | لا |
| login | — | لا | — |
| try_on | id | لا | لا |
| add_to_cart | id, size_id?, color_id? (تفتح نافذة اللون والمقاس الحالية وهي التأكيد) | نعم | نعم |
| toggle_favorite | id | نعم | نعم |
| cancel_order | id (فقط إن كانت حالته تسمح بالإلغاء) | نعم | نعم |
| edit_profile | field: name/phone/... — يفتح شاشة أو نافذة التعديل الموجودة (الجوال عبر تحقق واتساب OTP الحالي) | لا (التعديل نفسه يتم في الشاشة) | نعم |

إضافات طلبها المستخدم: إلغاء الطلب، عرض بياناتي، تغيير رقم الجوال أو البيانات، المنتجات الجديدة (products بمصدر new: منتجات آخر 7 أيام كما في واجهة الجديد).

## القرارات (كلها محسومة 2026-11-28)
1. n8n للاستعلامات فقط. كل إضافة أو تعديل أو حذف يمر عبر Laravel نفسه، وينفذه التطبيق عبر الكيوبتات والـ API الموجودة (حتى تبقى عدادات product_stats والإشعارات تعمل). الوكيل لا يصل أبداً للجداول الحساسة.
   - customer_id يؤخذ من توكن Supabase الموثّق، لا من كلام الوكيل. لا أداة SQL حرة، كل أداة استعلام ثابت بمعاملات.
   - جداول يقرأها الوكيل: categories, subcategories, products, colors, sizes, product_images, discounts, videos, video_stats, advertisement, advertisement_product, product_comments، وللعميل نفسه فقط: cart_items, favorites, orders, order_items, customer_addresses.
   - ممنوعة تماماً: users, user_permissions, permissions, customers, payments, payment_methods, customer_payment_methods, store_payment_accounts, checkout_sessions, sessions, password_reset_tokens, jobs, failed_jobs, job_batches, cache, cache_locks, migrations, saved_reports, report_requests, product_stats, product_visual_features.
2. auto ينفذ تلقائياً فقط للإعدادات وللتنقّل الذي يطلبه العميل صراحة (open_page, open_product, open_category, set_theme, set_language). ما يقترحه الوكيل من نفسه يكون أزراراً.
3. حد 12 منتجاً في كل مكوّن products مع زر عرض الكل.

## التقدم
### الخطوة 1 — مكتملة ومجربة على الجوال (2026-11-28)
- جديد: lib/data/models/assistant_reply.dart (AssistantReply, AssistantUi, AssistantAction)
- جديد: lib/logic/chat/assistant_action_runner.dart (المنفذ + قائمة auto المسموحة + إعادة رسم كل الصفحات بعد تغيير الثيم أو اللغة لأن AppColors ثابتة)
- جديد: lib/core/widgets/assistant/assistant_ui_view.dart (الموزع، النوع غير المعروف يتجاهل)
- جديد: lib/core/widgets/assistant/assistant_products_view.dart (grid/carousel، حد 12، عرض الكل)
- جديد: lib/views/screens/assistant/assistant_products_screen.dart (صفحة عرض الكل)
- تعديل: chat_message.dart (حقل ui)، chat_service.dart (يمرر الرد كاملاً)، chat_voice_service.dart (ui و auto)، chat_cubit.dart (القارئ + sendText + تنفيذ auto)، smart_chat_screen.dart (استبدال الشبكة القديمة بالموزع)، new_product_card.dart (showNewBadge)، main_wrapper_screen.dart (يستخدم NavigationCubit العام بدل نسخة محلية)، ar.json و en.json (assistant_show_all, assistant_products_title, assistant_products_empty).
- الأوامر المنفذة الآن: open_page, open_product, open_category, set_theme, set_language, send, login, add_to_cart. الباقي يتجاهل حتى خطواته.
- المساعد الصوتي العائم (VoiceAssistantCubit / VoiceReplyModel / VoiceProductsStrip) لم يحوّل بعد.

### الخطوة 2 — منشورة في n8n (نسخة 9e41a8b4) ومجربة على الـ webhook، بانتظار تجربة المستخدم من الجوال
- موجه Store Agent: استبدل قسم "قواعد اخراج البيانات" بشكل { message, ui, auto } مع products فقط، وأوامر auto الخمسة، وأمثلة. بقية القواعد كما هي.
- Reply: كود جديد يفك JSON من رد الوكيل، يقبل products و auto المسموحة فقط (أمران كحد أقصى، ids أرقام حتى 50)، يحول similar_products القديم، ويرجع النص وحده لو فشل.
- Build WAV: يمرر ui و auto في الرد الصوتي. Respond Text: يمرر ui و auto.
- حُذف فرع الاختبار المؤقت (Test UI? / Test UI Reply).
- ملاحظة: similar_products صار فارغاً دائماً، فنسخ APK القديمة لن تعرض المنتجات.

### الخطوة 3 (مقترحة كالتالية — مشكلة أمنية)
أداة MySQL Store Data هي select واسم الجدول يختاره الوكيل ($fromAI('Table')) بدون شرط، فيقدر يقرأ users و payments و customers وغيرها. يجب استبدالها بأدوات ثابتة على جداول الكتالوج، والطلبات مقيدة برقم العميل من التوكن، قبل الاستخدام مع عملاء حقيقيين.

### ملاحظات
- كان في MainWrapperScreen كيوبت تنقل محلي يغطي الكيوبت العام في main.dart، فالصفحات المفتوحة فوق الواجهة لم تكن تقدر تغيّر التبويب. تم توحيده.
- NewProductCard يحسب الخصم كمبلغ (السعر - discount_perce) بينما اسم العمود والقيم (30, 70, 100) توحي بنسبة — ينتظر تأكيد المستخدم.
- في التجربة كتب الوكيل سعراً نصياً بالكلمات وبالريال في رسالة كتابية، والتطبيق يعرض الأسعار بالدولار — يستحق مراجعة في الموجه لاحقاً.

## أعمال أخرى تمت مؤخراً في التطبيق (للسياق)
- رسائل صوتية في الدردشة مثل واتساب (تسجيل، موجة، سرعات، رد صوتي).
- واجهة الجديد: أسبوع + 7 أيام، خصومات الأسبوع، بطاقات جديدة، API date_from و discount_from في Laravel.
- ProductCatalog محلي، تحديث تلقائي كل 10 دقائق، حفظ بدون نت عبر dio_cache_interceptor (AppCache)، LazyIndexedStack.
- زر AddToCartButton بحركة السلة الجديدة، CartAddButton موحد، AppTip للتلميحات على الويب فقط.
