// Uji sistem kupon disimpan (KUPON_AKTIF = false) dan Periode 1 hanya 2 survei utama
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'); const assert = require('assert');
process.env.MOCK_CACHE = '1';
const { makeEnv } = require('./gsmock'); const { ctx } = makeEnv(); ctx.setup(); global.__viewer = global.__owner = 'admin@mildigital.id';
const base = { O1: 'Ya, saya setuju dan bersedia mengikuti survei', QC1: 'Biru', Z1: 'Tidak', S1: '25-34 tahun', S2: 'Wanita', A1: 'DKI Jakarta' };
ctx.submitResponse({ sid: 'a1', variant: 'v1', answers: Object.assign({}, base, { Z2: '@rina', Z3: '081211110009' }) });
const live = ctx.adminBuilderSave({ name: 'Survei Live Shopping', target: 300, questions: [{ text: 'x?', type: 'single', options: [{ t: 'a' }, { t: 'b' }] }] }, true);
ctx.adminKatalogSave && ctx.adminKatalogSave([{ id: 'k1', nama: 'Totebag', brand: 'Kale', kupon: 1, stok: 5, aktif: true }]);
{ const d = {}; ctx.TUGAS_SEKALI.forEach(t => { if (t.id !== '2026-12-14-periode1-dua-survei') d[t.id] = { ok: true, hasil: [] }; }); ctx.PropertiesService.getScriptProperties().setProperty('TUGAS_SELESAI', JSON.stringify(d)); }
global.__viewer = ''; ctx.autoSnapshot(); global.__viewer = 'admin@mildigital.id'; ctx.CUSTOM_MEMO_ = null; ctx.SET_MEMO_ = null;
console.log('tugas:', JSON.stringify(ctx.adminTugasStatus()['2026-12-14-periode1-dua-survei'].hasil));
console.log('survei aktif:', ctx.surveyList_().filter(x => x.open).map(x => x.name).join(' | '));
assert.strictEqual(ctx.surveyList_().filter(x => x.open).map(x => x.v).join(','), 'v1,v2');
console.log('tukarKupon saat off:', JSON.stringify(ctx.tukarKupon('@rina', '0009', 'k1', 'tersimpan')));
const root = path.join(__dirname, '../../site'), SP = '/home/claude/shots/'; fs.mkdirSync(SP, { recursive: true });
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1200, height: 900 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('https://milgiftclub.github.io/**', rt => { let u = new URL(rt.request().url()).pathname.replace('/milgiftclub-survei', ''); if (u.endsWith('/')) u += 'index.html'; let body = fs.readFileSync(path.join(root, u), 'utf8');
    if (u.endsWith('config.js')) body = body.replace(/API_V1:\s*'[^']*'/, "API_V1: 'https://api.test/x'").replace(/API_V2:\s*'[^']*'/, "API_V2: 'https://api.test/x'");
    rt.fulfill({ body, contentType: u.endsWith('.js') ? 'application/javascript' : 'text/html' }); });
  await p.route('https://api.test/**', rt => { const q = JSON.parse(rt.request().postData()); global.__viewer = ''; ctx.MEMO_ = null; ctx.CUSTOM_MEMO_ = null; ctx.SET_MEMO_ = null; rt.fulfill({ contentType: 'application/json', body: ctx.webApi(q.fn, q.args) }); });
  await p.route('https://fonts.googleapis.com/**', rt => rt.abort());
  for (const on of [false, true]) {
    ctx.saveSettings_({ KUPON_AKTIF: on }); ctx.SET_MEMO_ = null;
    await p.goto('https://milgiftclub.github.io/milgiftclub-survei/?ig=rina&ok=1'); await p.waitForSelector('.kup', { timeout: 15000 }); await p.waitForTimeout(800);
    const kup = (await p.textContent('.kup')).replace(/\s+/g, ' '), cards = await p.$$eval('a.sv .m', x => x.map(e => e.textContent)), kat = !!(await p.$('.kt-h'));
    console.log((on ? 'ON ' : 'OFF') + ' | kotak:', kup.slice(0, 110), '| kartu:', cards.join(' / '), '| katalog:', kat);
    await p.locator('.kup').screenshot({ path: SP + 'kup_' + (on ? 'on' : 'off') + '.png' });
    if (!on) { assert(!/kupon/i.test(kup) && !cards.some(c => /kupon/.test(c)) && !kat); }
    await p.goto('https://milgiftclub.github.io/milgiftclub-survei/sk/'); await p.waitForTimeout(1500);
    const sk = await p.$$eval('h2', x => x.filter(h => h.offsetParent).map(h => h.textContent)); console.log('     S&K:', sk.slice(4, 8).join(' | '));
    if (!on) assert(!sk.some(h => /Kupon/.test(h))); else assert(sk.some(h => /Penukaran Kupon/.test(h)));
  }
  console.log('JS errors:', errs); await b.close(); assert(!errs.length); console.log('OK kupon_off_test');
})();
