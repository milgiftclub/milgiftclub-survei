// Uji cache baca + muat latar belakang: setelah Dashboard terbuka, pindah halaman tidak perlu memanggil server lagi
process.env.MOCK_CACHE = '1';
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'); const assert = require('assert');
const { makeEnv } = require('./gsmock'); const { ctx } = makeEnv(); ctx.setup();
global.__owner = global.__viewer = 'admin@mildigital.id';
let s = ctx.adminSimulasiMulai(); while (!s.selesai) s = ctx.adminSimulasiBatch(); ctx.snapBuild_();
const boot = JSON.stringify(ctx.adminSummary(null)).replace(/</g, '\\u003c');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1360, height: 900 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  const calls = []; let phase = 'awal';
  await p.exposeFunction('gsCall', (fn, args) => { calls.push(phase + ':' + fn); global.__viewer = 'admin@mildigital.id'; ctx.MEMO_ = null; ctx.CUSTOM_MEMO_ = null; ctx.SET_MEMO_ = null; try { return JSON.stringify({ ok: ctx[fn](...JSON.parse(args)) }); } catch (x) { return JSON.stringify({ err: x.message }); } });
  await p.addInitScript(`window.google={script:{run:(function mk(ok,fail){return new Proxy({},{get(_,fn){if(fn==='withSuccessHandler')return f=>mk(f,fail);if(fn==='withFailureHandler')return f=>mk(ok,f);return (...a)=>new Promise(r=>setTimeout(r,${process.env.LAT || 300})).then(()=>window.gsCall(fn,JSON.stringify(a))).then(r=>{r=JSON.parse(r); if(r.err){fail&&fail(new Error(r.err))} else ok&&ok(r.ok)})}})})()}};`);
  await p.route('https://cdnjs.cloudflare.com/**', rt => rt.fulfill({ body: fs.readFileSync(path.join(path.dirname(require.resolve('chart.js')), 'chart.umd.js'), 'utf8'), contentType: 'application/javascript' }));
  await p.route('https://fonts.googleapis.com/**', rt => rt.fulfill({ body: '', contentType: 'text/css' }));
  const html = fs.readFileSync('../survey_out/Admin.html', 'utf8').replace('<?= userEmail ?>', 'admin@mildigital.id').replace('<?= userRole ?>', 'admin').replace('<?= userRoleLabel ?>', 'Admin').replace('<?!= boot ?>', boot);
  fs.writeFileSync(path.join(__dirname, 'admin_page_pf.html'), html);
  const t0 = Date.now(); await p.goto('file://' + path.join(__dirname, 'admin_page_pf.html'));
  await p.waitForFunction(() => window.SUM && document.querySelectorAll('#sv-list button').length > 0, null, { timeout: 20000 }); console.log('Ringkasan tampil dalam', Date.now() - t0, 'ms | panggilan server saat buka:', calls.filter(c => c.startsWith('awal')).join(',') || 'tidak ada');
  phase = 'latar'; await p.waitForTimeout(12000); console.log('dimuat di latar belakang:', calls.filter(c => c.startsWith('latar')).length, 'panggilan');
  phase = 'klik';
  for (const pg of ['resp', 'report', 'ct', 'people', 'panel', 'period', 'draw', 'tukar', 'blok', 'set', 'akses']) {
    const before = calls.length, t = Date.now(); await p.click('nav.side > button[data-p="' + pg + '"]');
    await p.waitForFunction(id => { const e = document.getElementById('p-' + id); return e && !(e.querySelector('.loading') && e.querySelector('.loading').offsetParent && /Memuat/.test(e.querySelector('.loading').textContent)); }, pg, { timeout: 20000 }).catch(() => {});
    console.log('  ' + pg.padEnd(7), String(Date.now() - t).padStart(5), 'ms | panggilan baru:', calls.slice(before).map(c => c.split(':')[1]).join(',') || '-');
  }
  for (let i = 0; i < 3; i++) { const before = calls.length, t = Date.now(); await p.locator('#sv-list button').nth(i).click(); await p.waitForFunction(() => !document.querySelector('#sv-ins .loading'), null, { timeout: 20000 }).catch(() => {}); console.log('  survei#' + i, String(Date.now() - t).padStart(5), 'ms | panggilan baru:', calls.slice(before).map(c => c.split(':')[1]).join(',') || '-'); }
  // perubahan mengosongkan cache
  const before = calls.length; await p.click('nav.side > button[data-p="set"]'); await p.evaluate(() => run('adminSaveSettings', {}).then(() => run('adminSettings')));
  await p.waitForTimeout(1500); console.log('setelah simpan -> baca ulang dari server:', calls.slice(before).map(c => c.split(':')[1]).join(','));
  assert(calls.slice(before).filter(c => /adminSettings$/.test(c)).length === 1);
  console.log('JS errors:', errs); await b.close(); fs.unlinkSync(path.join(__dirname, 'admin_page_pf.html')); assert(!errs.length); console.log('OK prefetch_test');
})();
