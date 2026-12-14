// Uji mode cek: tombol Buka survei di Dashboard langsung ke pertanyaan inti, jawaban tidak disimpan
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'); const assert = require('assert');
const { makeEnv } = require('./gsmock'); const { ctx } = makeEnv(); ctx.setup(); global.__viewer = global.__owner = 'admin@mildigital.id';
const c = ctx.adminBuilderSave({ name: 'Survei Live Shopping', target: 300, questions: [{ text: 'Seberapa sering kamu nonton live shopping?', type: 'single', options: [{ t: 'Sering' }, { t: 'Jarang' }] }, { text: 'Kenapa?', type: 'text' }] }, true);
const root = path.join(__dirname, '../../site'), SP = '/home/claude/shots/'; fs.mkdirSync(SP, { recursive: true });
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 390, height: 760 } }); const errs = []; p.on('pageerror', e => errs.push(e.message)); const calls = [];
  await p.route('https://milgiftclub.github.io/**', rt => { let u = new URL(rt.request().url()).pathname.replace('/milgiftclub-survei', ''); if (u.endsWith('/')) u += 'index.html'; let body = fs.readFileSync(path.join(root, u), 'utf8');
    if (u.endsWith('config.js')) body = body.replace(/API_V1:\s*'[^']*'/, "API_V1: 'https://api.test/x'").replace(/API_V2:\s*'[^']*'/, "API_V2: 'https://api.test/x'");
    rt.fulfill({ body, contentType: u.endsWith('.js') ? 'application/javascript' : 'text/html' }); });
  await p.route('https://api.test/**', rt => { const q = JSON.parse(rt.request().postData()); calls.push(q.fn); global.__viewer = ''; ctx.MEMO_ = null; ctx.CUSTOM_MEMO_ = null; rt.fulfill({ contentType: 'application/json', body: ctx.webApi(q.fn, q.args) }); });
  await p.route('https://fonts.googleapis.com/**', rt => rt.abort());
  for (const [nm, url] of [['custom', c.link.replace(/^.*\/s\//, 'https://milgiftclub.github.io/milgiftclub-survei/s/') + '&cek=1'], ['semua', 'https://milgiftclub.github.io/milgiftclub-survei/semua/?cek=1']]) {
    await p.goto(url); await p.waitForSelector('#next', { timeout: 15000 }); await p.waitForTimeout(600);
    const first = await p.evaluate(() => window.__ctl ? window.__ctl.at() : (window.__ST && window.__ST.cur && (window.__ST.cur.id || window.__ST.cur)));
    const txt = (await p.textContent('#app')).replace(/\s+/g, ' ').slice(0, 140); console.log(nm, '| pertanyaan pertama:', first, '|', txt);
    await p.screenshot({ path: SP + 'cek_' + nm + '.png' });
    assert(!/^(O1|Z2)$/.test(String(first)), 'tidak boleh mulai dari pembuka');
  }
  console.log('panggilan simpan jawaban:', calls.filter(f => f === 'submitResponse').length);
  console.log('JS errors:', errs); await b.close(); assert(!errs.length); console.log('OK cek_test');
})();
