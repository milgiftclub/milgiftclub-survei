// Uji periode otomatis per 3 bulan + survei tanpa tutup otomatis
const { makeEnv } = require('./gsmock'); const assert = require('assert');
function env(today) {
  const { ctx } = makeEnv(); ctx.setup(); global.__viewer = global.__owner = 'admin@mildigital.id';
  if (today) { const RD = ctx.Date, fixed = new RD(today + 'T10:00:00+07:00').getTime(); class FD extends RD { constructor(...a) { if (a.length) super(...a); else super(fixed); } static now() { return fixed; } } ctx.Date = FD; }
  return ctx;
}
const show = (ctx, tag) => { ctx.SET_MEMO_ = null; ctx.MEMO_ = null; const m = ctx.mainPeriode_('v1'); console.log(tag.padEnd(30), '|', m.label, '|', m.periode, '| pengumuman', m.announce); return m; };
// 1) skenario sekarang: Periode 1 2027 (18 Des 2026 - 31 Mar 2027)
for (const [today, expLabel, expHingga] of [['2026-12-14', 'Periode 1 2027', '31 Maret 2027'], ['2027-01-05', 'Periode 1 2027', '31 Maret 2027'], ['2027-04-01', 'Periode 2 2027', '30 Juni 2027'], ['2027-12-15', 'Periode 4 2027', '31 Desember 2027'], ['2028-02-01', 'Periode 1 2028', '31 Maret 2028']]) {
  const ctx = env(today);
  ctx.saveSettings_({ PERIODE_LIST: JSON.stringify([{ ke: 1, tahun: 2027, mulai: '2026-12-18', selesai: '2027-03-31', umumkan: '2027-04-14' }]), PERIODE_KE: 1, PERIODE_TAHUN: 2027, TUTUP_V1: '2026-12-31T23:59' });
  global.__viewer = ''; ctx.autoSnapshot(); global.__viewer = 'admin@mildigital.id';   // tugas: hapus tutup otomatis + simpan periode
  const m = show(ctx, 'hari ini ' + today);
  assert(m.label.endsWith(expLabel), m.label); assert.strictEqual(m.periode, 'Hingga ' + expHingga);
  assert(ctx.surveyList_().find(x => x.v === 'v1').open, 'survei tetap buka');
  if (today === '2027-12-15') console.log('   daftar periode tersimpan:', JSON.parse(ctx.set_('PERIODE_LIST')).map(p => p.ke + '/' + p.tahun + ' ' + p.mulai + '..' + p.selesai + ' (umumkan ' + p.umumkan + ')').join(' ; '));
}
console.log('OK periode_auto_test');
