# GAMEHUB — نسخة تنظيف ومراجعة

## ما تم
- إزالة `node_modules` وملفات Git والملفات المؤقتة وقاعدة SQLite المحلية وملف `.env` من حزمة المشاركة.
- الإبقاء على ملفات الموقع والواجهة الإدارية وملفات Supabase وملفات SQL.
- لم يتم حذف أو تغيير أي بيانات داخل مشروع Supabase الخاص بك.

## قبل النشر
1. لا ترفع ملف `.env` أو قاعدة البيانات المحلية أو أي مفاتيح سرية إلى GitHub.
2. إذا كنت تنشر على GitHub Pages، انشر محتويات مجلد `docs` من إعدادات Pages.
3. افتح إعدادات Supabase > Authentication > URL Configuration وأضف رابط موقعك إلى Site URL وRedirect URLs.
4. تحقق أن `public.supabase-config.js` يحتوي Project URL وPublishable/anon key فقط. هذا المفتاح مخصص للواجهة العامة، والحماية يجب أن تكون عبر RLS.
5. افتح الموقع ثم جرّب تسجيل الدخول بحساب موجود في Supabase Auth.

## تشخيص لوحة الإدارة
ملفات الواجهة تشير إلى أن لوحة الإدارة تعتمد على:
- Supabase Auth لتسجيل الدخول.
- `public.profiles` لاسم المستخدم والدور والحالة.
- الدور المطلوب لفتح لوحة الإدارة هو `admin` والحالة `active`.

إذا ظهر في Network طلب:
`/auth/v1/token?grant_type=password` مع HTTP 400
فهذا رد من Supabase Auth وليس خطأ في رسم لوحة الإدارة. غالبًا بيانات الدخول غير صحيحة، أو البريد غير مؤكد، أو إعدادات Auth لا تسمح بتسجيل الدخول. افتح Network > الطلب > Response لمعرفة رسالة Supabase الدقيقة.

إذا نجح تسجيل الدخول ثم ظهر خطأ `PGRST205` أو `public.profiles`، فالمشكلة في جدول profiles أو تحديث schema cache أو صلاحيات RLS. لا تشغّل ملفات bootstrap عشوائيًا: `bootstrap_gamehub_final.sql` مخصص لمشروع جديد لا توجد فيه جداول/سياسات GAMEHUB؛ وهو يوقف التنفيذ إذا وجد عناصر موجودة. افحص الحالة أولًا باستخدام `supabase/inspect_readonly.sql` ثم اختر إصلاحًا مناسبًا دون حذف بيانات.

## التشغيل المحلي
- Node.js 20+
- `npm install`
- انسخ `.env.example` إلى `.env` وغيّر كلمة مرور المدير وSESSION_SECRET.
- `npm start`
- افتح `http://localhost:3000`

ملاحظة: نسخة GitHub Pages تستخدم Supabase، أما التشغيل المحلي فيستخدم Express وSQLite؛ الحسابات والبيانات في النظامين منفصلة.
