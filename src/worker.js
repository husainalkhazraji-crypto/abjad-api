// Cloudflare Worker: API لحساب الأبجد الكبير + صفحة الواجهة
import { buildIndex, lookup } from './abjad.js';
import { WORDS_TEXT } from './words.js';
import UI from './ui.html'; // wrangler يقرا ملفات html كنص

const PAGE = UI.replace('/*ENGINE*/', "const compute = async (w, ta) => { const r = await fetch('/api/abjad?word=' + encodeURIComponent(w) + '&ta=' + ta); if (!r.ok) throw new Error(); return r.json(); };");

const IDX = { 5: buildIndex(WORDS_TEXT), 400: buildIndex(WORDS_TEXT, { taMarbuta: 400 }) };
const CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': 'GET,POST,OPTIONS', 'Access-Control-Allow-Headers': 'Content-Type' };
const json = (o, status = 200) => new Response(JSON.stringify(o, null, 2), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS } });

export default {
  async fetch(req) {
    const url = new URL(req.url);
    if (req.method === 'OPTIONS') return new Response(null, { headers: CORS });

    if (url.pathname === '/api/abjad') {
      let word = url.searchParams.get('word'), ta = url.searchParams.get('ta');
      if (req.method === 'POST') {
        const body = await req.json().catch(() => ({}));
        word = body.word ?? word; ta = body.ta ?? ta;
      }
      if (!word || !word.trim()) return json({ error: 'لازم ترسل كلمة: ?word=...' }, 400);
      if (word.length > 200) return json({ error: 'الكلمة طويلة كلش' }, 400);
      const t = Number(ta) === 400 ? 400 : 5;
      return json(lookup(word, IDX[t], { taMarbuta: t }));
    }

    if (url.pathname === '/' || url.pathname === '/index.html')
      return new Response(PAGE, { headers: { 'Content-Type': 'text/html; charset=utf-8' } });

    return json({ error: 'not found', use: '/api/abjad?word=محمد' }, 404);
  },
};
