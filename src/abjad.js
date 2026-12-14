// حساب الأبجد الكبير (الجُمّل الكبير) — الترتيب المشرقي
// أبجد هوز حطي كلمن سعفص قرشت ثخذ ضظغ
export const VALUES = {
  'ا': 1, 'أ': 1, 'إ': 1, 'آ': 1, 'ء': 1, 'ٱ': 1,
  'ب': 2, 'ج': 3, 'د': 4, 'ه': 5, 'ة': 5,
  'و': 6, 'ؤ': 6, 'ز': 7, 'ح': 8, 'ط': 9,
  'ي': 10, 'ى': 10, 'ئ': 10, 'ی': 10,
  'ك': 20, 'ک': 20, 'ل': 30, 'م': 40, 'ن': 50,
  'س': 60, 'ع': 70, 'ف': 80, 'ص': 90, 'ق': 100,
  'ر': 200, 'ش': 300, 'ت': 400, 'ث': 500, 'خ': 600,
  'ذ': 700, 'ض': 800, 'ظ': 900, 'غ': 1000,
  // حروف فارسية/عراقية تُحسب على أصلها
  'پ': 2, 'چ': 3, 'ژ': 7, 'گ': 20, 'ڤ': 80,
};

// خيارات: taMarbuta = 5 (مثل الهاء، الافتراضي) أو 400 (مثل التاء)
export function abjad(text, opts = {}) {
  const taVal = opts.taMarbuta === 400 ? 400 : 5;
  const clean = String(text || '')
    .replace(/[ً-ٰٟـ]/g, ''); // تشكيل + تطويل
  const letters = [];
  let total = 0;
  for (const ch of clean) {
    let v = VALUES[ch];
    if (v === undefined) continue;
    if (ch === 'ة') v = taVal;
    letters.push({ letter: ch, value: v });
    total += v;
  }
  return { text: clean.trim(), total, letters };
}

// يبني فهرس: القيمة ← الكلمات
export function buildIndex(wordsText, opts = {}) {
  const words = [...new Set(
    wordsText.split(/[،,\n]/).map(w => w.trim()).filter(Boolean)
  )];
  const byValue = new Map();
  for (const w of words) {
    const t = abjad(w, opts).total;
    if (!t) continue;
    if (!byValue.has(t)) byValue.set(t, []);
    byValue.get(t).push(w);
  }
  const values = [...byValue.keys()].sort((a, b) => a - b);
  return { words, byValue, values };
}

// النتيجة الكاملة: العدد + جدول المشابهات (نفس العدد)
// وإذا ماكو مشابه يطلع أقرب الكلمات
export function lookup(word, index, opts = {}) {
  const r = abjad(word, opts);
  const norm = s => s.replace(/\s+/g, ' ').trim();
  const same = (index.byValue.get(r.total) || [])
    .filter(w => norm(w) !== norm(r.text))
    .map(w => ({ word: w, value: r.total }));
  let nearest = [];
  if (!same.length && r.total) {
    nearest = index.values
      .map(v => ({ v, d: Math.abs(v - r.total) }))
      .sort((a, b) => a.d - b.d)
      .slice(0, 6)
      .flatMap(({ v }) => index.byValue.get(v).map(w => ({ word: w, value: v, diff: v - r.total })))
      .slice(0, 10);
  }
  return {
    word: r.text,
    value: r.total,
    letters: r.letters,
    similarCount: same.length,
    similar: same,
    nearest,
    dictionarySize: index.words.length,
  };
}
