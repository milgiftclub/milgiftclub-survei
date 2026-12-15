// Uji hapus responden dari Database Responden
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'); const assert = require('assert');
const { makeEnv } = require('./gsmock'); const { ctx, sheets } = makeEnv(); ctx.setup(); global.__viewer = global.__owner = 'admin@mildigital.id';
const base = { O1: 'Ya, saya setuju dan bersedia mengikuti survei', QC1: 'Biru', Z1: 'Tidak', S1: '18-24 tahun', S2: 'Pria', A1: 'Kota Bandung' };
ctx.submitResponse({ sid: 'r1', variant: 'v1', answers: Object.assign({}, base, { Z2: '@robertignatius', Z3: '08115409697' }) });
ctx.submitResponse({ sid: 'r2', variant: 'v2', answers: Object.assign({}, base, { Z2: '@robertignatius', Z3: '08115409697' }) });
ctx.submitResponse({ sid: 'o1', variant: 'v1', answers: Object.assign({}, base, { Z2: '@lain', Z3: '081299990000' }) });
const SP = '/home/claude/shots/'; fs.mkdirSync(SP, { recursive: true });
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1360, height: 900 } }); const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('dialog', d => { console.log('konfirmasi:', d.message().replace(/\n+/g, ' / ')); d.accept(); });
  await p.exposeFunction('gsCall', (fn, args) => { global.__viewer = 'admin@mildigital.id'; ctx.MEMO_ = null; ctx.CUSTOM_MEMO_ = null; ctx.SET_MEMO_ = null; try { return JSON.stringify({ ok: ctx[fn](...JSON.parse(args)) }); } catch (x) { return JSON.stringify({ err: x.message }); } });
  await p.addInitScript(`window.google={script:{run:(function mk(ok,fail){return new Proxy({},{get(_,fn){if(fn==='withSuccessHandler')return f=>mk(f,fail);if(fn==='withFailureHandler')return f=>mk(ok,f);return (...a)=>window.gsCall(fn,JSON.stringify(a)).then(r=>{r=JSON.parse(r); if(r.err){fail&&fail(new Error(r.err))} else ok&&ok(r.ok)})}})})()}};`);
  await p.route('https://cdnjs.cloudflare.com/**', rt => rt.fulfill({ body: fs.readFileSync(path.join(path.dirname(require.resolve('chart.js')), 'chart.umd.js'), 'utf8'), contentType: 'application/javascript' }));
  await p.route('https://fonts.googleapis.com/**', rt => rt.fulfill({ body: '', contentType: 'text/css' }));
  const html = fs.readFileSync('../survey_out/Admin.html', 'utf8').replace('<?= userEmail ?>', 'admin@mildigital.id').replace('<?= userRole ?>', 'admin').replace('<?= userRoleLabel ?>', 'Admin');
  fs.writeFileSync(path.join(__dirname, 'admin_page_del.html'), html);
  await p.goto('file://' + path.join(__dirname, 'admin_page_del.html')); await p.waitForTimeout(2000);
  await p.click('nav.side > button[data-p="people"]'); await p.waitForSelector('#pp-t tr.click', { timeout: 20000 }); await p.waitForTimeout(500);
  console.log('sebelum:', (await p.$$eval('#pp-t tr.click td:first-child', x => x.map(e => e.textContent))).join(', '));
  await p.locator('#pp-t').screenshot({ path: SP + 'ppl_hapus.png' });
  const row = p.locator('#pp-t tr.click', { hasText: '@robertignatius' }); await row.locator('[data-del]').click(); await p.waitForTimeout(2500);
  const after = await p.$$eval('#pp-t tr.click td:first-child', x => x.map(e => e.textContent)); console.log('sesudah:', after.join(', '));
  console.log('jawaban tersisa:', Object.values(sheets).filter(s => /^Jawaban/.test(s.name)).map(s => s.name + '=' + (s.d.length - 1)).join(', '), '| toast:', await p.textContent('#toast').catch(() => ''));
  assert(!after.includes('@robertignatius') && after.includes('@lain'));
  const arsip = Object.values(sheets).filter(s => /^Arsip hapus/.test(s.name)).map(s => s.name + '=' + (s.d.length - 1)); console.log('cadangan:', arsip.join(', '));
  console.log('sisa jawaban:', Object.values(sheets).filter(s => /^Jawaban/.test(s.name)).map(s => s.name + '=' + (s.d.length - 1)).join(', '));
  console.log('JS errors:', errs); await b.close(); fs.unlinkSync(path.join(__dirname, 'admin_page_del.html')); assert(!errs.length); console.log('OK hapus_responden_test');
})();
