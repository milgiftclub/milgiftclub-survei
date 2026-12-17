// Fase 1 (kupon belum aktif): 1 orang = 1 kesempatan, peluang sama
const { makeEnv } = require('./gsmock'); const assert = require('assert');
const { ctx } = makeEnv(); ctx.setup(); global.__viewer = global.__owner = 'admin@mildigital.id';
ctx.saveSettings_({ PERIODE_LIST: JSON.stringify([{ ke: 1, tahun: 2027, mulai: '2026-12-01', selesai: '2027-03-31', umumkan: '2027-04-14' }]) });
const base = { O1: 'Ya, saya setuju dan bersedia mengikuti survei', QC1: 'Biru', Z1: 'Tidak', S1: '25-34 tahun', S2: 'Wanita', A1: 'DKI Jakarta' };
ctx.submitResponse({ sid: 'a1', variant: 'v1', durasi: 600, answers: Object.assign({}, base, { Z2: '@dua', Z3: '081211110001' }) });
ctx.submitResponse({ sid: 'a2', variant: 'v2', durasi: 600, answers: Object.assign({}, base, { Z2: '@dua', Z3: '081211110001' }) });
ctx.submitResponse({ sid: 'b1', variant: 'v1', durasi: 600, answers: Object.assign({}, base, { Z2: '@satu', Z3: '081211110002' }) });
for (const on of [false, true]) {
  ctx.saveSettings_({ KUPON_AKTIF: on }); ctx.SET_MEMO_ = null; ctx.MEMO_ = null;
  const e = ctx.adminEligible('all', 'Periode 1 2027'); console.log(on ? 'kupon AKTIF' : 'kupon OFF  ', '| bobot:', e.rows.map(r => r[1] + '=' + r[4]).join(', '), '| total', e.stats.kupon);
  if (!on) assert.strictEqual(e.rows.map(r => r[4]).join(','), '1,1'); else assert(e.rows.some(r => r[4] > 1));
}
console.log('OK undi_sama_test');
