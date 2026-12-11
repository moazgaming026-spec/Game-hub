# نشر GAMEHUB على Vercel

## نوع النشر
هذه النسخة تنشر الواجهة الموجودة داخل `public` كموقع Static على Vercel، وتستخدم Supabase مباشرة للمصادقة وقاعدة البيانات والتخزين. ملف `server.js` وقاعدة SQLite المحلية ليسا جزءًا من تشغيل Vercel؛ لا تعتمد على تخزين الملفات المحلي أو جلسات Express على Vercel.

## خطوات النشر
1. فك ضغط المشروع وارفع مجلد `GAMEHUB-Full-Stack` إلى مستودع GitHub جديد.
2. افتح Vercel واختر Add New → Project ثم اربط مستودع GitHub.
3. اترك Framework Preset على Other.
4. اجعل Root Directory هو جذر المشروع `GAMEHUB-Full-Stack`.
5. لا تضف Build Command. اجعل Output Directory هو `public` (وهو مضبوط أيضًا في `vercel.json`).
6. اضغط Deploy.
7. بعد ظهور نطاق Vercel، افتح Supabase → Authentication → URL Configuration.
8. ضع رابط الموقع المنشور في Site URL، وأضفه أيضًا إلى Redirect URLs بالشكل `https://YOUR-DOMAIN.vercel.app/**`.
9. افتح `https://YOUR-DOMAIN.vercel.app/` ثم اختبر التسجيل والدخول.
10. افتح `https://YOUR-DOMAIN.vercel.app/admin` لتجربة لوحة الإدارة.

## متطلبات Supabase قبل اختبار الإدارة
- ملف `public/supabase-config.js` يجب أن يحتوي Project URL ومفتاح Publishable/anon فقط. لا تضع `service_role` أو أي مفتاح سري في ملفات الواجهة.
- يجب أن تكون جداول `profiles` و`games` و`reviews` و`downloads` و`favorites` و`activity` و`settings` موجودة، مع سياسات RLS الصحيحة.
- يجب أن يكون للمستخدم ملف في `profiles` بنفس Auth user ID، و`role = 'admin'` و`status = 'active'`.
- يجب أن تكون Storage buckets المسماة `game-covers` و`game-files` موجودة وسياساتها مناسبة.
- لا تشغّل ملفات bootstrap على قاعدة بيانات قائمة دون فحص؛ استخدم `supabase/inspect_readonly.sql` أولًا.

## ملاحظة مهمة عن الخطأ 400
نشر الموقع على Vercel لا يصلح تلقائيًا خطأ `400` من `/auth/v1/token?grant_type=password`. إذا استمر، افتح DevTools → Network → طلب `token` → Response واقرأ `msg` أو `message`. لا تشارك كلمة المرور أو أي مفتاح سري. إذا كان الرد `Invalid login credentials` فتحقق من البريد وكلمة المرور؛ وإذا كان `Email not confirmed` أكّد البريد أو راجع إعداد تأكيد البريد في Supabase.

## الملفات المستخدمة فعليًا على Vercel
- `public/index.html`
- `public/admin.html`
- ملفات CSS وJavaScript داخل `public`
- `vercel.json`

`vercel.json` يحدد `public` كمجلد النشر ويحوّل `/admin` و`/admin/` إلى `admin.html`.
