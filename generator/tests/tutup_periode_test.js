// Uji: tanggal "Hingga" & tutup otomatis survei ikut akhir periode aktif
const { makeEnv } = require('./gsmock'); const assert = require('assert');
const { ctx } = makeEnv(); ctx.setup(); global.__viewer = global.__owner = 'admin@mildigital.id';
const c = ctx.adminBuilderSave({ name: 'Survei Gaya Berpenampilan', target: 300, questions: [{ text: 'x?', type: 'single', options: [{ t: 'a' }, { t: 'b' }] }] }, true);
ctx.adminCustomSet(c.id, { open: true, tutup: '2026-12-31T23:59', kupon: 2, target: 300 });
ctx.adminPeriodSave([{ ke: 1, tahun: 2027, mulai: '2026-12-18', selesai: '2027-03-31', umumkan: '2027-04-14' }], 'Periode 1 2027');
ctx.saveSettings_({ TUTUP_V1: '2026-12-31T23:59', TUTUP_V2: '2026-12-31T23:59' }); ctx.CUSTOM_MEMO_ = null; ctx.adminCustomSet(c.id, { open: true, tutup: '2026-12-31T23:59', kupon: 2, target: 300 });   // kondisi live: periode sudah disimpan, tutup masih 31 Des
ctx.SET_MEMO_ = null; ctx.CUSTOM_MEMO_ = null;
console.log('sebelum: v1', ctx.mainPeriode_('v1').periode, '| custom', ctx.customPeriode_(ctx.customById_(c.id)).periode);
{ const d = {}; ctx.TUGAS_SEKALI.forEach(t => { if (t.id !== '2026-12-14-tutup-ikut-periode') d[t.id] = { ok: true, hasil: [] }; }); ctx.PropertiesService.getScriptProperties().setProperty('TUGAS_SELESAI', JSON.stringify(d)); }   // tugas lama sudah jalan di live
global.__viewer = ''; ctx.autoSnapshot(); global.__viewer = 'admin@mildigital.id'; ctx.SET_MEMO_ = null; ctx.CUSTOM_MEMO_ = null;
const th = ctx.adminTugasStatus()['2026-12-14-tutup-ikut-periode'].hasil; assert(th.length === 3, th);
console.log('tugas:', JSON.stringify(ctx.adminTugasStatus()['2026-12-14-tutup-ikut-periode'].hasil));
const a = ctx.mainPeriode_('v1').periode, b = ctx.customPeriode_(ctx.customById_(c.id)).periode;
console.log('sesudah: v1', a, '| v2', ctx.mainPeriode_('v2').periode, '| custom', b, '| v1 masih buka 15 Jan 2027?', !ctx.closed_('2027-03-31T23:59'));
assert.strictEqual(a, 'Hingga 31 Maret 2027'); assert.strictEqual(b, 'Hingga 31 Maret 2027');
// diperpanjang lewat menu Periode -> ikut bergeser
ctx.adminPeriodSave([{ ke: 1, tahun: 2027, mulai: '2026-12-18', selesai: '2027-04-30', umumkan: '' }], 'Periode 1 2027'); ctx.SET_MEMO_ = null; ctx.CUSTOM_MEMO_ = null;
const a2 = ctx.mainPeriode_('v1').periode; console.log('diperpanjang:', a2, '| custom', ctx.customPeriode_(ctx.customById_(c.id)).periode, '| pengumuman', ctx.announceText_());
assert.strictEqual(a2, 'Hingga 30 April 2027'); console.log('OK tutup_periode_test');
