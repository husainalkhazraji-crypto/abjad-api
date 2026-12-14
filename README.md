# Abjad API — حاسبة الأبجد الكبير

API يحسب أي كلمة بحساب الجُمّل الكبير (أبجد هوز حطي كلمن سعفص قرشت ثخذ ضظغ) ويطلع جدول الكلمات اللي إلها نفس العدد.

## الاستعمال
```
GET /api/abjad?word=محمد
GET /api/abjad?word=فاطمة&ta=400     (التاء المربوطة = 400 بدل 5)
POST /api/abjad   {"word":"علي"}
```
الجواب:
```json
{ "word": "محمد", "value": 92, "letters": [...], "similarCount": 3,
  "similar": [{"word":"نبيل","value":92}, ...], "nearest": [], "dictionarySize": 981 }
```
وإذا ماكو كلمة بنفس العدد، `nearest` يجيب أقرب الكلمات.

## الملفات
- `src/abjad.js` — قيم الحروف والحساب
- `src/words.js` — قاموس الكلمات (ضيف عليه شكد ما تريد، افصل بفارزة «،»)
- `src/worker.js` — الـ API (Cloudflare Worker) ويعرض الواجهة على `/`
- `src/ui.html` — صفحة الواجهة

## النشر على Cloudflare (مجاناً)
1. ادخل dash.cloudflare.com ← Workers & Pages ← Create ← Import a repository.
2. اختار هذا الريبو `abjad-api`، واترك الإعدادات مثل ما هي (يقرا wrangler.toml).
3. Deploy — يطلعلك رابط مثل `abjad-api.<اسمك>.workers.dev`.
