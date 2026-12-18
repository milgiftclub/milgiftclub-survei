/**
 * MIL Gift Club — Survei Kebiasaan Belanja Online
 * Backend Google Apps Script (container-bound ke Google Sheet).
 *
 * Langkah awal: jalankan menu "MIL Survey > 1. Setup awal" sekali dari Google Sheet.
 * Lihat Panduan Deploy untuk detail.
 */

// ====== KONFIGURASI (boleh diubah) ======
var CONFIG = {
  TARGET_PER_CAT: 300,          // target respons valid per kategori High
  MIN_PER_CAT: 200,             // batas minimum per kategori
  ANNOUNCE_DATE: '4 Januari 2027',  // tanggal pengumuman pemenang
  PERIODE_LABEL: 'Survei MIL Gift Club · Periode 1 2026', // label di halaman pertama
  PERIODE_GIVEAWAY: 'Hingga 31 Desember 2026',  // tampil sebagai "Periode Giveaway" (kosong = tidak ditampilkan)
  HADIAH_UTAMA: 'Apple AirPods 4',            // hadiah utama di halaman pertama
  HADIAH: [                                   // hadiah lainnya (satu baris per hadiah)
    'Voucher MAP Rp500.000 untuk 3 pemenang',
    'Saldo GoPay Rp50.000 untuk 5 pemenang'
  ],
  PESAN_PENUTUP: 'Kamu sudah terdaftar di undian periode ini. Pantau Instagram @milgiftclub untuk pengumuman pemenang!', // kotak kuning di halaman terima kasih
  IG_HANDLE: '@milgiftclub',                  // akun Instagram giveaway (dipakai di semua teks survei)
  LANGKAH_PENUTUP: [                          // petunjuk di halaman terima kasih (langkah 1 = isi survei, otomatis)
    'Follow Instagram @milgiftclub',
    '❤️ Like postingan giveaway ini',
    'Tag 3 teman kamu di kolom komentar',
    'Share postingan ini ke Instagram Story kamu dan tag @milgiftclub',
    'Nantikan pengumuman pemenangnya!'
  ],  PRIVACY_URL: '',              // tautan Kebijakan Privasi (wajib diisi sebelum survei dibuka)
  TNC_URL: 'https://milgiftclub.github.io/milgiftclub-survei/sk/',  // tautan Syarat & Ketentuan giveaway (halaman /sk/)
  TARGET_V1: 1200,              // target respons valid survei v1 (semua kategori)
  TARGET_V2: 600,               // target respons valid survei v2 (Fashion Wanita, Tas & Aksesori, Hijab)
  SURVEY_OPEN: true,            // ubah ke false untuk menutup survei
  EMAIL_BUKA_AKSES: 'milgiftclub@gmail.com', // email untuk permohonan buka akses (ditampilkan ke peserta yang diblokir)
  BATAS_PELANGGARAN: 2,         // pelanggaran ke-N (setelah dibuka) -> suspend
  SUSPEND_BULAN: 6,             // lama suspend (bulan)
  FUNNEL_ALL_CATEGORIES: true,  // true: semua responden menjawab modul funnel untuk kategori belanja terakhirnya; false: hanya kategori High
  SURVEY_NAME: 'Online Shopper Journey 2026' // nama survei ini, dicatat di riwayat panel
};

// ====== DATA (dihasilkan dari draft kuesioner) ======
var CATEGORIES = __CATEGORIES__;   // [kelompok, kategori, prioritas]
var DICTIONARY = __DICTIONARY__;
var QTYPES = __QTYPES__;       // tipe pertanyaan (sa/ma/...) untuk filter Panel
var QOPTS = __QOPTS__;         // urutan pilihan jawaban per pertanyaan (untuk laporan)   // [id, no, topik, pertanyaan]

var SH = { SET: 'Pengaturan', WIN: 'Pemenang', KAT: 'Kategori', RESP: 'Responses', RESP1: 'Jawaban - Semua Kategori', RESP2: 'Jawaban - Fashion Tas Hijab', BLOK: 'Daftar Blokir', SCR: 'Screenout', REKAP: 'Rekap', DICT: 'Kamus Kolom', UNDIAN: 'Eligible Undian', PANEL: 'Panel', CARI: 'Cari Panel', HASIL: 'Hasil Pencarian', SURV: 'Daftar Survei' };

// Kolom profil panel: [nama kolom, sumber jawaban]. Kolom baru dapat ditambahkan di akhir.
var PANEL_COLS = [
  ['panel_id', null], ['nomor_hp', null], ['instagram', 'Z2'], ['tgl_bergabung', null], ['update_terakhir', null],
  ['jumlah_survei', null], ['riwayat_survei', null], ['sumber_pertama', null], ['status_kualitas_terakhir', null],
  ['usia', 'S1'], ['jenis_kelamin', 'S2'], ['kota', 'A1'], ['provinsi', 'provinsi'], ['jabodetabek', 'jabodetabek'], ['tipe_wilayah', 'tipe_wilayah'],
  ['life_stage', 'A4'], ['pekerjaan', 'A5'], ['pendidikan', 'A6'], ['pengeluaran_rumah_tangga', 'A7'],
  ['belanja_online_per_bulan', 'A8'], ['frekuensi_belanja_online', 'S5'], ['platform_dipakai_1bln', 'S4'],
  ['platform_utama', 'B2'], ['kategori_terakhir_dibeli', 'C1'], ['frekuensi_beli_kategori_3bln', 'C2'],
  ['metode_bayar_terakhir', 'L1_PU3'], ['frekuensi_live_shopping', 'D1_lama'], ['penggunaan_paylater', 'D3'], ['momen_beli_live_shopping', 'D4'], ['prioritas_pilih_fashion', 'L1_FA1'], ['sikap_harga_fashion', 'L1_FA2'], ['format_iklan_sosmed_dilihat', 'D5'], ['produk_terakhir_dibeli', 'L1_PT1'], ['harga_produk_terakhir', 'L1_PT2'],
  ['porsi_belanja_online_offline', 'D0'], ['kategori_fokus_dibeli_1bln', 'SC1'], ['riwayat_channel_kategori', 'L1_OF1'], ['sumber_tahu_produk', 'L1_AW5'],
  ['tahun_lahir', 'S0'], ['status_pernikahan', 'A4M'], ['jumlah_anak', 'A4N'], ['usia_anak', 'A4K'], ['peran_belanja_rumah_tangga', 'A9'],
  ['media_sosial_harian', 'A10'], ['durasi_media_sosial', 'A11'], ['metode_pembayaran', 'A12'], ['jenis_hp', 'A13'], ['minat_hobi', 'A14'],
  ['hijab', 'A15'], ['kendaraan', 'A16'], ['profil_diperbarui', 'profil_diperbarui'], ['jenis_tempat_tinggal', 'A18'], ['status_tempat_tinggal', 'A19'], ['jumlah_anggota_rumah_tangga', 'A7N'], ['harga_hp', 'A13H'], ['segmen_hp', 'segmen_hp'], ['generasi', 'generasi'], ['pengeluaran_per_kapita', 'pengeluaran_per_kapita'], ['kelas_ekonomi', 'kelas_ekonomi'], ['ses', 'ses'], ['pengalaman_live_shopping', 'D1']
];
var BLOK_COLS = ['instagram', 'nomor_wa', 'jumlah_pelanggaran', 'pelanggaran_terakhir', 'alasan_terakhir', 'status', 'jumlah_dibuka', 'tanggal_dibuka_terakhir', 'suspend_sampai', 'keterangan', 'buka_akses (centang)', 'sesi_tercatat'];
var WIN_COLS = ['waktu_undian', 'survei', 'hadiah', 'instagram', 'nomor_wa', 'session_id', 'diundi_oleh', 'status', 'catatan', 'periode'];
var PROFILE_KEYS = ['S0', 'S1', 'S2', 'S3', 'A1', 'provinsi', 'tipe_wilayah', 'jabodetabek', 'A18', 'A19', 'A4M', 'A4N', 'A4K', 'A4', 'A5', 'A6', 'A7N', 'A7', 'A8',
  'A9', 'A10', 'A11', 'A12', 'A13', 'A13H', 'A14', 'A15', 'A16'];
var PROFILE_MULTI = ['S3', 'A4K', 'A10', 'A12', 'A14', 'A16'];   // jawaban pilihan ganda (disimpan "a | b")
var PROFILE_REFRESH_DAYS = 183;   // profil > 6 bulan -> responden diminta konfirmasi / isi ulang
function respTab_(variant) {
  if (variant === 'v2') return SH.RESP2;
  var c = variant && variant !== 'v1' ? customById_(variant) : null;
  return c ? c.tab : SH.RESP1;
}
var META = ['timestamp', 'survei', 'periode_giveaway', 'varian', 'versi_kuesioner', 'session_id', 'status', 'durasi_detik', 'kategori_1', 'kategori_2', 'attention_check', 'wa_normal', 'ig_normal', 'profil_dari_survei_sebelumnya', 'profil_diperbarui', 'sumber', 'device_fp', 'user_agent'];

// Link survei publik (deployment Apps Script proyek survei; dari apps-script/deployments.json)
var SURVEY_URL = 'https://script.google.com/macros/s/__SURVEY_DEPLOY__/exec';
// Website survei (GitHub Pages, folder site/) -> link yang dibagikan ke responden. Link Apps Script di atas tetap berfungsi sebagai cadangan.
var WEB_URL = 'https://milgiftclub.github.io/milgiftclub-survei/';

// ====== PENGATURAN (tab "Pengaturan", diubah dari Dashboard) ======
var SET_DEFAULTS = [
  ['SURVEY_OPEN_V1', true, 'Survei Semua Kategori dibuka (TRUE) / ditutup (FALSE)'],
  ['SURVEY_OPEN_V2', true, 'Survei Fashion Wanita, Tas & Aksesori, Hijab dibuka / ditutup'],
  ['TARGET_V1', 1200, 'Target respons valid survei Semua Kategori'],
  ['TARGET_V2', 600, 'Target respons valid survei Fashion Wanita, Tas & Aksesori, Hijab'],
  ['TARGET_PER_CAT', 300, 'Target respons valid per kategori High (survei Semua Kategori)'],
  ['BATAS_PELANGGARAN', 2, 'Pelanggaran ke-N (setelah dibuka) = suspend'],
  ['SUSPEND_BULAN', 6, 'Lama suspend (bulan)'],
  ['KUPON_V1', 2, 'Nilai kupon survei Semua Kategori (1 = pendek, 2 = panjang, 3 = sangat panjang)'],
  ['KUPON_V2', 2, 'Nilai kupon survei Fashion Wanita, Tas & Aksesori, Hijab'],
  ['EMAIL_BUKA_AKSES', 'milgiftclub@gmail.com', 'Email permohonan buka akses (ditampilkan ke peserta yang diblokir)'],
  ['ADMIN_DOMAIN', 'mildigital.id', 'Domain email yang boleh membuka Dashboard'],
  ['ADMIN_EMAIL_TAMBAHAN', '', 'Email lain yang boleh membuka Dashboard (pisahkan dengan koma)'],
  ['LINK_V1', WEB_URL + 'semua/', 'Link survei Semua Kategori (halaman depan / daftar semua survei: ' + WEB_URL + ')'],
  ['LINK_V2', WEB_URL + 'fokus/', 'Link survei Fashion Wanita, Tas & Aksesori, Hijab'],
  ['API_KEY', '', 'Kunci API untuk ATLAS (buat dari Dashboard > API)'],
  ['LINK_SURVEI_BARU', WEB_URL + 's/?id=', 'Awal link survei yang dibuat dari Dashboard (diikuti ID survei)'],
  ['KUPON_AKTIF', false, 'Sistem kupon (saldo kupon, katalog & tukar hadiah, bonus tag) tampil untuk responden. Saat tidak aktif, responden hanya melihat kesempatan undian.'],
  ['SURVEI_PROFIL', '', 'ID Survei Profil. Responden baru wajib mengisinya dulu sebelum survei lain; responden yang sudah punya profil langsung ke survei pilihannya. Kosongkan untuk mematikan.'],
  ['ANTHROPIC_API_KEY', '', 'Kunci API Claude (console.anthropic.com) untuk fitur "Minta AI" di Buat Survei. Kosong = fitur AI mati'],
  ['AI_MODEL', 'claude-sonnet-5-5', 'Model Claude yang dipakai untuk menyusun survei'],
  ['TUTUP_V1', '', 'Survei Semua Kategori tutup otomatis pada tanggal & jam ini (WIB). Kosong = tanpa batas waktu'],
  ['TUTUP_V2', '', 'Survei Fashion Wanita, Tas & Aksesori, Hijab tutup otomatis pada tanggal & jam ini (WIB)'],
  ['PERIODE_OTOMATIS', true, 'Periode giveaway berikutnya dibuat otomatis: mulai sehari setelah periode sebelumnya selesai, berjalan 3 bulan sampai akhir bulan; periode aktif berganti sendiri sesuai tanggal'],
  ['PERIODE_KE', 1, 'Periode giveaway survei utama (angka)'],
  ['PERIODE_TAHUN', 2026, 'Tahun periode giveaway survei utama'],
  ['PERIODE_LIST', '[{"ke":1,"tahun":2026,"mulai":"2026-10-01","selesai":"2026-12-31","umumkan":"2027-01-04"}]', 'Daftar periode giveaway (diatur dari menu Periode Giveaway)'],
  ['RONDE_SURVEI', '{}', 'Riwayat refresh survei per survei (diatur dari halaman survei di Dashboard)'],
  ['PANEL_TERSIMPAN', '[]', 'Panel (segmen) tersimpan dari halaman Panel Responden'],
  ['IG_POST_GIVEAWAY', '', 'Link postingan giveaway Instagram (pisahkan dengan koma bila lebih dari satu). Komentar & tag di postingan ini dicek otomatis'],
  ['IG_MIN_TAG', 3, 'Jumlah teman minimal yang harus di-tag di komentar'],
  ['SYARAT_KOMENTAR_WAJIB', false, 'TRUE = hanya yang sudah komentar + tag teman yang ikut diundi (aktifkan setelah Instagram tersambung)'],
  ['KUPON_HANGUS_BULAN', 6, 'Masa berlaku kupon (bulan sejak kupon didapat). Kupon yang belum ditukar setelah itu hangus'],
  ['KIRIM_HARI_KERJA', 10, 'Batas maksimal pengiriman hadiah setelah penukaran (hari kerja, Senin–Jumat)'],
  ['KURIR_LIST', '[{"kode": "jne", "nama": "JNE", "warna": "#0D3C8C", "lacak": "https://www.jne.co.id/tracking-package", "logo": ""}, {"kode": "jnt", "nama": "J&T Express", "warna": "#D0021B", "lacak": "https://jet.co.id/track", "logo": ""}, {"kode": "sicepat", "nama": "SiCepat", "warna": "#C8102E", "lacak": "https://www.sicepat.com/checkAwb", "logo": ""}, {"kode": "anteraja", "nama": "AnterAja", "warna": "#5E2B97", "lacak": "https://anteraja.id/tracking", "logo": ""}, {"kode": "pos", "nama": "Pos Indonesia", "warna": "#F37021", "lacak": "https://www.posindonesia.co.id/id/tracking", "logo": ""}, {"kode": "ninja", "nama": "Ninja Xpress", "warna": "#C8102E", "lacak": "https://www.ninjaxpress.co/id-id/tracking", "logo": ""}, {"kode": "tiki", "nama": "TIKI", "warna": "#1F5AA6", "lacak": "https://www.tiki.id/id/tracking", "logo": ""}, {"kode": "lion", "nama": "Lion Parcel", "warna": "#E4002B", "lacak": "https://lionparcel.com/track/stt", "logo": ""}, {"kode": "idexpress", "nama": "ID Express", "warna": "#D71920", "lacak": "https://idexpress.com/lacak-paket/", "logo": ""}, {"kode": "spx", "nama": "SPX Express", "warna": "#EE4D2D", "lacak": "https://spx.co.id/track", "logo": ""}, {"kode": "gosend", "nama": "GoSend", "warna": "#00AA13", "lacak": "", "logo": ""}, {"kode": "grab", "nama": "GrabExpress", "warna": "#00B14F", "lacak": "", "logo": ""}, {"kode": "lain", "nama": "Lainnya", "warna": "#6B7280", "lacak": "", "logo": ""}]', 'Daftar jasa kirim untuk penukaran hadiah (JSON): kode, nama, warna, lacak (halaman pelacakan resmi), logo (URL gambar logo, opsional)'],
  ['VERIFIKASI_DM', true, 'TRUE = penukaran kupon pertama tiap akun wajib verifikasi lewat DM Instagram (kirim kode ke akun IG MIL Gift Club, admin mencocokkan di Dashboard)'],
  ['BONUS_KUPON_TAG', 1, 'Kupon tambahan bila penerima hadiah membuat konten & men-tag akun Instagram MIL Gift Club'],
  ['GARIS_KEMISKINAN', 669235, 'Garis kemiskinan nasional BPS (Rp/kapita/bulan) untuk menghitung kelas ekonomi & SES. Maret 2026 = 669235; perbarui tiap rilis BPS']
];

// ---- tanggal tutup & periode giveaway ----
var BULAN_ = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
/** '2026-12-31T23:59' (WIB) / Date -> Date; kosong / tidak valid -> null */
function closeAt_(v) {
  if (!v) return null;
  if (Object.prototype.toString.call(v) === '[object Date]') return isNaN(v) ? null : v;
  var m = String(v).trim().match(/^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{1,2})[:.](\d{2}))?/);
  if (!m) return null;
  var d = new Date(m[1] + '-' + m[2] + '-' + m[3] + 'T' + ('0' + (m[4] || '23')).slice(-2) + ':' + (m[5] || '59') + ':00+07:00');
  return isNaN(d) ? null : d;
}
function closed_(v) { var d = closeAt_(v); return !!d && new Date() > d; }
/** '31 Desember 2026' (+ ', 17.00 WIB' bila jamnya bukan 23.59) */
function fmtTutup_(v) {
  var d = closeAt_(v); if (!d) return '';
  var w = new Date(d.getTime() + 7 * 3600e3), hh = w.getUTCHours(), mm = w.getUTCMinutes();
  return w.getUTCDate() + ' ' + BULAN_[w.getUTCMonth()] + ' ' + w.getUTCFullYear() + (hh === 23 && mm === 59 ? '' : ', ' + ('0' + hh).slice(-2) + '.' + ('0' + mm).slice(-2) + ' WIB');
}
function tutupText_(v) { var t = fmtTutup_(v); return t ? 'Hingga ' + t : ''; }
function periodeText_(ke, th) { ke = Number(ke) || 0; th = Number(th) || 0; return ke ? 'Periode ' + ke + (th ? ' ' + th : '') : (th ? 'Periode ' + th : ''); }
/** Tambah n hari kerja (Senin–Jumat) ke tanggal yyyy-mm-dd. */
function kerjaPlus_(ymd, n) {
  var d = new Date(ymd + 'T12:00:00Z'); if (isNaN(d.getTime())) return '';
  while (n > 0) { d = new Date(d.getTime() + 864e5); var w = d.getUTCDay(); if (w !== 0 && w !== 6) n--; }
  return d.toISOString().slice(0, 10);
}
function tglPanjang_(ymd) { var a = String(ymd || '').split('-'); return a.length === 3 ? Number(a[2]) + ' ' + BULAN_[Number(a[1]) - 1] + ' ' + a[0] : ''; }
/** periode yang sedang aktif (menu Periode Giveaway) */
function activePeriodObj_() {
  var ps = periods_();
  if (bool_(set_('PERIODE_OTOMATIS'))) {   // otomatis: periode yang sedang berjalan menurut tanggal hari ini
    var now = new Date(), cur = ps.filter(function (p) { var g = periodRange_(p); return now >= g.f && now <= g.t; })[0]; if (cur) return cur;
  }
  var lb = periodeText_(set_('PERIODE_KE'), set_('PERIODE_TAHUN')); return ps.filter(function (p) { return p.label === lb; })[0] || null;
}
function activeLabel_() { var a = activePeriodObj_(); return a ? a.label : periodeText_(set_('PERIODE_KE'), set_('PERIODE_TAHUN')); }
/** "Hingga …": tanggal selesai periode aktif, atau tanggal tutup survei bila lebih awal */
function hinggaText_(tutupVal) {
  var ap = activePeriodObj_(), d1 = closeAt_(tutupVal), d2 = ap && ap.selesai ? periodRange_(ap).t : null;
  if (d1 && (!d2 || d1 < d2)) return tutupText_(tutupVal);
  return d2 ? 'Hingga ' + tglPanjang_(ap.selesai) : '';
}
function announceText_() { var ap = activePeriodObj_(); return ap && ap.umumkan ? tglPanjang_(ap.umumkan) : CONFIG.ANNOUNCE_DATE; }
/** label & teks periode survei utama (v1/v2), dari menu Periode Giveaway */
function mainPeriode_(variant) {
  var ap = activePeriodObj_(), p = ap ? ap.label : periodeText_(set_('PERIODE_KE'), set_('PERIODE_TAHUN')), t = hinggaText_(set_(variant === 'v2' ? 'TUTUP_V2' : 'TUTUP_V1'));
  return { label: p ? 'Survei MIL Gift Club · ' + p : CONFIG.PERIODE_LABEL, periode: t || CONFIG.PERIODE_GIVEAWAY, announce: announceText_(), periodeKe: ap ? ap.ke : (Number(set_('PERIODE_KE')) || 1), tahun: ap ? ap.tahun : (Number(set_('PERIODE_TAHUN')) || new Date().getFullYear()) };
}
/** label & teks periode survei buatan Dashboard */
function customPeriode_(c) {
  // survei MIL Gift Club: periode sama dengan survei utama (Pengaturan); survei brand klien: tanpa periode
  var sc = c.schema || {}, client = !!(sc.brand && sc.brand.mode === 'client');
  if (client) return { label: '', periode: tutupText_(sc.tutup) || sc.periode || '' };
  return { label: mainPeriode_('v1').label, periode: hinggaText_(sc.tutup) || sc.periode || '', announce: announceText_() };
}
var SET_MEMO_ = null;
/** nilai tanggal untuk input datetime-local di Dashboard */
function inputDate_(v) { var d = closeAt_(v); if (!d) return ''; var w = new Date(d.getTime() + 7 * 3600e3); return w.toISOString().slice(0, 16); }
function settings_() {
  if (SET_MEMO_) return SET_MEMO_;
  var cs = cacheGet_('set:all'); if (cs) { SET_MEMO_ = cs; return cs; }
  var o = {}; SET_DEFAULTS.forEach(function (d) { o[d[0]] = d[1]; });
  try {
    var s = sheet_(SH.SET);
    if (s && s.getLastRow() > 1) s.getRange(2, 1, s.getLastRow() - 1, 2).getValues().forEach(function (r) { if (r[0]) o[r[0]] = r[1]; });
  } catch (e) {}
  SET_MEMO_ = o; cachePut_('set:all', o, 120); return o;
}
function set_(k) {
  var v = settings_()[k];
  // link lama (Netlify / Apps Script) -> otomatis diarahkan ke website GitHub Pages
  if (/^LINK_(V1|V2|SURVEI_BARU)$/.test(k) && /netlify\.app|script\.google\.com\/macros/.test(String(v || ''))) v = SET_DEFAULTS.filter(function (d) { return d[0] === k; })[0][1];
  if (k === 'LINK_V1' && String(v || '').replace(/\/?$/, '/') === WEB_URL) v = WEB_URL + 'semua/';   // link lama (akar website) sekarang halaman depan
  return v;
}
function num_(k) { return Number(set_(k)) || 0; }
function bool_(v) { return typeof v === 'string' ? !/^(false|tidak|no|0|tutup)$/i.test(v.trim()) : v !== false && v !== 0; }

// ====== WEB APP ======
// true / 'true' / 'ya' = dibuka; false / 'false' / 'tidak' = ditutup (toleran salah ketik tanda kutip / huruf besar)
function isOpen_(variant) {
  if (!bool_(CONFIG.SURVEY_OPEN)) return false;
  if (variant && variant !== 'v1' && variant !== 'v2') { var c = customById_(variant); return !!c && c.status === 'Dibuka' && !closed_(c.schema.tutup); }
  if (variant) return bool_(set_(variant === 'v2' ? 'SURVEY_OPEN_V2' : 'SURVEY_OPEN_V1')) && !closed_(set_(variant === 'v2' ? 'TUTUP_V2' : 'TUTUP_V1'));
  return true;
}

function publicConfig_(variant, src) {
  return {
    kuponAktif: kuponAktif_(),
    open: isOpen_(String(variant || '').toLowerCase() === 'v2' ? 'v2' : 'v1'),
    announce: announceText_(),
    privacy: CONFIG.PRIVACY_URL,
    tnc: CONFIG.TNC_URL,
    src: src || 'langsung',
    variant: String(variant || '').toLowerCase() === 'v2' ? 'v2' : 'v1',
    funnelAll: CONFIG.FUNNEL_ALL_CATEGORIES,
    high: highList_(),
    periodeLabel: mainPeriode_(variant).label || '',
    periode: mainPeriode_(variant).periode || '',
    hadiahUtama: hadiahAktif_().utama,
    hadiah: hadiahAktif_().lain,
    ig: CONFIG.IG_HANDLE || '',
    langkah: CONFIG.LANGKAH_PENUTUP || [],
    pesanPenutup: CONFIG.PESAN_PENUTUP || '',
    minTag: num_('IG_MIN_TAG') || 3, emailAkses: set_('EMAIL_BUKA_AKSES') || '', suspendBulan: num_('SUSPEND_BULAN') || 6
  };
}

// Tampilan lama (link script.google.com/.../exec) — tetap berfungsi
function doGet(e) {
  var prm = (e && e.parameter) || {};
  if (prm.api) return apiGet_(prm);
  // Dashboard: ?page=admin, /exec/admin, atau otomatis bila yang membuka adalah tim MIL
  // (Google kadang membuang ?page=admin saat pindah akun/login, jadi jangan bergantung pada parameter saja)
  var path = String((e && e.pathInfo) || '').toLowerCase();
  if (prm.page === 'admin' || path === 'admin') return adminPage_();
  if (prm.page !== 'survei' && !prm.survei && !prm.id && (isAdmin_() || inDomain_(viewer_()))) return adminPage_();
  // halaman survei = versi website (Web_*.html), disajikan langsung dari link Apps Script
  var sv = String(prm.survei || '').toLowerCase(), cid = prm.id || (sv && sv !== 'v1' && sv !== 'v2' ? prm.survei : '');
  var file = cid ? 'Web_s' : sv === 'v2' ? 'Web_v2' : 'Web_v1', q = (e && e.queryString) || '';
  if (cid && !prm.id) q += '&id=' + encodeURIComponent(cid);
  var t;
  try { t = HtmlService.createTemplateFromFile(file); }
  catch (err) { t = HtmlService.createTemplateFromFile('Index'); t.cfgJson = JSON.stringify(publicConfig_(prm.survei, prm.src || prm.utm_source)); }
  t.search = JSON.stringify(q ? '?' + q : '').replace(/</g, '\\u003c');
  var mp = cid ? null : mainPeriode_(sv === 'v2' ? 'v2' : 'v1');
  t.ovr = JSON.stringify(mp ? { PERIODE_LABEL: mp.label, PERIODE_GIVEAWAY: mp.periode, PENGUMUMAN_PEMENANG: mp.announce } : {}).replace(/</g, '\\u003c');
  var c = cid ? customById_(cid) : null;
  return t.evaluate()
    .setTitle(c ? c.name : 'Survei Belanja Online — MIL Gift Club')
    .addMetaTag('viewport', 'width=device-width, initial-scale=1')
    .setXFrameOptionsMode(HtmlService.XFrameOptionsMode.ALLOWALL);
}

/** Dipanggil halaman survei (Web_*.html) lewat google.script.run; isi sama dengan doPost. */
function webApi(fn, args) { return doPost({ postData: { contents: JSON.stringify({ fn: fn, args: args || [] }) } }).getContent(); }

// API untuk tampilan yang di-hosting di luar Google (Netlify, dll.)
function doPost(e) {
  var out;
  try {
    var req = JSON.parse((e && e.postData && e.postData.contents) || '{}');
    var a = req.args || [];
    var data;
    if (req.fn === 'config') data = publicConfig_(a[0], a[1]);
    else if (req.fn === 'assignCategories') data = assignCategories(a[0], a[1]);
    else if (req.fn === 'logScreenout') data = logScreenout(a[0]);
    else if (req.fn === 'submitResponse') data = submitResponse(a[0]);
    else if (req.fn === 'checkIg') data = checkIg(a[0], a[1]);
    else if (req.fn === 'lookupIg') data = lookupIg(a[0], a[1]);
    else if (req.fn === 'verifyProfile') data = verifyProfile(a[0], a[1]);
    else if (req.fn === 'verifyProfileToken') data = verifyProfileToken(a[0], a[1]);
    else if (req.fn === 'getSurvey') data = getSurvey(a[0], a[1]);
    else if (req.fn === 'giveawayStatus') data = giveawayStatus(a[0]);
    else if (req.fn === 'hubList') data = hubList(a[0]);
    else if (req.fn === 'hubSurveys') data = hubList('');
    else if (req.fn === 'tukarKupon') data = tukarKupon(a[0], a[1], a[2], a[3]);
    else if (req.fn === 'penerimaInfo') data = penerimaInfo(a[0], a[1]);
    else if (req.fn === 'tukarSaya') data = tukarSaya(a[0], a[1]);
    else if (req.fn === 'kirimTagLink') data = kirimTagLink(a[0], a[1], a[2], a[3]);
    else throw new Error('Fungsi tidak dikenal: ' + req.fn);
    out = { ok: true, data: data };
  } catch (err) {
    out = { ok: false, error: String((err && err.message) || err) };
  }
  return ContentService.createTextOutput(JSON.stringify(out)).setMimeType(ContentService.MimeType.JSON);
}

// ====== CACHE SERVICE (cepat untuk halaman responden) ======
// Nilai besar dipecah per 50.000 karakter. Cache hanya mempercepat; bila kosong/gagal, data dibaca dari Sheet.
function cacheGet_(k) {
  try { var c = CacheService.getScriptCache(), v = c.get(k); if (v == null) return null;
    if (v.indexOf('@@chunks:') === 0) { var n = Number(v.slice(9)), keys = [], i; for (i = 0; i < n; i++) keys.push(k + '#' + i); var m = c.getAll(keys), out = ''; for (i = 0; i < n; i++) { if (m[keys[i]] == null) return null; out += m[keys[i]]; } v = out; }
    return JSON.parse(v); } catch (e) { return null; }
}
function cachePut_(k, obj, ttl) {
  try { var str = JSON.stringify(obj), c = CacheService.getScriptCache(); if (str.length <= 50000) { c.put(k, str, ttl); return; }
    var o = {}, n = Math.ceil(str.length / 50000); for (var i = 0; i < n; i++) o[k + '#' + i] = str.slice(i * 50000, (i + 1) * 50000); o[k] = '@@chunks:' + n; c.putAll(o, ttl); } catch (e) {}
}
function cacheDel_(k) { try { CacheService.getScriptCache().remove(k); } catch (e) {} }
var SS_ = null;
function ss_() {
  // SHEET_ID_FIXED (file Config.gs) dipakai proyek Dashboard yang berdiri sendiri; proyek survei memakai Sheet tempat script terpasang
  // dibuka sekali per panggilan (membuka file Sheet besar berulang kali sangat lambat)
  if (SS_) return SS_;
  var id = (typeof SHEET_ID_FIXED !== 'undefined' && SHEET_ID_FIXED) || PropertiesService.getScriptProperties().getProperty('SHEET_ID');
  SS_ = id ? SpreadsheetApp.openById(id) : SpreadsheetApp.getActiveSpreadsheet();
  return SS_;
}
function sheet_(name) { return ss_().getSheetByName(name); }

// ====== MENU ======
function onOpen() {
  SpreadsheetApp.getUi().createMenu('MIL Survey')
    .addItem('1. Setup awal', 'setup')
    .addItem('2. Perbarui rekap kuota', 'updateRekap')
    .addItem('3. Tandai speeder (jalankan sebelum undian)', 'markSpeeders')
    .addItem('4. Buat daftar peserta undian', 'buildEligibleList')
    .addSeparator()
    .addItem('5. Cari responden panel', 'searchPanel')
    .addSeparator()
    .addItem('6. Perbarui Daftar Blokir', 'refreshBlok')
    .addItem('7. Impor data dari Sheet survei lain', 'importFromSheet')
    .addSeparator()
    .addItem('8. Buka Dashboard', 'openDashboard')
    .addToUi();
}

function setup() {
  setupCore_(SpreadsheetApp.getActiveSpreadsheet());
  installTriggers_();
  SpreadsheetApp.getUi().alert('Setup selesai. Tab jawaban, Daftar Blokir, dan pembaruan otomatis tiap jam sudah aktif.');
}

// Pembaruan otomatis tiap jam: tandai speeder, perbarui Daftar Blokir & Rekap
function installTriggers_() {
  ScriptApp.getProjectTriggers().forEach(function (t) { if (t.getHandlerFunction() === 'autoHourly') ScriptApp.deleteTrigger(t); });
  ScriptApp.newTrigger('autoHourly').timeBased().everyHours(1).create();
}
function autoHourly() {
  markSpeeders(true);
  refreshBlok(true);
  updateRekap();
}

// Membuat tab yang dibutuhkan bila belum ada (dipanggil otomatis juga oleh web app)
function ensureSetup_() {
  var ss = ss_();
  if (ss.getSheetByName(SH.SET) && ss.getSheetByName(SH.WIN) && ss.getSheetByName(SH.RESP1) && ss.getSheetByName(SH.RESP2) && ss.getSheetByName(SH.BLOK) && ss.getSheetByName(SH.KAT) && ss.getSheetByName(SH.SCR) && ss.getSheetByName(SH.PANEL)) return;
  setupCore_(ss);
}

function setupCore_(ss) {
  PropertiesService.getScriptProperties().setProperty('SHEET_ID', ss.getId());
  var k = ss.getSheetByName(SH.KAT);
  if (!k) {
    k = ss.insertSheet(SH.KAT);
    var rows = [['Kelompok', 'Kategori', 'Prioritas', 'Ditugaskan', 'Selesai valid']];
    CATEGORIES.forEach(function (c) { rows.push([c[0], c[1], c[2], 0, 0]); });
    k.getRange(1, 1, rows.length, 5).setValues(rows);
    k.getRange(1, 1, 1, 5).setFontWeight('bold').setBackground('#FFFF00');
    k.setFrozenRows(1);
    k.getRange(2, 3, CATEGORIES.length, 1).setDataValidation(
      SpreadsheetApp.newDataValidation().requireValueInList(['High', 'Low']).build());
  }
  // tab "Responses" lama (survei semua kategori) diganti nama menjadi tab jawaban survei semua kategori
  var old = ss.getSheetByName(SH.RESP);
  if (old && !ss.getSheetByName(SH.RESP1)) old.setName(SH.RESP1);
  [[SH.WIN, WIN_COLS], [SH.RESP1, META], [SH.RESP2, META], [SH.BLOK, BLOK_COLS], [SH.SCR, ['timestamp', 'session_id', 'alasan', 'S1', 'S2', 'S3', 'S4', 'sumber', 'varian']]].forEach(function (p) {
    var s = ss.getSheetByName(p[0]);
    if (!s) {
      s = ss.insertSheet(p[0]);
      s.getRange(1, 1, 1, p[1].length).setValues([p[1]]).setFontWeight('bold').setBackground('#FFFF00');
      s.setFrozenRows(1);
    }
  });
  var d = ss.getSheetByName(SH.DICT), dsig = 'kamus:' + DICTIONARY.map(function (r) { return r[0]; }).join(',');
  if (!d || d.getRange(1, 1).getNote() !== dsig) {   // dibuat ulang otomatis saat daftar pertanyaan berubah
    if (d) d.clear(); else d = ss.insertSheet(SH.DICT);
    var dr = [['Kolom', 'No', 'Topik', 'Pertanyaan']].concat(DICTIONARY);
    dr.push(['L1_xxx', '', 'Modul kategori', 'Jawaban modul funnel untuk kategori_1 (kategori terakhir dibeli)']);
    dr.push(['xxx_lainnya', '', '', 'Isian teks untuk opsi "Lainnya"']);
    dr.push(['xxx: baris', '', '', 'Jawaban pertanyaan matrix per baris']);
    d.getRange(1, 1, dr.length, 4).setValues(dr);
    d.getRange(1, 1, 1, 4).setFontWeight('bold').setBackground('#FFFF00');
    d.getRange(1, 1).setNote(dsig);
  }
  if (!ss.getSheetByName(SH.REKAP)) ss.insertSheet(SH.REKAP);
  var pn = ss.getSheetByName(SH.PANEL);
  if (!pn) {
    pn = ss.insertSheet(SH.PANEL);
    var ph = PANEL_COLS.map(function (c) { return c[0]; });
    pn.getRange(1, 1, 1, ph.length).setValues([ph]).setFontWeight('bold').setBackground('#FFFF00');
    pn.setFrozenRows(1);
  }
  setupCari_(ss);
  var st = ss.getSheetByName(SH.SET);
  if (!st) {
    st = ss.insertSheet(SH.SET, 0);
    var sr = [['Pengaturan', 'Nilai', 'Keterangan']].concat(SET_DEFAULTS.map(function (d) { return [d[0], d[0] === 'API_KEY' ? Utilities.getUuid().replace(/-/g, '') : d[1], d[2]]; }));
    st.getRange(1, 1, sr.length, 3).setValues(sr);
    st.getRange(1, 1, 1, 3).setFontWeight('bold').setBackground('#FFFF00');
    st.setColumnWidth(1, 220); st.setColumnWidth(2, 320); st.setColumnWidth(3, 420);
  }
  var def = ss.getSheetByName('Sheet1') || ss.getSheetByName('Sheet 1');
  if (def && ss.getSheets().length > 1 && def.getLastRow() === 0) ss.deleteSheet(def);
}

// ====== API UNTUK HALAMAN SURVEI ======

/** Mengembalikan kategori berprioritas High dari pilihan responden (urutan sesuai tab Kategori). */
function filterHigh(selected) {
  var s = sheet_(SH.KAT);
  var n = s.getLastRow() - 1;
  if (n < 1) return [];
  var sel = {};
  (selected || []).forEach(function (x) { sel[x] = true; });
  return s.getRange(2, 1, n, 3).getValues().filter(function (r) { return r[2] === 'High' && sel[r[1]]; }).map(function (r) { return r[1]; });
}

/** Mencatat kategori modul funnel responden (1 kategori: yang paling terakhir dibeli). */
/* (fungsi lama, tetap kompatibel) Menugaskan maks. 2 kategori High dari pilihan responden (least-fill). */
function assignCategories(selected, sid) {
  ensureSetup_();
  var lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try {
    var s = sheet_(SH.KAT);
    var n = s.getLastRow() - 1;
    if (n < 1) return [];
    var data = s.getRange(2, 1, n, 5).getValues();
    var sel = {};
    (selected || []).forEach(function (x) { sel[x] = true; });
    var cand = [];
    data.forEach(function (r, i) {
      if ((CONFIG.FUNNEL_ALL_CATEGORIES || r[2] === 'High') && sel[r[1]]) cand.push({ i: i, name: r[1], asg: Number(r[3]) || 0, done: Number(r[4]) || 0, rnd: Math.random() });
    });
    cand.sort(function (a, b) { return (a.done - b.done) || (a.asg - b.asg) || (a.rnd - b.rnd); });
    var pick = cand.slice(0, 1);
    pick.forEach(function (p) { s.getRange(p.i + 2, 4).setValue(p.asg + 1); });
    return pick.map(function (p) { return p.name; });
  } finally {
    lock.releaseLock();
  }
}

function logScreenout(p) {
  ensureSetup_();
  var lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try {
    var a = p.answers || {};
    sheet_(SH.SCR).appendRow([new Date(), p.sid || '', p.reason || '', j_(a.S1), j_(a.S2), j_(a.S3), j_(a.S4), p.src || '', varianLabel_(p.variant)].map(function (v) { return safeLen_(v, 300); }));
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

function submitResponse(p) {
  ensureSetup_();
  var lock = LockService.getScriptLock();
  lock.waitLock(25000);
  try {
    var cs = p.variant && p.variant !== 'v1' && p.variant !== 'v2' ? customById_(p.variant) : null;
    if (p.variant && p.variant !== 'v1' && p.variant !== 'v2' && !cs) throw new Error('Survei tidak ditemukan: ' + p.variant);
    if (cs) ensureCustomTab_(cs);
    var sname = cs ? cs.name : CONFIG.SURVEY_NAME;
    var s = sheet_(respTab_(p.variant));
    var a = p.answers || {};
    var wa = normWa_(a.Z3), ig = normIg_(a.Z2);
    var header = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
    var col = {};
    header.forEach(function (h, i) { col[h] = i; });

    // cek duplikat sesi / WA / IG (dalam survei yang sama = tab yang sama)
    var dup = false, last = s.getLastRow(), vv0 = cs ? cs.id : p.variant === 'v2' ? 'v2' : 'v1';
    if (cacheGet_('sid:' + p.sid)) return { ok: true, dup: true };
    var fI = ig ? igFast_(ig) : [], fW = wa ? waFast_(wa) : [];
    if (fI && fW) {   // cepat: indeks snapshot + jawaban terbaru (tanpa membaca seluruh kolom)
      var rn0 = rondeNow_(vv0);
      dup = fI.concat(fW).some(function (x) { return x[0] === vv0 && x[1] === rn0; });
    } else if (last > 1) {
      var ids = s.getRange(2, col.session_id + 1, last - 1, 1).getValues();
      for (var x = 0; x < ids.length; x++) if (ids[x][0] === p.sid) return { ok: true, dup: true };
      var w = s.getRange(2, col.wa_normal + 1, last - 1, 1).getValues();
      var g = s.getRange(2, col.ig_normal + 1, last - 1, 1).getValues();
      var sv = s.getRange(2, col.survei + 1, last - 1, 1).getValues();
      var rs = rondeStart_(cs ? cs.id : p.variant === 'v2' ? 'v2' : 'v1'), tsv = rs ? s.getRange(2, col.timestamp + 1, last - 1, 1).getValues() : null;
      for (var y = 0; y < w.length; y++) {
        if (sv[y][0] !== sname) continue;
        if (rs && new Date(tsv[y][0]) < rs) continue;   // jawaban ronde sebelum refresh tidak dihitung duplikat
        if ((wa && String(w[y][0]) === wa) || (ig && String(g[y][0]) === ig)) { dup = true; break; }
      }
    }
    var attention = cs && cs.schema.attention === false ? true : a.QC1 === 'Biru';
    var acc = accessStatus_(ig, wa);
    var status = !isOpen_(cs ? cs.id : p.variant === 'v2' ? 'v2' : 'v1') ? 'Masuk setelah survei ditutup'
      : acc.state !== 'ok' ? 'Diblokir (riwayat asal-asalan)'
      : !attention ? 'Tidak valid - attention check'
      : p.careless ? 'Tidak valid - asal-asalan'
      : dup ? 'Duplikat' : 'Valid';

    if (a.A4M) a.A4 = deriveA4_(a);
    if (a.A18 === 'Kos / kamar sewa' && !a.A19) a.A19 = 'Sewa / kontrak (bulanan atau tahunan)';
    var ses = deriveSes_(a); if (ses) { a.pengeluaran_per_kapita = ses.perKapita; a.kelas_ekonomi = ses.kelas; a.ses = ses.ses; }
    var hp = segmenHp_(a); if (hp) a.segmen_hp = hp;
    var gen = generasi_(a.S0); if (gen) a.generasi = gen;
    var flat = flatten_(a);
    var row = {
      timestamp: new Date(), survei: sname, varian: varianLabel_(p.variant), versi_kuesioner: p.ver || '', session_id: p.sid, status: status, durasi_detik: p.durasi || '',
      kategori_1: (p.cats || [])[0] || '', kategori_2: (p.cats || [])[1] || '',
      attention_check: attention ? 'Lulus' : 'Gagal', wa_normal: wa, ig_normal: ig, profil_dari_survei_sebelumnya: p.prefilled ? 'Ya' : '', periode_giveaway: activePeriode_(cs), profil_diperbarui: (!p.prefilled || p.profOk) && a.S1 ? new Date() : '',
      sumber: p.src || '', device_fp: p.fp || '', user_agent: (p.ua || '').slice(0, 300)
    };
    ['versi_kuesioner', 'session_id', 'durasi_detik', 'sumber', 'device_fp', 'user_agent', 'kategori_1', 'kategori_2'].forEach(function (k) { row[k] = safeLen_(row[k], 300); });
    Object.keys(flat).forEach(function (k) { if (k in col || knownKey_(k, cs)) row[k] = safeLen_(flat[k], 3000); });   // kunci asing (bukan pertanyaan survei) diabaikan

    var add = Object.keys(row).filter(function (k) { return !(k in col); });
    if (add.length) {
      s.getRange(1, header.length + 1, 1, add.length).setValues([add]).setFontWeight('bold').setBackground('#FFFF00');
      add.forEach(function (k, i) { col[k] = header.length + i; });
      header = header.concat(add);
    }
    var out = header.map(function (h) { return h in row ? row[h] : ''; });
    s.appendRow(out);

    try { cachePut_('sid:' + p.sid, 1, 21600); if (wa) { var wk = 'warec:' + wa, wl = cacheGet_(wk) || []; wl.push([vv0, rondeNow_(vv0)]); cachePut_(wk, wl, 21600); } igRecent_(ig, [vv0, rondeNow_(vv0), status === 'Valid' ? 1 : 0, Date.now(), row.periode_giveaway || '', a.S1 && wa && !/^(Tidak valid|Diblokir)/.test(status) ? 1 : 0, String(row.kategori_1 || '')]); } catch (e) {}
    if (status === 'Valid') bumpDone_(p.cats || [], 1);
    if (status === 'Tidak valid - attention check') addViolation_(ig, wa, 'Gagal pertanyaan cek (attention check)', p.sid);
    if (status === 'Tidak valid - asal-asalan') addViolation_(ig, wa, 'Tetap mengisi asal-asalan setelah diperingatkan', p.sid);
    if (row.profil_diperbarui) a.profil_diperbarui = row.profil_diperbarui;
    if (a.Z1 === 'Ya, bersedia' && status === 'Valid' && wa) upsertPanel_(a, wa, ig, status, p.src, sname, rondeNow_(cs ? cs.id : p.variant === 'v2' ? 'v2' : 'v1'));
    if (cs && status === 'Valid') autoCloseCustom_(cs, s, col);
    if (cs && cs.id === String(set_('SURVEI_PROFIL') || '').trim() && ig && !/^Diblokir/.test(status)) return { ok: true, lanjut: profilToken_(ig) };
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

// ====== BACA TAB JAWABAN ======
function respTabs_() { return [[SH.RESP1, 'v1'], [SH.RESP2, 'v2']].concat(customSurveys_().filter(function (c) { return c.status !== 'Draf'; }).map(function (c) { return [c.tab, c.id]; })); }
/** Semua baris dari kedua tab jawaban sebagai objek {kolom: nilai}, plus _tab, _row. */
// ====== RONDE / REFRESH SURVEI ======
// Refresh = survei dibuka ulang untuk responden yang sudah pernah mengisi (kondisi bisa berubah).
// Ronde jawaban ditentukan dari waktu masuk dibanding tanggal refresh; data lama tetap tersimpan.
function rondeAll_() { try { return JSON.parse(String(set_('RONDE_SURVEI') || '{}')) || {}; } catch (e) { return {}; } }
function rondeList_(v) { return (rondeAll_()[v] || []).slice().sort(function (a, b) { return a.ke - b.ke; }); }
function rondeOf_(list, ts) { var d = new Date(ts), n = 1; list.forEach(function (x) { if (d >= new Date(x.tgl)) n = x.ke; }); return n; }
function rondeNow_(v) { var l = rondeList_(v); return l.length ? l[l.length - 1].ke : 1; }
function rondeStart_(v) { var l = rondeList_(v); return l.length ? new Date(l[l.length - 1].tgl) : null; }
function rondeInfo_(v) {
  var l = rondeList_(v), last = l[l.length - 1];
  return { ronde: last ? last.ke : 1, sejak: last ? fmt_(new Date(last.tgl)) : '', oleh: last ? last.oleh : '', catatan: last ? last.catatan || '' : '',
    riwayat: l.map(function (x) { return { ke: x.ke, tgl: fmt_(new Date(x.tgl)), oleh: x.oleh, catatan: x.catatan || '' }; }) };
}
function adminSurveyRefresh(v, catatan) {
  var who = requireAdmin_(), all = rondeAll_(), l = (all[v] || []).slice();
  var ke = (l.length ? l[l.length - 1].ke : 1) + 1;
  l.push({ ke: ke, tgl: new Date().toISOString(), oleh: who, catatan: String(catatan || '').slice(0, 200) });
  all[v] = l; adminSaveSettings({ RONDE_SURVEI: JSON.stringify(all) }); SET_MEMO_ = null;
  return rondeInfo_(v);
}
function adminSurveyRefreshUndo(v) {
  requireAdmin_(); var all = rondeAll_(), l = (all[v] || []).slice();
  if (!l.length) throw new Error('Survei ini belum pernah direfresh.');
  l.pop(); all[v] = l; adminSaveSettings({ RONDE_SURVEI: JSON.stringify(all) }); SET_MEMO_ = null;
  return rondeInfo_(v);
}
// ====== CACHE PER PANGGILAN ======
// Satu panggilan Dashboard bisa membaca tab jawaban/blokir berkali-kali; dalam satu panggilan cukup dibaca sekali.
var MEMO_ = null, MEMO_DEPTH_ = 0;
function cached_(f) { MEMO_DEPTH_++; if (MEMO_DEPTH_ === 1) MEMO_ = {}; try { return f(); } finally { if (--MEMO_DEPTH_ === 0) MEMO_ = null; } }
function memo_(k, f) { if (!MEMO_) return f(); if (!(k in MEMO_)) MEMO_[k] = f(); return MEMO_[k]; }
function readAll_() { return memo_('readAll', readAllRaw_); }
/** Versi ringan readAll_: hanya kolom yang dibutuhkan (jauh lebih cepat untuk Sheet besar). Kolom dasar selalu ikut. */
var READ_BASE = ['timestamp', 'status', 'ig_normal', 'wa_normal', 'session_id', 'survei', 'Z2', 'Z3', 'kategori_1'];
function readCols_(cols) {
  if (MEMO_ && MEMO_.readAll) return MEMO_.readAll;
  var need = READ_BASE.concat(cols || []).filter(function (x, i, a) { return x && a.indexOf(x) === i; });
  return memo_('readCols:' + need.slice().sort().join(','), function () {
    var out = [], RA = rondeAll_();
    respTabs_().forEach(function (t) {
      var s = sheet_(t[0]); if (!s) return; var last = s.getLastRow(); if (last < 2) return;
      var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0], rl = (RA[t[1]] || []).slice().sort(function (a, b) { return a.ke - b.ke; });
      var idx = need.map(function (k) { return h.indexOf(k); }).filter(function (j) { return j >= 0; }).sort(function (a, b) { return a - b; });
      if (!idx.length) return;
      var runs = []; idx.forEach(function (j) { var r = runs[runs.length - 1]; if (r && j - r[1] <= 3) r[1] = j; else runs.push([j, j]); });
      if (runs.length > 6) runs = [[idx[0], idx[idx.length - 1]]];
      var n = last - 1, rows = []; for (var i = 0; i < n; i++) rows.push({ _tab: t[0], _v: t[1], _row: i + 2 });
      runs.forEach(function (rg) {
        var vals = s.getRange(2, rg[0] + 1, n, rg[1] - rg[0] + 1).getValues();
        for (var j = rg[0]; j <= rg[1]; j++) { var k = h[j]; if (need.indexOf(k) < 0) continue; for (var i = 0; i < n; i++) rows[i][k] = vals[i][j - rg[0]]; }
      });
      rows.forEach(function (o) { o.ronde = rl.length ? rondeOf_(rl, o.timestamp) : 1; out.push(o); });
    });
    return out;
  });
}
/** Baris jawaban milik satu akun IG saja (cepat: hanya kolom ig_normal yang dibaca untuk mencari). Dipakai di halaman responden. */
/** Ringkasan cepat jawaban satu akun IG: dari indeks snapshot + baris baru sesudah snapshot. Hasil: [[v, ronde, valid, ts, periode, profilOk], ...] atau null. */
/** Versi tercepat: indeks snapshot dari cache + jawaban yang baru dikirim lewat proyek ini (tanpa membuka Sheet). */
function igFast_(n) {
  var meta = (MEMO_ && MEMO_.snapmeta) || cacheGet_('snap:meta');
  // cache belum hangat -> isi cache, lalu pakai cara biasa (membaca baris baru sesudah snapshot) untuk panggilan ini
  if (!meta) { var o = snapRead_(); if (o && o.meta.rows) cachePut_('snap:meta', { at: o.meta.at }, 120); return null; }
  if (MEMO_) MEMO_.snapmeta = meta;   // satu proses: cukup sekali baca cache
  if (Date.now() - new Date(meta.at).getTime() > 3 * 3600e3) return null;   // snapshot terlalu lama -> cara biasa
  var idx = MEMO_ && MEMO_.igidx;
  if (!idx) {
    var packed = cacheGet_('snap:igp:' + meta.at);
    if (!packed) { if (!snapRead_()) return null; packed = snapPacked_('ig'); if (!packed) return null; cachePut_('snap:igp:' + meta.at, packed, 21600); }
    idx = snapUnpack_(packed); if (MEMO_) MEMO_.igidx = idx;
  }
  var rec = MEMO_ && MEMO_.igrec ? (MEMO_.igrec[n] || null) : cacheGet_('igrec:' + n);
  return (idx[n] || []).concat(rec || []);
}
function waFast_(w) {
  var meta = cacheGet_('snap:meta'); if (!meta) return null;
  if (Date.now() - new Date(meta.at).getTime() > 3 * 3600e3) return null;
  var idx = MEMO_ && MEMO_.waidx;
  if (!idx) { var packed = cacheGet_('snap:wap:' + meta.at); if (!packed) { if (!snapRead_()) return null; packed = snapPacked_('wa'); if (!packed) return null; cachePut_('snap:wap:' + meta.at, packed, 21600); } idx = snapUnpack_(packed); if (MEMO_) MEMO_.waidx = idx; }
  return (idx[w] || []).concat(cacheGet_('warec:' + w) || []);
}
function igRecent_(n, entry) { if (!n) return; var k = 'igrec:' + n, l = cacheGet_(k) || []; l.push(entry); cachePut_(k, l, 21600); }
function igIndex_(n) {
  var f = igFast_(n); if (f) return f;
  var o = snapRead_(); if (!o || !o.meta.rows) return null;
  var idx = snapGet_('ig'); if (!idx) return null;
  var out = (idx[n] || []).slice(), RA = rondeAll_(), tail = 0;
  var ok = respTabs_().every(function (t) {
    var s = sheet_(t[0]); if (!s) return true;
    var from = (o.meta.rows[t[0]] || 1) + 1, lr = s.getLastRow(); if (lr < from) return true;
    tail += lr - from + 1; if (tail > 3000) return false;   // snapshot terlalu lama -> pakai cara lengkap
    var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0], rows = s.getRange(from, 1, lr - from + 1, h.length).getValues(), rl = (RA[t[1]] || []).slice().sort(function (a, b) { return a.ke - b.ke; });
    var c = function (k) { return h.indexOf(k); };
    rows.forEach(function (r) {
      if (String(r[c('ig_normal')]) !== n) return;
      var o2 = {}; h.forEach(function (k, j) { o2[k] = r[j]; }); o2._v = t[1];
      out.push([t[1], rl.length ? rondeOf_(rl, o2.timestamp) : 1, o2.status === 'Valid' ? 1 : 0, new Date(o2.timestamp).getTime() || 0, periodeOf_(o2), o2.S1 && o2.wa_normal && !/^(Tidak valid|Diblokir)/.test(String(o2.status)) ? 1 : 0, String(o2.kategori_1 || '')]);
    });
    return true;
  });
  return ok ? out : null;
}
function igRows_(n) {
  if (MEMO_ && MEMO_.readAll) return MEMO_.readAll.filter(function (r) { return String(r.ig_normal) === n; });
  var out = [], RA = rondeAll_();
  respTabs_().forEach(function (t) {
    var s = sheet_(t[0]); if (!s || s.getLastRow() < 2) return;
    var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0], ci = h.indexOf('ig_normal'); if (ci < 0) return;
    var col = s.getRange(2, ci + 1, s.getLastRow() - 1, 1).getValues(), rl = (RA[t[1]] || []).slice().sort(function (a, b) { return a.ke - b.ke; });
    col.forEach(function (c, i) {
      if (String(c[0]) !== n) return;
      var r = s.getRange(i + 2, 1, 1, h.length).getValues()[0], o = { _tab: t[0], _v: t[1], _row: i + 2 };
      h.forEach(function (name, j) { o[name] = r[j]; });
      o.ronde = rl.length ? rondeOf_(rl, o.timestamp) : 1; out.push(o);
    });
  });
  return out;
}
function readAllRaw_() {
  var out = [], RA = rondeAll_();
  respTabs_().forEach(function (t) {
    var s = sheet_(t[0]); if (!s || s.getLastRow() < 2) return;
    var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0], rl = (RA[t[1]] || []).slice().sort(function (a, b) { return a.ke - b.ke; });
    s.getRange(2, 1, s.getLastRow() - 1, h.length).getValues().forEach(function (r, i) {
      var o = { _tab: t[0], _v: t[1], _row: i + 2 };
      h.forEach(function (name, j) { o[name] = r[j]; });
      o.ronde = rl.length ? rondeOf_(rl, o.timestamp) : 1;
      out.push(o);
    });
  });
  return out;
}

// ====== ALAT ANALIS ======
/** Menandai respons dengan durasi < 1/3 median (per survei) sebagai speeder, lalu mencatat pelanggarannya. */
function markSpeeders(silent) {
  var msg = [];
  respTabs_().forEach(function (t) {
    var s = sheet_(t[0]); if (!s) return;
    var last = s.getLastRow(); if (last < 2) return;
    var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
    var cS = h.indexOf('status'), cD = h.indexOf('durasi_detik'), c1 = h.indexOf('kategori_1'), c2 = h.indexOf('kategori_2');
    var v = s.getRange(2, 1, last - 1, h.length).getValues();
    var durs = v.filter(function (r) { return r[cS] === 'Valid'; }).map(function (r) { return Number(r[cD]) || 0; }).sort(function (a, b) { return a - b; });
    if (durs.length < 10) return; // median belum stabil
    var med = durs[Math.floor(durs.length / 2)], cut = med / 3, n = 0;
    v.forEach(function (r, i) {
      if (r[cS] === 'Valid' && (Number(r[cD]) || 0) < cut) {
        s.getRange(i + 2, cS + 1).setValue('Tidak valid - speeder');
        setPanelStatus_(r[h.indexOf('wa_normal')], 'Tidak valid - speeder');
        bumpDone_([r[c1], r[c2]].filter(String), -1);
        addViolation_(r[h.indexOf('ig_normal')], r[h.indexOf('wa_normal')], 'Mengisi terlalu cepat (speeder)', r[h.indexOf('session_id')]);
        n++;
      }
    });
    msg.push(t[0] + ': median ' + Math.round(med) + ' detik, ' + n + ' speeder baru (< ' + Math.round(cut) + ' detik)');
  });
  if (silent !== true) try { SpreadsheetApp.getUi().alert(msg.join('\n') || 'Belum cukup data (minimal 10 respons valid per survei).'); } catch (e) {}
}

function buildEligibleList() {
  var ss = ss_(), out = [['No', 'Survei', 'Session ID', 'Instagram', 'WhatsApp', 'Timestamp']];
  readAll_().forEach(function (r) {
    if (r.status === 'Valid') out.push([out.length, varianLabel_(r._v), r.session_id, r.Z2, r.Z3, r.timestamp]);
  });
  var u = ss.getSheetByName(SH.UNDIAN) || ss.insertSheet(SH.UNDIAN);
  u.clear();
  u.getRange(1, 1, out.length, 6).setValues(out);
  u.getRange(1, 1, 1, 6).setFontWeight('bold').setBackground('#FFFF00');
  try { SpreadsheetApp.getUi().alert((out.length - 1) + ' peserta eligible. Pengundian dilakukan sesuai ketentuan izin undian.'); } catch (e) {}
}

function updateRekap() {
  var ss = ss_();
  var valid = readAll_().filter(function (r) { return r.status === 'Valid'; });
  var JAWA = ['DKI Jakarta', 'Jawa Barat', 'Banten', 'Jawa Tengah', 'DI Yogyakarta', 'Jawa Timur'];
  var SUM = ['Aceh', 'Sumatera Utara', 'Sumatera Barat', 'Riau', 'Kepulauan Riau', 'Jambi', 'Sumatera Selatan', 'Kepulauan Bangka Belitung', 'Bengkulu', 'Lampung'];
  var region = function (r) {
    if (r.jabodetabek === 'Ya') return 'Jabodetabek';
    if (JAWA.indexOf(r.provinsi) >= 0) return 'Jawa lainnya';
    if (SUM.indexOf(r.provinsi) >= 0) return 'Sumatera';
    return 'Kalimantan, Sulawesi & Indonesia Timur';
  };
  var plat = function (r) {
    var p = r.B2;
    return (p === 'TikTok Shop' || p === 'Tokopedia') ? 'Shop | Tokopedia' : p === 'Shopee' ? 'Shopee' : 'Lainnya';
  };
  var out = [['Rekap kuota — diperbarui ' + new Date(), '', '', ''], ['', '', '', '']];
  [['v1', num_('TARGET_V1')], ['v2', num_('TARGET_V2')]].forEach(function (V) {
    var rows = valid.filter(function (r) { return r._v === V[0]; }), target = V[1];
    var blocks = [
      ['Usia', function (r) { return r.S1; }, { '18-24 tahun': 0.30, '25-34 tahun': 0.35, '35-44 tahun': 0.20, '45-54 tahun': 0.075, '55 tahun ke atas': 0.075 }],
      ['Wilayah', region, { 'Jabodetabek': 0.25, 'Jawa lainnya': 0.35, 'Sumatera': 0.20, 'Kalimantan, Sulawesi & Indonesia Timur': 0.20 }],
      ['Platform utama', plat, { 'Shopee': null, 'Shop | Tokopedia': null, 'Lainnya': null }]
    ];
    if (V[0] === 'v1') blocks.splice(1, 0, ['Jenis kelamin', function (r) { return r.S2; }, { 'Pria': 0.5, 'Wanita': 0.5 }]);
    out.push(['SURVEI ' + varianLabel_(V[0]).toUpperCase(), '', '', '']);
    out.push(['Total respons valid', rows.length, target, Math.round(rows.length / target * 100) + '%']);
    out.push(['', '', '', '']);
    blocks.forEach(function (b) {
      out.push([b[0], 'Valid', 'Target', '% tercapai']);
      Object.keys(b[2]).forEach(function (key) {
        var n = rows.filter(function (r) { return b[1](r) === key; }).length;
        var t = b[2][key] === null ? (key === 'Lainnya' ? '' : Math.round(target / 4)) : Math.round(target * b[2][key]);
        out.push([key, n, t, t ? Math.round(n / t * 100) + '%' : '']);
      });
      out.push(['', '', '', '']);
    });
    out.push(['Kategori High (modul funnel)', 'Valid', 'Target', '% tercapai']);
    var hl = highList_(), tc = V[0] === 'v2' ? Math.round(target / Math.max(hl.length, 1)) : num_('TARGET_PER_CAT');
    hl.forEach(function (cat) {
      var n = rows.filter(function (r) { return r.kategori_1 === cat; }).length;
      out.push([cat, n, tc, Math.round(n / tc * 100) + '%']);
    });
    out.push(['', '', '', '']); out.push(['', '', '', '']);
  });
  var rk = ss.getSheetByName(SH.REKAP) || ss.insertSheet(SH.REKAP);
  rk.clear();
  rk.getRange(1, 1, out.length, 4).setValues(out);
  rk.setColumnWidth(1, 300);
}

// ====== CEK USERNAME, PROFIL, BLOKIR ======
/** Dipanggil setelah responden mengisi username IG di awal survei. */
function lookupIg(ig, variant) { return cached_(function () { return lookupIgRaw_(ig, variant); }); }
function lookupIgRaw_(ig, variant) {
  var n = normIg_(ig); if (!n) return { state: 'ok', known: false };
  var acc = accessFast_(n, '');
  if (acc.state !== 'ok') return { state: acc.state, until: acc.until || '', email: set_('EMAIL_BUKA_AKSES') };
  var tab = respTab_(variant || 'v1'), vv = variant && variant !== 'v1' && variant !== 'v2' ? variant : String(variant || '').toLowerCase() === 'v2' ? 'v2' : 'v1';
  var fx = igIndex_(n), pf = profilSurvey_();
  var gate = function (known, rows) {   // responden baru -> Survei Profil dulu; yang sudah punya profil tidak perlu mengisi Survei Profil lagi
    if (!pf) return null;
    if (vv === pf.v) return known ? { state: 'sudah_profil' } : null;
    return !known && !profilTried_(fx, rows, pf.v) ? pf : null;
  };
  if (fx) { var rn = rondeNow_(vv); if (fx.some(function (x) { return x[0] === vv && x[1] === rn; })) return { state: 'sudah_isi' };
    var kn = fx.some(function (x) { return x[5]; }), g1 = gate(kn, null); if (g1 && g1.state) return g1;
    // kategori yang sudah diceritakan di survei MIL lain (ronde berjalan) -> dipakai untuk mencegah data ganda
    var cov = fx.filter(function (x) { return x[0] !== vv && x[2] && x[6] && x[1] === rondeNow_(x[0]); }).map(function (x) { return { v: x[0], kategori: x[6] }; });
    return { state: 'ok', known: kn, covered: cov, profilDulu: g1 }; }
  var rows = igRows_(n);
  var rs = rondeStart_(variant && variant !== 'v1' && variant !== 'v2' ? variant : String(variant || '').toLowerCase() === 'v2' ? 'v2' : 'v1');
  if (rows.some(function (r) { return r._tab === tab && String(r.ig_normal) === n && (!rs || new Date(r.timestamp) >= rs); })) return { state: 'sudah_isi' };
  var cov2 = rows.filter(function (r) { return r._v !== vv && r.status === 'Valid' && r.kategori_1 && r.ronde === rondeNow_(r._v); }).map(function (r) { return { v: r._v, kategori: String(r.kategori_1) }; });
  var kn2 = !!profileRow_(rows, n), g2 = gate(kn2, rows); if (g2 && g2.state) return g2;
  return { state: 'ok', known: kn2, covered: cov2, profilDulu: g2 };
}
// ---------- Survei Profil (wajib lebih dulu untuk responden baru) ----------
/** Survei Profil yang aktif (dibuka) atau null. */
function kuponAktif_() { return bool_(set_('KUPON_AKTIF')); }
function profilSurvey_() {
  var id = String(set_('SURVEI_PROFIL') || '').trim(); if (!id) return null;
  var c = customById_(id); if (!c || c.status !== 'Dibuka' || closed_(c.schema.tutup)) return null;
  return { v: c.id, name: c.name, link: customLink_(c.id), kupon: kuponOf_(c.id), est: Number(c.schema.estimasi) || 4, kuponAktif: kuponAktif_() };
}
/** Sudah pernah mengirim Survei Profil (status apa pun selain diblokir) -> tidak diarahkan lagi, supaya tidak berputar. */
function profilTried_(fx, rows, pid) {
  if (fx) return fx.some(function (x) { return x[0] === pid; });
  return (rows || []).some(function (r) { return r._v === pid && !/^Diblokir/.test(String(r.status)); });
}
/** Token sekali pakai setelah Survei Profil: survei berikutnya langsung memakai profil tanpa 4 digit WA. */
function profilToken_(n) { var t = Utilities.getUuid().replace(/-/g, '').slice(0, 20); cachePut_('ptok:' + t, n, 3600); return t; }
function verifyProfileToken(ig, tok) {
  var n = normIg_(ig); tok = String(tok || '').replace(/[^a-z0-9]/gi, '').slice(0, 40);
  if (!n || !tok || cacheGet_('ptok:' + tok) !== n) return { ok: false };
  var list = profileRows_(igRows_(n), n), res = profileOf_(n, list);
  if (res.ok && list.length) res.wa = String(list[list.length - 1].wa_normal || '').replace(/^'/, '');   // nomor WA dari Survei Profil barusan -> tidak perlu diketik ulang
  return res;
}
function checkIg(ig, variant) { var r = lookupIg(ig, variant); return { exists: r.state === 'sudah_isi' }; }

/** Life stage lama (A4) diturunkan dari status pernikahan, jumlah & usia anak, dan pekerjaan. */
function deriveA4_(a) {
  if (!a.A4M) return a.A4 || '';
  var kids = Array.isArray(a.A4K) ? a.A4K : String(a.A4K || '').split(' | ').filter(String);
  if (/^Pelajar/.test(a.A5 || '')) return 'Pelajar / mahasiswa';
  if (a.A4M === 'Belum menikah') return 'Bekerja, belum menikah';
  if (!a.A4N || /^Belum/.test(a.A4N)) return 'Menikah, belum memiliki anak';
  if (kids.some(function (k) { return /^(Di bawah 2|2-5|6-12)/.test(k); })) return 'Menikah, memiliki anak usia di bawah 12 tahun';
  return 'Menikah, memiliki anak usia 12 tahun ke atas';
}
// ---- Kelas ekonomi & SES dari pengeluaran rumah tangga per kapita ----
// Kelas ekonomi mengikuti BPS / Bank Dunia (Aspiring Indonesia, 2019): kelipatan garis kemiskinan (GK) per kapita.
//   Miskin < 1x GK | Rentan miskin 1-1,5x | Menuju kelas menengah 1,5-3,5x | Kelas menengah 3,5-17x | Kelas atas > 17x
// SES (A+ s.d. E) = konvensi MIL: kelas menengah dibelah di 7,5x GK (B / C1), kelas atas dibelah di 34x GK (A+ / A).
var SES_KELAS = ['Miskin', 'Rentan miskin', 'Menuju kelas menengah', 'Kelas menengah', 'Kelas atas'];
var SES_HURUF = ['E', 'D', 'C2', 'C1', 'B', 'A', 'A+'];
var SES_KET = { 'A+': 'kelas atas teratas (> 34x GK)', A: 'kelas atas (17-34x GK)', B: 'menengah atas (7,5-17x GK)', C1: 'kelas menengah (3,5-7,5x GK)', C2: 'menuju kelas menengah (1,5-3,5x GK)', D: 'rentan miskin (1-1,5x GK)', E: 'miskin (< 1x GK)' };
var A7_TENGAH = [1500000, 2500000, 4000000, 6250000, 8750000, 12500000, 20000000, 32500000, 50000000];   // titik tengah tiap rentang A7
function deriveSes_(a) {
  var o = (QOPTS.A7 || []), i = o.indexOf(a.A7), n = parseInt(String(a.A7N || ''), 10);
  if (i < 0 || !n) return null;
  var pk = A7_TENGAH[i] / n, gk = num_('GARIS_KEMISKINAN') || 669235, r = pk / gk;
  var k = r < 1 ? 0 : r < 1.5 ? 1 : r < 3.5 ? 2 : r < 17 ? 3 : 4;
  var h = k === 4 ? (r >= 34 ? 6 : 5) : k === 3 ? (r >= 7.5 ? 4 : 3) : k;
  return { perKapita: Math.round(pk), kelas: SES_KELAS[k], ses: SES_HURUF[h] };
}
/** segmen HP: iPhone / Android atas / menengah / bawah (dari merek + kisaran harga) */
var HP_SEGMEN = ['iPhone', 'Android atas', 'Android menengah', 'Android bawah'];
function segmenHp_(a) {
  if (!a.A13) return '';
  if (a.A13 === 'iPhone') return 'iPhone';
  var o = QOPTS.A13H || [], i = o.indexOf(a.A13H);
  if (i < 0) return '';
  return i <= 1 ? 'Android bawah' : i <= 3 ? 'Android menengah' : 'Android atas';
}
/** generasi dari tahun lahir */
var GENERASI = ['Gen Z (1997-2012)', 'Milenial (1981-1996)', 'Gen X (1965-1980)', 'Baby Boomer (1946-1964)', 'Pra-Boomer (≤1945)'];
function generasi_(y) {
  var n = parseInt(String(y || ''), 10); if (!n) return /sebelum/.test(String(y || '')) ? GENERASI[4] : '';
  return n >= 1997 ? GENERASI[0] : n >= 1981 ? GENERASI[1] : n >= 1965 ? GENERASI[2] : n >= 1946 ? GENERASI[3] : GENERASI[4];
}
function profileRows_(rows, ig) {
  return rows.filter(function (r) {
    return String(r.ig_normal) === ig && r.S1 && r.wa_normal && !/^(Tidak valid|Diblokir)/.test(String(r.status));
  }).sort(function (a, b) { return new Date(a.timestamp) - new Date(b.timestamp); });
}
function profileRow_(rows, ig) {
  var best = null;
  rows.forEach(function (r) {
    if (String(r.ig_normal) !== ig || !r.S1 || !r.wa_normal) return;
    if (/^(Tidak valid|Diblokir)/.test(String(r.status))) return;
    if (!best || new Date(r.timestamp) > new Date(best.timestamp)) best = r;
  });
  return best;
}

/** Mengembalikan profil dasar bila 4 digit terakhir nomor WA cocok. */
function verifyProfile(ig, last4) {
  var n = normIg_(ig), d = String(last4 || '').replace(/\D/g, '');
  if (!n || d.length !== 4) return { ok: false };
  if (guardCek_(n)) return { ok: false, locked: true, msg: guardCek_(n) };
  var list = profileRows_(igRows_(n), n), r = list[list.length - 1];
  if (!r || String(r.wa_normal).slice(-4) !== d) { guardGagal_(n); return { ok: false }; }
  return profileOf_(n, list);
}
function profileOf_(n, list) {
  list = list || profileRows_(igRows_(n), n); if (!list.length) return { ok: false };
  // gabungkan: tiap kolom profil diambil dari jawaban terbaru yang terisi
  var prof = {}, upd = 0;
  list.forEach(function (x) {
    PROFILE_KEYS.forEach(function (k) {
      if (x[k] === '' || x[k] == null) return;
      prof[k] = PROFILE_MULTI.indexOf(k) >= 0 ? String(x[k]).split(' | ') : String(x[k]);
    });
    var t = x.profil_diperbarui ? new Date(x.profil_diperbarui) : x.profil_dari_survei_sebelumnya !== 'Ya' ? new Date(x.timestamp) : null;
    if (t && !isNaN(t) && t.getTime() > upd) upd = t.getTime();
  });
  var stale = !upd || (Date.now() - upd) > PROFILE_REFRESH_DAYS * 864e5;
  return { ok: true, profile: prof, updated: upd ? fmt_(new Date(upd)) : '', stale: stale };
}

// ---- Daftar Blokir ----
function blokData_() { return memo_('blok', blokDataRaw_); }
function blokDataRaw_() {
  var s = sheet_(SH.BLOK);
  var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
  var v = s.getLastRow() > 1 ? s.getRange(2, 1, s.getLastRow() - 1, h.length).getValues() : [];
  return { s: s, h: h, v: v, c: function (n) { return h.indexOf(n); } };
}
function addMonths_(d, m) { var x = new Date(d); x.setMonth(x.getMonth() + m); return x; }
function fmt_(d) { return d ? Utilities.formatDate(new Date(d), 'Asia/Jakarta', 'd MMM yyyy') : ''; }
function keterangan_(st, until, dibuka) {
  var now = new Date();
  if (st === 'Diblokir') return 'BELUM bisa ikut survei. Bisa dibuka jika peserta mengirim email ke ' + set_('EMAIL_BUKA_AKSES') + ' (centang kolom "buka_akses"). Pelanggaran berikutnya = suspend ' + num_('SUSPEND_BULAN') + ' bulan.';
  if (st === 'Dibuka') return 'SUDAH dibuka (' + dibuka + 'x). Jika mengisi asal-asalan lagi = suspend ' + num_('SUSPEND_BULAN') + ' bulan otomatis.';
  if (st === 'Suspend') {
    var left = Math.ceil((new Date(until) - now) / 864e5);
    return left > 0 ? 'Suspend sampai ' + fmt_(until) + ' — BELUM bisa dibuka (sisa ' + left + ' hari).' : 'Suspend selesai ' + fmt_(until) + ' — SUDAH bisa dibuka.';
  }
  if (st === 'Aktif kembali') return 'Suspend selesai ' + fmt_(until) + ' — akses SUDAH dibuka otomatis. Pelanggaran berikutnya = suspend lagi.';
  return '';
}
/** Status akses responden: ok / diblokir / suspend. Suspend yang sudah lewat otomatis dibuka. */
/** Cek blokir cepat (cache 5 menit, hanya baca) untuk halaman responden. */
function accessFast_(ig, wa) {
  var L = cacheGet_('blok:list');
  if (!L) { var b = blokData_(), c = b.c; L = b.v.map(function (r) { return [String(r[c('instagram')]).replace(/^@/, ''), String(r[c('nomor_wa')]).replace(/^'/, ''), String(r[c('status')]), r[c('suspend_sampai')] ? new Date(r[c('suspend_sampai')]).getTime() : 0]; }).filter(function (x) { return x[2] === 'Diblokir' || x[2] === 'Suspend'; }); cachePut_('blok:list', L, 300); }
  for (var i = 0; i < L.length; i++) { var x = L[i]; if (!((ig && x[0] === ig) || (wa && x[1] === wa))) continue;
    if (x[2] === 'Diblokir') return { state: 'diblokir' }; if (x[2] === 'Suspend' && x[3] > Date.now()) return { state: 'suspend', until: fmt_(new Date(x[3])) }; }
  return { state: 'ok' };
}
function accessStatus_(ig, wa) {
  var b = blokData_(), c = b.c, now = new Date();
  if (!b.idx) { b.idx = {}; var ci = c('instagram'), cw = c('nomor_wa'); b.v.forEach(function (r, i) { var g = 'g' + String(r[ci]).replace(/^@/, ''), w = 'w' + String(r[cw]).replace(/^'/, ''); (b.idx[g] = b.idx[g] || []).push(i); (b.idx[w] = b.idx[w] || []).push(i); }); }
  var cand = [].concat(ig ? b.idx['g' + ig] || [] : [], wa ? b.idx['w' + wa] || [] : []).sort(function (x, y) { return x - y; });
  for (var ii = 0; ii < cand.length; ii++) {
    var i = cand[ii], r = b.v[i];
    var hit = (ig && String(r[c('instagram')]).replace(/^@/, '') === ig) || (wa && String(r[c('nomor_wa')]).replace(/^'/, '') === wa);
    if (!hit) continue;
    var st = r[c('status')];
    if (st === 'Diblokir') return { state: 'diblokir' };
    if (st === 'Suspend') {
      if (new Date(r[c('suspend_sampai')]) > now) return { state: 'suspend', until: fmt_(r[c('suspend_sampai')]) };
      b.s.getRange(i + 2, c('status') + 1).setValue('Aktif kembali');
      b.s.getRange(i + 2, c('keterangan') + 1).setValue(keterangan_('Aktif kembali', r[c('suspend_sampai')]));
    }
  }
  return { state: 'ok' };
}
/** Mencatat pelanggaran (isi asal-asalan). Pelanggaran ke-1 = diblokir; ke-BATAS = suspend. */
function addViolation_(ig, wa, reason, sid) {
  cacheDel_('blok:list');
  ig = normIg_(ig); wa = normWa_(wa);
  if (!ig && !wa) return;
  var b = blokData_(), c = b.c, now = new Date(), idx = -1;
  for (var i = 0; i < b.v.length; i++) {
    var r = b.v[i];
    if ((ig && String(r[c('instagram')]).replace(/^@/, '') === ig) || (wa && String(r[c('nomor_wa')]).replace(/^'/, '') === wa)) { idx = i; break; }
  }
  if (idx < 0) {
    var row = BLOK_COLS.map(function () { return ''; });
    row[c('instagram')] = ig ? '@' + ig : ''; row[c('nomor_wa')] = wa ? "'" + wa : '';
    row[c('jumlah_pelanggaran')] = 1; row[c('pelanggaran_terakhir')] = now; row[c('alasan_terakhir')] = reason;
    row[c('status')] = 'Diblokir'; row[c('jumlah_dibuka')] = 0; row[c('keterangan')] = keterangan_('Diblokir');
    row[c('buka_akses (centang)')] = false; row[c('sesi_tercatat')] = sid || '';
    b.s.appendRow(row);
    b.s.getRange(b.s.getLastRow(), c('buka_akses (centang)') + 1).insertCheckboxes();
    return;
  }
  var r0 = b.v[idx], sesi = String(r0[c('sesi_tercatat')] || '');
  if (sid && sesi.split(' | ').indexOf(sid) >= 0) return; // pelanggaran dari sesi ini sudah tercatat
  var cnt = (Number(r0[c('jumlah_pelanggaran')]) || 0) + 1, st, until = '';
  if (cnt >= num_('BATAS_PELANGGARAN')) { st = 'Suspend'; until = addMonths_(now, num_('SUSPEND_BULAN')); }
  else st = 'Diblokir';
  var upd = r0.slice();
  upd[c('jumlah_pelanggaran')] = cnt; upd[c('pelanggaran_terakhir')] = now; upd[c('alasan_terakhir')] = reason;
  upd[c('status')] = st; upd[c('suspend_sampai')] = until || r0[c('suspend_sampai')];
  upd[c('keterangan')] = keterangan_(st, until, r0[c('jumlah_dibuka')]);
  upd[c('buka_akses (centang)')] = false;
  upd[c('sesi_tercatat')] = sesi ? sesi + ' | ' + (sid || '') : (sid || '');
  if (!upd[c('nomor_wa')] && wa) upd[c('nomor_wa')] = "'" + wa;
  if (!upd[c('instagram')] && ig) upd[c('instagram')] = '@' + ig;
  b.s.getRange(idx + 2, 1, 1, upd.length).setValues([upd]);
}
/** Memperbarui keterangan & membuka otomatis suspend yang sudah selesai (juga jalan tiap jam). */
function refreshBlok(silent) {
  var b = blokData_(), c = b.c, now = new Date(), opened = 0, cs = c('status'), ck = c('keterangan'), chS = false, chK = false;
  // ditulis sekaligus per kolom (dulu satu sel per baris -> sangat lambat untuk daftar panjang)
  var stv = b.v.map(function (r) { return [r[cs]]; }), ktv = b.v.map(function (r) { return [r[ck]]; });
  b.v.forEach(function (r, i) {
    var st = r[cs], until = r[c('suspend_sampai')];
    if (st === 'Suspend' && until && new Date(until) <= now) { st = 'Aktif kembali'; stv[i][0] = st; r[cs] = st; chS = true; opened++; }
    var k = keterangan_(st, until, r[c('jumlah_dibuka')]); if (String(ktv[i][0]) !== k) { ktv[i][0] = k; r[ck] = k; chK = true; }
  });
  if (b.v.length && chS) b.s.getRange(2, cs + 1, b.v.length, 1).setValues(stv);
  if (b.v.length && chK) b.s.getRange(2, ck + 1, b.v.length, 1).setValues(ktv);
  if (silent !== true) try { SpreadsheetApp.getUi().alert('Daftar Blokir diperbarui. ' + opened + ' akun selesai masa suspend dan dibuka otomatis.'); } catch (e) {}
}
/** Centang kolom "buka_akses" di tab Daftar Blokir -> akses dibuka otomatis (bila aturan mengizinkan). */
function onEdit(e) {
  try {
    var sh = e.range.getSheet(); if (sh.getName() !== SH.BLOK || e.range.getRow() < 2) return;
    var b = blokData_(), c = b.c;
    if (e.range.getColumn() !== c('buka_akses (centang)') + 1 || e.value !== 'TRUE') return;
    var row = e.range.getRow(), r = b.v[row - 2], st = r[c('status')];
    var cell = function (n) { return b.s.getRange(row, c(n) + 1); };
    if (st === 'Diblokir') {
      var n = (Number(r[c('jumlah_dibuka')]) || 0) + 1;
      cell('status').setValue('Dibuka'); cell('jumlah_dibuka').setValue(n); cell('tanggal_dibuka_terakhir').setValue(new Date());
      cell('keterangan').setValue(keterangan_('Dibuka', '', n));
    } else if (st === 'Suspend' && new Date(r[c('suspend_sampai')]) > new Date()) {
      cell('keterangan').setValue(keterangan_('Suspend', r[c('suspend_sampai')]) + ' Tidak bisa dibuka manual sebelum masa suspend selesai.');
    }
    e.range.setValue(false);
  } catch (err) {}
}

// ====== IMPOR DATA DARI SHEET LAIN ======
/** Menyalin data survei Fashion dari Sheet terpisah (versi lama) ke Sheet ini. */
function importFromSheet() {
  var ui = SpreadsheetApp.getUi();
  var res = ui.prompt('Impor data survei', 'Tempel link Google Sheet survei Fashion Wanita, Tas & Aksesori, Hijab (yang lama):', ui.ButtonSet.OK_CANCEL);
  if (res.getSelectedButton() !== ui.Button.OK) return;
  var m = /\/d\/([a-zA-Z0-9_-]+)/.exec(res.getResponseText()) || [null, res.getResponseText().trim()];
  var msg = importCore_(m[1]);
  ui.alert(msg);
}
function importCore_(srcId) {
  ensureSetup_();
  var props = PropertiesService.getScriptProperties();
  if (props.getProperty('IMPORTED_' + srcId)) return 'Sheet ini sudah pernah diimpor. Impor dibatalkan supaya data tidak dobel.';
  var src = SpreadsheetApp.openById(srcId), me = ss_();
  var sr = src.getSheetByName(SH.RESP) || src.getSheetByName(SH.RESP2);
  var nResp = 0, nScr = 0, nPanel = 0;
  if (sr && sr.getLastRow() > 1) {
    var sh = sr.getRange(1, 1, 1, sr.getLastColumn()).getValues()[0];
    var data = sr.getRange(2, 1, sr.getLastRow() - 1, sh.length).getValues();
    var t = me.getSheetByName(SH.RESP2), th = t.getRange(1, 1, 1, t.getLastColumn()).getValues()[0];
    var add = sh.filter(function (h) { return th.indexOf(h) < 0; });
    if (add.length) { t.getRange(1, th.length + 1, 1, add.length).setValues([add]).setFontWeight('bold').setBackground('#FFFF00'); th = th.concat(add); }
    var rows = data.map(function (r) { return th.map(function (h) { var i = sh.indexOf(h); return i >= 0 ? r[i] : ''; }); });
    t.getRange(t.getLastRow() + 1, 1, rows.length, th.length).setValues(rows); nResp = rows.length;
  }
  var ssr = src.getSheetByName(SH.SCR);
  if (ssr && ssr.getLastRow() > 1) {
    var sd = ssr.getRange(2, 1, ssr.getLastRow() - 1, ssr.getLastColumn()).getValues();
    var ts = me.getSheetByName(SH.SCR);
    ts.getRange(ts.getLastRow() + 1, 1, sd.length, sd[0].length).setValues(sd); nScr = sd.length;
  }
  var sp = src.getSheetByName(SH.PANEL);
  if (sp && sp.getLastRow() > 1) {
    var ph = sp.getRange(1, 1, 1, sp.getLastColumn()).getValues()[0];
    var pd = sp.getRange(2, 1, sp.getLastRow() - 1, ph.length).getValues();
    var tp = me.getSheetByName(SH.PANEL), tph = tp.getRange(1, 1, 1, tp.getLastColumn()).getValues()[0];
    var existing = tp.getLastRow() > 1 ? tp.getRange(2, tph.indexOf('nomor_hp') + 1, tp.getLastRow() - 1, 1).getValues().map(function (x) { return String(x[0]); }) : [];
    pd.forEach(function (r) {
      var hp = String(r[ph.indexOf('nomor_hp')]);
      if (!hp || existing.indexOf(hp) >= 0) return;
      var row = tph.map(function (h) { var i = ph.indexOf(h); return h === 'panel_id' ? 'P' + ('00000' + tp.getLastRow()).slice(-5) : (i >= 0 ? r[i] : ''); });
      tp.appendRow(row); existing.push(hp); nPanel++;
    });
  }
  recountKategori_();
  props.setProperty('IMPORTED_' + srcId, String(new Date()));
  updateRekap();
  return 'Impor selesai: ' + nResp + ' jawaban ke tab "' + SH.RESP2 + '", ' + nScr + ' baris Screenout, ' + nPanel + ' anggota panel baru. Rekap & kuota kategori sudah dihitung ulang.';
}
function recountKategori_() {
  var k = sheet_(SH.KAT), n = k.getLastRow() - 1; if (n < 1) return;
  var names = k.getRange(2, 2, n, 1).getValues(), asg = k.getRange(2, 4, n, 1).getValues(), cnt = {};
  readAll_().forEach(function (r) { if (r.status === 'Valid' && r.kategori_1) cnt[r.kategori_1] = (cnt[r.kategori_1] || 0) + 1; });
  var done = names.map(function (x) { return [cnt[x[0]] || 0]; });
  k.getRange(2, 5, n, 1).setValues(done);
  k.getRange(2, 4, n, 1).setValues(asg.map(function (a, i) { return [Math.max(Number(a[0]) || 0, done[i][0])]; }));
}

// ====== PANEL PROFIL ======
function upsertPanel_(a, wa, ig, status, src, sname) {
  sname = sname || CONFIG.SURVEY_NAME;
  if (arguments.length > 6 && arguments[6] > 1) sname += ' (ronde ' + arguments[6] + ')';
  var s = sheet_(SH.PANEL);
  var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
  // tambahkan kolom panel baru (dari revisi kuesioner) bila belum ada
  var missing = PANEL_COLS.map(function (c) { return c[0]; }).filter(function (n) { return h.indexOf(n) < 0; });
  if (missing.length) { s.getRange(1, h.length + 1, 1, missing.length).setValues([missing]).setFontWeight('bold'); h = h.concat(missing); }
  var cHp = h.indexOf('nomor_hp'), last = s.getLastRow(), rowIdx = -1, old = null;
  if (last > 1) {
    var hp = s.getRange(2, cHp + 1, last - 1, 1).getValues();
    for (var i = 0; i < hp.length; i++) if (String(hp[i][0]) === wa) { rowIdx = i + 2; break; }
    if (rowIdx > 0) old = s.getRange(rowIdx, 1, 1, h.length).getValues()[0];
  }
  var now = new Date(), get = function (n) { return old ? old[h.indexOf(n)] : ''; };
  var hist = String(get('riwayat_survei') || '');
  var already = hist.split(' | ').indexOf(sname) >= 0;
  var row = h.map(function (name, i) {
    var def = PANEL_COLS.filter(function (c) { return c[0] === name; })[0];
    var src_ = def ? def[1] : null;
    if (name === 'panel_id') return old ? old[i] : 'P' + ('00000' + (last)).slice(-5);
    if (name === 'nomor_hp') return wa;
    if (name === 'tgl_bergabung') return old ? old[i] : now;
    if (name === 'update_terakhir') return now;
    if (name === 'jumlah_survei') return (Number(get('jumlah_survei')) || 0) + (already ? 0 : 1);
    if (name === 'riwayat_survei') return already ? hist : (hist ? hist + ' | ' : '') + sname;
    if (name === 'sumber_pertama') return old ? old[i] : (src || '');
    if (name === 'status_kualitas_terakhir') return status;
    if (name === 'instagram') return ig ? '@' + ig : (old ? old[i] : '');
    if (src_ && a[src_] != null && a[src_] !== '') return j_(a[src_]);
    return old ? old[i] : '';
  });
  if (rowIdx > 0) s.getRange(rowIdx, 1, 1, row.length).setValues([row]);
  else s.appendRow(row);
}

function setPanelStatus_(wa, st) {
  var s = sheet_(SH.PANEL); if (!s || s.getLastRow() < 2 || !wa) return;
  var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
  var hp = s.getRange(2, h.indexOf('nomor_hp') + 1, s.getLastRow() - 1, 1).getValues();
  for (var i = 0; i < hp.length; i++) if (String(hp[i][0]) === String(wa)) s.getRange(i + 2, h.indexOf('status_kualitas_terakhir') + 1).setValue(st);
}

var OPS = ['sama dengan', 'tidak sama dengan', 'mengandung', 'tidak mengandung'];
function setupCari_(ss) {
  var c = ss.getSheetByName(SH.CARI);
  if (c) return;
  c = ss.insertSheet(SH.CARI);
  var rows = [['CARI RESPONDEN PANEL', '', ''],
    ['Isi kriteria di bawah (boleh lebih dari satu baris; semua kriteria harus terpenuhi). Lalu jalankan menu MIL Survey > 5. Cari responden panel.', '', ''],
    ['', '', ''], ['Kolom profil', 'Kondisi', 'Nilai'],
    ['jenis_kelamin', 'sama dengan', 'Wanita'], ['kategori_terakhir_dibeli', 'sama dengan', 'Fashion wanita']];
  for (var i = 0; i < 8; i++) rows.push(['', '', '']);
  c.getRange(1, 1, rows.length, 3).setValues(rows);
  c.getRange(1, 1).setFontWeight('bold');
  c.getRange(4, 1, 1, 3).setFontWeight('bold').setBackground('#FFFF00');
  var cols = PANEL_COLS.map(function (x) { return x[0]; });
  c.getRange(5, 1, 10, 1).setDataValidation(SpreadsheetApp.newDataValidation().requireValueInList(cols).build());
  c.getRange(5, 2, 10, 1).setDataValidation(SpreadsheetApp.newDataValidation().requireValueInList(OPS).build());
  c.setColumnWidth(1, 240); c.setColumnWidth(2, 160); c.setColumnWidth(3, 260);
}

/** Menyaring tab Panel berdasarkan kriteria di tab Cari Panel; hasil ke tab Hasil Pencarian. */
function searchPanel() {
  var ss = ss_(), p = sheet_(SH.PANEL), c = sheet_(SH.CARI);
  var h = p.getRange(1, 1, 1, p.getLastColumn()).getValues()[0];
  var data = p.getLastRow() > 1 ? p.getRange(2, 1, p.getLastRow() - 1, h.length).getValues() : [];
  var crit = c.getRange(5, 1, 10, 3).getValues().filter(function (r) { return r[0] && r[1] && String(r[2]) !== ''; });
  var low = function (x) { return String(x == null ? '' : x).toLowerCase().trim(); };
  var res = data.filter(function (r) {
    if (String(r[h.indexOf('status_kualitas_terakhir')]).indexOf('Tidak valid') === 0) return false;
    return crit.every(function (k) {
      var i = h.indexOf(k[0]); if (i < 0) return false;
      var v = low(r[i]), n = low(k[2]);
      if (k[1] === 'sama dengan') return v === n;
      if (k[1] === 'tidak sama dengan') return v !== n;
      if (k[1] === 'mengandung') return v.indexOf(n) >= 0;
      if (k[1] === 'tidak mengandung') return v.indexOf(n) < 0;
      return true;
    });
  });
  var o = ss.getSheetByName(SH.HASIL) || ss.insertSheet(SH.HASIL);
  o.clear();
  var desc = crit.map(function (k) { return k[0] + ' ' + k[1] + ' "' + k[2] + '"'; }).join('; ') || '(tanpa kriteria)';
  o.getRange(1, 1, 1, 2).setValues([['Kriteria: ' + desc, res.length + ' responden ditemukan']]);
  o.getRange(3, 1, 1, h.length).setValues([h]).setFontWeight('bold').setBackground('#FFFF00');
  if (res.length) o.getRange(4, 1, res.length, h.length).setValues(res);
  try { SpreadsheetApp.getUi().alert(res.length + ' responden panel memenuhi kriteria. Lihat tab "Hasil Pencarian".'); } catch (e) {}
}

function varianLabel_(v) { if (v && v !== 'v1' && v !== 'v2') { var c = customById_(v); return v + ' · ' + (c ? c.name : ''); } return v === 'v2' ? 'v2 · Fashion Wanita, Tas & Aksesori, Hijab' : 'v1 · Semua kategori'; }

function highList_() {
  try {
    var s = sheet_(SH.KAT); if (!s || s.getLastRow() < 2) return [];
    return s.getRange(2, 1, s.getLastRow() - 1, 3).getValues().filter(function (r) { return r[2] === 'High'; }).map(function (r) { return r[1]; });
  } catch (e) { return []; }
}

// ====== UTIL ======
function bumpDone_(cats, d) {
  var k = sheet_(SH.KAT), n = k.getLastRow() - 1;
  if (n < 1) return;
  var names = k.getRange(2, 2, n, 1).getValues();
  cats.forEach(function (c) {
    for (var i = 0; i < names.length; i++) if (names[i][0] === c) {
      var cell = k.getRange(i + 2, 5);
      cell.setValue(Math.max(0, (Number(cell.getValue()) || 0) + d));
    }
  });
}
// ====== KEAMANAN INPUT PUBLIK ======
/** Teks dari responden yang diawali = + - @ bisa dibaca Google Sheets sebagai rumus -> disimpan sebagai teks biasa. */
function safe_(v) { return typeof v === 'string' && /^[=+\-@\t\r]/.test(v) ? "'" + v : v; }
function safeLen_(v, n) { v = safe_(v); return typeof v === 'string' && v.length > (n || 2000) ? v.slice(0, n || 2000) : v; }
/** Kunci jawaban yang boleh membuat kolom baru: id pertanyaan yang dikenal (kuesioner utama / survei buatan Dashboard) + turunannya. */
var KEY_DERIVED = ['kategori_ditugaskan', 'A4', 'pengeluaran_per_kapita', 'kelas_ekonomi', 'ses', 'segmen_hp', 'generasi', 'provinsi', 'tipe_wilayah', 'jabodetabek', 'modul_dilewati', 'pembelian_berbeda', 'kategori_1', 'kategori_2'];
function knownKey_(k, cs) {
  if (!/^[A-Za-z0-9_]{1,40}(: .{1,120})?$/.test(k)) return false;
  var b = k.split(': ')[0].replace(/_lainnya$/, '').replace(/^L\d_/, '');
  if (KEY_DERIVED.indexOf(b) >= 0 || QTYPES[b] || QOPTS[b]) return true;
  if (!KEY_SET_) { KEY_SET_ = {}; DICTIONARY.forEach(function (d) { KEY_SET_[d[0]] = 1; }); }
  if (KEY_SET_[b]) return true;
  return !!(cs && (cs.schema.questions || []).some(function (q) { return q.id === b; }));
}
var KEY_SET_ = null;
/** Batasi tebakan 4 digit WA: maks. 6 salah per akun per jam (penukaran, profil lama, kirim link). */
function guardCek_(n) { var c = Number(cacheGet_('gagal4:' + n) || 0); return c >= 6 ? 'Terlalu banyak percobaan yang salah. Coba lagi 1 jam lagi.' : ''; }
function guardGagal_(n) { var k = 'gagal4:' + n, c = Number(cacheGet_(k) || 0) + 1; cachePut_(k, c, 3600); }
function j_(v) { return Array.isArray(v) ? v.join(' | ') : (v == null ? '' : v); }
function flatten_(a) {
  var o = {};
  Object.keys(a).forEach(function (k) {
    var v = a[k];
    if (v && typeof v === 'object' && !Array.isArray(v)) {
      Object.keys(v).forEach(function (r) { o[k + ': ' + r] = j_(v[r]); });
    } else o[k] = j_(v);
  });
  return o;
}
function normWa_(x) {
  var d = String(x || '').replace(/\D/g, '');
  if (d.indexOf('62') === 0) d = '0' + d.slice(2);
  return d;
}
function normIg_(x) { return String(x || '').trim().toLowerCase().replace(/^@/, ''); }

// =====================================================================
// ====== DASHBOARD ADMIN (login akun Google @mildigital.id) ======
// =====================================================================
function viewer_() { try { return String(Session.getActiveUser().getEmail() || '').toLowerCase(); } catch (e) { return ''; } }
// ---------- akses & peran ----------
// Peran: admin (semua), survei (buat/edit survei + baca data), baca (lihat data saja).
// Pemilik (akun yang men-deploy web app) selalu admin. Selama daftar "Akses Dashboard" masih kosong, semua akun @domain = admin (mode lama).
var AKSES_TAB = 'Akses Dashboard', AKSES_COLS = ['email', 'peran', 'ditambahkan_oleh', 'tanggal'];
var PERAN_LV = { admin: 3, survei: 2, baca: 1 };
var PERAN_LABEL = { admin: 'Admin', survei: 'Buat survei & baca data', baca: 'Baca data saja' };
function ownerEmail_() { try { return String(Session.getEffectiveUser().getEmail() || '').toLowerCase(); } catch (e) { return ''; } }
function inDomain_(email) { var dom = String(set_('ADMIN_DOMAIN') || '').toLowerCase().replace(/^@/, ''); return !!(email && dom && email.slice(-(dom.length + 1)) === '@' + dom); }
function aksesSheet_() { var s = sheet_(AKSES_TAB); if (!s) { s = ss_().insertSheet(AKSES_TAB); s.getRange(1, 1, 1, AKSES_COLS.length).setValues([AKSES_COLS]).setFontWeight('bold'); } return s; }
function aksesList_() {
  return memo_('akses', function () {
    var s = sheet_(AKSES_TAB); if (!s || s.getLastRow() < 2) return [];
    return s.getRange(2, 1, s.getLastRow() - 1, AKSES_COLS.length).getValues().map(function (r, i) {
      return { _row: i + 2, email: String(r[0] || '').trim().toLowerCase(), peran: PERAN_LV[String(r[1] || '').trim().toLowerCase()] ? String(r[1]).trim().toLowerCase() : 'baca', oleh: String(r[2] || ''), tanggal: r[3] };
    }).filter(function (x) { return x.email; });
  });
}
function roleOf_(email) {
  email = String(email || '').toLowerCase(); if (!email) return '';
  if (email === ownerEmail_()) return 'admin';
  var l = aksesList_(), m = l.filter(function (x) { return x.email === email; })[0]; if (m) return m.peran;
  var extra = String(set_('ADMIN_EMAIL_TAMBAHAN') || '').toLowerCase().split(/[,\s]+/).filter(String);
  if (extra.indexOf(email) >= 0) return 'admin';
  if (!l.length && inDomain_(email)) return 'admin';   // mode lama: belum ada daftar akses
  return '';
}
function isAdmin_(email) { return !!roleOf_(email || viewer_()); }   // = boleh membuka Dashboard (peran apa pun)
function requireAdmin_(need) {
  CUSTOM_NOCACHE_ = true; var email = viewer_(), role = roleOf_(email);
  if (!role) throw new Error('Akses ditolak. Akun ini belum diberi akses ke Dashboard. Minta admin menambahkan akunmu di menu Akses Pengguna.');
  if (PERAN_LV[role] < PERAN_LV[need || 'admin']) throw new Error('Akses ditolak. Akunmu hanya punya akses "' + PERAN_LABEL[role] + '".');
  return email;
}
function adminMe() { var e = requireAdmin_('baca'); return { email: e, peran: roleOf_(e), label: PERAN_LABEL[roleOf_(e)] }; }
function adminAkses() {
  var who = requireAdmin_('admin'), own = ownerEmail_();
  var url = ''; try { url = ScriptApp.getService().getUrl() || ''; } catch (e) {}
  return { url: url, saya: who, pemilik: own, modeLama: !aksesList_().length, domain: String(set_('ADMIN_DOMAIN') || ''), label: PERAN_LABEL,
    list: aksesList_().map(function (x) { return { email: x.email, peran: x.peran, label: PERAN_LABEL[x.peran], oleh: x.oleh, tanggal: x.tanggal ? Utilities.formatDate(new Date(x.tanggal), 'Asia/Jakarta', 'yyyy-MM-dd') : '' }; }) };
}
function adminAksesSimpan(email, peran) {
  var who = requireAdmin_('admin'); email = String(email || '').trim().toLowerCase(); peran = String(peran || '').toLowerCase();
  if (!/^[^\s@=+\-]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new Error('Email tidak valid.');
  if (!PERAN_LV[peran]) throw new Error('Peran tidak dikenal.');
  if (email === ownerEmail_()) throw new Error('Pemilik Dashboard selalu Admin.');
  if (email === who && peran !== 'admin') throw new Error('Kamu tidak bisa menurunkan akses akunmu sendiri.');
  var lock = LockService.getScriptLock(); lock.waitLock(20000);
  try {
    var s = aksesSheet_(), l = aksesList_(), now = new Date();
    // daftar pertama kali dibuat: admin yang sedang login ikut dicatat supaya tidak terkunci
    if (!l.length && who !== ownerEmail_() && email !== who) s.appendRow([who, 'admin', who, now]);
    var m = l.filter(function (x) { return x.email === email; })[0];
    if (m) s.getRange(m._row, 2, 1, 3).setValues([[peran, who, now]]); else s.appendRow([email, peran, who, now]);
  } finally { lock.releaseLock(); }
  if (MEMO_) delete MEMO_.akses; return adminAkses();
}
function adminAksesHapus(email) {
  var who = requireAdmin_('admin'); email = String(email || '').trim().toLowerCase();
  if (email === who) throw new Error('Kamu tidak bisa menghapus akses akunmu sendiri.');
  var m = aksesList_().filter(function (x) { return x.email === email; })[0]; if (!m) throw new Error('Akun tidak ditemukan.');
  aksesSheet_().deleteRow(m._row); if (MEMO_) delete MEMO_.akses; return adminAkses();
}

function adminPage_() {
  var email = viewer_(), role = roleOf_(email);
  if (!role) {
    return HtmlService.createHtmlOutput('<div style="font-family:sans-serif;max-width:480px;margin:80px auto;text-align:center"><h2>Akses ditolak</h2><p>' + (inDomain_(email) ? 'Akun ini belum diberi akses ke Dashboard MIL Gift Club. Minta admin menambahkan akunmu di menu <b>Akses Pengguna</b>.' : 'Dashboard MIL Gift Club hanya bisa dibuka dengan akun Google <b>@' + set_('ADMIN_DOMAIN') + '</b> yang sudah diberi akses.') + '</p><p style="color:#888">Akun saat ini: ' + (email || 'tidak terdeteksi') + '</p></div>').setTitle('Dashboard MIL Gift Club');
  }
  var t = HtmlService.createTemplateFromFile('Admin');
  t.userEmail = email; t.userRole = role; t.userRoleLabel = PERAN_LABEL[role];
  // ringkasan ikut dikirim bersama halaman -> Dashboard langsung tampil tanpa menunggu panggilan pertama
  t.boot = ''; try { t.boot = JSON.stringify(adminSummary(null)).replace(/</g, '\\u003c'); } catch (e) { t.boot = ''; }
  return t.evaluate().setTitle('Dashboard MIL Gift Club').addMetaTag('viewport', 'width=device-width, initial-scale=1');
}
function openDashboard() {
  var html = HtmlService.createHtmlOutput('<p style="font-family:sans-serif">Buka Dashboard lewat link deployment <b>Dashboard</b> (akses: MIL Digital) dengan tambahan <code>?page=admin</code> di akhir link. Lihat panduan.</p>').setWidth(420).setHeight(140);
  SpreadsheetApp.getUi().showModalDialog(html, 'Dashboard MIL Gift Club');
}

function iso_(v) { return v instanceof Date ? Utilities.formatDate(v, 'Asia/Jakarta', "yyyy-MM-dd HH:mm") : v; }
function day_(v) { var d = v instanceof Date ? v : new Date(v); return isNaN(d) ? '' : Utilities.formatDate(d, 'Asia/Jakarta', 'yyyy-MM-dd'); }
function surveyList_() {
  return [['v1', 'Semua Kategori'], ['v2', 'Fashion Wanita, Tas & Aksesori, Hijab']].map(function (x) {
    var o = isOpen_(x[0]);
    var tk = x[0] === 'v2' ? 'TUTUP_V2' : 'TUTUP_V1';
    return { v: x[0], name: x[1], kupon: kuponOf_(x[0]), ronde: rondeNow_(x[0]), rondeInfo: rondeInfo_(x[0]), open: o, status: o ? 'Dibuka' : 'Ditutup', target: num_(x[0] === 'v2' ? 'TARGET_V2' : 'TARGET_V1'), link: set_(x[0] === 'v2' ? 'LINK_V2' : 'LINK_V1'), tab: respTab_(x[0]),
      tutup: inputDate_(set_(tk)), tutupText: fmtTutup_(set_(tk)), tutupLewat: closed_(set_(tk)), switchOn: bool_(set_(x[0] === 'v2' ? 'SURVEY_OPEN_V2' : 'SURVEY_OPEN_V1')) };
  }).concat(customSurveys_().filter(function (c) { return c.status !== 'Diarsipkan'; }).map(function (c) {
    var lewat = closed_(c.schema.tutup);
    return { v: c.id, name: c.name, kupon: kuponOf_(c.id), ronde: rondeNow_(c.id), rondeInfo: rondeInfo_(c.id), open: c.status === 'Dibuka' && !lewat, status: c.status === 'Dibuka' && lewat ? 'Ditutup' : c.status, target: c.target, link: customLink_(c.id), tab: c.tab, custom: true, client: !!(c.schema && c.schema.brand && c.schema.brand.mode === 'client'), profile: c.schema.profile !== false,
      tutup: inputDate_(c.schema.tutup || ''), tutupText: fmtTutup_(c.schema.tutup), tutupLewat: lewat };
  }));
}

/** Ringkasan untuk halaman utama dashboard. */
function summaryData_(per) {
  var rows = rowsInPeriod_(readAll_(), per), today = day_(new Date()), out = { generatedAt: iso_(new Date()), surveys: [], daily: {}, quota: {}, sources: {}, screenout: {}, blok: {}, panel: 0, winners: 0 };
  var JAWA = ['DKI Jakarta', 'Jawa Barat', 'Banten', 'Jawa Tengah', 'DI Yogyakarta', 'Jawa Timur'];
  var SUM = ['Aceh', 'Sumatera Utara', 'Sumatera Barat', 'Riau', 'Kepulauan Riau', 'Jambi', 'Sumatera Selatan', 'Kepulauan Bangka Belitung', 'Bengkulu', 'Lampung'];
  var region = function (r) { return r.jabodetabek === 'Ya' ? 'Jabodetabek' : JAWA.indexOf(r.provinsi) >= 0 ? 'Jawa lainnya' : SUM.indexOf(r.provinsi) >= 0 ? 'Sumatera' : 'Kalimantan, Sulawesi & Indonesia Timur'; };
  var days = []; for (var i = 29; i >= 0; i--) days.push(day_(new Date(Date.now() - i * 864e5)));
  out.daily.dates = days;
  var whoA = function (r) { return String(r.wa_normal || '') || ('ig:' + String(r.ig_normal || '')); }, pa = {}, pv = {};
  rows.forEach(function (r) { pa[whoA(r)] = 1; if (r.status === 'Valid') pv[whoA(r)] = 1; });
  out.people = Object.keys(pa).length; out.peopleValid = Object.keys(pv).length;
  surveyList_().forEach(function (S) {
    var mine = rows.filter(function (r) { return r._v === S.v; }), valid = mine.filter(function (r) { return r.status === 'Valid'; });
    var cnt = function (f) { return mine.filter(f).length; };
    S.total = mine.length; S.valid = valid.length;
    var who = function (r) { return String(r.wa_normal || '') || ('ig:' + String(r.ig_normal || '')) || r.session_id; }, uniq = function (a) { var o = {}; a.forEach(function (r) { o[who(r)] = 1; }); return Object.keys(o).length; };
    S.people = uniq(mine); S.peopleValid = uniq(valid);   // orang unik (per nomor WA)
    S.invalid = cnt(function (r) { return /^(Tidak valid|Diblokir)/.test(String(r.status)); });
    S.dup = cnt(function (r) { return r.status === 'Duplikat'; });
    S.today = cnt(function (r) { return day_(r.timestamp) === today; });
    S.prefilled = cnt(function (r) { return r.profil_dari_survei_sebelumnya === 'Ya'; });
    var durs = valid.map(function (r) { return Number(r.durasi_detik) || 0; }).filter(Boolean).sort(function (a, b) { return a - b; });
    S.medianMin = durs.length ? Math.round(durs[Math.floor(durs.length / 2)] / 6) / 10 : 0;
    out.surveys.push(S);
    out.daily[S.v] = days.map(function (d) { return valid.filter(function (r) { return day_(r.timestamp) === d; }).length; });
    var T = S.target || 0, q = [];
    var block = function (name, f, plan) { q.push({ name: name, items: Object.keys(plan).map(function (k) { return { key: k, n: valid.filter(function (r) { return f(r) === k; }).length, target: plan[k] == null ? null : Math.round(T * plan[k]) }; }) }); };
    if (S.custom) {
      if (S.profile) {
        block('Usia', function (r) { return r.S1; }, { '18-24 tahun': null, '25-34 tahun': null, '35-44 tahun': null, '45-54 tahun': null, '55 tahun ke atas': null });
        block('Jenis kelamin', function (r) { return r.S2; }, { 'Pria': null, 'Wanita': null });
        block('Wilayah', region, { 'Jabodetabek': null, 'Jawa lainnya': null, 'Sumatera': null, 'Kalimantan, Sulawesi & Indonesia Timur': null });
      }
      var cq = (customById_(S.v).schema.questions || []).filter(function (x) { return /^(single|dropdown|scale)$/.test(x.type); }).slice(0, 12);
      cq.forEach(function (x) {
        var cnt = {}; valid.forEach(function (r) { var k = r[x.id]; if (k !== '' && k != null) cnt[k] = (cnt[k] || 0) + 1; });
        q.push({ name: x.id + ' · ' + x.text, items: Object.keys(cnt).sort(function (a, b) { return cnt[b] - cnt[a]; }).slice(0, 8).map(function (k) { return { key: k, n: cnt[k], target: null }; }) });
      });
      out.quota[S.v] = q; return;
    }
    block('Usia', function (r) { return r.S1; }, { '18-24 tahun': 0.30, '25-34 tahun': 0.35, '35-44 tahun': 0.20, '45-54 tahun': 0.075, '55 tahun ke atas': 0.075 });
    if (S.v === 'v1') block('Jenis kelamin', function (r) { return r.S2; }, { 'Pria': 0.5, 'Wanita': 0.5 });
    block('Wilayah', region, { 'Jabodetabek': 0.25, 'Jawa lainnya': 0.35, 'Sumatera': 0.20, 'Kalimantan, Sulawesi & Indonesia Timur': 0.20 });
    var hl = highList_(), tc = S.v === 'v2' ? Math.round(T / Math.max(hl.length, 1)) : num_('TARGET_PER_CAT');
    q.push({ name: 'Kategori High', items: hl.map(function (c) { return { key: c, n: valid.filter(function (r) { return r.kategori_1 === c; }).length, target: tc }; }) });
    if (S.v === 'v1') {
      var top = {}; valid.forEach(function (r) { if (r.kategori_1) top[r.kategori_1] = (top[r.kategori_1] || 0) + 1; });
      q.push({ name: 'Kategori terbanyak (semua)', items: Object.keys(top).sort(function (a, b) { return top[b] - top[a]; }).slice(0, 10).map(function (k) { return { key: k, n: top[k], target: null }; }) });
    }
    out.quota[S.v] = q;
  });
  rows.forEach(function (r) { var k = r.sumber || 'langsung'; out.sources[k] = (out.sources[k] || 0) + 1; });
  var sc = sheet_(SH.SCR);
  if (sc && sc.getLastRow() > 1) sc.getRange(2, 3, sc.getLastRow() - 1, 1).getValues().forEach(function (r) { var k = String(r[0] || '-'); out.screenout[k] = (out.screenout[k] || 0) + 1; });
  var b = blokData_(); b.v.forEach(function (r) { var k = r[b.c('status')]; out.blok[k] = (out.blok[k] || 0) + 1; });
  var p = sheet_(SH.PANEL); out.panel = p ? Math.max(0, p.getLastRow() - 1) : 0;
  var w = sheet_(SH.WIN); out.winners = w ? Math.max(0, w.getLastRow() - 1) : 0;
  return out;
}
function adminSummary(per) {
  requireAdmin_('baca'); ensureSnapTrigger_(); try { tugasJadwal_(); } catch (e) {}
  var sn = snapRead_(), act = activePeriode_(null);
  if (sn && sn.meta.active === act && (per == null || per === act)) {
    var d = snapGet_('summary'), now = surveyList_().map(function (x) { return x.v + x.status; }).join(',');
    // daftar survei berubah (survei baru/ditutup) sejak snapshot dibuat -> pakai data langsung supaya sidebar tidak ketinggalan
    if (d) {
      if ((d.surveys || []).map(function (x) { return x.v + x.status; }).join(',') !== now) {
        // daftar survei berubah sejak snapshot: susun ulang daftar dari data terbaru (angka survei baru menyusul saat snapshot diperbarui)
        var by = {}; (d.surveys || []).forEach(function (x) { by[x.v] = x; });
        d.surveys = surveyList_().map(function (x) { var o = by[x.v]; if (o) { o.status = x.status; o.open = x.open; o.name = x.name; return o; }
          var sh = sheet_(x.tab), n = sh ? Math.max(0, sh.getLastRow() - 1) : 0;
          return Object.assign({}, x, { total: n, valid: 0, invalid: 0, dup: 0, today: 0, people: 0, peopleValid: 0, medianMin: 0, menunggu: true }); });
        d.stale = true;
      }
      d.snapAt = sn.meta.at; d.fromSnap = true; return d;
    }
  }
  return cached_(function () { var d = adminSummaryRaw_(per); d.snapAt = sn ? sn.meta.at : ''; return d; });
}
function adminSummaryRaw_(per) { requireAdmin_('baca'); if (per == null) per = activePeriode_(null); var d = summaryData_(per); d.periode = per; d.periods = periods_().map(function (p) { return p.label; }); d.activePeriod = activePeriode_(null); return d; }

var LIST_COLS = ['timestamp', 'status', 'Z2', 'Z3', 'S1', 'S2', 'A1', 'kategori_1', 'L1_PT1', 'L1_PT2', 'durasi_detik', 'sumber', 'profil_dari_survei_sebelumnya', 'session_id'];
/** Daftar jawaban satu survei (kolom ringkas). */
function adminResponses(v) {
  requireAdmin_('baca');
  var all = v === 'all', cols = LIST_COLS, labels = {};
  var c = v !== 'v1' && v !== 'v2' && !all ? customById_(v) : null;
  if (c) {
    var qs = (c.schema.questions || []).slice(0, 4);
    cols = ['timestamp', 'status', 'Z2', 'Z3', 'S1', 'S2', 'A1'].concat(qs.map(function (x) { return x.id; })).concat(['durasi_detik', 'sumber', 'profil_dari_survei_sebelumnya', 'session_id']);
    qs.forEach(function (x) { labels[x.id] = x.id + ' ' + String(x.text).slice(0, 28); });
  }
  var rows = readCols_(cols).filter(function (r) { return all || r._v === v; });
  if (all) rows.sort(function (a, b) { return new Date(a.timestamp) - new Date(b.timestamp); });
  rows = rows.slice().reverse();
  var names = {}; surveyList_().forEach(function (x) { names[x.v] = x.name; });
  return { cols: cols, labels: labels, rows: rows.map(function (r) { return cols.map(function (c) { return iso_(r[c] == null ? '' : r[c]); }); }),
    src: rows.map(function (r) { return [r._v, (names[r._v] || r.survei || r._v) + (r.ronde > 1 ? ' · ronde ' + r.ronde : '')]; }) };
}
/** Hapus jawaban. o = { v: id survei | 'all', mode: 'one'|'all'|'date'|'filter', sid, from, to (yyyy-mm-dd), col, val, cek: true = hanya hitung } */
function adminDeleteResponses(o) {
  var who = requireAdmin_(); o = o || {};
  var lock = LockService.getScriptLock(); lock.waitLock(30000);
  try {
    var rows = readAll_().filter(function (r) { return o.v === 'all' || r._v === o.v; });
    var f = new Date(String(o.from || '') + 'T00:00:00+07:00'), t = new Date(String(o.to || '') + 'T23:59:59+07:00');
    if (o.mode === 'one') rows = rows.filter(function (r) { return r.session_id === o.sid && (!o.sv || r._v === o.sv); });
    else if (o.mode === 'date') rows = rows.filter(function (r) { var d = new Date(r.timestamp); return (isNaN(f) || d >= f) && (isNaN(t) || d <= t); });
    else if (o.mode === 'filter') rows = rows.filter(function (r) { return String(iso_(r[o.col] == null ? '' : r[o.col])) === String(o.val); });
    else if (o.mode !== 'all') throw new Error('Pilih cara menghapus');
    if (o.cek) return { n: rows.length };
    var n = arsipHapus_(rows, who);
    CUSTOM_MEMO_ = null;
    try { updateRekap(); } catch (e) {}
    return { n: n };
  } finally { lock.releaseLock(); }
}
/** Hapus baris jawaban (cadangan disalin ke tab tersembunyi "Arsip hapus - <tab>"). Mengembalikan jumlah baris terhapus. */
function arsipHapus_(rows, who) {
    var byTab = {}; rows.forEach(function (r) { (byTab[r._tab] = byTab[r._tab] || []).push(r._row); });
    var stamp = Utilities.formatDate(new Date(), 'Asia/Jakarta', 'yyyyMMdd-HHmm'), n = 0;
    Object.keys(byTab).forEach(function (tab) {
      var s = sheet_(tab); if (!s) return;
      var lc = s.getLastColumn(), nums = byTab[tab].sort(function (a, b) { return b - a; });
      // cadangan: baris yang dihapus disalin ke tab tersembunyi "Arsip hapus - <tab>"
      var an = ('Arsip hapus - ' + tab).slice(0, 95), a = ss_().getSheetByName(an);
      if (!a) { a = ss_().insertSheet(an); a.getRange(1, 1, 1, lc + 2).setValues([['dihapus_pada', 'dihapus_oleh'].concat(s.getRange(1, 1, 1, lc).getValues()[0])]); try { a.hideSheet(); } catch (e) {} }
      var keep = nums.map(function (r) { return [stamp, who].concat(s.getRange(r, 1, 1, lc).getValues()[0]); });
      a.getRange(a.getLastRow() + 1, 1, keep.length, lc + 2).setValues(keep);
      nums.forEach(function (r) { if (s.getLastRow() > 2) s.deleteRow(r); else s.getRange(r, 1, 1, lc).clearContent(); n++; });
    });
    return n;
}
/** Hapus satu responden dari Database Responden: semua jawabannya di semua survei + data penerima hadiahnya. cek=true hanya menghitung. */
function adminPersonDelete(key, cek) {
  var who = requireAdmin_();
  var lock = LockService.getScriptLock(); lock.waitLock(30000);
  try {
    var p = peopleIndex_().people[key]; if (!p) throw new Error('Responden tidak ditemukan (mungkin sudah dihapus)');
    var igs = {}; p.rows.forEach(function (r) { var g = String(r.ig_normal || '').toLowerCase(); if (g) igs[g] = 1; });
    var pen = sheet_('Data Penerima'), penRows = [];
    if (pen && pen.getLastRow() > 1) { var pv = pen.getRange(2, 1, pen.getLastRow() - 1, 1).getValues(); pv.forEach(function (x, i) { if (igs[String(x[0]).replace(/^@/, '').toLowerCase()]) penRows.push(i + 2); }); }
    if (cek) return { ig: p.ig, wa: p.wa, jawaban: p.rows.length, survei: p.rows.map(function (r) { return r._v; }).filter(function (x, i, a) { return a.indexOf(x) === i; }).length, penerima: penRows.length };
    var n = arsipHapus_(p.rows, who);
    if (penRows.length) arsipHapus_(penRows.map(function (r) { return { _tab: 'Data Penerima', _row: r }; }), who);
    Object.keys(igs).forEach(function (g) { try { cacheDel_('igrec:' + g); } catch (e) {} });
    MEMO_ = null; CUSTOM_MEMO_ = null;
    try { updateRekap(); } catch (e) {}
    try { snapJadwalLanjut_(); } catch (e) {}   // ringkasan & laporan diperbarui di latar belakang
    return { ok: true, n: n, penerima: penRows.length };
  } finally { lock.releaseLock(); }
}
function dictMap_() { var m = {}; DICTIONARY.forEach(function (d) { m[d[0]] = d; }); return m; }
/** Semua jawaban satu responden, lengkap dengan teks pertanyaan. */
function adminResponseDetail(v, sid) {
  requireAdmin_('baca');
  var r = readAll_().filter(function (x) { return x._v === v && x.session_id === sid; })[0];
  if (!r) return null;
  var dm = dictMap_(), skip = { _tab: 1, _v: 1, _row: 1 }, out = [];
  var cu = v !== 'v1' && v !== 'v2' ? customById_(v) : null;
  if (cu) (cu.schema.questions || []).forEach(function (x) { dm[x.id] = [x.id, '', 'Pertanyaan survei', x.text]; });
  Object.keys(r).forEach(function (k) {
    if (skip[k] || r[k] === '' || r[k] == null) return;
    var base = k.replace(/^L\d_/, '').replace(/(_lainnya|: .*)$/, ''), d = dm[base];
    out.push({ key: k, q: d ? d[3] : '', topic: d ? d[2] : (META.indexOf(k) >= 0 ? 'Data sistem' : ''), val: String(iso_(r[k])) });
  });
  return { sid: sid, status: r.status, items: out };
}
/** Mengubah status satu jawaban (mis. menandai asal-asalan secara manual). */
function adminSetStatus(v, sid, status, violation) {
  var who = requireAdmin_();
  var s = sheet_(respTab_(v)), h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
  var ids = s.getRange(2, h.indexOf('session_id') + 1, s.getLastRow() - 1, 1).getValues();
  for (var i = 0; i < ids.length; i++) if (ids[i][0] === sid) {
    var row = s.getRange(i + 2, 1, 1, h.length).getValues()[0], prev = row[h.indexOf('status')];
    s.getRange(i + 2, h.indexOf('status') + 1).setValue(status);
    var cats = [row[h.indexOf('kategori_1')]].filter(String);
    if (prev === 'Valid' && status !== 'Valid') bumpDone_(cats, -1);
    if (prev !== 'Valid' && status === 'Valid') bumpDone_(cats, 1);
    if (violation) addViolation_(row[h.indexOf('ig_normal')], row[h.indexOf('wa_normal')], 'Ditandai manual oleh ' + who, sid);
    return { ok: true };
  }
  throw new Error('Jawaban tidak ditemukan');
}

/** Panel: daftar kolom & pencarian. */
/** Kolom Panel untuk filter: label, tipe (sa = pilih satu, ma = pilihan ganda, num = angka, text) dan pilihan jawaban (+ jumlah responden). */
var PANEL_SKIP = ['panel_id', 'nomor_hp', 'tgl_bergabung', 'update_terakhir', 'profil_diperbarui'];
var PANEL_NUM = ['jumlah_survei', 'pengeluaran_per_kapita'];
/** Isi tab Panel {cols, rows} (nilai sudah jadi teks). live=true baca Sheet langsung; selain itu pakai snapshot bila ada. */
function panelDataLive_() {
  var p = sheet_(SH.PANEL), h = p && p.getLastColumn() ? p.getRange(1, 1, 1, p.getLastColumn()).getValues()[0] : [];
  var data = p && p.getLastRow() > 1 ? p.getRange(2, 1, p.getLastRow() - 1, h.length).getValues() : [];
  return { cols: h, rows: data.map(function (r) { return r.map(function (x) { x = iso_(x); return x == null ? '' : x; }); }) };
}
function panelData_(live) {
  if (live) return panelDataLive_();
  return memo_('panelData', function () { var sn = snapRead_(), d = sn ? snapGet_('panel') : null; return d || panelDataLive_(); });
}
function panelColumns_(pd) {
  pd = pd || panelData_(); var h = pd.cols, data = pd.rows;
  var meta = reportMeta_('v1');
  return PANEL_COLS.filter(function (c) { return PANEL_SKIP.indexOf(c[0]) < 0; }).map(function (c) {
    var col = c[0], src = String(c[1] || ''), id = src.replace(/^L\d_/, ''), m = meta[id] || {}, ci = h.indexOf(col);
    var type = col === 'instagram' ? 'text' : PANEL_NUM.indexOf(col) >= 0 ? 'num' : (QTYPES[id] === 'ma' || col === 'riwayat_survei') ? 'ma' : 'sa';
    var cnt = {}, seen = [];
    if (ci >= 0 && type !== 'text' && type !== 'num') data.forEach(function (r) {
      var v = String(r[ci] == null ? '' : r[ci]).trim(); if (!v) return;
      (type === 'ma' ? v.split(' | ') : [v]).forEach(function (x) { x = x.trim(); if (!x) return; if (!cnt[x]) { cnt[x] = 0; seen.push(x); } cnt[x]++; });
    });
    var opts = (m.opts || []).slice();
    seen.sort(function (a, b) { return cnt[b] - cnt[a]; }).forEach(function (x) { if (opts.indexOf(x) < 0 && opts.length < 400) opts.push(x); });
    var lab = CT_LABELS[id] || col.replace(/_/g, ' ');
    return { col: col, src: src, label: lab.charAt(0).toUpperCase() + lab.slice(1), type: type, opts: type === 'text' || type === 'num' ? [] : opts.map(function (o) { return [o, cnt[o] || 0]; }) };
  });
}
function adminPanelColumns() { requireAdmin_('baca'); var sn = snapRead_(), c = sn ? snapGet_('pcols') : null; return c || panelColumns_(); }
function adminPanelSearch(crit) { requireAdmin_('baca'); var m = panelMatch_(crit); return { cols: m.cols, rows: m.rows }; }
/** Halaman Panel: semua yang dibutuhkan dalam SATU panggilan (dari snapshot, terkompresi). Penyaringan dilakukan di browser. */
function adminPanelData() {
  requireAdmin_('baca');
  var sn = snapRead_(), pk = sn ? snapPacked_('panel') : null, pc = sn ? snapGet_('pcols') : null, wa = sn ? snapPacked_('wa:all') : null;
  if (!pk || !pc) {
    var pd = panelDataLive_(); pk = snapPack_(pd); pc = panelColumns_(pd);
    if (sn) snapAppend_({ panel: pk, pcols: snapPack_(pc) });   // simpan ke snapshot -> pembukaan berikutnya langsung cepat
  }
  return { packed: pk, pcols: pc, wa: wa, saved: panelSavedRaw_(), snapAt: sn ? sn.meta.at : '' };
}
/** Kunci nomor WA untuk mencocokkan panel dengan jawaban survei (tanpa 0 / 62 di depan). */
function waKey_(x) { return CT_LIB.waKey(x); }
function panelMatch_(crit, live) {
  var pd = panelData_(live), idx = CT_LIB.panelMatch(pd.cols, pd.rows, crit);
  return { cols: pd.cols, rows: idx.map(function (i) { return pd.rows[i]; }) };
}
// ====== PANEL TERSIMPAN ======
function panelSavedRaw_() { try { return JSON.parse(String(set_('PANEL_TERSIMPAN') || '[]')) || []; } catch (e) { return []; } }
function panelSavedSave_(l) { saveSettings_({ PANEL_TERSIMPAN: JSON.stringify(l) }); SET_MEMO_ = null; }
function adminPanelSaved() {
  requireAdmin_('baca');
  return cached_(function () { return panelSavedRaw_().map(function (x) { var n = 0; try { n = panelMatch_(x.crit).rows.length; } catch (e) {} return { id: x.id, name: x.name, crit: x.crit, n: n, oleh: x.oleh, diubah: x.diubah }; }); });
}
function adminPanelSave(name, crit, id) {
  var who = requireAdmin_('survei'); name = String(name || '').trim(); if (!name) throw new Error('Beri nama panel dulu.');
  var l = panelSavedRaw_(), cur = id ? l.filter(function (x) { return x.id === id; })[0] : null;
  if (l.some(function (x) { return x.name.toLowerCase() === name.toLowerCase() && (!cur || x.id !== cur.id); })) throw new Error('Nama panel "' + name + '" sudah dipakai.');
  if (!cur) { cur = { id: 'pn' + Date.now().toString(36) }; l.push(cur); }
  cur.name = name; cur.crit = crit || []; cur.oleh = who; cur.diubah = fmt_(new Date());
  panelSavedSave_(l); return { id: cur.id, list: adminPanelSaved() };
}
function adminPanelDelete(id) { requireAdmin_('survei'); panelSavedSave_(panelSavedRaw_().filter(function (x) { return x.id !== id; })); return adminPanelSaved(); }
function panelSet_(crit) {
  var m = panelMatch_(crit), i = m.cols.indexOf('nomor_hp'), set = {}, n = 0;
  m.rows.forEach(function (r) { var k = waKey_(r[i]); if (k && !set[k]) { set[k] = 1; n++; } });
  return { set: set, n: n };
}
function panelById_(id) { var p = panelSavedRaw_().filter(function (x) { return x.id === id; })[0]; if (!p) throw new Error('Panel tidak ditemukan (mungkin sudah dihapus).'); return p; }
/** Insight panel: sebaran jawaban anggota panel dibanding semua responden survei, dikelompokkan per kelompok pertanyaan. */
function adminPanelInsight(crit, v) { return cached_(function () { return adminPanelInsightRaw_(crit, v); }); }
/** Kriteria panel -> id pertanyaan yang tidak dihitung sebagai pembeda (termasuk turunannya). */
function panelCritSrc_(crit) { var src = {}; PANEL_COLS.forEach(function (c) { if (c[1]) src[c[0]] = c[1]; }); return CT_LIB.critSrc(crit, src); }
function adminPanelInsightRaw_(crit, v) {
  requireAdmin_('baca');
  var snapAll = snapGet_('ct:all'), cd = snapAll ? { qs: snapAll.qs, data: snapAll.data, meta: snapAll.meta, _wa: snapGet_('wa:all') } : ctDataAll_('Valid', null, null, true);
  var ps = panelSet_(crit), seg = cd._wa.map(function (k) { return !!ps.set[k]; });
  var d = CT_LIB.panelInsight(cd, seg, panelCritSrc_(crit)); d.nPanel = ps.n; d.survei = 'Semua survei (gabungan)'; return d;
}
/** Versi cepat: hanya nomor baris anggota panel di snapshot; perhitungan insight dilakukan di browser. */
function adminPanelRows(crit) {
  requireAdmin_('baca');
  var sn = snapRead_(), wa = sn ? snapGet_('wa:all') : null; if (!wa) return { fallback: true };
  var ps = panelSet_(crit), rows = []; wa.forEach(function (k, i) { if (ps.set[k]) rows.push(i); });
  return { rows: rows, nPanel: ps.n, crit: panelCritSrc_(crit), snapAt: sn.meta.at };
}

/** Daftar Blokir. */
function adminBlokList() {
  requireAdmin_(); refreshBlok(true);
  var b = blokData_();
  return { cols: b.h, rows: b.v.map(function (r) { return r.map(iso_); }) };
}
function adminBlokOpen(rowNo) {
  var who = requireAdmin_(), b = blokData_(), c = b.c, r = b.v[rowNo - 2];
  if (!r) throw new Error('Baris tidak ditemukan');
  var cell = function (n) { return b.s.getRange(rowNo, c(n) + 1); };
  if (r[c('status')] === 'Diblokir') {
    var n = (Number(r[c('jumlah_dibuka')]) || 0) + 1;
    cell('status').setValue('Dibuka'); cell('jumlah_dibuka').setValue(n); cell('tanggal_dibuka_terakhir').setValue(new Date());
    cell('keterangan').setValue(keterangan_('Dibuka', '', n) + ' (dibuka oleh ' + who + ')');
    return { ok: true, msg: 'Akses dibuka.' };
  }
  if (r[c('status')] === 'Suspend' && new Date(r[c('suspend_sampai')]) > new Date()) return { ok: false, msg: 'Masih masa suspend sampai ' + fmt_(r[c('suspend_sampai')]) + '. Tidak bisa dibuka manual.' };
  return { ok: false, msg: 'Akun ini tidak sedang diblokir.' };
}
function adminBlokAdd(ig, wa, reason) { var who = requireAdmin_(); addViolation_(ig, wa, (reason || 'Ditambahkan manual') + ' (oleh ' + who + ')', 'manual-' + Date.now()); return { ok: true }; }

/** Undian. */
/** Periode giveaway aktif saat jawaban masuk: survei MIL Gift Club = periode di Pengaturan; survei brand klien = tanpa periode. */
function activePeriode_(cs) {
  if (cs && cs.schema && cs.schema.brand && cs.schema.brand.mode === 'client') return '';
  return activeLabel_();
}
// ---- Periode giveaway: diatur di menu Periode Giveaway (rentang tanggal). Jawaban masuk periode sesuai TANGGAL masuknya. ----
function periods_() { return memo_('periods', periodsRaw_); }
/** Periode berikutnya: mulai sehari setelah p selesai, 3 bulan sampai akhir bulan; nomor naik dalam tahun yang sama (tahun = tahun tanggal selesai). */
function nextPeriod_(p) {
  var m = new Date(p.selesai + 'T12:00:00Z'); m = new Date(m.getTime() + 864e5);
  var mulai = m.toISOString().slice(0, 10), e = new Date(Date.UTC(m.getUTCFullYear(), m.getUTCMonth() + 3, 0, 12)), selesai = e.toISOString().slice(0, 10);
  var tahun = e.getUTCFullYear();
  return { ke: tahun === Number(p.tahun) ? Number(p.ke) + 1 : 1, tahun: tahun, mulai: mulai, selesai: selesai, umumkan: kerjaPlus_(selesai, 10), hadiah: hadiahBersih_(p.hadiah), otomatis: true };   // hadiah ikut periode sebelumnya, bisa diubah
}
/** Lengkapi daftar periode sampai periode yang sedang berjalan + satu periode berikutnya (mode otomatis). */
function periodsFill_(l) {
  if (!bool_(set_('PERIODE_OTOMATIS')) || !l.length) return l;
  var today = Utilities.formatDate(new Date(), 'Asia/Jakarta', 'yyyy-MM-dd'), last = l.slice().sort(function (a, b) { return a.selesai < b.selesai ? -1 : 1; }).pop(), n = 0;
  while (n++ < 60 && last.mulai <= today) { var nx = nextPeriod_(last); l.push(nx); last = nx; }   // sampai ada satu periode yang belum mulai
  return l;
}
/** Dipanggil trigger: simpan periode otomatis yang baru & periode aktif, supaya Sheet/menu Periode ikut terisi. */
function periodeAutoSave_() {
  if (!bool_(set_('PERIODE_OTOMATIS'))) return '';
  var l = []; try { l = JSON.parse(String(set_('PERIODE_LIST') || '[]')); } catch (e) { return ''; }
  if (!l.length) return '';
  var before = l.length; l = periodsFill_(l.map(function (p) { return { ke: Number(p.ke), tahun: Number(p.tahun), mulai: String(p.mulai), selesai: String(p.selesai), umumkan: String(p.umumkan || '') || kerjaPlus_(String(p.selesai), 10), hadiah: hadiahBersih_(p.hadiah) }; }));
  l = l.map(function (p) { return { ke: p.ke, tahun: p.tahun, mulai: p.mulai, selesai: p.selesai, umumkan: p.umumkan, hadiah: hadiahBersih_(p.hadiah) }; });
  SET_MEMO_ = null; MEMO_ && delete MEMO_.periods;
  var o = {}, now = new Date(), cur = l.filter(function (p) { var g = periodRange_(p); return now >= g.f && now <= g.t; })[0];
  if (l.length !== before) o.PERIODE_LIST = JSON.stringify(l.sort(function (a, b) { return a.mulai < b.mulai ? -1 : 1; }));
  if (cur && (Number(set_('PERIODE_KE')) !== cur.ke || Number(set_('PERIODE_TAHUN')) !== cur.tahun)) { o.PERIODE_KE = cur.ke; o.PERIODE_TAHUN = cur.tahun; }
  if (Object.keys(o).length) { saveSettings_(o); SET_MEMO_ = null; return 'periode diperbarui'; }
  return '';
}
function periodsRaw_() {
  var l = []; try { l = JSON.parse(String(set_('PERIODE_LIST') || '[]')); } catch (e) {}
  l = periodsFill_((l || []).filter(function (p) { return p && p.ke; }));
  return (l || []).filter(function (p) { return p && p.ke; }).map(function (p) { return { ke: Number(p.ke), tahun: Number(p.tahun), mulai: String(p.mulai || ''), selesai: String(p.selesai || ''), umumkan: String(p.umumkan || ''), hadiah: hadiahBersih_(p.hadiah), label: periodeText_(p.ke, p.tahun) }; })
    .sort(function (a, b) { return (b.tahun - a.tahun) || (b.ke - a.ke); });
}
/** Hadiah per periode: maksimal 3, tiap hadiah {nama, pemenang}. */
function hadiahBersih_(l) {
  return (Array.isArray(l) ? l : []).map(function (h) { return { nama: safeLen_(String(h && h.nama || '').trim(), 80), pemenang: Math.max(1, Math.min(100, Math.round(Number(h && h.pemenang) || 1))) }; })
    .filter(function (h) { return h.nama; }).slice(0, 3);
}
function hadiahTeks_(h) { return h.nama + (h.pemenang > 1 ? ' untuk ' + h.pemenang + ' pemenang' : ''); }
/** Hadiah yang tampil di halaman survei: dari periode aktif bila diisi, selain itu dari CONFIG. */
function hadiahAktif_() {
  var ap = activePeriodObj_(), h = ap && ap.hadiah && ap.hadiah.length ? ap.hadiah : null;
  if (!h) return { utama: CONFIG.HADIAH_UTAMA || '', lain: CONFIG.HADIAH || [], list: null };
  return { utama: hadiahTeks_(h[0]), lain: h.slice(1).map(hadiahTeks_), list: h };
}
function periodRange_(p) { return { f: new Date(p.mulai + 'T00:00:00+07:00'), t: new Date(p.selesai + 'T23:59:59+07:00') }; }
function periodeOf_(r) {
  var isClient = memo_('client:' + r._v, function () { var c = r._v !== 'v1' && r._v !== 'v2' ? customById_(r._v) : null; return !!(c && c.schema && c.schema.brand && c.schema.brand.mode === 'client'); });
  if (isClient) return '';   // survei brand klien tidak ikut periode
  var d = new Date(r.timestamp), ps = periods_();
  for (var i = 0; i < ps.length; i++) { var g = periodRange_(ps[i]); if (d >= g.f && d <= g.t) return ps[i].label; }
  return r.periode_giveaway ? String(r.periode_giveaway) : '';
}
/** Rentang waktu Laporan / Cross Tab / API: { periode: 'Periode 1 2026' } atau { dari: 'yyyy-mm-dd', sampai: 'yyyy-mm-dd' } (WIB). Kosong = semua waktu. */
function timeRange_(rg) {
  rg = rg || {};
  if (rg.periode) { var p = periods_().filter(function (x) { return x.label === rg.periode; })[0]; if (!p) throw new Error(rg.periode + ' tidak ditemukan di menu Periode Giveaway.'); var g = periodRange_(p); return { f: g.f, t: g.t, label: p.label + ' (' + tglID_(p.mulai) + ' – ' + tglID_(p.selesai) + ')' }; }
  var D = /^\d{4}-\d{2}-\d{2}$/, f = D.test(rg.dari || '') ? new Date(rg.dari + 'T00:00:00+07:00') : null, t = D.test(rg.sampai || '') ? new Date(rg.sampai + 'T23:59:59+07:00') : null;
  if (f && t && t < f) throw new Error('Tanggal "sampai" tidak boleh sebelum tanggal "dari".');
  if (!f && !t) return null;
  return { f: f, t: t, label: (f ? tglID_(rg.dari) : 'awal') + ' – ' + (t ? tglID_(rg.sampai) : 'sekarang') };
}
function tglID_(ymd) { var B = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'], a = String(ymd).split('-'); return Number(a[2]) + ' ' + B[Number(a[1]) - 1] + ' ' + a[0]; }
function inRange_(rows, rg) {
  var g = timeRange_(rg); if (!g) return rows;
  return rows.filter(function (r) { var d = new Date(r.timestamp); return (!g.f || d >= g.f) && (!g.t || d <= g.t); });
}
function rowsInPeriod_(rows, per) { return per ? rows.filter(function (r) { return periodeOf_(r) === per; }) : rows; }
/** Menu Periode Giveaway */
function adminPeriods() { return cached_(function () { return adminPeriodsRaw_(); }); }
function adminPeriodsRaw_() {
  requireAdmin_('baca');
  var cnt = {}; readCols_().forEach(function (r) { if (r.status === 'Valid') { var p = periodeOf_(r); cnt[p] = (cnt[p] || 0) + 1; } });
  var act = activePeriode_(null);
  return { active: act, auto: bool_(set_('PERIODE_OTOMATIS')), list: periods_().map(function (p) { p.valid = cnt[p.label] || 0; p.aktif = p.label === act; return p; }) };
}
/** Tanggal tutup otomatis survei yang sama dengan akhir periode lama ikut digeser ke akhir periode baru (survei brand klien tidak ikut). */
function syncTutup_(oldEnd, newEnd) {
  var D = /^\d{4}-\d{2}-\d{2}$/; if (!D.test(oldEnd || '') || !D.test(newEnd || '') || oldEnd === newEnd) return [];
  var day = function (v) { var d = closeAt_(v); return d ? Utilities.formatDate(d, 'Asia/Jakarta', 'yyyy-MM-dd') : ''; }, nv = newEnd + 'T23:59', hasil = [], o = {};
  ['V1', 'V2'].forEach(function (k) { if (day(set_('TUTUP_' + k)) === oldEnd) { o['TUTUP_' + k] = nv; hasil.push(k); } });
  if (Object.keys(o).length) saveSettings_(o);
  CUSTOM_MEMO_ = null;
  customSurveys_().forEach(function (c) {
    var sc = c.schema || {}; if (c.status === 'Diarsipkan' || (sc.brand && sc.brand.mode === 'client') || day(sc.tutup) !== oldEnd) return;
    sc.tutup = nv; writeCustom_(c.row, { id: c.id, name: c.name, status: c.status, target: c.target, tab: c.tab, by: c.by, created: c.created, editedBy: 'otomatis (periode)', edited: new Date(), schema: sc }); hasil.push(c.name);
  });
  CUSTOM_MEMO_ = null; try { cacheDel_('custom:list'); } catch (e) {}
  return hasil;
}
function adminPeriodSave(list, activeLabel) {
  requireAdmin_(); var lama = activePeriodObj_();
  var D = /^\d{4}-\d{2}-\d{2}$/, seen = {};
  var clean = (list || []).map(function (p) {
    var x = { ke: Number(p.ke), tahun: Number(p.tahun), mulai: String(p.mulai || ''), selesai: String(p.selesai || ''), umumkan: String(p.umumkan || ''), hadiah: hadiahBersih_(p.hadiah) }, lb = periodeText_(x.ke, x.tahun);
    if (!x.umumkan && D.test(x.selesai)) x.umumkan = kerjaPlus_(x.selesai, 10);   // kosong -> otomatis 10 hari kerja setelah selesai
    if (x.umumkan && !D.test(x.umumkan)) throw new Error(lb + ': tanggal pengumuman pemenang tidak valid.');
    if (x.umumkan && x.umumkan < x.selesai) throw new Error(lb + ': tanggal pengumuman pemenang sebaiknya setelah periode selesai.');
    if (!(x.ke >= 1) || !(x.tahun >= 2000) || !D.test(x.mulai) || !D.test(x.selesai)) throw new Error('Lengkapi periode ke-, tahun, dan tanggal (' + lb + ').');
    if (x.selesai < x.mulai) throw new Error(lb + ': tanggal selesai sebelum tanggal mulai.');
    if (seen[lb]) throw new Error(lb + ' tercantum dua kali.'); seen[lb] = 1;
    return x;
  });
  clean.sort(function (a, b) { return a.mulai < b.mulai ? -1 : 1; });
  for (var i = 1; i < clean.length; i++) if (clean[i].mulai <= clean[i - 1].selesai) throw new Error('Tanggal ' + periodeText_(clean[i - 1].ke, clean[i - 1].tahun) + ' dan ' + periodeText_(clean[i].ke, clean[i].tahun) + ' bertumpuk.');
  var o = { PERIODE_LIST: JSON.stringify(clean) };
  var a = clean.filter(function (p) { return periodeText_(p.ke, p.tahun) === activeLabel; })[0];
  if (a) { o.PERIODE_KE = a.ke; o.PERIODE_TAHUN = a.tahun; }
  adminSaveSettings(o); SET_MEMO_ = null;
  // periode aktif berganti / diperpanjang -> tanggal tutup survei yang ikut periode lama ikut digeser
  if (a && lama && lama.selesai && a.selesai !== lama.selesai) syncTutup_(lama.selesai, a.selesai);
  return adminPeriods();
}
function winSheet_() {
  var w = sheet_(SH.WIN); if (!w) return null;
  var h = w.getRange(1, 1, 1, Math.max(1, w.getLastColumn())).getValues()[0];
  if (h.indexOf('periode') < 0) w.getRange(1, h.length + 1).setValue('periode').setFontWeight('bold');
  return w;
}
/** Peserta eligible + rincian penyaringan. v = survei | 'all', per = periode ('' = semua periode) */
function eligibleInfo_(v, per) {
  var won = {}, w = winSheet_();
  if (w && w.getLastRow() > 1) w.getRange(2, 1, w.getLastRow() - 1, WIN_COLS.length).getValues().forEach(function (r) {
    if (String(r[7]).indexOf('Gugur') !== 0) won[String(r[4]).replace(/^'/, '') + '|' + String(r[9] || '')] = 1;   // 1 nomor WA = 1 kali menang per periode
  });
  var tags = bool_(set_('SYARAT_KOMENTAR_WAJIB')) ? igTags_() : null, minTag = num_('IG_MIN_TAG') || 3;
  // sistem kupon belum aktif (Fase 1): 1 orang = 1 kesempatan, peluang sama; aktif: 1 survei valid = nilai kupon survei itu
  var KA = kuponAktif_(), kv = function (v) { return KA ? kuponOf_(v) : 1; };
  var st = { jawaban: 0, valid: 0, orang: 0, diblokir: 0, sudahMenang: 0, kurangKomentar: 0, eligible: 0, kupon: 0 }, seen = {}, out = []; var allP = {}, valP = {};
  readCols_().forEach(function (r) {
    if (v !== 'all' && r._v !== v) return;
    if (per && periodeOf_(r) !== per) return;
    st.jawaban++; allP[String(r.wa_normal || r.ig_normal)] = 1; if (r.status === 'Valid') valP[String(r.wa_normal || r.ig_normal)] = 1;
    if (r.status !== 'Valid') return; st.valid++;
    var k = String(r.wa_normal); if (!k) return;
    if (seen[k]) { if (seen[k] !== 'x' && !seen[k]._sv[r._v]) { seen[k]._sv[r._v] = 1; if (KA) seen[k].kupon += kuponOf_(r._v); } return; }   // 1 survei valid = 1 kupon (per periode, walau survei direfresh)
    seen[k] = 'x'; st.orang++;
    if (accessStatus_(String(r.ig_normal), k).state !== 'ok') { st.diblokir++; return; }
    if (won[k + '|' + (per || periodeOf_(r))]) { st.sudahMenang++; return; }
    if (tags && (tags[String(r.ig_normal).toLowerCase()] || 0) < minTag) { st.kurangKomentar++; return; }   // wajib komentar + tag teman
    var o = {}; for (var f in r) o[f] = r[f]; o.kupon = kv(r._v); o._sv = {}; o._sv[r._v] = 1; seen[k] = o;
    st.eligible++; out.push(o);
  });
  out.forEach(function (o) { st.kupon += o.kupon; });
  st.orangTotal = Object.keys(allP).length; st.orangValid = Object.keys(valP).length;
  return { rows: out, stats: st, wajibKomentar: !!tags };
}
function eligible_(v, per) { return eligibleInfo_(v, per).rows; }
function periodeList_() {
  var o = {}, cur = activePeriode_(null); if (cur) o[cur] = 1;
  periods_().forEach(function (p) { o[p.label] = 1; });
  return Object.keys(o).sort(function (a, b) { var x = a.match(/(\d+)\s+(\d{4})/) || [0, 0, 0], y = b.match(/(\d+)\s+(\d{4})/) || [0, 0, 0]; return (y[2] - x[2]) || (y[1] - x[1]); });
}
function adminEligible(v, per) { return cached_(function () { return adminEligibleRaw_(v, per); }); }
function adminEligibleRaw_(v, per) {
  requireAdmin_();
  if (per == null) per = activePeriode_(null);
  var e = eligibleInfo_(v, per);
  return { count: e.rows.length, kuponAktif: kuponAktif_(), stats: e.stats, wajibKomentar: e.wajibKomentar, periode: per, periods: periodeList_(), current: activePeriode_(null),
    rows: e.rows.slice(0, 500).map(function (r) { return [varianLabel_(r._v), r.Z2, r.Z3, iso_(r.timestamp), r.kupon]; }) };
}
function adminDraw(v, prize, count, per) { return cached_(function () { return adminDrawRaw_(v, prize, count, per); }); }
function adminDrawRaw_(v, prize, count, per) {
  if (simInfo_()) throw new Error('Masih ada data simulasi. Hapus data simulasi dulu (Survei & Pengaturan → Data simulasi) sebelum mengundi pemenang sungguhan.');
  var who = requireAdmin_(), lock = LockService.getScriptLock(); lock.waitLock(20000);
  try {
    if (per == null) per = activePeriode_(null);
    var pool = eligible_(v, per), picked = [];
    count = Math.max(1, Math.min(Number(count) || 1, pool.length));
    var nPool = pool.length, nKupon = pool.reduce(function (a, r) { return a + r.kupon; }, 0);
    // undian berbobot: peluang sebanding jumlah kupon (1 survei valid = 1 kupon); 1 orang maksimal 1 kali menang
    for (var i = 0; i < count; i++) {
      var tot = pool.reduce(function (a, r) { return a + r.kupon; }, 0), x = Math.random() * tot, j = 0;
      while (j < pool.length - 1 && (x -= pool[j].kupon) >= 0) j++;
      picked.push(pool.splice(j, 1)[0]);
    }
    var w = sheet_(SH.WIN), now = new Date();
    picked.forEach(function (r) { w.appendRow([now, varianLabel_(r._v), prize, r.Z2, "'" + r.wa_normal, r.session_id, who, 'Menang', 'Dari ' + nPool + ' peserta eligible (' + nKupon + ' kupon); pemenang punya ' + r.kupon + ' kupon', per || periodeOf_(r)]); });
    return picked.map(function (r) { return { survei: varianLabel_(r._v), ig: r.Z2, wa: r.wa_normal, sid: r.session_id, kupon: r.kupon }; });
  } finally { lock.releaseLock(); }
}
function adminWinners() {
  requireAdmin_(); var w = sheet_(SH.WIN);
  return { cols: WIN_COLS, rows: w && w.getLastRow() > 1 ? w.getRange(2, 1, w.getLastRow() - 1, WIN_COLS.length).getValues().map(function (r) { return r.map(iso_); }) : [] };
}
function adminWinnerVoid(rowNo, reason) {
  var who = requireAdmin_(), w = sheet_(SH.WIN);
  w.getRange(rowNo, 8).setValue('Gugur'); w.getRange(rowNo, 9).setValue((reason || '') + ' (oleh ' + who + ')');
  return { ok: true };
}

/** Survei & pengaturan. */
function adminSettings() {
  requireAdmin_(); SET_MEMO_ = null;
  var s = settings_();
  return { surveys: surveyList_(), list: SET_DEFAULTS.map(function (d) { return { key: d[0], val: String(s[d[0]] == null ? '' : s[d[0]]), note: d[2] }; }), execUrl: ScriptApp.getService().getUrl() };
}
function adminSaveSettings(obj) { requireAdmin_(); saveSettings_(obj); return adminSettings(); }
/** Menulis pengaturan tanpa cek peran (dipanggil fungsi yang sudah dicek aksesnya). */
function saveSettings_(obj) {
  var s = sheet_(SH.SET);
  var keys = s.getRange(2, 1, s.getLastRow() - 1, 1).getValues().map(function (r) { return r[0]; });
  Object.keys(obj || {}).forEach(function (k) {
    if (k === 'ADMIN_DOMAIN' && !String(obj[k]).trim()) return; // jangan sampai semua admin terkunci
    var i = keys.indexOf(k), v = obj[k];
    if (i < 0) { s.appendRow([k, '', '']); keys.push(k); i = keys.length - 1; }
    var cell = s.getRange(i + 2, 2);
    if (/^TUTUP_/.test(k)) cell.setNumberFormat('@').setValue(String(v || '')); else cell.setValue(v);
  });
  SET_MEMO_ = null; cacheDel_('set:all');
}
function adminRegenKey() { requireAdmin_(); var k = Utilities.getUuid().replace(/-/g, ''); adminSaveSettings({ API_KEY: k }); return k; }
function adminRunTask(name) {
  requireAdmin_();
  if (name === 'speeder') markSpeeders(true);
  if (name === 'blok') refreshBlok(true);
  if (name === 'rekap') updateRekap();
  return { ok: true };
}

// ====== CROSS TAB (Dashboard & API ATLAS) ======
__CROSSTAB_LIB__
var CT_LABELS = __LABELS__;   // label pendek per pertanyaan (questions.py)
var CT_BANNERS = ['S1', 'generasi', 'S2', 'ses', 'kelas_ekonomi', 'wilayah', 'A4', 'A5', 'A18', 'segmen_hp', 'A6', 'S5', 'D0'];
var CT_SKIP = ['O1', 'Z1', 'QC1', 'PR', 'S0B', 'PV', 'A1', 'provinsi', 'tipe_wilayah', 'jabodetabek', 'kategori_ditugaskan', 'kategori_2', 'pengeluaran_per_kapita', 'profil_diperbarui', 'S0'];
function wilayah_(r) {
  var JAWA = ['DKI Jakarta', 'Jawa Barat', 'Banten', 'Jawa Tengah', 'DI Yogyakarta', 'Jawa Timur'], SUM = ['Aceh', 'Sumatera Utara', 'Sumatera Barat', 'Riau', 'Kepulauan Riau', 'Jambi', 'Sumatera Selatan', 'Kepulauan Bangka Belitung', 'Bengkulu', 'Lampung'];
  if (!r.provinsi) return '';
  return r.jabodetabek === 'Ya' ? 'Jabodetabek' : JAWA.indexOf(r.provinsi) >= 0 ? 'Jawa lainnya' : SUM.indexOf(r.provinsi) >= 0 ? 'Sumatera' : 'Kalimantan, Sulawesi & Indonesia Timur';
}
/** Kelompok pertanyaan untuk daftar pilihan Cross Tab: [judul kelompok, sub-topik] */
var CT_GROUPS = ['PROFIL RESPONDEN', 'KEBIASAAN BELANJA ONLINE', 'KATEGORI & PRODUK TERAKHIR', 'PERJALANAN BELANJA (FUNNEL)', 'PERTANYAAN SURVEI', 'LAINNYA'];
function ctGroup_(id, topic, custom) {
  var b = id.replace(/^L\d_/, '').split(': ')[0], t = String(topic || '');
  if (/^(S4|S5|SC1)$/.test(b)) return [CT_GROUPS[1], ''];
  if (/^(Screening|Profil|Tentang)/i.test(t) || /^(wilayah|ses|kelas_ekonomi|segmen_hp|generasi)$/.test(b)) return [CT_GROUPS[0], ''];
  if (/^Lanskap|^Tren/i.test(t)) return [CT_GROUPS[1], t.replace(/^Tren & Perilaku Baru$/, 'Tren & perilaku baru').replace(/^Lanskap Platform$/, 'Platform belanja')];
  if (/^(Penetrasi|Funneling - Produk|Belanja terakhir)/i.test(t) || b === 'kategori_1') return [CT_GROUPS[2], ''];
  if (/^Funneling - /i.test(t)) return [CT_GROUPS[3], t.replace(/^Funneling - /i, '')];
  if (custom) return /^§/.test(t) ? [t.slice(1).toUpperCase(), ''] : [CT_GROUPS[4], ''];
  return [CT_GROUPS[5], t];
}
/** Data ringkas untuk cross tab: hanya pertanyaan pilihan (tanpa teks bebas & data pribadi). Daftar pertanyaan tetap muncul walau belum ada jawaban. */
var CT_EMPTY = [];   // jawaban kosong (dipakai bersama, jangan diubah)
function ctData_(v, status, rg, panelId, withWa) {
  var c = v !== 'v1' && v !== 'v2' ? customById_(v) : null;
  var rows = inRange_(readAll_().filter(function (r) { return r._v === v && (status === 'all' || r.status === 'Valid'); }), rg);
  var pnl = panelId ? panelById_(panelId) : null;
  if (pnl) { var pset = panelSet_(pnl.crit).set; rows = rows.filter(function (r) { return !!pset[waKey_(r.wa_normal)]; }); }
  rows.forEach(function (r) { r.wilayah = wilayah_(r); if (!r.generasi) r.generasi = generasi_(r.S0); if (!r.segmen_hp) r.segmen_hp = segmenHp_(r); });
  var s = sheet_(respTab_(v)), header = s && s.getLastColumn() ? s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0] : [];
  var meta = reportMeta_(v), base = function (col) { return col.replace(/^L\d_/, ''); };
  meta.wilayah = { text: 'Wilayah (otomatis dari kota)', topic: 'Profil', opts: ['Jabodetabek', 'Jawa lainnya', 'Sumatera', 'Kalimantan, Sulawesi & Indonesia Timur'] };
  meta.kategori_1 = meta.kategori_1 || { text: 'Kategori yang dibahas', topic: 'Belanja terakhir' };
  var ok = function (col) { return col && (META.indexOf(col) < 0 || col === 'kategori_1') && !/_lainnya$/.test(col) && CT_SKIP.indexOf(base(col).split(': ')[0]) < 0 && ['Z2', 'Z3'].indexOf(col) < 0; };
  var cols = header.filter(ok);
  // pertanyaan yang belum punya kolom (belum ada jawaban) tetap dimasukkan dari kuesioner
  var prof = !c || c.schema.profile !== false;
  var known = c ? (prof ? ['S1', 'S2', 'S3', 'A18', 'A19', 'A4M', 'A4N', 'A4K', 'A4', 'A5', 'A6', 'A7N', 'A7', 'A8', 'A9', 'A10', 'A11', 'A12', 'A13', 'A13H', 'A14', 'A15', 'A16'] : []).concat((c.schema.questions || []).map(function (q) { return q.id; }))
    : DICTIONARY.map(function (d) { return d[0]; });
  if (prof) known = known.concat(['ses', 'kelas_ekonomi', 'segmen_hp', 'generasi']);
  var bases = cols.map(function (x) { return base(x).split(': ')[0]; });
  known.forEach(function (id) { if (ok(id) && bases.indexOf(id) < 0 && meta[id] && meta[id].opts && meta[id].opts.length && !/per baris/i.test(meta[id].text || '')) { cols.push(id); bases.push(id); } });
  if (prof && cols.indexOf('wilayah') < 0) cols.push('wilayah');
  var qs = [], data = rows.map(function () { return []; });
  cols.forEach(function (col) {
    var mx = col.match(/^(.+?): (.+)$/), id = mx ? mx[1] : col, m = meta[base(id)] || {};
    var vals = rows.map(function (r) { var x = r[col]; return x === '' || x == null ? CT_EMPTY : String(x).split(' | '); });
    var seen = {}, nAns = 0; vals.forEach(function (a) { if (a.length) nAns++; a.forEach(function (x) { seen[x] = (seen[x] || 0) + 1; }); });
    var keys = Object.keys(seen), opts = (m.opts || []).slice();
    if (!nAns && !opts.length) return;
    if (!opts.length && keys.length > 25) return;                 // teks bebas / angka bebas -> tidak bisa di-cross tab
    var cats = opts.slice();
    keys.sort(function (a, b) { return seen[b] - seen[a]; }).forEach(function (k) { if (cats.indexOf(k) < 0) cats.push(k); });
    if (cats.length > 40) cats = cats.slice(0, 40);
    var multi = vals.some(function (a) { return a.length > 1; }) || m.type === 'multi' || /\(boleh pilih|maksimal \d/i.test(m.text || '');
    var g = ctGroup_(col, m.topic, !!c && !/^(S\d|A\d|ses|kelas|wilayah|segmen_hp|generasi)/.test(base(id)));
    var full = String(m.text || id), lab = CT_LABELS[base(id)] || (c && ctCustomLabel_(c, base(id))) || ctShort_(full);
    qs.push({ id: col, text: lab + (mx ? ' — ' + mx[2] : ''), full: full + (mx ? ' — ' + mx[2] : ''), sect: String(m.topic || 'Lainnya').replace(/^§/, ''), group: g[0], sub: g[1], multi: multi, cats: cats, _vals: vals });
  });
  // urutkan per kelompok (profil dulu), urutan kuesioner tetap di dalam kelompok
  var PO = ['S1', 'generasi', 'S2', 'wilayah', 'A18', 'A19', 'A4M', 'A4N', 'A4K', 'A4', 'A5', 'A6', 'A7N', 'A7', 'ses', 'kelas_ekonomi', 'A8', 'A9', 'A10', 'A11', 'A12', 'A13', 'A13H', 'segmen_hp', 'A14', 'A15', 'A16', 'S3'];
  qs.forEach(function (q, i) { var p = PO.indexOf(q.id); q._o = (CT_GROUPS.indexOf(q.group) < 0 ? 4 : CT_GROUPS.indexOf(q.group)) * 1000 + (q.group === CT_GROUPS[0] && p >= 0 ? p : 100 + i); });
  qs.sort(function (a, b) { return a._o - b._o; });
  qs.forEach(function (q, qi) { q.no = qi + 1; var ix = {}; q.cats.forEach(function (c, i) { ix[c] = i; });
    q._vals.forEach(function (a, i) { if (!a.length) { data[i][qi] = CT_EMPTY; return; } var o = []; for (var j = 0; j < a.length; j++) { var k = ix[a[j]]; if (k != null) o.push(k); } data[i][qi] = o; }); delete q._vals; delete q._o; });
  var ts = rows.map(function (r) { return new Date(r.timestamp).getTime(); }).filter(function (x) { return !isNaN(x); }).sort();
  return { _wa: withWa ? rows.map(function (r) { return waKey_(r.wa_normal) || ('sid:' + r.session_id); }) : undefined, _ts: withWa ? rows.map(function (r) { return new Date(r.timestamp).getTime() || 0; }) : undefined, qs: qs, data: data, meta: { panel: pnl ? pnl.name : '', n: rows.length, first: ts.length ? fmt_(new Date(ts[0])) : '', last: ts.length ? fmt_(new Date(ts[ts.length - 1])) : '', status: status === 'all' ? 'Semua jawaban' : 'Hanya jawaban valid' },
    banners: CT_BANNERS.filter(function (b) { return qs.some(function (q) { return q.id === b; }); }) };
}
/** label pendek survei buatan Dashboard: kolom "label" bila diisi, selain itu teks pertanyaan dipendekkan */
function ctCustomLabel_(c, id) { var q = (c.schema.questions || []).filter(function (x) { return x.id === id; })[0]; return q && q.label ? String(q.label) : ''; }
function ctShort_(t) {
  t = String(t || '').replace(/\s*\((boleh|pilih|maks)[^)]*\)\s*/gi, ' ').replace(/[?.]+\s*$/, '').trim();
  return t.length > 60 ? t.slice(0, 57).replace(/\s+\S*$/, '') + '…' : t;
}
/** Gabungan semua survei: 1 baris per orang (nomor WA); tiap pertanyaan memakai jawaban terbaru orang itu. */
function ctDataAll_(status, rg, panelId, withWa) {
  var svs = surveyList_().filter(function (x) { return x.status !== 'Draf'; }), Q = {}, order = [], P = {}, pid = [], ban = {}, f = '', l = '', pnl = '';
  svs.forEach(function (sv, svi) {
    var cd = ctData_(sv.v, status, rg, panelId, true); if (!cd.meta.n) return;
    pnl = cd.meta.panel || pnl;
    if (cd.meta.first && (!f || cd.meta.first < f)) f = cd.meta.first; if (cd.meta.last && cd.meta.last > l) l = cd.meta.last;
    cd.banners.forEach(function (b) { ban[b] = 1; });
    cd.qs.forEach(function (q, qi) {
      // hanya pertanyaan PROFIL yang sama di semua survei -> digabung per orang; pertanyaan topik lain tetap per survei
      var prof = q.group === CT_GROUPS[0], key = prof ? q.id : sv.v + '/' + q.id, gix = CT_GROUPS.indexOf(q.group), own = gix < 0 || gix === 4;
      var grp = prof ? q.group : own ? 'SURVEI ' + sv.name.replace(/^survei\s+/i, '').toUpperCase() : q.group;   // kelompok topik; survei buatan Dashboard punya kelompok sendiri
      var m = Q[key];
      if (!m) { m = Q[key] = { id: key, text: prof ? q.text : q.text + ' (' + sv.name + ')', full: q.full, sect: q.sect, group: grp, sub: prof ? q.sub : sv.name + (q.sub ? ' · ' + q.sub : gix < 0 ? ' · ' + q.group.charAt(0) + q.group.slice(1).toLowerCase() : ''), survei: prof ? '' : sv.name, multi: q.multi, cats: [],
        _o: prof ? order.length : own ? (4 + svi / 1000) * 1000000 + qi : (gix === 5 ? 9 : gix) * 1000000 + svi * 1000 + qi }; order.push(key); }
      if (q.multi) m.multi = true;
      cd.data.forEach(function (row, ri) {
        var a = row[qi]; if (!a || !a.length) return;
        var k = cd._wa[ri], per = P[k]; if (!per) { per = P[k] = {}; pid.push(k); }
        var o = per[key];
        if (o && o.ts > cd._ts[ri]) return;
        per[key] = { ts: cd._ts[ri], a: a, c: q.cats };
      });
      q.cats.forEach(function (c) { if (m.cats.indexOf(c) < 0) m.cats.push(c); });
    });
  });
  var qs = order.map(function (id) { return Q[id]; });
  qs.sort(function (a, b) { return a._o - b._o; });
  qs.forEach(function (q, i) { q.no = i + 1; delete q._o; });
  qs.forEach(function (q) { var ix = {}; q.cats.forEach(function (c, i) { ix[c] = i; }); q._ix = ix; });
  var data = pid.map(function (k) { var per = P[k]; return qs.map(function (q) { var o = per[q.id]; if (!o) return CT_EMPTY; var out = []; for (var i = 0; i < o.a.length; i++) { var x = q._ix[o.c[o.a[i]]]; if (x != null) out.push(x); } return out; }); });
  qs.forEach(function (q) { delete q._ix; });
  return { _wa: withWa ? pid : undefined, qs: qs, data: data, banners: CT_BANNERS.filter(function (b) { return ban[b]; }),
    meta: { panel: pnl, n: pid.length, first: f, last: l, gabungan: true, status: (status === 'all' ? 'Semua jawaban' : 'Hanya jawaban valid') + ' · gabungan semua survei (profil: 1 orang dihitung 1×, jawaban terbaru; pertanyaan lain per survei)' } };
}
function adminCrosstab(v, status, rg, panelId) {
  requireAdmin_('baca');
  var pid = panelId || (/^panel:/.test(v) ? v.slice(6) : null), key = 'ct:' + (pid ? 'all' : v), sn = status !== 'all' && !timeRange_(rg) ? snapRead_() : null;
  if (sn && snapPacked_(key)) {
    var out = { packed: snapPacked_(key), snapAt: sn.meta.at };
    if (pid) { var p = panelById_(pid), set = panelSet_(p.crit).set, wa = snapGet_('wa:all') || [], rows = []; wa.forEach(function (k, i) { if (set[k]) rows.push(i); }); out.rows = rows; out.panel = p.name; }
    return out;
  }
  return cached_(function () { return adminCrosstabRaw_(v, status, rg, panelId); });
}
function adminCrosstabRaw_(v, status, rg, panelId) {
  requireAdmin_('baca');
  if (/^panel:/.test(v)) { panelId = v.slice(6); v = 'all'; }   // sumber data = panel tersimpan (semua survei, anggota panel saja)
  var d = v === 'all' ? ctDataAll_(status, rg, panelId) : ctData_(v, status, rg, panelId), g = timeRange_(rg); d.meta.range = g ? g.label : 'Semua waktu'; return d; }
function ctIdx_(d, id) { for (var i = 0; i < d.qs.length; i++) if (d.qs[i].id === id) return i; throw new Error('Pertanyaan tidak ditemukan: ' + id + '. Lihat daftar di ?api=questions'); }

// ====== INSTAGRAM: CEK KOMENTAR & TAG DI POSTINGAN GIVEAWAY ======
// Token Meta disimpan di Script Properties proyek Dashboard (tidak di Sheet). Hasil sinkron ditulis ke tab "Komentar IG".
var IGC_TAB = 'Komentar IG', IGC_COLS = ['username', 'jumlah_tag', 'teman_ditag', 'komentar', 'waktu', 'postingan', 'comment_id'];
var IG_API = 'https://graph.facebook.com/v21.0/';
function igProps_() { return PropertiesService.getScriptProperties(); }
function igGet_(path, params, token) {
  var q = Object.keys(params || {}).map(function (k) { return k + '=' + encodeURIComponent(params[k]); }).join('&');
  var url = /^https:/.test(path) ? path : IG_API + path + '?' + q + (q ? '&' : '') + 'access_token=' + encodeURIComponent(token || igProps_().getProperty('IG_PAGE_TOKEN') || '');
  var r = UrlFetchApp.fetch(url, { muteHttpExceptions: true }), j = JSON.parse(r.getContentText() || '{}');
  if (j.error) throw new Error('Instagram: ' + (j.error.message || 'gagal') + (j.error.code === 190 ? ' (token kedaluwarsa / tidak valid, sambungkan ulang)' : ''));
  return j;
}
/** Simpan token dari Meta, cari Page & akun Instagram bisnis yang tersambung. */
function adminIgConnect(token) {
  requireAdmin_(); token = String(token || '').trim();
  if (!token) throw new Error('Tempel token dari Meta dulu.');
  var pages = igGet_('me/accounts', { fields: 'name,access_token,instagram_business_account{id,username}' }, token).data || [];
  var pg = pages.filter(function (p) { return p.instagram_business_account; })[0];
  if (!pg) throw new Error('Tidak ada Facebook Page dengan akun Instagram profesional yang tersambung pada token ini. Pastikan izin pages_show_list & instagram_basic dicentang.');
  var pr = igProps_();
  pr.setProperty('IG_PAGE_TOKEN', pg.access_token); pr.setProperty('IG_USER_ID', pg.instagram_business_account.id);
  pr.setProperty('IG_USERNAME', pg.instagram_business_account.username || ''); pr.setProperty('IG_PAGE_NAME', pg.name || '');
  return adminIgStatus();
}
function adminIgStatus() {
  requireAdmin_(); var pr = igProps_(), s = sheet_(IGC_TAB);
  var auto = ScriptApp.getProjectTriggers().some(function (t) { return t.getHandlerFunction() === 'igSyncAuto'; });
  return { connected: !!pr.getProperty('IG_PAGE_TOKEN'), username: pr.getProperty('IG_USERNAME') || '', page: pr.getProperty('IG_PAGE_NAME') || '', lastSync: pr.getProperty('IG_LAST_SYNC') || '',
    lastMsg: pr.getProperty('IG_LAST_MSG') || '', comments: s ? Math.max(0, s.getLastRow() - 1) : 0, posts: String(set_('IG_POST_GIVEAWAY') || ''), auto: auto, minTag: num_('IG_MIN_TAG') || 3, wajib: bool_(set_('SYARAT_KOMENTAR_WAJIB')) };
}
function adminIgDisconnect() { requireAdmin_(); var pr = igProps_(); ['IG_PAGE_TOKEN', 'IG_USER_ID', 'IG_USERNAME', 'IG_PAGE_NAME'].forEach(function (k) { pr.deleteProperty(k); }); return adminIgStatus(); }
function shortcode_(u) { var m = String(u || '').match(/instagram\.com\/(?:[^\/]+\/)?(?:p|reel|tv)\/([A-Za-z0-9_-]+)/); return m ? m[1] : ''; }
/** Ambil semua komentar (dan balasan) di postingan giveaway, hitung jumlah teman yang di-tag. */
function igSync_() {
  var pr = igProps_(), ig = pr.getProperty('IG_USER_ID'); if (!ig) throw new Error('Instagram belum tersambung.');
  var codes = String(set_('IG_POST_GIVEAWAY') || '').split(/[\s,]+/).map(shortcode_).filter(String);
  if (!codes.length) throw new Error('Isi link postingan giveaway dulu.');
  var media = {}, page = igGet_(ig + '/media', { fields: 'id,permalink,shortcode', limit: 50 }), guard = 0;
  while (page && guard++ < 10) {
    (page.data || []).forEach(function (m) { var c = m.shortcode || shortcode_(m.permalink); if (codes.indexOf(c) >= 0) media[c] = m; });
    if (codes.every(function (c) { return media[c]; }) || !(page.paging && page.paging.next)) break;
    page = igGet_(page.paging.next);
  }
  var own = String(pr.getProperty('IG_USERNAME') || '').toLowerCase(), rows = [];
  var add = function (c, code) {
    var u = String(c.username || '').toLowerCase(), tags = {};
    (String(c.text || '').match(/@([A-Za-z0-9._]+)/g) || []).forEach(function (t) { t = t.slice(1).toLowerCase().replace(/\.$/, ''); if (t && t !== u && t !== own) tags[t] = 1; });
    rows.push([u, Object.keys(tags).length, Object.keys(tags).map(function (t) { return '@' + t; }).join(' '), String(c.text || '').slice(0, 300), c.timestamp ? new Date(c.timestamp) : '', code, c.id]);
  };
  Object.keys(media).forEach(function (code) {
    var pg = igGet_(media[code].id + '/comments', { fields: 'id,username,text,timestamp,replies{id,username,text,timestamp}', limit: 50 }), g = 0;
    while (pg && g++ < 200) {
      (pg.data || []).forEach(function (c) { add(c, code); ((c.replies && c.replies.data) || []).forEach(function (r) { add(r, code); }); });
      if (!(pg.paging && pg.paging.next)) break;
      pg = igGet_(pg.paging.next);
    }
  });
  var ss = ss_(), s = ss.getSheetByName(IGC_TAB) || ss.insertSheet(IGC_TAB);
  s.clear(); s.getRange(1, 1, 1, IGC_COLS.length).setValues([IGC_COLS]).setFontWeight('bold');
  if (rows.length) s.getRange(2, 1, rows.length, IGC_COLS.length).setValues(rows);
  var missing = codes.filter(function (c) { return !media[c]; });
  var msg = rows.length + ' komentar dari ' + Object.keys(media).length + ' postingan' + (missing.length ? '. Postingan tidak ditemukan di akun ini: ' + missing.join(', ') : '');
  pr.setProperty('IG_LAST_SYNC', Utilities.formatDate(new Date(), 'Asia/Jakarta', 'd MMM yyyy HH:mm')); pr.setProperty('IG_LAST_MSG', msg);
  return msg;
}
function adminIgSync() { requireAdmin_(); igSync_(); return adminIgStatus(); }
function igSyncAuto() { try { igSync_(); } catch (e) { igProps_().setProperty('IG_LAST_MSG', 'Gagal: ' + e.message); } }
function adminIgAuto(on) {
  requireAdmin_();
  ScriptApp.getProjectTriggers().forEach(function (t) { if (t.getHandlerFunction() === 'igSyncAuto') ScriptApp.deleteTrigger(t); });
  if (on) ScriptApp.newTrigger('igSyncAuto').timeBased().everyHours(1).create();
  return adminIgStatus();
}
/** komentar terbaik per username: { username: jumlah_tag } */
function igTags_() {
  // teman yang di-tag dihitung unik dari SEMUA komentar orang yang sama (boleh dipecah ke beberapa komentar)
  var s = sheet_(IGC_TAB), set = {}, o = {}; if (!s || s.getLastRow() < 2) return null;
  s.getRange(2, 1, s.getLastRow() - 1, 3).getValues().forEach(function (r) {
    var u = String(r[0]).toLowerCase(); if (!u) return; set[u] = set[u] || {};
    String(r[2] || '').split(/\s+/).filter(String).forEach(function (t) { set[u][t.toLowerCase()] = 1; });
  });
  Object.keys(set).forEach(function (u) { o[u] = Object.keys(set[u]).length; });
  return o;
}
/** Halaman "Cek status giveaway": apa saja syarat yang sudah / belum dipenuhi. */
function giveawayStatus(ig) { return cached_(function () { return giveawayStatusRaw_(ig); }); }
function giveawayStatusRaw_(ig) {
  ensureSetup_();
  var n = normIg_(ig); if (!n) return { ok: false, msg: 'Tulis username Instagram kamu.' };
  var acc = accessStatus_(n, '');
  var rows = igRows_(n);
  var why = function (st) {
    st = String(st || '');
    if (st === 'Valid') return '';
    if (/attention/.test(st)) return 'Jawaban tidak lolos pengecekan perhatian (salah menjawab pertanyaan "pilih Biru").';
    if (/speeder/.test(st)) return 'Survei diisi terlalu cepat sehingga dianggap tidak valid.';
    if (/manual/.test(st)) return 'Jawaban dinilai asal-asalan oleh tim.';
    if (/asal-asalan/.test(st)) return 'Survei tetap diisi asal-asalan setelah diberi peringatan.';
    if (/Duplikat/.test(st)) return 'Kamu sudah mengisi survei ini sebelumnya (di ronde yang sama); hanya jawaban pertama yang dihitung.';
    if (/setelah survei ditutup/.test(st)) return 'Jawaban masuk setelah survei ditutup.';
    if (/Diblokir/.test(st)) return 'Akun sedang diblokir karena riwayat jawaban asal-asalan.';
    return st;
  };
  var names = {}; surveyList_().forEach(function (x) { names[x.v] = x.name; });
  var surveys = rows.map(function (r) { return { name: names[r._v] || r.survei || '', valid: r.status === 'Valid', status: r.status, reason: why(r.status), time: iso_(r.timestamp) }; });
  var tags = igTags_(), min = num_('IG_MIN_TAG') || 3, t = tags ? tags[n] : null;
  var komentar = tags == null ? { state: 'manual', min: min } : t == null ? { state: 'belum', min: min } : t >= min ? { state: 'ok', n: t, min: min } : { state: 'kurang', n: t, min: min };
  var surveyOk = surveys.some(function (x) { return x.valid; }) && acc.state === 'ok';
  // kupon periode aktif: 1 survei valid = 1 kupon
  var per = activePeriode_(null), done = {};
  var kp = {};
  rows.forEach(function (r, i) {
    var k = r.status === 'Valid' && periodeOf_(r) === per && !kp[r._v]; if (k) kp[r._v] = kuponOf_(r._v);   // nilai kupon survei, sekali per survei per periode
    surveys[i].nilai = k ? kuponOf_(r._v) : 0;
    surveys[i].kupon = k; if (r.ronde > 1) surveys[i].name += ' (ronde ' + r.ronde + ')';
    if (r.ronde === rondeNow_(r._v)) done[r._v] = 1;
  });
  var kupon = acc.state === 'ok' ? Object.keys(kp).reduce(function (t, x) { return t + kp[x]; }, 0) : 0;
  var lain = surveyList_().filter(function (x) {
    if (!x.open || done[x.v]) return false;
    var c = x.custom ? customById_(x.v) : null;
    return !(c && c.schema && (c.schema.giveaway === false || (c.schema.brand && c.schema.brand.mode === 'client')));
  }).map(function (x) { return { name: x.name + (x.ronde > 1 ? ' (ronde ' + x.ronde + ')' : ''), link: x.link, kupon: !kp[x.v], nilai: kuponOf_(x.v) }; });
  return { ok: true, ig: '@' + n, kuponAktif: kuponAktif_(), blocked: acc.state !== 'ok' ? { state: acc.state, until: acc.until ? fmt_(acc.until) : '', email: set_('EMAIL_BUKA_AKSES') } : null,
    surveys: surveys, surveyOk: surveyOk, komentar: komentar, periode: mainPeriode_('v1').label, kupon: kupon, periodeAktif: per, surveiLain: lain, posts: String(set_('IG_POST_GIVEAWAY') || '').split(/[\s,]+/).filter(String),
    eligible: surveyOk && (komentar.state === 'ok' || komentar.state === 'manual') };
}

// ====== HAPUS DATA (mis. data uji coba) ======
// Baris dihapus dari tab; salinannya disimpan dulu di tab tersembunyi "Arsip ..." (bisa dikembalikan manual).
// Definisi survei (pertanyaan, link) TIDAK ikut terhapus.
function arsip_(s, stamp) {
  var last = s.getLastRow(), lc = s.getLastColumn();
  if (last < 2 || !lc) return 0;
  var ss = ss_(), nm = ('Arsip ' + stamp + ' ' + s.getName()).slice(0, 95), n = nm, k = 2;
  while (ss.getSheetByName(n)) n = nm + ' (' + (k++) + ')';
  var a = ss.insertSheet(n);
  a.getRange(1, 1, last, lc).setValues(s.getRange(1, 1, last, lc).getValues());
  try { a.hideSheet(); } catch (e) {}
  return last - 1;
}
/** hapus semua baris data (header tetap); rows = daftar nomor baris tertentu (opsional) */
function hapusBaris_(s, rows) {
  var last = s.getLastRow(); if (last < 2) return 0;
  if (rows) { rows.sort(function (a, b) { return b - a; }).forEach(function (r) { if (s.getLastRow() > 2) s.deleteRow(r); else s.getRange(r, 1, 1, s.getLastColumn()).clearContent(); }); return rows.length; }
  if (last > 2) s.deleteRows(3, last - 2);   // sisakan 1 baris agar tidak menghapus semua baris (dilarang Sheets)
  s.getRange(2, 1, 1, Math.max(1, s.getLastColumn())).clearContent();
  return last - 1;
}
/** Hapus data. opt = { surveys: ['v1','v2',id...] | 'all', screenout, panel, blok, undian, arsip (default true), konfirmasi: 'HAPUS' } */
function adminDeleteData(opt) {
  var who = requireAdmin_(); opt = opt || {};
  if (String(opt.konfirmasi || '').trim().toUpperCase() !== 'HAPUS') throw new Error('Ketik HAPUS untuk konfirmasi.');
  var lock = LockService.getScriptLock(); lock.waitLock(30000);
  try {
    var stamp = Utilities.formatDate(new Date(), 'Asia/Jakarta', 'yyyyMMdd-HHmm'), keep = opt.arsip !== false, out = { surveys: [], lain: [], arsip: keep };
    var all = surveyList_().map(function (s) { return s.v; });
    var pick = opt.surveys === 'all' ? all : (opt.surveys || []).filter(function (v) { return all.indexOf(v) >= 0; });
    var labels = [];
    pick.forEach(function (v) {
      var tab = respTab_(v), s = sheet_(tab), n = 0;
      if (s) { if (keep) arsip_(s, stamp); n = hapusBaris_(s); }
      labels.push(varianLabel_(v));
      out.surveys.push({ v: v, tab: tab, rows: n });
    });
    // kuota kategori (survei utama) direset bila survei utama dihapus
    if (pick.indexOf('v1') >= 0 || pick.indexOf('v2') >= 0) {
      var k = sheet_(SH.KAT); if (k && k.getLastRow() > 1) { var z = []; for (var i = 2; i <= k.getLastRow(); i++) z.push([0, 0]); k.getRange(2, 4, z.length, 2).setValues(z); }
    }
    var scr = sheet_(SH.SCR);
    if (opt.screenout && scr && scr.getLastRow() > 1) {
      if (keep) arsip_(scr, stamp);
      var n2;
      if (opt.surveys === 'all') n2 = hapusBaris_(scr);
      else { var v9 = scr.getRange(2, 9, scr.getLastRow() - 1, 1).getValues(), rr = []; v9.forEach(function (r, i) { if (labels.indexOf(String(r[0])) >= 0) rr.push(i + 2); }); n2 = hapusBaris_(scr, rr); }
      out.lain.push({ tab: SH.SCR, rows: n2 });
    }
    [[opt.panel, SH.PANEL], [opt.blok, SH.BLOK], [opt.undian, SH.WIN], [opt.undian, SH.UNDIAN]].forEach(function (x) {
      var s = x[0] && sheet_(x[1]); if (!s || s.getLastRow() < 2) return;
      if (keep) arsip_(s, stamp);
      out.lain.push({ tab: x[1], rows: hapusBaris_(s) });
    });
    CUSTOM_MEMO_ = null; SET_MEMO_ = null;
    try { if (pick.length) updateRekap(); } catch (e) {}
    out.oleh = who; out.waktu = stamp;
    return out;
  } finally { lock.releaseLock(); }
}

// =====================================================================
// ====== API UNTUK DASHBOARD LAIN (ATLAS) ======
// GET <link web app>?api=summary&key=KUNCI   (juga: daily, quota, responses)
// =====================================================================
var API_HIDE = ['Z2', 'Z3', 'PV', 'wa_normal', 'ig_normal', 'device_fp', 'user_agent', '_tab', '_row'];
function apiGet_(p) {
  var out;
  try {
    var key = String(set_('API_KEY') || '');
    if (!key || p.key !== key) throw new Error('Kunci API tidak valid');
    var d = summaryData_(), v = p.survei || 'all';
    if (p.api === 'summary' && p.periode) d = summaryData_(p.periode);
    if (p.api === 'summary') out = { generatedAt: d.generatedAt, surveys: d.surveys.map(function (s) { return { id: s.v, name: s.name, open: s.open, target: s.target, total: s.total, valid: s.valid, invalid: s.invalid, duplicate: s.dup, today: s.today, median_minutes: s.medianMin }; }), screenout: d.screenout, blocked: d.blok, panel_members: d.panel, sources: d.sources };
    else if (p.api === 'daily') out = d.daily;
    else if (p.api === 'quota') out = v === 'all' ? d.quota : d.quota[v];
    else if (p.api === 'responses') {
      var since = p.since ? new Date(p.since) : null, st = p.status || 'Valid';
      out = readAll_().filter(function (r) { return (v === 'all' || r._v === v) && (st === 'all' || r.status === st) && (!since || new Date(r.timestamp) >= since); })
        .map(function (r) { var o = {}; Object.keys(r).forEach(function (k) { if (API_HIDE.indexOf(k) < 0) o[k] = iso_(r[k]); }); o.survei_id = r._v; return o; });
    } else if (p.api === 'questions' || p.api === 'crosstab' || p.api === 'insights' || p.api === 'story') {
      var cd = v === 'all' ? ctDataAll_(p.status === 'all' ? 'all' : 'Valid', { periode: p.periode, dari: p.dari, sampai: p.sampai }, p.panel || null) : ctData_(v, p.status === 'all' ? 'all' : 'Valid', { periode: p.periode, dari: p.dari, sampai: p.sampai }, p.panel || null);
      if (p.api === 'questions') out = { n: cd.meta.n, banners: cd.banners, questions: cd.qs.map(function (q) { return { id: q.id, text: q.text, section: q.sect, multi: q.multi, answers: q.cats }; }) };
      else if (p.api === 'crosstab') out = CT_LIB.table(cd.qs, cd.data, ctIdx_(cd, p.row), ctIdx_(cd, p.col || 'S1'), { mode: p.mode || 'col', sort: p.sort });
      else if (p.api === 'story') out = CT_LIB.story(cd.qs, cd.data, { banners: cd.banners });
      else out = { n: cd.meta.n, insights: CT_LIB.insights(cd.qs, cd.data, { banners: p.banners ? String(p.banners).split(',') : cd.banners, max: Number(p.max) || 8 }) };
    } else throw new Error('Endpoint tidak dikenal. Gunakan: summary, daily, quota, responses, questions, crosstab, insights, story');
    out = { ok: true, data: out };
  } catch (e) { out = { ok: false, error: String(e.message || e) }; }
  return ContentService.createTextOutput(JSON.stringify(out)).setMimeType(ContentService.MimeType.JSON);
}
/** Semua kolom satu survei untuk diunduh (CSV) dari Dashboard. */
function adminExport(v) {
  requireAdmin_('baca');
  if (v === 'all') {   // semua survei: gabungan kolom, ditambah kolom survei asal
    var rs = readAll_(), cols = ['survei'];
    rs.forEach(function (r) { Object.keys(r).forEach(function (k) { if (k.charAt(0) !== '_' && cols.indexOf(k) < 0) cols.push(k); }); });
    return { cols: cols, rows: rs.map(function (r) { return cols.map(function (k) { return iso_(r[k] == null ? '' : r[k]); }); }) };
  }
  var s = sheet_(respTab_(v)); if (!s || s.getLastRow() < 1) return { cols: [], rows: [] };
  var h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0];
  var rows = s.getLastRow() > 1 ? s.getRange(2, 1, s.getLastRow() - 1, h.length).getValues().map(function (r) { return r.map(iso_); }) : [];
  return { cols: h, rows: rows };
}


// =====================================================================
// ====== SURVEI BARU (dibuat dari Dashboard) ======
// Disimpan di tab "Daftar Survei": satu baris per survei, rancangan pertanyaan (JSON) di kolom schema.
// =====================================================================
var SURV_COLS = ['id', 'nama', 'status', 'target', 'tab_jawaban', 'dibuat_oleh', 'dibuat', 'diubah_oleh', 'diubah', 'schema'];
var CUSTOM_NOCACHE_ = false, CUSTOM_MEMO_ = null, SCHEMA_CHUNK = 45000;
function survSheet_() {
  var s = sheet_(SH.SURV);
  if (!s) {
    s = ss_().insertSheet(SH.SURV);
    s.getRange(1, 1, 1, SURV_COLS.length).setValues([SURV_COLS]).setFontWeight('bold').setBackground('#FFFF00');
    s.setFrozenRows(1);
  }
  return s;
}
function customSurveys_() {
  if (CUSTOM_MEMO_) return CUSTOM_MEMO_;
  if (!CUSTOM_NOCACHE_) { var cc = cacheGet_('custom:list'); if (cc) { CUSTOM_MEMO_ = cc; return cc; } }   // halaman responden: cache 60 detik
  var out = [];
  try {
    var s = sheet_(SH.SURV);
    if (s && s.getLastRow() > 1) s.getRange(2, 1, s.getLastRow() - 1, s.getLastColumn()).getValues().forEach(function (r, i) {
      if (!r[0]) return;
      var js = r.slice(9).join(''), sch = {};
      try { sch = JSON.parse(js || '{}'); } catch (e) {}
      out.push({ id: String(r[0]), name: String(r[1]), status: String(r[2] || 'Draf'), target: Number(r[3]) || 0, tab: String(r[4] || ''), row: i + 2, schema: sch, by: r[5], created: r[6], editedBy: r[7], edited: r[8] });
    });
  } catch (e) {}
  CUSTOM_MEMO_ = out; if (!CUSTOM_NOCACHE_) cachePut_('custom:list', out, 60); return out;
}
function customById_(id) { id = String(id || ''); return customSurveys_().filter(function (c) { return c.id === id; })[0] || null; }
function customLink_(id) { return String(set_('LINK_SURVEI_BARU') || '') + id; }
function slug_(x) { return String(x || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 30) || 'survei'; }
function tabName_(name, id) {
  var base = ('Jawaban - ' + String(name).replace(/[\[\]\*\?\/\\:]/g, ' ')).replace(/\s+/g, ' ').trim().slice(0, 90);
  var ss = ss_(), n = base;
  if (ss.getSheetByName(n)) n = (base.slice(0, 80) + ' (' + id + ')').slice(0, 99);
  return n;
}
function ensureCustomTab_(c) {
  if (c.tab && sheet_(c.tab)) return c.tab;
  var tab = c.tab || tabName_(c.name, c.id), s = sheet_(tab);
  if (!s) {
    s = ss_().insertSheet(tab);
    s.getRange(1, 1, 1, META.length).setValues([META]).setFontWeight('bold').setBackground('#FFFF00');
    s.setFrozenRows(1);
  }
  if (c.tab !== tab) { survSheet_().getRange(c.row, 5).setValue(tab); c.tab = tab; }
  return tab;
}
function writeCustom_(row, rec) {
  var s = survSheet_(), js = JSON.stringify(rec.schema), parts = [];
  for (var i = 0; i < js.length; i += SCHEMA_CHUNK) parts.push(js.slice(i, i + SCHEMA_CHUNK));
  var vals = [rec.id, rec.name, rec.status, rec.target, rec.tab || '', rec.by || '', rec.created || '', rec.editedBy || '', rec.edited || ''].concat(parts);
  var width = Math.max(s.getLastColumn(), vals.length);
  while (vals.length < width) vals.push('');
  if (s.getMaxColumns() < width) s.insertColumnsAfter(s.getMaxColumns(), width - s.getMaxColumns());
  if (row) s.getRange(row, 1, 1, width).setValues([vals]); else s.appendRow(vals);
  CUSTOM_MEMO_ = null;
}
function setCustomStatus_(id, status) {
  var c = customById_(id); if (!c) throw new Error('Survei tidak ditemukan');
  if (status === 'Dibuka') ensureCustomTab_(c);
  survSheet_().getRange(c.row, 3).setValue(status);
  CUSTOM_MEMO_ = null;
}
function autoCloseCustom_(c, s, col) {
  if (c.schema.autoClose === false || !c.target) return;
  var last = s.getLastRow(); if (last < 2) return;
  var n = s.getRange(2, col.status + 1, last - 1, 1).getValues().filter(function (r) { return r[0] === 'Valid'; }).length;
  if (n >= c.target) setCustomStatus_(c.id, 'Ditutup');
}

/** Dipanggil halaman survei (Netlify /s/?id=...). preview=true: draf boleh dibuka untuk dicoba. */
function getSurvey(id, preview) {
  var c = customById_(id);
  if (!c || c.status === 'Diarsipkan') throw new Error('Survei tidak ditemukan');
  var br = c.schema.brand && c.schema.brand.mode === 'client' ? JSON.parse(JSON.stringify(c.schema.brand)) : null;
  if (br && br.logo) br.logoData = imageData_([br.logo])[br.logo] || '';
  var sch = JSON.parse(JSON.stringify(c.schema)), cp = customPeriode_(c);
  sch.periode = cp.periode; sch.periodeLabel = cp.label; if (cp.announce) sch.announce = cp.announce;
  if (!br) { var ha = hadiahAktif_(); if (ha.list) { sch.hadiah = ha.list.map(function (h) { return { nama: hadiahTeks_(h), nilai: '' }; }); sch.hadiahUtama = ''; } }   // survei MIL Gift Club: hadiah ikut periode aktif
  sch.skInfo = { minTag: num_('IG_MIN_TAG') || 3, emailAkses: set_('EMAIL_BUKA_AKSES') || '', suspendBulan: num_('SUSPEND_BULAN') || 6 };
  return { id: c.id, name: c.name, status: c.status, kuponAktif: kuponAktif_(), open: preview ? true : isOpen_(c.id), preview: !!preview, schema: sch, brand: br, tutupLewat: closed_(c.schema.tutup),
    giveaway: { periodeLabel: mainPeriode_('v1').label, hadiahUtama: hadiahAktif_().utama, hadiah: hadiahAktif_().lain, periode: mainPeriode_('v1').periode, announce: announceText_(), ig: CONFIG.IG_HANDLE, langkah: CONFIG.LANGKAH_PENUTUP, pesanPenutup: CONFIG.PESAN_PENUTUP } };
}

// ---- fungsi Dashboard (Buat survei) ----
function adminBuilderList() {
  requireAdmin_('baca'); CUSTOM_MEMO_ = null;
  var rows = readAll_();
  return customSurveys_().map(function (c) {
    var mine = rows.filter(function (r) { return r._v === c.id; });
    return { id: c.id, name: c.name, status: c.status, target: c.target, link: customLink_(c.id), questions: (c.schema.questions || []).length, total: mine.length, valid: mine.filter(function (r) { return r.status === 'Valid'; }).length, edited: iso_(c.edited), editedBy: c.editedBy };
  });
}
function adminBuilderGet(id) {
  requireAdmin_('survei'); CUSTOM_MEMO_ = null;
  var c = customById_(id); if (!c) throw new Error('Survei tidak ditemukan');
  var n = 0; try { var s = sheet_(c.tab); n = s ? Math.max(0, s.getLastRow() - 1) : 0; } catch (e) {}
  return { id: c.id, status: c.status, link: customLink_(c.id), responses: n, schema: c.schema };
}
function adminBuilderDefaults() {
  requireAdmin_('survei');
  var mp = mainPeriode_('v1');
  return { giveaway: { periodeLabel: mp.label, periodeKe: mp.periodeKe, tahun: mp.tahun, tutup: inputDate_(set_('TUTUP_V1')), hadiahUtama: hadiahAktif_().utama, hadiah: hadiahAktif_().lain, periode: mp.periode, announce: mp.announce, ig: CONFIG.IG_HANDLE, langkah: CONFIG.LANGKAH_PENUTUP || [] }, ai: !!String(set_('ANTHROPIC_API_KEY') || '').trim(), linkBase: String(set_('LINK_SURVEI_BARU') || '') };
}
/** Simpan rancangan. publish=true -> status Dibuka & tab jawaban dibuat. */
function adminBuilderSave(sch, publish) {
  var who = requireAdmin_('survei'), lock = LockService.getScriptLock(); lock.waitLock(20000);
  try { return builderSave_(sch, publish, who); } finally { lock.releaseLock(); }
}
function builderSave_(sch, publish, who) {
  {
    CUSTOM_MEMO_ = null;
    sch = sch || {};
    var name = String(sch.name || '').trim(); if (!name) throw new Error('Nama survei wajib diisi');
    var qs = sch.questions || []; if (!qs.length) throw new Error('Survei belum punya pertanyaan');
    var seen = {};
    qs.forEach(function (q, i) {
      if (!String(q.text || '').trim()) throw new Error('Pertanyaan nomor ' + (i + 1) + ' masih kosong');
      if (!q.id || seen[q.id] || /^(O1|Z1|Z2|Z3|PV|QC1|S1|S2|S3|A[0-9]+)$/.test(q.id)) q.id = 'Q' + (i + 1);
      while (seen[q.id]) q.id = q.id + 'x';
      seen[q.id] = 1;
      if (/^(single|multi|dropdown|media)$/.test(q.type) && !(q.options || []).filter(function (o) { return String(o.t || '').trim(); }).length) throw new Error('Pertanyaan nomor ' + (i + 1) + ' belum punya pilihan jawaban');
    });
    var c = sch.id ? customById_(sch.id) : null, now = new Date();
    var rec;
    if (c) {
      rec = { id: c.id, name: name, status: publish ? 'Dibuka' : c.status, target: Number(sch.target) || 0, tab: c.tab, by: c.by, created: c.created, editedBy: who, edited: now, schema: sch };
    } else {
      var id = slug_(sch.slug || name), base = id, k = 2;
      while (id === 'v1' || id === 'v2' || customById_(id)) id = base.slice(0, 26) + '-' + (k++);
      rec = { id: id, name: name, status: publish ? 'Dibuka' : 'Draf', target: Number(sch.target) || 0, tab: '', by: who, created: now, editedBy: who, edited: now, schema: sch };
    }
    rec.schema.id = rec.id; rec.schema.name = name;
    writeCustom_(c ? c.row : 0, rec);
    var saved = customById_(rec.id);
    if (rec.status === 'Dibuka') ensureCustomTab_(saved);
    return { id: rec.id, status: rec.status, link: customLink_(rec.id) };
  }
}
function adminBuilderStatus(id, status) {
  requireAdmin_('survei');
  if (['Dibuka', 'Ditutup', 'Draf', 'Diarsipkan'].indexOf(status) < 0) throw new Error('Status tidak dikenal');
  setCustomStatus_(id, status); return { ok: true };
}
/** Pengaturan cepat survei buatan Dashboard dari halaman Survei & Pengaturan (sama seperti survei utama). */
function adminCustomSet(id, o) {
  var who = requireAdmin_('survei'); o = o || {}; CUSTOM_MEMO_ = null;
  var c = customById_(id); if (!c) throw new Error('Survei tidak ditemukan');
  var sch = c.schema || {}, status = c.status;
  sch.tutup = String(o.tutup || '').slice(0, 16);
  sch.kupon = Math.max(1, Math.min(3, Math.round(Number(o.kupon) || 2)));
  var target = Math.max(0, Math.round(Number(o.target) || 0)); sch.target = target;
  if (status === 'Dibuka' || status === 'Ditutup') status = o.open ? 'Dibuka' : 'Ditutup';
  writeCustom_(c.row, { id: c.id, name: c.name, status: status, target: target, tab: c.tab, by: c.by, created: c.created, editedBy: who, edited: new Date(), schema: sch });
  CUSTOM_MEMO_ = null; try { cacheDel_('custom:list'); } catch (e) {}
  if (status === 'Dibuka') ensureCustomTab_(customById_(c.id));
  return { ok: true, status: status };
}
function adminBuilderDelete(id) { requireAdmin_('survei'); return builderDelete_(id); }
function builderDelete_(id) {
  CUSTOM_MEMO_ = null;
  var c = customById_(id); if (!c) throw new Error('Survei tidak ditemukan');
  var s = c.tab ? sheet_(c.tab) : null;
  if (s && s.getLastRow() > 1) { setCustomStatus_(id, 'Diarsipkan'); return { ok: true, archived: true }; }
  if (s) ss_().deleteSheet(s);
  survSheet_().deleteRow(c.row); CUSTOM_MEMO_ = null;
  return { ok: true, archived: false };
}

/** Menyusun pertanyaan dengan Claude. mode 'brief' = dari tujuan riset, 'parse' = merapikan daftar pertanyaan yang ditempel. */
function adminAi(text, mode, n) {
  requireAdmin_('survei');
  var key = String(set_('ANTHROPIC_API_KEY') || '').trim();
  if (!key) throw new Error('Fitur AI belum aktif. Isi ANTHROPIC_API_KEY di Survei & Pengaturan > Pengaturan lain.');
  var fmt = 'Balas HANYA dengan JSON valid (tanpa teks lain, tanpa ```), format:\n' +
    '{"name":"nama survei singkat","intro":"1-2 kalimat pembuka untuk responden","estimasi":angka_menit,"questions":[{"text":"teks pertanyaan","type":"single|multi|dropdown|text|longtext|number|scale","options":[{"t":"pilihan","other":false,"exclusive":false,"screen":false}],"max":0,"random":false,"scale":{"min":1,"max":5,"minLabel":"Sangat tidak setuju","maxLabel":"Sangat setuju"},"showIf":null,"hint":""}]}\n' +
    'Aturan: single = pilih satu; multi = boleh lebih dari satu (max = batas jumlah pilihan, 0 = bebas); dropdown = pilih satu dari daftar panjang; text = isian singkat; longtext = isian panjang; number = angka; scale = skala (pakai field scale). ' +
    '"other": true untuk pilihan "Lainnya" yang perlu diisi teks. "exclusive": true untuk pilihan seperti "Tidak satu pun" pada multi. "screen": true bila responden yang memilih pilihan itu TIDAK LOLOS (survei berhenti). "random": true bila urutan pilihan sebaiknya diacak. ' +
    '"showIf": null, atau {"q": nomor_pertanyaan_sebelumnya (mulai 1), "op": "is" | "isnot" | "has", "val": "teks pilihan persis"} bila pertanyaan hanya muncul untuk jawaban tertentu. ' +
    'JANGAN buat pertanyaan usia, jenis kelamin, kota, pekerjaan, pendidikan, pengeluaran, username Instagram, nomor WhatsApp, persetujuan ikut survei, atau attention check, karena sudah otomatis ditambahkan sistem. Gunakan Bahasa Indonesia baku dengan sapaan "Anda".';
  var prompt = mode === 'parse'
    ? 'Ubah daftar pertanyaan kuesioner berikut menjadi JSON survei. Pertahankan teks, urutan, dan pilihan jawaban selengkap mungkin (rapikan ejaan seperlunya). Tentukan tipe dari konteks. Lewati pertanyaan yang termasuk daftar "JANGAN" di bawah.\n\n' + fmt + '\n\nKUESIONER:\n' + text
    : 'Anda adalah peneliti riset pasar senior di MIL Digital (konsultan digital marketing Indonesia) yang menyusun survei online untuk komunitas giveaway MIL Gift Club (responden: pembelanja online Indonesia). Susun survei berdasarkan brief berikut. Buat sekitar ' + (Number(n) || 15) + ' pertanyaan, alur dari umum ke spesifik, pilihan jawaban lengkap dan saling eksklusif, kalimat netral (tidak menggiring), dan cocok diisi di HP.\n\n' + fmt + '\n\nBRIEF:\n' + text;
  var res = UrlFetchApp.fetch('https://api.anthropic.com/v1/messages', {
    method: 'post', contentType: 'application/json', muteHttpExceptions: true,
    headers: { 'x-api-key': key, 'anthropic-version': '2023-06-01' },
    payload: JSON.stringify({ model: String(set_('AI_MODEL') || 'claude-sonnet-5-5'), max_tokens: 16000, messages: [{ role: 'user', content: prompt }] })
  });
  var code = res.getResponseCode(), body = res.getContentText();
  if (code !== 200) {
    var msg = body; try { msg = JSON.parse(body).error.message; } catch (e) {}
    throw new Error('AI gagal (' + code + '): ' + String(msg).slice(0, 300));
  }
  var txt = (JSON.parse(body).content || []).map(function (b) { return b.text || ''; }).join('');
  var a = txt.indexOf('{'), b = txt.lastIndexOf('}');
  if (a < 0 || b < a) throw new Error('Jawaban AI tidak bisa dibaca. Coba lagi.');
  return JSON.parse(txt.slice(a, b + 1));
}

/** Jalankan sekali dari editor Apps Script bila muncul "Authorization is required" setelah deploy otomatis. */
function izinkanAkses() {
  var n = ss_().getSheets().length;
  ScriptApp.getProjectTriggers();
  try { UrlFetchApp.fetch('https://www.google.com', { muteHttpExceptions: true }); } catch (e) {}
  Logger.log('Akses diizinkan. Sheet: ' + ss_().getName() + ' (' + n + ' tab). Akun: ' + Session.getActiveUser().getEmail());
}

// ---- Foto hadiah (untuk gambar IG). Disimpan di tab "Gambar Hadiah", dipotong per sel. ----
var IMG_TAB = 'Gambar Hadiah';
function adminImageSave(dataUrl) {
  var who = requireAdmin_('survei');
  dataUrl = String(dataUrl || '');
  if (!/^data:image\/(png|jpeg|webp);base64,/.test(dataUrl)) throw new Error('Format gambar tidak dikenali');
  if (dataUrl.length > 1500000) throw new Error('Gambar terlalu besar. Pakai gambar yang lebih kecil.');
  var s = sheet_(IMG_TAB);
  if (!s) { s = ss_().insertSheet(IMG_TAB); s.getRange(1, 1, 1, 4).setValues([['id', 'dibuat', 'oleh', 'data (bersambung ke kolom kanan)']]).setFontWeight('bold').setBackground('#FFFF00'); s.setFrozenRows(1); }
  var id = 'img' + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36), parts = [];
  for (var i = 0; i < dataUrl.length; i += SCHEMA_CHUNK) parts.push(dataUrl.slice(i, i + SCHEMA_CHUNK));
  s.appendRow([id, new Date(), who].concat(parts));
  return id;
}
function adminImageGet(ids) { requireAdmin_('baca'); return imageData_(ids); }
function imageData_(ids) {
  var s = sheet_(IMG_TAB), out = {}; ids = ids || [];
  if (!s || s.getLastRow() < 2 || !ids.length) return out;
  s.getRange(2, 1, s.getLastRow() - 1, s.getLastColumn()).getValues().forEach(function (r) { if (ids.indexOf(String(r[0])) >= 0) out[r[0]] = r.slice(3).join(''); });
  return out;
}


// =====================================================================
// ====== LAPORAN (grafik per pertanyaan) ======
// =====================================================================
var REPORT_SKIP = ['O1', 'Z2', 'Z3', 'PV', 'QC1', 'Z1', 'tipe_wilayah', 'jabodetabek', 'kategori_ditugaskan', 'A1', 'pengeluaran_per_kapita', 'profil_diperbarui', 'PR', 'S0B'];
function reportMeta_(v) {
  var meta = {}, c = v !== 'v1' && v !== 'v2' ? customById_(v) : null;
  DICTIONARY.forEach(function (d) { meta[d[0]] = { text: d[3], topic: d[2], opts: QOPTS[d[0]] || null }; });
  if (c) (c.schema.questions || []).forEach(function (q) {
    var o = (q.options || []).map(function (x) { return x.t; }).filter(String);
    if (q.type === 'scale') { o = []; var sc = q.scale || {}; for (var n = Number(sc.min == null ? 1 : sc.min); n <= Number(sc.max || 5); n++) o.push(String(n)); }
    meta[q.id] = { text: q.text, topic: q.topic ? '§' + q.topic : c.name, opts: o.length ? o : null, type: q.type };
  });
  meta.provinsi = { text: 'Provinsi (otomatis dari kota)', topic: 'Profil' };
  meta.kelas_ekonomi = { text: 'Kelas ekonomi (otomatis: pengeluaran per kapita vs garis kemiskinan BPS)', topic: 'Profil', opts: SES_KELAS };
  meta.ses = { text: 'SES (otomatis dari pengeluaran per kapita)', topic: 'Profil', opts: SES_HURUF.slice().reverse() };
  meta.segmen_hp = { text: 'Segmen HP (otomatis dari merek & harga HP)', topic: 'Profil', opts: HP_SEGMEN };
  meta.generasi = { text: 'Generasi (otomatis dari tahun lahir)', topic: 'Profil', opts: GENERASI };
  meta.kategori_1 = { text: 'Kategori yang dibahas di modul belanja', topic: 'Belanja terakhir' };
  return meta;
}
/** Ringkasan semua pertanyaan satu survei, siap digambar sebagai grafik. opt: {status:'Valid'|'all', col, val} */
function adminReport(v, opt) {
  requireAdmin_('baca'); opt = opt || {};
  var sn = opt.status !== 'all' && !opt.col && !timeRange_(opt.range) && !/^panel:/.test(v) ? snapRead_() : null;
  if (sn && snapPacked_('rep:' + v)) return { packed: snapPacked_('rep:' + v), snapAt: sn.meta.at };
  return cached_(function () { return adminReportRaw_(v, opt); });
}
function adminReportRaw_(v, opt) { requireAdmin_('baca'); if (/^panel:/.test(v)) return adminReportAll_(opt, v.slice(6)); return v === 'all' ? adminReportAll_(opt) : adminReportCore_(v, opt); }
/** Laporan gabungan semua survei: 1 orang dihitung 1x, jawaban terbaru per pertanyaan (pertanyaan pilihan saja). */
function adminReportAll_(opt, panelId) {
  opt = opt || {};
  var st = opt.status === 'all' ? 'all' : 'Valid', cd = ctDataAll_(st, opt.range, panelId || null), g = timeRange_(opt.range), rows = cd.data;
  var allN = cd.meta.n;
  if (st !== 'all') { var draft = {}, seenP = {}; surveyList_().forEach(function (x) { if (x.status === 'Draf') draft[x.v] = 1; });
    var pset = panelId ? panelSet_(panelById_(panelId).crit).set : null;
    inRange_(readAll_(), opt.range).forEach(function (r) { if (draft[r._v]) return; var k = waKey_(r.wa_normal) || ('sid:' + r.session_id); if (pset && !pset[k]) return; seenP[k] = 1; }); allN = Object.keys(seenP).length; }
  if (opt.col && opt.val) { var fi = -1; cd.qs.forEach(function (q, i) { if (q.id === opt.col) fi = i; }); if (fi >= 0) { var ci = cd.qs[fi].cats.indexOf(opt.val); rows = rows.filter(function (r) { return r[fi].indexOf(ci) >= 0; }); } }
  var filterable = [], res = cd.qs.map(function (q, qi) {
    var cnt = q.cats.map(function () { return 0; }), ans = 0;
    rows.forEach(function (r) { var a = r[qi]; if (!a.length) return; ans++; a.forEach(function (x) { cnt[x]++; }); });
    var items = q.cats.map(function (c, i) { return [c, cnt[i]]; }).filter(function (x) { return x[1]; });
    if (!q.multi && items.length >= 2 && items.length <= 20) filterable.push({ col: q.id, text: q.text, values: items.map(function (x) { return x[0]; }) });
    return { id: q.id, text: (q.full || q.text) + (q.survei ? ' (' + q.survei + ')' : ''), topic: q.group + (q.survei && q.group.indexOf('SURVEI ') !== 0 ? ' · Survei ' + q.survei : ''), total: rows.length, kind: q.multi ? 'multi' : 'single', items: items, answered: ans, skipped: rows.length - ans };
  }).filter(function (q) { return q.answered; });
  return { range: g ? g.label : 'Semua waktu', survey: cd.meta.panel ? 'Panel: ' + cd.meta.panel : 'Semua survei (gabungan)', gabungan: true, panel: cd.meta.panel, total: rows.length, all: allN, medianMin: 0, generatedAt: iso_(new Date()), questions: res, filterable: filterable };
}
function adminReportCore_(v, opt) {
  opt = opt || {};
  var all = inRange_(readAll_().filter(function (r) { return r._v === v; }), opt.range), g = timeRange_(opt.range);
  var rows = all.filter(function (r) { return opt.status === 'all' || r.status === 'Valid'; });
  var has = function (val, x) { return String(val == null ? '' : val).split(' | ').indexOf(String(x)) >= 0; };
  if (opt.col && opt.val) rows = rows.filter(function (r) { return has(r[opt.col], opt.val); });
  var s = sheet_(respTab_(v)), header = s && s.getLastColumn() ? s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0] : [];
  var meta = reportMeta_(v), out = [], groups = {}, filterable = [];
  var base = function (col) { return col.replace(/^L\d_/, ''); };
  header.forEach(function (col) {
    if (!col || META.indexOf(col) >= 0 || /_lainnya$/.test(col) || REPORT_SKIP.indexOf(base(col).split(': ')[0]) >= 0) return;
    var mx = col.match(/^(.+?): (.+)$/);
    if (mx) { var g = groups[mx[1]]; if (!g) { g = groups[mx[1]] = { id: mx[1], kind: 'matrix', rows: [] }; out.push(g); } g.rows.push({ label: mx[2], col: col }); return; }
    out.push({ id: col, kind: '?' });
  });
  var natural = function (a, b) { var na = parseFloat(String(a).replace(/[^\d.,-]/g, '').replace(/\./g, '').replace(',', '.')), nb = parseFloat(String(b).replace(/[^\d.,-]/g, '').replace(/\./g, '').replace(',', '.')); return (isNaN(na) || isNaN(nb)) ? 0 : na - nb; };
  var res = out.map(function (q) {
    var m = meta[base(q.id)] || {}, loop = /^L\d_/.test(q.id) ? ' (modul kategori)' : '';
    var gp = ctGroup_(q.id, m.topic, v !== 'v1' && v !== 'v2' && !/^(S\d|A\d|ses|kelas|wilayah|segmen_hp|generasi)/.test(base(q.id)));   // tahap: profil / kebiasaan / funnel (awareness, dll.)
    var item = { id: q.id, text: (m.text || q.id) + loop, topic: gp[0] + (gp[1] ? ' · ' + gp[1] : ''), total: rows.length };
    if (q.kind === 'matrix') {
      var colsSet = {};
      item.kind = 'matrix';
      item.rows = q.rows.map(function (rw) {
        var cnt = {}, n = 0;
        rows.forEach(function (r) { var val = r[rw.col]; if (val === '' || val == null) return; n++; String(val).split(' | ').forEach(function (x) { cnt[x] = (cnt[x] || 0) + 1; colsSet[x] = 1; }); });
        return { label: rw.label, n: n, counts: cnt };
      }).filter(function (r) { return r.n; });
      var order = (m.opts || []).filter(function (x) { return colsSet[x]; });
      Object.keys(colsSet).forEach(function (x) { if (order.indexOf(x) < 0) order.push(x); });
      item.cols = order; item.answered = item.rows.length ? Math.max.apply(null, item.rows.map(function (r) { return r.n; })) : 0;
      return item;
    }
    var vals = rows.map(function (r) { return r[q.id]; }).filter(function (x) { return x !== '' && x != null; });
    item.answered = vals.length; item.skipped = rows.length - vals.length;
    var multi = vals.some(function (x) { return String(x).indexOf(' | ') >= 0; }) || (m.type === 'multi');
    var nums = vals.filter(function (x) { return String(x).trim() !== '' && !isNaN(Number(x)); });
    var distinct = {}; vals.forEach(function (x) { distinct[x] = 1; }); var nd = Object.keys(distinct).length;
    var others = rows.map(function (r) { return r[q.id + '_lainnya']; }).filter(function (x) { return x; });
    if (others.length) item.others = others.slice(-15).reverse();
    if (!multi && vals.length && nums.length === vals.length && (nd > 12 || m.type === 'number') && !(m.opts)) {
      var a = nums.map(Number).sort(function (x, y) { return x - y; }), sum = a.reduce(function (p, x) { return p + x; }, 0);
      item.kind = 'number'; item.stats = { mean: Math.round(sum / a.length * 100) / 100, median: a[Math.floor(a.length / 2)], min: a[0], max: a[a.length - 1] };
      var lo = a[0], hi = a[a.length - 1], bins = 8, w = (hi - lo) / bins || 1, hist = [];
      for (var b = 0; b < bins; b++) hist.push([String(Math.round(lo + b * w)) + '–' + String(Math.round(lo + (b + 1) * w)), 0]);
      a.forEach(function (x) { hist[Math.min(bins - 1, Math.floor((x - lo) / w))][1]++; });
      item.items = hist; return item;
    }
    if (!multi && !m.opts && nd > 40 && nd / Math.max(1, vals.length) > 0.4) { item.kind = 'text'; item.samples = vals.slice(-40).reverse().map(String); return item; }
    var cnt = {};
    vals.forEach(function (x) { (multi ? String(x).split(' | ') : [String(x)]).forEach(function (y) { cnt[y] = (cnt[y] || 0) + 1; }); });
    var keys = Object.keys(cnt), ord = (m.opts || []).filter(function (x) { return cnt[x] != null; });
    var isScale = !multi && nums.length === vals.length && nd <= 12;
    keys.forEach(function (k) { if (ord.indexOf(k) < 0) ord.push(k); });
    if (!(m.opts && m.opts.length)) ord.sort(isScale ? natural : function (a, b) { return cnt[b] - cnt[a]; });
    item.kind = multi ? 'multi' : 'single';
    item.items = ord.map(function (k) { return [k, cnt[k]]; });
    if (isScale && nums.length) item.stats = { mean: Math.round(nums.reduce(function (p, x) { return p + Number(x); }, 0) / nums.length * 100) / 100 };
    if (!multi && ord.length >= 2 && ord.length <= 20) filterable.push({ col: q.id, text: item.text, values: ord });
    return item;
  }).filter(function (q) { return q.answered || (q.rows && q.rows.length); });
  var durs = rows.map(function (r) { return Number(r.durasi_detik) || 0; }).filter(Boolean).sort(function (a, b) { return a - b; });
  return { range: g ? g.label : 'Semua waktu', survey: (surveyList_().filter(function (x) { return x.v === v; })[0] || {}).name, total: rows.length, all: all.length,
    medianMin: durs.length ? Math.round(durs[Math.floor(durs.length / 2)] / 6) / 10 : 0, generatedAt: iso_(new Date()), questions: res, filterable: filterable };
}

// =====================================================================
// ====== DATABASE RESPONDEN (1 orang = 1 baris, gabungan semua survei) ======
// Kunci orang: nomor WA (bila ada), selain itu username IG.
// =====================================================================
var PEOPLE_PROFILE = ['S0', 'generasi', 'S1', 'S2', 'segmen_hp', 'A1', 'provinsi', 'A18', 'A19', 'kelas_ekonomi', 'ses', 'A7N', 'A4M', 'A4N', 'A4K', 'A4', 'A5', 'A6', 'A7', 'A8', 'A9', 'A10', 'A11', 'A12', 'A13', 'A14', 'A15', 'A16'];
function personKey_(r) { var w = String(r.wa_normal || '').replace(/^'/, ''), g = String(r.ig_normal || ''); return w ? 'wa:' + w : g ? 'ig:' + g : ''; }
function peopleIndex_(cols) {
  var rows = cols ? readCols_(PEOPLE_PROFILE.concat(cols)) : readAll_(), byKey = {}, igToKey = {}, names = {};
  surveyList_().forEach(function (s) { names[s.v] = s.name; });
  rows.forEach(function (r) { var w = String(r.wa_normal || '').replace(/^'/, ''), g = String(r.ig_normal || ''); if (w && g) igToKey[g] = 'wa:' + w; });
  rows.forEach(function (r) {
    var k = personKey_(r); if (!k) return;
    if (k.indexOf('ig:') === 0 && igToKey[k.slice(3)]) k = igToKey[k.slice(3)];   // satukan IG yang pernah tercatat dengan WA
    var p = byKey[k] || (byKey[k] = { key: k, ig: '', wa: '', rows: [] });
    p.rows.push(r);
    if (r.ig_normal) p.ig = '@' + r.ig_normal; if (r.wa_normal) p.wa = String(r.wa_normal).replace(/^'/, '');
  });
  Object.keys(byKey).forEach(function (k) {
    var p = byKey[k];
    p.rows.sort(function (a, b) { return new Date(a.timestamp) - new Date(b.timestamp); });
    p.profile = {}; PEOPLE_PROFILE.forEach(function (c) { p.rows.forEach(function (r) { if (r[c] !== '' && r[c] != null && !/^(Tidak valid|Diblokir)/.test(String(r.status))) p.profile[c] = String(r[c]); }); });
    p.surveys = p.rows.map(function (r) { return { v: r._v, name: names[r._v] || r._v, status: r.status, time: iso_(r.timestamp), sid: r.session_id }; });
    var last = p.rows[p.rows.length - 1];
    p.last = iso_(last.timestamp); p.first = iso_(p.rows[0].timestamp);
    p.valid = p.rows.filter(function (r) { return r.status === 'Valid'; }).length;
    var z1 = p.rows.filter(function (r) { return r.Z1; }).pop(); p.contact = z1 ? z1.Z1 === 'Ya, bersedia' : false;
  });
  return { people: byKey, names: names };
}
function answerCols_() {   // kolom jawaban pilihan (untuk saringan "jawaban di survei X")
  var out = [], meta = {}, sn = snapRead_();
  // pakai laporan dari snapshot (cepat); hanya survei yang belum ada di snapshot dihitung langsung
  var ck = sn ? 'anscols:' + sn.meta.at + ':' + surveyList_().map(function (s) { return s.v; }).join(',') : '', hit = ck ? cacheGet_(ck) : null; if (hit) return hit;
  surveyList_().forEach(function (s) {
    var rep = null; try { rep = sn ? snapGet_('rep:' + s.v) : null; } catch (e) { rep = null; }
    if (!rep || !rep.questions) { try { rep = adminReportCore_(s.v, { status: 'all' }); } catch (e) { return; } }
    rep.questions.forEach(function (q) { if ((q.kind === 'single' || q.kind === 'multi') && q.items && q.items.length >= 2 && q.items.length <= 40) out.push({ v: s.v, survey: s.name, col: q.id, text: q.text, values: q.items.map(function (x) { return x[0]; }) }); });
  });
  if (ck) cachePut_(ck, out, 1800);
  return out;
}
/** Daftar orang unik + saringan. f: {q, minSurveys, survey, contact, gender, age, prov, aCol:{v,col}, aVal} */
function adminPeople(f) {
  requireAdmin_('baca'); f = f || {};
  var idx = peopleIndex_(f.aCol && f.aCol.col ? [f.aCol.col] : []), b = blokData_(), blk = {}, won = {}, w = sheet_(SH.WIN);
  b.v.forEach(function (r) { var st = r[b.c('status')]; if (/Diblokir|Suspend/.test(st)) { var ig = String(r[b.c('instagram')]).replace(/^@/, ''), wa = String(r[b.c('nomor_wa')]).replace(/^'/, ''); if (ig) blk['ig:' + ig] = st; if (wa) blk['wa:' + wa] = st; } });
  if (w && w.getLastRow() > 1) w.getRange(2, 1, w.getLastRow() - 1, WIN_COLS.length).getValues().forEach(function (r) { if (String(r[7]).indexOf('Gugur') !== 0) { var k = 'wa:' + String(r[4]).replace(/^'/, ''); won[k] = (won[k] || 0) + 1; } });
  var q = String(f.q || '').toLowerCase().trim(), has = function (val, x) { return String(val == null ? '' : val).split(' | ').indexOf(String(x)) >= 0; };
  var list = Object.keys(idx.people).map(function (k) { return idx.people[k]; }).filter(function (p) {
    if (q && (p.ig + ' ' + p.wa + ' ' + (p.profile.A1 || '') + ' ' + (p.profile.provinsi || '')).toLowerCase().indexOf(q) < 0) return false;
    if (f.minSurveys && p.surveys.length < Number(f.minSurveys)) return false;
    if (f.survey && !p.surveys.some(function (s) { return s.v === f.survey; })) return false;
    if (f.contact && !p.contact) return false;
    if (f.gender && p.profile.S2 !== f.gender) return false;
    if (f.age && p.profile.S1 !== f.age) return false;
    if (f.prov && p.profile.provinsi !== f.prov) return false;
    if (f.ses && p.profile.ses !== f.ses) return false;
    if (f.valid && !p.valid) return false;
    if (f.aCol && f.aVal && !p.rows.some(function (r) { return r._v === f.aCol.v && has(r[f.aCol.col], f.aVal); })) return false;
    return true;
  }).map(function (p) {
    var st = blk[p.key] || (p.ig ? blk['ig:' + p.ig.slice(1)] : '') || '';
    return { key: p.key, ig: p.ig, wa: p.wa, profile: p.profile, surveys: p.surveys.map(function (s) { return { v: s.v, name: s.name, status: s.status, time: s.time }; }), n: p.surveys.length, valid: p.valid, last: p.last, first: p.first, contact: p.contact, blok: st, wins: won[p.key] || 0 };
  }).sort(function (a, b) { return b.n - a.n || (b.last > a.last ? 1 : -1); });
  var all = Object.keys(idx.people).map(function (k) { return idx.people[k]; });
  var opts = function (c) { var o = {}; all.forEach(function (p) { if (p.profile[c]) o[p.profile[c]] = 1; }); return Object.keys(o).sort(); };
  return {
    total: all.length, multi: all.filter(function (p) { return p.surveys.length >= 2; }).length, contact: all.filter(function (p) { return p.contact; }).length,
    avg: all.length ? Math.round(all.reduce(function (s, p) { return s + p.surveys.length; }, 0) / all.length * 10) / 10 : 0,
    list: list.slice(0, 2000), count: list.length, surveys: surveyList_().map(function (s) { return { v: s.v, name: s.name }; }),
    options: { S1: opts('S1'), S2: opts('S2'), provinsi: opts('provinsi'), ses: SES_HURUF.slice().reverse() }, answerCols: f.withCols ? answerCols_() : null
  };
}
/** Semua jawaban satu orang, dikelompokkan per survei. */
function adminPerson(key) {
  requireAdmin_('baca');
  var idx = peopleIndex_(), p = idx.people[key]; if (!p) throw new Error('Responden tidak ditemukan');
  var dm = dictMap_(), skip = { _tab: 1, _v: 1, _row: 1 }, hide = ['user_agent', 'device_fp', 'wa_normal', 'ig_normal', 'survei', 'varian', 'versi_kuesioner', 'kategori_ditugaskan', 'QC1', 'Z2', 'Z3', 'PV', 'O1'];
  return { key: key, ig: p.ig, wa: p.wa, profile: p.profile, contact: p.contact, first: p.first, last: p.last,
    surveys: p.rows.map(function (r) {
      var cu = r._v !== 'v1' && r._v !== 'v2' ? customById_(r._v) : null, dd = JSON.parse(JSON.stringify(dm));
      if (cu) (cu.schema.questions || []).forEach(function (x) { dd[x.id] = [x.id, '', '', x.text]; });
      var items = [];
      Object.keys(r).forEach(function (k) {
        if (skip[k] || hide.indexOf(k) >= 0 || r[k] === '' || r[k] == null || META.indexOf(k) >= 0 && ['durasi_detik', 'sumber', 'profil_dari_survei_sebelumnya', 'kategori_1'].indexOf(k) < 0) return;
        var base = k.replace(/^L\d_/, '').replace(/(_lainnya|: .*)$/, ''), d = dd[base];
        items.push({ key: k, q: d ? d[3] : '', val: String(iso_(r[k])) });
      });
      return { v: r._v, name: idx.names[r._v] || r._v, status: r.status, time: iso_(r.timestamp), sid: r.session_id, items: items };
    }) };
}
/** CSV lebar: 1 orang = 1 baris; kolom jawaban diberi awalan ID survei (mis. v1:S4). */
function adminPeopleExport(f) {
  requireAdmin_('baca');
  var keys = (adminPeople(f).list || []).map(function (x) { return x.key; }), idx = peopleIndex_(), cols = [], seen = {};
  keys.forEach(function (k) { idx.people[k].rows.forEach(function (r) { Object.keys(r).forEach(function (c) { if (c.charAt(0) === '_' || META.indexOf(c) >= 0 || PEOPLE_PROFILE.indexOf(c) >= 0 || /^(Z2|Z3|PV|QC1)$/.test(c)) return; var h = r._v + ':' + c; if (!seen[h]) { seen[h] = 1; cols.push([r._v, c, h]); } }); }); });
  var head = ['instagram', 'whatsapp', 'jumlah_survei', 'jumlah_valid', 'pertama', 'terakhir', 'bersedia_dihubungi', 'survei_diikuti'].concat(PEOPLE_PROFILE).concat(cols.map(function (c) { return c[2]; }));
  var rows = keys.map(function (k) {
    var p = idx.people[k], last = {};
    p.rows.forEach(function (r) { last[r._v] = r; });
    return [p.ig, p.wa, p.rows.length, p.valid, p.first, p.last, p.contact ? 'Ya' : 'Tidak', p.rows.map(function (r) { return idx.names[r._v] || r._v; }).join(' | ')]
      .concat(PEOPLE_PROFILE.map(function (c) { return p.profile[c] || ''; }))
      .concat(cols.map(function (c) { var r = last[c[0]]; return r && r[c[1]] != null ? String(iso_(r[c[1]])) : ''; }));
  });
  return { cols: head, rows: rows };
}

// ====== DATA SIMULASI (untuk presentasi) ======
// Mengisi ±20.000 jawaban palsu langsung ke sheet secara bertahap (per 1.000 baris), lalu bisa dihapus bersih.
// Penanda: session_id "SIM-…", nomor WA "0800…" (bukan nomor HP), Instagram "@sim_uji_…", panel_id "SIM…".
var SIM_SCHEMA = __SIM_SCHEMA__;
var SIM_CITIES = __SIM_CITIES__;
var SIM_BATCH = 1000;
var SIM_PLAN = [{ v: 'v1', n: 12000, from: 0 }, { v: 'v2', n: 5000, from: 6000, wanita: true }, { v: 'custom', n: 3000, from: 9000 }];
function simInfo_() { try { return JSON.parse(PropertiesService.getScriptProperties().getProperty('SIM_INFO') || 'null'); } catch (e) { return null; } }
function simSave_(o) { PropertiesService.getScriptProperties().setProperty('SIM_INFO', JSON.stringify(o)); }
function simRng_(seed) { var s = seed | 0; return function () { s = s + 0x6D2B79F5 | 0; var t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
function simPerson_(i) {
  var r = simRng_(i * 7919 + 17), w = function (a, ws) { var t = 0, k; for (k = 0; k < ws.length; k++) t += ws[k]; var x = r() * t; for (k = 0; k < a.length; k++) { x -= ws[k]; if (x <= 0) return a[k]; } return a[a.length - 1]; };
  var yr = w([2006, 2003, 2000, 1997, 1994, 1990, 1986, 1980, 1974, 1965], [3, 10, 14, 14, 12, 10, 8, 6, 3, 2]) - Math.floor(r() * 3);
  var c = SIM_CITIES[Math.floor(Math.pow(r(), 1.6) * SIM_CITIES.length)];
  return { i: i, wa: '0800' + ('0000000' + i).slice(-8), ig: 'sim_uji_' + i, S2: r() < 0.62 ? 'Wanita' : 'Pria', S0: String(yr), city: c, seed: i };
}
function simAgeBand_(y) { var a = 2026 - Number(y); return a < 18 ? 'Di bawah 18 tahun' : a < 25 ? '18-24 tahun' : a < 35 ? '25-34 tahun' : a < 45 ? '35-44 tahun' : a < 55 ? '45-54 tahun' : '55 tahun ke atas'; }
var SIM_W_ = {};
function simAnswers_(v, p, r) {
  var pick = function (a) { return a[Math.floor(r() * a.length)]; };
  var wpick = function (a, ws) { var t = 0, k; for (k = 0; k < ws.length; k++) t += ws[k]; var x = r() * t; for (k = 0; k < a.length; k++) { x -= ws[k]; if (x <= 0) return a[k]; } return a[a.length - 1]; };
  var wOf = function (id, n) { var k = id + ':' + n; if (!SIM_W_[k]) { var rr = simRng_(id.length * 131 + n * 7 + id.charCodeAt(0)), o = []; for (var i = 0; i < n; i++) o.push(Math.pow(rr() + 0.15, 2.2) / (1 + i * 0.25)); SIM_W_[k] = o; } return SIM_W_[k].slice(); };
  var age = 2026 - Number(p.S0), young = age < 30;
  var a = { O1: 'Ya, saya setuju dan bersedia mengikuti survei', Z2: '@' + p.ig, Z3: p.wa, S0: p.S0, S0B: 'Ya, sudah 18 tahun', S1: simAgeBand_(p.S0), S2: p.S2,
    S3: ['Tidak satu pun dari pilihan di bawah'], A1: p.city[0], provinsi: p.city[1], tipe_wilayah: p.city[2], jabodetabek: p.city[3] };
  // aturan sederhana supaya profil masuk akal
  a.A4M = age < 23 ? (r() < 0.9 ? 'Belum menikah' : 'Menikah') : age < 30 ? wpick(['Belum menikah', 'Menikah', 'Cerai / berpisah'], [5, 5, 0.3]) : wpick(['Belum menikah', 'Menikah', 'Cerai / berpisah'], [1.5, 8, 0.6]);
  if (a.A4M !== 'Belum menikah') {
    a.A4N = wpick(['Belum / tidak memiliki anak', '1 anak', '2 anak', '3 anak', '4 anak atau lebih'], age < 30 ? [4, 4, 2, 0.5, 0.1] : [1, 3, 4, 2, 0.6]);
    if (!/^Belum/.test(a.A4N)) a.A4K = age < 30 ? pick(['Di bawah 2 tahun (bayi)', '2-5 tahun (balita)']) : age < 42 ? pick(['2-5 tahun (balita)', '6-12 tahun (usia SD)', '13-17 tahun (remaja)']) : pick(['13-17 tahun (remaja)', '18 tahun ke atas']);
  }
  a.A5 = age < 23 ? (r() < 0.6 ? 'Pelajar / mahasiswa' : wpick(['Karyawan swasta', 'Pekerja lepas / freelancer', 'Wiraswasta / pemilik usaha'], [5, 3, 2]))
    : wpick(['Karyawan swasta', 'PNS / BUMN / TNI / Polri', 'Wiraswasta / pemilik usaha', 'Pekerja lepas / freelancer', 'Ibu rumah tangga', 'Tidak bekerja / pensiun'], [10, 2, 4, 3, p.S2 === 'Wanita' ? 4 : 0, age > 55 ? 4 : 0.5]);
  var skip = { O1: 1, Z2: 1, Z3: 1, PV: 1, PR: 1, Z5: 1, QC1: 1, Z1: 1, S0: 1, S0B: 1, S1: 1, S2: 1, S3: 1, A1: 1, A4M: 1, A4N: 1, A4K: 1, A4: 1, A5: 1 };
  var AW5F = { 'Pencarian di Google': 'AW5K', 'Hasil pencarian di aplikasi belanja': 'AW5S', 'Konten kreator / affiliate': 'AW5C', 'Rekomendasi teman / keluarga': 'AW5R', 'Grup WhatsApp / komunitas': 'AW5G' };
  SIM_SCHEMA[v].forEach(function (q) {
    var id = q.id, key = q.loop ? 'L1_' + id : id;
    if (skip[id] || a[key] != null || q.type === 'info' || q.type === 'city') return;
    if (id === 'A15' && p.S2 !== 'Wanita') return;
    if (/^AW5[A-Z]$/.test(id)) { var aw = a.L1_AW5; if (!aw) return; if (AW5F[aw] !== id && !(/toko fisik/.test(aw) && id === 'AW5T') && !(/^Iklan/.test(aw) && id === 'AW5M')) return; }
    if ((id === 'AW6' || id === 'AW7') && !/(Video|Live|kreator|Iklan di media)/.test(a.L1_AW5 || '')) return;
    var o = (q.options || []).slice();
    if (q.pipe === 'S4' || q.pipeCols === 'MKT') o = [].concat(a.S4 || []);
    if (q.pipe === 'PROD') o = (q.byCat || {})[a.C1] || [];
    if (q.pipe === 'GRP') o = q.generic || [];
    if (q.type === 'oa') { if (id === 'PTB') a[key] = pick(['Erigo', 'Wardah', 'Uniqlo', 'Zoya', 'Skintific', 'Xiaomi', 'Samsung', 'MS Glow', 'Rabbani', 'Hijup']); else if (/^AW5[KC]$/.test(id)) a[key] = pick(['rekomendasi', 'murah', 'review', 'tutorial', 'promo']); return; }
    if (q.type === 'nps') { a[key] = String(Math.min(10, Math.floor(r() * 6) + 5 + (r() < 0.3 ? 1 : 0))); return; }
    if (q.type === 'matrix_sa') { var cols = o.length ? o : (q.cols || ['Tidak ada']), m = {}; (q.rows || []).forEach(function (rw) { m[rw] = pick(cols); }); a[key] = m; return; }
    if (!o.length) return;
    var ws = wOf(id, o.length);
    if (id === 'S4' || q.pipe === 'S4') o.forEach(function (x, i) { if (/TikTok/.test(x)) ws[i] *= young ? 3 : 0.7; if (/Shopee/.test(x)) ws[i] *= 2; });
    if (id === 'C1') o.forEach(function (x, i) { if (/wanita|muslim|Kecantikan|Skincare|Makeup|Perawatan/i.test(x)) ws[i] *= p.S2 === 'Wanita' ? 3 : 0.2; if (/pria/i.test(x)) ws[i] *= p.S2 === 'Pria' ? 4 : 0.1; });
    if (id === 'A13') o.forEach(function (x, i) { if (x === 'iPhone') ws[i] *= young ? 1.6 : 0.8; });
    if (id === 'SC1') { o = o.filter(function (x) { return !/^Tidak/.test(x); }); ws = ws.slice(0, o.length); }
    if (/^(S4|B2|AW1)$/.test(id)) { var keepI = []; o.forEach(function (x, i) { if (!/^Saya tidak berbelanja/.test(x)) keepI.push(i); }); ws = keepI.map(function (i) { return ws[i]; }); o = keepI.map(function (i) { return o[i]; }); }
    if (q.type === 'ma') {
      var k = Math.min(o.length, q.max || 3, 1 + Math.floor(r() * 3)), set = {}, out = [], guard = 0;
      while (out.length < k && guard++ < 50) { var x = wpick(o, ws); if (/^(Tidak (ada|satu)|Saya tidak)/.test(x) && out.length) continue; if (!set[x]) { set[x] = 1; out.push(x); if (/^(Tidak (ada|satu)|Saya tidak)/.test(x)) break; } }
      a[key] = out;
    } else a[key] = wpick(o, ws);
  });
  if (v === 'v2' && !a.SC1) a.SC1 = ['Fashion wanita'];
  a.QC1 = r() < 0.96 ? 'Biru' : pick(['Merah', 'Hijau', 'Kuning']);
  a.Z1 = r() < 0.55 ? 'Ya, bersedia' : 'Tidak';
  return a;
}
function simTarget_(v, info) { return v === 'custom' ? info.customId : v === 'onycha' ? info.onyId : v; }
function simPlan_(info) { var p = info && info.hanyaOny ? [] : SIM_PLAN.slice(); if (info && info.onyId) p.push({ v: 'onycha', n: SIM_ONY_N, from: 3000, wanita: 0.85 }); return p; }
/** Mulai simulasi: buat survei contoh (buatan Dashboard) & simpan rencana. */
function adminSimulasiMulai() {
  requireAdmin_();
  var info = simInfo_(); if (info && !info.selesai) return adminSimulasiStatus();
  if (info && info.selesai && !info.hanyaOny) throw new Error('Data simulasi sudah ada. Hapus dulu sebelum mengisi ulang.');
  var cs = adminBuilderSave({ name: 'Survei Skincare (Simulasi)', target: 3000, intro: 'Survei contoh untuk simulasi.', questions: [
    { id: 'Q1', text: 'Merek skincare apa yang paling sering Anda pakai?', type: 'single', options: ['Wardah', 'Skintific', 'Somethinc', 'Emina', 'Azarine', 'Scarlett', 'The Originote', 'Lainnya'].map(function (t) { return { t: t }; }) },
    { id: 'Q2', text: 'Di mana Anda biasanya membeli skincare?', type: 'multi', options: ['Shopee', 'TikTok Shop', 'Tokopedia', 'Watsons / Guardian', 'Minimarket', 'Official store brand'].map(function (t) { return { t: t }; }) },
    { id: 'Q3', text: 'Berapa pengeluaran skincare Anda per bulan?', type: 'single', options: ['< Rp100rb', 'Rp100–250rb', 'Rp250–500rb', '> Rp500rb'].map(function (t) { return { t: t }; }) }] }, true);
  setCustomStatus_(cs.id, 'Dibuka'); CUSTOM_MEMO_ = null;
  if (info && info.hanyaOny) { info.customId = cs.id; info.hanyaOny = false; info.panel = false; info.selesai = false; simSave_(info); }
  else simSave_({ customId: cs.id, step: 0, pos: {}, done: 0, selesai: false, mulai: new Date().toISOString(), oleh: viewer_() });
  return adminSimulasiStatus();
}
function adminSimulasiStatus() {
  requireAdmin_(); var info = simInfo_(), plan = simPlan_(info), total = plan.reduce(function (a, p) { return a + p.n; }, 0);
  return { ada: !!info, selesai: !!(info && info.selesai), done: info ? info.done : 0, total: total, panel: !!(info && info.panel), mulai: info ? info.mulai : '', onycha: !!(info && info.onyId), hanyaOny: !!(info && info.hanyaOny) };
}
/** Satu tahap: menulis SIM_BATCH jawaban sekaligus. Dipanggil berulang dari Dashboard sampai selesai. */
function adminSimulasiBatch() {
  requireAdmin_(); var info = simInfo_(); if (!info) throw new Error('Simulasi belum dimulai.');
  var lock = LockService.getScriptLock(); lock.waitLock(30000);
  try {
    var PL = simPlan_(info), plan = null, k; for (k = 0; k < PL.length; k++) { if ((info.pos[PL[k].v] || 0) < PL[k].n) { plan = PL[k]; break; } }
    if (!plan) { if (!info.panel) simFinish_(info); info.selesai = true; simSave_(info); return adminSimulasiStatus(); }
    var v = simTarget_(plan.v, info), cs = plan.v === 'custom' || plan.v === 'onycha' ? customById_(v) : null, onyQs = plan.v === 'onycha' ? cs.schema.questions : null;
    if (cs) ensureCustomTab_(cs);
    var s = sheet_(respTab_(v)), header = s.getRange(1, 1, 1, Math.max(1, s.getLastColumn())).getValues()[0].filter(String);
    var sname = cs ? cs.name : CONFIG.SURVEY_NAME, start = new Date('2026-10-01T08:00:00+07:00').getTime(), span = Math.max(3600e3, Date.now() - start);
    var objs = [], idx = info.cur && info.cur[plan.v] != null ? info.cur[plan.v] : plan.from, made = info.pos[plan.v] || 0;
    while (objs.length < SIM_BATCH && made < plan.n) {
      var p = simPerson_(idx++); if (plan.wanita === true && p.S2 !== 'Wanita') continue; if (plan.wanita && plan.wanita !== true && p.S2 !== 'Wanita' && simRng_(p.i * 13 + 7)() < plan.wanita) continue;
      var r = simRng_(p.i * 31 + plan.v.length * 1009 + 5);
      var a = plan.v === 'custom' || plan.v === 'onycha' ? simAnswers_('v1', p, r) : simAnswers_(plan.v, p, r);
      if (plan.v === 'onycha') { var keepO = {}; Object.keys(a).forEach(function (x) { if (/^(O1|Z1|Z2|Z3|QC1|S\d|A\d|provinsi|tipe_wilayah|jabodetabek)/.test(x)) keepO[x] = a[x]; }); a = keepO; var oa = simOnyAnswers_(onyQs, p, r); Object.keys(oa).forEach(function (x) { a[x] = oa[x]; }); }
      if (plan.v === 'custom') {   // survei buatan Dashboard: profil + 3 pertanyaan sendiri
        var keepP = {}; Object.keys(a).forEach(function (x) { if (/^(O1|Z1|Z2|Z3|QC1|S\d|A\d|provinsi|tipe_wilayah|jabodetabek)/.test(x)) keepP[x] = a[x]; }); a = keepP;
        a.Q1 = ['Wardah', 'Skintific', 'Somethinc', 'Emina', 'Azarine', 'Scarlett', 'The Originote', 'Lainnya'][Math.floor(Math.pow(r(), 1.5) * 8)];
        a.Q2 = [['Shopee', 'TikTok Shop', 'Tokopedia'][Math.floor(r() * 3)], ['Watsons / Guardian', 'Minimarket', 'Official store brand'][Math.floor(r() * 3)]];
        a.Q3 = ['< Rp100rb', 'Rp100–250rb', 'Rp250–500rb', '> Rp500rb'][Math.floor(Math.pow(r(), 1.3) * 4)];
      }
      var speed = r() < 0.03, att = a.QC1 === 'Biru';
      var status = !att ? 'Tidak valid - attention check' : speed ? 'Tidak valid - speeder' : 'Valid';
      if (a.A4M) a.A4 = deriveA4_(a);
      if (a.A18 === 'Kos / kamar sewa' && !a.A19) a.A19 = 'Sewa / kontrak (bulanan atau tahunan)';
      var ses = deriveSes_(a); if (ses) { a.pengeluaran_per_kapita = ses.perKapita; a.kelas_ekonomi = ses.kelas; a.ses = ses.ses; }
      var hp = segmenHp_(a); if (hp) a.segmen_hp = hp;
      var gen = generasi_(a.S0); if (gen) a.generasi = gen;
      var ts = new Date(start + Math.pow(r(), 0.8) * span), flat = flatten_(a);
      var row = { timestamp: ts, survei: sname, varian: varianLabel_(v), versi_kuesioner: 'simulasi', session_id: 'SIM-' + plan.v + '-' + p.i, status: status,
        durasi_detik: speed ? 60 + Math.floor(r() * 60) : plan.v === 'onycha' ? Math.round(560 + Math.pow(r(), 0.7) * 700) : Math.round(240 + Math.pow(r(), 0.7) * 600), kategori_1: a.C1 || '', kategori_2: '',
        attention_check: att ? 'Lulus' : 'Gagal', wa_normal: p.wa, ig_normal: p.ig, profil_dari_survei_sebelumnya: '', periode_giveaway: activePeriode_(cs), profil_diperbarui: ts,
        sumber: ['ig_story', 'linktree', 'ig_bio', 'langsung', 'wa'][Math.floor(Math.pow(r(), 1.4) * 5)], device_fp: '', user_agent: 'simulasi' };
      Object.keys(flat).forEach(function (x) { row[x] = flat[x]; });
      objs.push(row); made++;
    }
    var add = {}; objs.forEach(function (o) { Object.keys(o).forEach(function (x) { if (header.indexOf(x) < 0) add[x] = 1; }); });
    var addL = Object.keys(add);
    if (addL.length) { s.getRange(1, header.length + 1, 1, addL.length).setValues([addL]).setFontWeight('bold'); header = header.concat(addL); }
    var vals = objs.map(function (o) { return header.map(function (h) { return h in o ? o[h] : ''; }); });
    if (vals.length) s.getRange(s.getLastRow() + 1, 1, vals.length, header.length).setValues(vals);
    info.pos[plan.v] = made; info.cur = info.cur || {}; info.cur[plan.v] = idx; info.done = PL.reduce(function (t, x) { return t + (info.pos[x.v] || 0); }, 0);
    simSave_(info);
    return adminSimulasiStatus();
  } finally { lock.releaseLock(); }
}
// ---- simulasi survei contoh Onycha vs Zara (10.000 jawaban, pola dibuat masuk akal) ----
var SURVEY_TEMPLATES = __TEMPLATES__;
var SIM_ONY_N = 10000;
function simOnySchema_() {
  var t = SURVEY_TEMPLATES['onycha-zara'], qs = JSON.parse(JSON.stringify(t.questions));
  qs.forEach(function (q, i) { q.id = 'Q' + (i + 1); if (q.showIf) q.showIf.q = 'Q' + q.showIf.q; if (q.required == null) q.required = true; });
  return { name: 'Onycha vs Zara (Simulasi)', intro: t.intro, estimasi: t.estimasi, kupon: t.kupon, target: SIM_ONY_N, questions: qs };
}
function simOnyAnswers_(qs, p, r) {
  var age = 2026 - Number(p.S0), young = age < 27, loc = r(), a = {};
  var cl = function (x, lo, hi) { return Math.max(lo, Math.min(hi, Math.round(x))); };
  var nrm = function () { return (r() + r() + r() - 1.5) * 1.15; };
  var sc = function (m, lo, hi) { return String(cl(m + nrm(), lo || 1, hi || 5)); };
  var wp = function (o, ws) { var t = 0, k; for (k = 0; k < o.length; k++) t += ws[k] || 0; var x = r() * t; for (k = 0; k < o.length; k++) { x -= ws[k] || 0; if (x <= 0) return o[k]; } return o[o.length - 1]; };
  var mp = function (o, pr, max) { var out = o.filter(function (x, i) { return r() < (pr[i] || 0); }); if (max) { while (out.length > max) out.splice(Math.floor(r() * out.length), 1); } if (!out.length) out = [wp(o, pr)]; return out; };
  var O = function (n) { return qs[n - 1].options.map(function (x) { return x.t; }); };
  a.Q1 = wp(O(1), [young ? 3 : 2, 4, 5, 3, 0]);
  a.Q2 = mp(O(2), [0.7, young ? 0.6 : 0.25, 0.3, 0.25 + loc * 0.2, 0.2 + loc * 0.2, 0.45, 0.15, 0.05], 3);
  var inc = age < 23 ? 0 : age < 30 ? 1 : 2, Q3 = O(3);
  a.Q3 = wp(Q3, inc === 0 ? [4, 5, 2, 0.5, 0.1] : inc === 1 ? [1.5, 4, 4, 2, 0.4] : [1, 3, 4, 3, 1]);
  var pr = Q3.indexOf(a.Q3);
  a.Q4 = mp(O(4), [0.3 + inc * 0.2, 0.7, 0.35, young ? 0.5 : 0.2, 0.3, 0.3], 3);
  a.Q5 = wp(O(5), [1 + inc + loc * 2, 3, young ? 3 : 1.5, 1.5 + loc, young ? 2 : 1, 2]);
  var classy = /Klasik|Minimalis|Feminin/.test(a.Q5);
  a.Q6 = mp(O(6), [0.65 - pr * 0.08, 0.5 + pr * 0.06, young ? 0.35 : 0.15, 0.35, 0.3, 0.12 + pr * 0.04, 0.08 + loc * 0.15, 0.3], 3);
  var B = O(7), aw = { 'Zara': 0.88, 'H&M': 0.78, 'Uniqlo': 0.9, 'Mango': 0.5, 'Pull&Bear': 0.42, 'Onycha': 0.07 + loc * 0.2 + pr * 0.04 + (classy ? 0.07 : 0), 'Cotton Ink': 0.3 + loc * 0.15, 'This Is April': 0.25 + loc * 0.15, 'Buttonscarves': 0.45, 'Erigo': young ? 0.6 : 0.4 };
  a.Q7 = B.filter(function (b) { return r() < aw[b]; }); if (!a.Q7.length) a.Q7 = ['Uniqlo'];
  var buy = { 'Zara': 0.32 + pr * 0.08, 'H&M': 0.35, 'Uniqlo': 0.5, 'Mango': 0.25 + pr * 0.05, 'Pull&Bear': 0.25, 'Onycha': 0.16 + pr * 0.06 + loc * 0.14, 'Cotton Ink': 0.3, 'This Is April': 0.3, 'Buttonscarves': 0.25 + pr * 0.06, 'Erigo': 0.3 };
  a.Q8 = a.Q7.filter(function (b) { return r() < buy[b]; }); if (!a.Q8.length) a.Q8 = [O(8)[O(8).length - 1]];
  var kZ = a.Q7.indexOf('Zara') >= 0, bZ = a.Q8.indexOf('Zara') >= 0, kO = a.Q7.indexOf('Onycha') >= 0, bO = a.Q8.indexOf('Onycha') >= 0;
  if (bZ) a.Q9 = sc(3.7);
  if (kZ) { var zm = [3.3, 3.3, 4.2, 2.9, 3.6, 3.0]; for (var i = 0; i < 6; i++) a['Q' + (10 + i)] = sc(zm[i] + (bZ ? 0.3 : 0) - loc * 0.3); }
  if (bZ) a.Q16 = mp(O(16), [0.6, 0.35 + (1 - loc) * 0.2, 0.4, 0.35, 0.15, 0.3, 0.04], 3);
  if (kO) a.Q17 = wp(O(17), [5, 2.5, 2.5, 0.8, 0.8, 1.5, 0.3]);
  if (bO) a.Q18 = sc(4.2);
  if (kO) { var om = [4.1, 4.3, 4.0, 3.4, 3.9, 4.1]; for (var j = 0; j < 6; j++) a['Q' + (19 + j)] = sc(om[j] + (bO ? 0.35 : -0.2) + loc * 0.3 - (j === 3 ? (2 - pr) * 0.25 : 0)); }
  if (!bO) a.Q25 = kO ? mp(O(25), [0.55 - pr * 0.1, 0.25, 0.4, 0.3, 0.15, 0.2, 0.05], 3) : mp(O(25), [0.35, 0.5, 0.55, 0.15, 0.1, 0.25, 0.05], 3);
  var H = O(26), hO = [0.55, 0.5, 0.62, 0.55, 0.3, 0.6, 0.62], hZ = [0.25, 0.3, 0.18, 0.25, 0.45, 0.08, 0.2];
  for (var h = 0; h < 7; h++) {
    var po = kO ? hO[h] + loc * 0.15 + (bO ? 0.15 : 0) : 0.04, pz = kZ ? hZ[h] + (bZ ? 0.1 : 0) : 0.03;
    a['Q' + (26 + h)] = wp(H, [po, pz, kO && kZ ? 0.18 : 0.04, kO ? 0.1 : 0.7]);
  }
  var am = [3.6 + loc * 1.2, 3.0 + loc * 1.0, 2.8 + loc * 1.0 + pr * 0.2, 3.4 + (classy ? 0.4 : 0) + (young ? -0.3 : 0.2), 3.4 - loc * 1.2 + (young ? 0.3 : 0)];
  for (var s = 0; s < 5; s++) a['Q' + (33 + s)] = sc(am[s]);
  a.Q38 = mp(O(38), [0.5, 0.45 - pr * 0.05, 0.35 + (young ? 0.1 : 0), 0.3, young ? 0.35 : 0.2, 0.15 + loc * 0.2, 0.3, 0.03], 3);
  var ap = 3.1 + loc * 0.9 + (classy ? 0.5 : -0.2) + (/Kerja/.test(a.Q4.join()) ? 0.25 : 0);
  a.Q39 = sc(ap); a.Q40 = sc(Number(a.Q39) - 0.7 + pr * 0.2 + (bO ? 0.5 : 0));
  a.Q41 = wp(O(41), [pr < 1 ? 4 : 1, 3 + (pr < 2 ? 2 : 0), 2 + pr, 0.5 + pr * 0.7, pr > 3 ? 1.5 : 0.2]);
  a.Q42 = mp(O(42), [0.45, 0.4, 0.3 + (classy ? 0.15 : 0), 0.15 + loc * 0.3, 0.12 + loc * 0.3, 0.4], 2);
  if (r() < 0.35) a.Q43 = wp(['Modelnya selalu baru dan cepat berganti', 'Gampang dicari di mal', 'Lebih bergengsi kalau pakai merek luar', 'Sering ada sale besar', 'Ukurannya sudah pasti, tinggal coba di toko', 'Banyak pilihan model dalam satu toko'], [4, 3, 2, 2.5, 2, 2]);
  if (kO) a.Q44 = String(cl((bO ? 8.3 : 6.4) + loc * 1.5 + nrm() * 1.4, 0, 10));
  return a;
}
/** Tambahkan survei contoh Onycha vs Zara + 10.000 jawaban simulasi (bisa ditambahkan walau simulasi 20rb sudah ada). */
function adminSimulasiOnycha() {
  requireAdmin_();
  var info = simInfo_();
  if (info && info.onyId && customById_(info.onyId)) return adminSimulasiStatus();
  var cs = adminBuilderSave(simOnySchema_(), true);
  setCustomStatus_(cs.id, 'Ditutup'); CUSTOM_MEMO_ = null;   // tampil di Dashboard, tidak tampil ke responden
  ensureCustomTab_(customById_(cs.id));
  info = info || { step: 0, pos: {}, done: 0, mulai: new Date().toISOString(), oleh: viewer_(), panel: true, hanyaOny: true };
  info.onyId = cs.id; info.selesai = false; info.pos = info.pos || {}; info.pos.onycha = 0;
  simSave_(info);
  return adminSimulasiStatus();
}
/** Tahap akhir: Panel (yang bersedia dihubungi) & Daftar Blokir dari jawaban simulasi. */
function simFinish_(info) {
  MEMO_ = null; var rows = readAllRaw_().filter(function (r) { return String(r.session_id).indexOf('SIM-') === 0; });
  var byP = {}, blok = {};
  rows.forEach(function (r) {
    var k = String(r.wa_normal);
    if (/^Tidak valid/.test(r.status)) { if (!blok[k]) blok[k] = r; return; }
    if (r.status !== 'Valid' || r.Z1 !== 'Ya, bersedia') return;
    var o = byP[k] || (byP[k] = { rows: [] }); o.rows.push(r);
  });
  var p = sheet_(SH.PANEL), ph = p.getRange(1, 1, 1, p.getLastColumn()).getValues()[0];
  var missing = PANEL_COLS.map(function (c) { return c[0]; }).filter(function (n) { return ph.indexOf(n) < 0; });
  if (missing.length) { p.getRange(1, ph.length + 1, 1, missing.length).setValues([missing]).setFontWeight('bold'); ph = ph.concat(missing); }
  var n = 0, out = Object.keys(byP).map(function (k) {
    var rs = byP[k].rows.sort(function (a, b) { return new Date(a.timestamp) - new Date(b.timestamp); }), last = rs[rs.length - 1], merged = {};
    rs.forEach(function (r) { Object.keys(r).forEach(function (x) { if (r[x] !== '' && r[x] != null) merged[x] = r[x]; }); });
    n++;
    return ph.map(function (name) {
      var def = PANEL_COLS.filter(function (c) { return c[0] === name; })[0], src = def ? def[1] : null;
      if (name === 'panel_id') return 'SIM' + ('00000' + n).slice(-5);
      if (name === 'nomor_hp') return k;
      if (name === 'instagram') return '@' + last.ig_normal;
      if (name === 'tgl_bergabung') return rs[0].timestamp;
      if (name === 'update_terakhir') return last.timestamp;
      if (name === 'jumlah_survei') return rs.length;
      if (name === 'riwayat_survei') return rs.map(function (r) { return r.survei; }).join(' | ');
      if (name === 'sumber_pertama') return 'simulasi';
      if (name === 'status_kualitas_terakhir') return 'Valid';
      return src && merged[src] != null ? merged[src] : '';
    });
  });
  if (out.length) p.getRange(p.getLastRow() + 1, 1, out.length, ph.length).setValues(out);
  var b = blokDataRaw_(), bh = b.h, bl = Object.keys(blok).map(function (k) {
    var r = blok[k]; return bh.map(function (h) {
      return h === 'instagram' ? '@' + r.ig_normal : h === 'nomor_wa' ? "'" + k : h === 'jumlah_pelanggaran' ? 1 : h === 'pelanggaran_terakhir' ? r.timestamp : h === 'alasan_terakhir' ? (/speeder/.test(r.status) ? 'Mengisi terlalu cepat (speeder)' : 'Gagal pertanyaan cek (attention check)')
        : h === 'status' ? 'Diblokir' : h === 'jumlah_dibuka' ? 0 : h === 'keterangan' ? keterangan_('Diblokir') : h === 'buka_akses (centang)' ? false : h === 'sesi_tercatat' ? r.session_id : '';
    });
  });
  if (bl.length) b.s.getRange(b.s.getLastRow() + 1, 1, bl.length, bh.length).setValues(bl);
  // contoh penukaran kupon oleh responden simulasi
  var kat = katalog_().filter(function (x) { return x.aktif; }), earn = {}, tk = [], rr = simRng_(4242);
  rows.forEach(function (r) { if (r.status === 'Valid') { var k = String(r.ig_normal), e = earn[k] || (earn[k] = { wa: r.wa_normal, n: 0 }); e.n += kuponOf_(r._v); } });
  Object.keys(earn).forEach(function (ig) {
    if (rr() > 0.04) return;
    var e = earn[ig], ok = kat.filter(function (x) { return x.kupon <= e.n * 6 && x.stok > 0; }); if (!ok.length) return;   // simulasi: anggap kupon terkumpul dari beberapa periode
    var it = ok[Math.floor(rr() * ok.length)]; it.stok--;
    var st = ['Menunggu', 'Menunggu', 'Diproses', 'Dikirim', 'Dikirim', 'Ditolak'][Math.floor(rr() * 6)];
    tk.push([new Date(Date.now() - Math.floor(rr() * 14 * 864e5)), 'SIM' + tk.length, '@' + ig, "'" + e.wa, it.id, it.nama, it.kupon, st, st === 'Ditolak' ? 'Contoh simulasi' : '', 'simulasi', new Date()]);
    if (st === 'Ditolak') it.stok++;
  });
  if (tk.length) { var ts = tukarSheet_(); tk = tk.map(function (r) { while (r.length < TUKAR_COLS.length) r.push(''); return r; }); ts.getRange(ts.getLastRow() + 1, 1, tk.length, TUKAR_COLS.length).setValues(tk); kat.forEach(function (x) { katSheet_().getRange(x.row, 5).setValue(x.stok); }); }
  info.panel = true; info.nPanel = out.length; info.nBlok = bl.length; info.nTukar = tk.length; simSave_(info);
}
/** Hapus SEMUA data simulasi (jawaban, panel, blokir, pemenang, survei contoh). Data asli tidak tersentuh. */
function adminSimulasiHapus() {
  requireAdmin_(); var lock = LockService.getScriptLock(); lock.waitLock(30000);
  try { return simHapus_(); } finally { lock.releaseLock(); }
}
function simHapus_() {
  var info = simInfo_();
  {
    var res = { jawaban: 0, panel: 0, blokir: 0, pemenang: 0 };
    var strip = function (s, test) {
      if (!s || s.getLastRow() < 2) return 0;
      var lc = s.getLastColumn(), h = s.getRange(1, 1, 1, lc).getValues()[0], all = s.getRange(2, 1, s.getLastRow() - 1, lc).getValues();
      var keep = all.filter(function (r) { return !test(r, h); }); if (keep.length === all.length) return 0;
      s.getRange(2, 1, all.length, lc).clearContent();
      if (keep.length) s.getRange(2, 1, keep.length, lc).setValues(keep);
      return all.length - keep.length;
    };
    respTabs_().forEach(function (t) { res.jawaban += strip(sheet_(t[0]), function (r, h) { return String(r[h.indexOf('session_id')]).indexOf('SIM-') === 0; }); });
    res.panel = strip(sheet_(SH.PANEL), function (r, h) { return String(r[h.indexOf('panel_id')]).indexOf('SIM') === 0 || String(r[h.indexOf('nomor_hp')]).indexOf('0800') === 0 && String(r[h.indexOf('sumber_pertama')]) === 'simulasi'; });
    res.blokir = strip(sheet_(SH.BLOK), function (r, h) { return String(r[h.indexOf('sesi_tercatat')]).indexOf('SIM-') === 0 || String(r[h.indexOf('instagram')]).indexOf('@sim_uji_') === 0; });
    res.pemenang = strip(sheet_(SH.WIN), function (r, h) { return String(r[h.indexOf('session_id')]).indexOf('SIM-') === 0; });
    var back = {}; tukarRows_().forEach(function (r) { if (String(r.instagram).indexOf('@sim_uji_') === 0 && r.status !== 'Ditolak') back[r.hadiah_id] = (back[r.hadiah_id] || 0) + 1; });
    res.penukaran = strip(sheet_('Penukaran Hadiah'), function (r, h) { return String(r[h.indexOf('instagram')]).indexOf('@sim_uji_') === 0; });
    katalog_().forEach(function (x) { if (back[x.id]) katSheet_().getRange(x.row, 5).setValue(x.stok + back[x.id]); });
    if (info && info.customId && customById_(info.customId)) { try { builderDelete_(info.customId); } catch (e) {} }
    if (info && info.onyId && customById_(info.onyId)) { try { builderDelete_(info.onyId); } catch (e) {} }
    CUSTOM_MEMO_ = null; customSurveys_().forEach(function (c) { if (/\(Simulasi\)\s*$/.test(c.name)) { try { builderDelete_(c.id); } catch (e) {} } });
    PropertiesService.getScriptProperties().deleteProperty('SIM_INFO'); CUSTOM_MEMO_ = null;
    return res;
  }
}

// ====== SNAPSHOT: data Dashboard yang dihitung di belakang layar ======
// Membaca ±2 juta sel tiap kali Dashboard dibuka itu lambat. Snapshot menghitung Ringkasan, Laporan & Cross Tab
// (jawaban valid, semua waktu) tiap ±10 menit lewat trigger, dikompres (gzip) dan disimpan di tab tersembunyi
// "_Snapshot". Dashboard cukup membaca snapshot ini -> terbuka dalam hitungan detik.
// Tampilan dengan filter khusus (rentang waktu, "semua jawaban", saringan Laporan) tetap dihitung langsung.
var SNAP_TAB = '_Snapshot', SNAP_CHUNK = 45000, SNAP_MEMO_ = null;
function snapPack_(obj) { return Utilities.base64Encode(Utilities.gzip(Utilities.newBlob(JSON.stringify(obj), 'application/json')).getBytes()); }
function snapUnpack_(s) { return JSON.parse(Utilities.ungzip(Utilities.newBlob(Utilities.base64Decode(s), 'application/x-gzip')).getDataAsString()); }
function snapSheet_() { var s = sheet_(SNAP_TAB); if (!s) { s = ss_().insertSheet(SNAP_TAB); try { s.hideSheet(); } catch (e) {} } return s; }
function snapWrite_(items, meta) {
  var rows = [['__meta', 0, 'x' + JSON.stringify(meta)]];
  Object.keys(items).forEach(function (k) { var p = items[k]; for (var i = 0; i * SNAP_CHUNK < p.length; i++) rows.push([k, i, 'x' + p.slice(i * SNAP_CHUNK, (i + 1) * SNAP_CHUNK)]); });
  var s = snapSheet_(); s.clearContents(); s.getRange(1, 1, rows.length, 3).setValues(rows);
  SNAP_MEMO_ = null;
}
function snapRead_() {
  if (SNAP_MEMO_) return SNAP_MEMO_;
  var s = sheet_(SNAP_TAB); if (!s || s.getLastRow() < 1) return null;
  // hanya kolom kunci yang dibaca dulu (kecil); isi data dibaca per kunci saat diperlukan
  var k = s.getRange(1, 1, s.getLastRow(), 2).getValues(), idx = {};
  k.forEach(function (r, i) { if (!r[0] || r[0] === '__meta') return; var e = idx[r[0]] || (idx[r[0]] = { start: i + 1, n: 0 }); e.n++; });
  var m = String(s.getRange(1, 3).getValue() || '').slice(1); if (!m) return null;
  var o = { meta: JSON.parse(m), idx: idx, obj: {}, cache: {} };
  SNAP_MEMO_ = o; return o;
}
/** Tambahkan item ke snapshot yang sudah ada (tanpa membangun ulang semuanya). */
function snapAppend_(items) {
  var lock = LockService.getScriptLock(); if (!lock.tryLock(5000)) return;
  try {
    var o = snapRead_(); if (!o) return;
    var rows = []; Object.keys(items).forEach(function (k) { if (o.idx[k]) return; var p = items[k]; for (var c = 0; c * SNAP_CHUNK < p.length; c++) rows.push([k, c, 'x' + p.slice(c * SNAP_CHUNK, (c + 1) * SNAP_CHUNK)]); });
    if (!rows.length) return;
    var sh = snapSheet_(); sh.getRange(sh.getLastRow() + 1, 1, rows.length, 3).setValues(rows); SNAP_MEMO_ = null;
  } finally { lock.releaseLock(); }
}
function snapPacked_(key) {
  var o = snapRead_(); if (!o || !o.idx[key]) return null;
  if (!(key in o.cache)) { var e = o.idx[key]; o.cache[key] = sheet_(SNAP_TAB).getRange(e.start, 3, e.n, 1).getValues().map(function (r) { return String(r[0]).slice(1); }).join(''); }
  return o.cache[key];
}
function snapGet_(key) { var o = snapRead_(); if (!o) return null; if (!(key in o.obj)) { var p = snapPacked_(key); o.obj[key] = p ? snapUnpack_(p) : null; } return o.obj[key]; }
/** Tanda perubahan data yang murah dihitung (jumlah baris tiap tab + pengaturan periode/ronde/panel). */
function snapSig_() {
  var n = respTabs_().map(function (t) { var s = sheet_(t[0]); return s ? s.getLastRow() : 0; }).join(',');
  var p = sheet_(SH.PANEL), b = sheet_(SH.BLOK);
  return n + '|' + (p ? p.getLastRow() : 0) + '|' + (b ? b.getLastRow() : 0) + '|' + set_('PERIODE_LIST') + set_('PERIODE_KE') + set_('PERIODE_TAHUN') + set_('RONDE_SURVEI') + surveyList_().map(function (x) { return x.v + x.status; }).join(',');
}
// Snapshot dibangun BERTAHAP: tiap bagian (ringkasan, tiap survei, gabungan, indeks) dihitung terpisah & disimpan
// sementara di tab "_SnapStage". Satu eksekusi Apps Script dibatasi 6 menit, jadi dengan data puluhan ribu baris
// pekerjaan dipecah ke beberapa eksekusi; snapshot lama tetap dipakai sampai yang baru selesai.
var SNAP_STAGE = '_SnapStage', SNAP_BUDGET_MS = 200e3;
function snapParts_() { return ['summary'].concat(surveyList_().filter(function (x) { return x.status !== 'Draf'; }).map(function (x) { return 'sv:' + x.v; }), ['ct:all', 'rep:all', 'idx', 'panel']); }
function snapJob_() { try { return JSON.parse(PropertiesService.getScriptProperties().getProperty('SNAP_JOB') || 'null'); } catch (e) { return null; } }
function snapJobSave_(j) { var pr = PropertiesService.getScriptProperties(); if (j) pr.setProperty('SNAP_JOB', JSON.stringify(j)); else pr.deleteProperty('SNAP_JOB'); }
function snapStageSheet_() { var s = sheet_(SNAP_STAGE); if (!s) { s = ss_().insertSheet(SNAP_STAGE); try { s.hideSheet(); } catch (e) {} } return s; }
function snapPart_(part) {
  var items = {}, per = activePeriode_(null);
  if (part === 'summary') { var sm = summaryData_(per); sm.periode = per; sm.periods = periods_().map(function (p) { return p.label; }); sm.activePeriod = per; items.summary = snapPack_(sm); }
  else if (part.indexOf('sv:') === 0) {
    var v = part.slice(3), cd = ctData_(v, 'Valid', null, null); cd.meta.range = 'Semua waktu'; delete cd._wa; delete cd._ts;
    items['ct:' + v] = snapPack_(cd); items['rep:' + v] = snapPack_(adminReportCore_(v, { status: 'Valid' }));
  } else if (part === 'ct:all') {
    var all = ctDataAll_('Valid', null, null, true), keys = all._wa; delete all._wa; all.meta.range = 'Semua waktu';
    items['ct:all'] = snapPack_(all); items['wa:all'] = snapPack_(keys); items._n = all.meta.n;
  } else if (part === 'rep:all') items['rep:all'] = snapPack_(adminReportAll_({ status: 'Valid' }));
  else if (part === 'panel') { var pd = panelDataLive_(); items.panel = snapPack_(pd); items.pcols = snapPack_(panelColumns_(pd)); }
  else if (part === 'idx') {
    // indeks akun IG -> survei yang sudah diisi (untuk halaman depan & cek username yang cepat)
    var igx = {}, wax = {};
    readAll_().forEach(function (r) {
      var n = String(r.ig_normal || ''); if (n) (igx[n] = igx[n] || []).push([r._v, r.ronde || 1, r.status === 'Valid' ? 1 : 0, new Date(r.timestamp).getTime() || 0, periodeOf_(r), r.S1 && r.wa_normal && !/^(Tidak valid|Diblokir)/.test(String(r.status)) ? 1 : 0, String(r.kategori_1 || '')]);
      var w = String(r.wa_normal || ''); if (w) (wax[w] = wax[w] || []).push([r._v, r.ronde || 1]);
    });
    items.ig = snapPack_(igx); items.wa = snapPack_(wax);
  }
  return items;
}
/** Satu langkah pembangunan snapshot. Mengembalikan {done, step, total, meta?}. */
function snapStep_(budget) {
  var t0 = Date.now(), j = snapJob_(), lim = budget || SNAP_BUDGET_MS;
  if (!j || Date.now() - (j.t || 0) > 3 * 3600e3) { j = { parts: snapParts_(), i: 0, at: new Date().toISOString(), sig: snapSig_(), ms: 0, n: 0, t: Date.now() }; snapStageSheet_().clearContents(); }
  var st = snapStageSheet_();
  while (j.i < j.parts.length && (j.i === 0 || Date.now() - t0 < lim)) {
    var it = cached_(function () { return snapPart_(j.parts[j.i]); }), rows = [];
    if (it._n != null) { j.n = it._n; delete it._n; }
    Object.keys(it).forEach(function (k) { var p = it[k]; for (var c = 0; c * SNAP_CHUNK < p.length; c++) rows.push([k, c, 'x' + p.slice(c * SNAP_CHUNK, (c + 1) * SNAP_CHUNK)]); });
    if (rows.length) st.getRange(st.getLastRow() + 1, 1, rows.length, 3).setValues(rows);
    j.i++; j.t = Date.now(); snapJobSave_(j);
    if (Date.now() - t0 > lim * 0.6) break;   // bagian berikutnya bisa berat (gabungan) -> lanjut di eksekusi baru
  }
  j.ms += Date.now() - t0;
  if (j.i < j.parts.length) { snapJobSave_(j); return { done: false, step: j.i, total: j.parts.length }; }
  // selesai: pindahkan hasil ke _Snapshot sekaligus
  var lr = st.getLastRow(), staged = lr ? st.getRange(1, 1, lr, 3).getValues() : [], rowsAt = {};
  respTabs_().forEach(function (t) { var sh = sheet_(t[0]); rowsAt[t[0]] = sh ? sh.getLastRow() : 0; });
  var meta = { at: j.at, active: activePeriode_(null), ms: j.ms, n: j.n, sig: j.sig, rows: rowsAt };
  var out = [['__meta', 0, 'x' + JSON.stringify(meta)]].concat(staged), sn = snapSheet_(); sn.clearContents(); sn.getRange(1, 1, out.length, 3).setValues(out);
  SNAP_MEMO_ = null; st.clearContents(); snapJobSave_(null); cacheDel_('snap:meta');
  return { done: true, step: j.parts.length, total: j.parts.length, meta: meta };
}
/** Kompatibel: bangun snapshot penuh dalam satu eksekusi (dipakai tes & data kecil). */
function snapBuild_() { snapJobSave_(null); var r; do { r = snapStep_(1e12); } while (!r.done); return r.meta; }
function snapLanjut() { try { ScriptApp.getProjectTriggers().forEach(function (t) { if (t.getHandlerFunction() === 'snapLanjut') ScriptApp.deleteTrigger(t); }); } catch (e) {} autoSnapshot(true); }
function snapJadwalLanjut_() { try { ScriptApp.newTrigger('snapLanjut').timeBased().after(60 * 1000).create(); } catch (e) {} }
/** Trigger tiap 10 menit (dipasang otomatis saat Dashboard dibuka). */
function autoSnapshot() {
  try { tugasSekali_(); } catch (e) {}
  try { periodeAutoSave_(); } catch (e) {}
  var lock = LockService.getScriptLock(); if (!lock.tryLock(1000)) return;
  try {
    if (!snapJob_()) { var o = snapRead_(); if (o && o.idx.panel && (Date.now() - new Date(o.meta.at).getTime() < 10 * 60e3 || o.meta.sig === snapSig_())) return; }   // snapshot versi lama (tanpa data Panel) -> bangun ulang   // tidak ada data baru -> lewati (hemat kuota)
    var r = snapStep_(); if (!r.done) snapJadwalLanjut_();
  } finally { lock.releaseLock(); }
}
// ====== TUGAS SEKALI JALAN (dijalankan otomatis oleh trigger, sekali saja per tugas) ======
// Dipakai untuk pekerjaan pemeliharaan yang diminta admin tanpa harus klik di Dashboard.
var TUGAS_SEKALI = [
  { id: '2026-12-18-label-frekuensi', run: function () {
    // pilihan S5 diganti namanya (arti sama): 'Kurang dari 1 kali per bulan' -> 'Belum tentu 1 kali dalam sebulan', agar data lama & baru terbaca sebagai satu kelompok
    var OLD = 'Kurang dari 1 kali per bulan', NEW = 'Belum tentu 1 kali dalam sebulan', n = 0;
    SpreadsheetApp.getActive().getSheets().forEach(function (s) {
      var lr = s.getLastRow(), lc = s.getLastColumn(); if (lr < 2 || !lc) return;
      s.getRange(1, 1, 1, lc).getValues()[0].forEach(function (h, i) {
        h = String(h); if (!/(^|:)S5$/.test(h) && h !== 'frekuensi_belanja_online') return;
        n += s.getRange(2, i + 1, lr - 1, 1).createTextFinder(OLD).matchEntireCell(true).replaceAllWith(NEW) || 0;
      });
    });
    return ['Label frekuensi belanja diperbarui: ' + n + ' sel'];
  } },
  { id: '2026-12-18-label-di-bawah', run: function () {
    // opsi "Tidak satu pun ..." kini tampil paling atas, teksnya "di atas" -> "di bawah" (arti sama); jawaban lama ikut diganti agar terbaca satu kelompok
    var MAP = [['Tidak satu pun dari pilihan di atas', 'Tidak satu pun dari pilihan di bawah'], ['Tidak membeli satu pun dari kategori di atas', 'Tidak membeli satu pun dari kategori di bawah'], ['Tidak satu pun dari merek di atas', 'Tidak satu pun dari merek di bawah']], n = 0;
    SpreadsheetApp.getActive().getSheets().forEach(function (s) {
      var lr = s.getLastRow(), lc = s.getLastColumn(); if (lr < 2 || !lc) return;
      var r = s.getRange(2, 1, lr - 1, lc);
      MAP.forEach(function (m) { n += r.createTextFinder(m[0]).matchCase(true).replaceAllWith(m[1]) || 0; });
    });
    return ['Label "di atas" -> "di bawah" diperbarui: ' + n + ' sel'];
  } },
  { id: '2026-11-03-bersihkan-simulasi', run: function () {
    var r = simHapus_();   // jawaban, panel, blokir, pemenang, penukaran & survei contoh yang ditandai simulasi
    CUSTOM_MEMO_ = null;
    customSurveys_().forEach(function (c) { if (/^Survei Fashion: Brand Lokal vs Internasional$/i.test(c.name)) { try { builderDelete_(c.id); r.surveiContoh = (r.surveiContoh || 0) + 1; } catch (e) {} } });
    return r;
  } },
  { id: '2026-11-11-hapus-survei-tambahan', run: function () {
    // hanya 2 survei utama (Semua Kategori & Fashion Wanita) yang dipertahankan; survei buatan Dashboard dihapus (yang sudah ada jawaban diarsipkan, datanya tetap di Sheet)
    var hasil = []; CUSTOM_MEMO_ = null;
    customSurveys_().forEach(function (c) { if (c.status === 'Diarsipkan') return; try { var r = builderDelete_(c.id); hasil.push(c.name + (r.archived ? ' (diarsipkan)' : ' (dihapus)')); } catch (e) { hasil.push(c.name + ' gagal: ' + e.message); } CUSTOM_MEMO_ = null; });
    return hasil;
  } },
  { id: '2026-11-17-kembalikan-survei', run: function () {
    // batal handover: survei Gaya Berpenampilan, Live Shopping, Promosi (dibuka) & Konten & Hook (draf) dikembalikan. Yang diarsipkan dibuka lagi (jawaban lama tetap tersambung), yang terhapus dibuat ulang dari template.
    var hasil = [];
    [['gaya-penampilan', true], ['live-shopping', true], ['promosi', true], ['konten-hook', false]].forEach(function (x) {
      var t = SURVEY_TEMPLATES[x[0]]; CUSTOM_MEMO_ = null;
      var ada = customSurveys_().filter(function (c) { return c.name.toLowerCase() === t.name.toLowerCase(); })[0];
      try {
        if (ada) { if (ada.status === 'Diarsipkan') { setCustomStatus_(ada.id, x[1] ? 'Dibuka' : 'Draf'); hasil.push(t.name + ' (dibuka lagi dari arsip)'); } else hasil.push(t.name + ' (sudah ada)'); return; }
        var sch = { name: t.name, intro: t.intro, estimasi: t.estimasi, kupon: t.kupon, target: 300, autoClose: true, giveaway: true, profile: true, screenIndustri: true, attention: true, gender: 'all', questions: templateQs_(t, 'Q') };
        try { sch.hadiah = (CONFIG.HADIAH_UTAMA ? [{ nama: CONFIG.HADIAH_UTAMA, nilai: '' }] : []).concat((CONFIG.HADIAH || []).map(function (h) { h = String(h || ''); var m = h.match(/Rp\s?([\d.]+)/i); return { nama: h.replace(/\s*Rp\s?[\d.]+\s*/i, ' ').replace(/\s{2,}/g, ' ').trim(), nilai: m ? Number(m[1].replace(/\./g, '')) : '' }; })); } catch (e) {}
        var r = builderSave_(sch, x[1], 'otomatis'); hasil.push(t.name + ' (' + r.status + ')');
      } catch (e) { hasil.push(t.name + ' gagal: ' + e.message); }
    });
    CUSTOM_MEMO_ = null; return hasil;
  } },
  { id: '2026-11-26-survei-profil', run: function () {
    // Survei Profil: wajib diisi responden baru sebelum survei lain (pengaturan SURVEI_PROFIL)
    var t = SURVEY_TEMPLATES['profil']; CUSTOM_MEMO_ = null;
    var ada = customSurveys_().filter(function (c) { return c.name.toLowerCase() === t.name.toLowerCase() && c.status !== 'Diarsipkan'; })[0], id;
    if (ada) id = ada.id;
    else {
      var sch = { name: t.name, intro: t.intro, estimasi: t.estimasi, kupon: t.kupon, target: 50000, autoClose: false, giveaway: true, profile: true, screenIndustri: true, attention: true, gender: 'all', questions: templateQs_(t, 'Q') };
      try { sch.hadiah = (CONFIG.HADIAH_UTAMA ? [{ nama: CONFIG.HADIAH_UTAMA, nilai: '' }] : []).concat((CONFIG.HADIAH || []).map(function (h) { h = String(h || ''); var m = h.match(/Rp\s?([\d.]+)/i); return { nama: h.replace(/\s*Rp\s?[\d.]+\s*/i, ' ').replace(/\s{2,}/g, ' ').trim(), nilai: m ? Number(m[1].replace(/\./g, '')) : '' }; })); } catch (e) {}
      id = builderSave_(sch, true, 'otomatis').id;
    }
    saveSettings_({ SURVEI_PROFIL: id }); CUSTOM_MEMO_ = null;
    return ['Survei Profil aktif (' + id + ')'];
  } },
  { id: '2026-12-14-tutup-ikut-periode', run: function () {
    // tanggal tutup survei masih 31 Des 2026 (akhir periode lama) -> ikut akhir periode aktif
    var ap = activePeriodObj_(); if (!ap || !ap.selesai || ap.selesai <= '2026-12-31') return ['tidak perlu: periode aktif ' + (ap ? ap.selesai : '-')];
    return syncTutup_('2026-12-31', ap.selesai);
  } },
  { id: '2026-12-14-tanpa-tutup-otomatis', run: function () {
    // survei MIL Gift Club tidak ditutup otomatis lagi; tanggal "Hingga" mengikuti periode giveaway yang berjalan
    var hasil = [], o = {};
    ['V1', 'V2'].forEach(function (k) { if (set_('TUTUP_' + k)) { o['TUTUP_' + k] = ''; hasil.push(k); } });
    if (Object.keys(o).length) saveSettings_(o);
    CUSTOM_MEMO_ = null;
    customSurveys_().forEach(function (c) {
      var sc = c.schema || {}; if (c.status === 'Diarsipkan' || (sc.brand && sc.brand.mode === 'client') || !sc.tutup) return;
      var st = c.status === 'Ditutup' && closed_(sc.tutup) ? 'Dibuka' : c.status;   // yang tertutup karena tanggal lewat dibuka lagi
      sc.tutup = ''; writeCustom_(c.row, { id: c.id, name: c.name, status: st, target: c.target, tab: c.tab, by: c.by, created: c.created, editedBy: 'otomatis', edited: new Date(), schema: sc }); hasil.push(c.name);
    });
    CUSTOM_MEMO_ = null; try { cacheDel_('custom:list'); } catch (e) {}
    hasil.push(periodeAutoSave_() || 'periode tetap');
    return hasil;
  } },
  { id: '2026-12-14-periode1-dua-survei', run: function () {
    // Periode 1: hanya Semua Kategori & Fashion Wanita yang aktif; survei lain (termasuk Survei Profil) dinonaktifkan, tidak dihapus
    var hasil = []; CUSTOM_MEMO_ = null;
    customSurveys_().forEach(function (c) { if (c.status === 'Dibuka') { setCustomStatus_(c.id, 'Ditutup'); hasil.push(c.name); } });
    var o = {}; ['V1', 'V2'].forEach(function (k) { if (!bool_(set_('SURVEY_OPEN_' + k))) o['SURVEY_OPEN_' + k] = true; }); if (Object.keys(o).length) { saveSettings_(o); hasil.push('membuka ' + Object.keys(o).join(',')); }
    CUSTOM_MEMO_ = null; try { cacheDel_('custom:list'); } catch (e) {}
    return hasil;
  } }
];
/** Pertanyaan template -> pertanyaan survei: id berurutan (prefix + nomor), showIf & {#n} di teks memakai id tsb. */
function templateQs_(t, prefix) {
  var qs = JSON.parse(JSON.stringify(t.questions)), id = function (n) { return prefix + n; };
  qs.forEach(function (q, i) { q.id = id(i + 1); if (q.showIf) q.showIf.q = id(q.showIf.q); if (q.required == null) q.required = true; q.text = String(q.text).replace(/\{#(\d+)\}/g, function (m, k) { return '{' + id(k) + '}'; }); });
  return qs;
}
function tugasPending_() { var done = {}; try { done = JSON.parse(PropertiesService.getScriptProperties().getProperty('TUGAS_SELESAI') || '{}'); } catch (e) {} return TUGAS_SEKALI.some(function (t) { return !done[t.id]; }); }
/** Dashboard dibuka & ada tugas tertunda -> jadwalkan trigger 1 menit lagi (sekali per 10 menit). */
function tugasJadwal_() {
  if (!tugasPending_()) return; var pr = PropertiesService.getScriptProperties(), last = Number(pr.getProperty('TUGAS_JADWAL') || 0);
  if (Date.now() - last < 10 * 60e3) return; pr.setProperty('TUGAS_JADWAL', String(Date.now())); snapJadwalLanjut_();
}
function tugasSekali_() {
  var pr = PropertiesService.getScriptProperties(), done = {}; try { done = JSON.parse(pr.getProperty('TUGAS_SELESAI') || '{}'); } catch (e) {}
  var todo = TUGAS_SEKALI.filter(function (t) { return !done[t.id]; }); if (!todo.length) return;
  var lock = LockService.getScriptLock(); if (!lock.tryLock(1000)) return;
  try {
    CUSTOM_NOCACHE_ = true;
    todo.forEach(function (t) {
      var res; try { res = t.run(); done[t.id] = { at: new Date().toISOString(), ok: true, hasil: res }; } catch (e) { done[t.id] = { at: new Date().toISOString(), ok: false, error: String(e && e.message || e) }; }
      pr.setProperty('TUGAS_SELESAI', JSON.stringify(done));
    });
    cacheDel_('custom:list'); cacheDel_('set:all'); MEMO_ = null; SNAP_MEMO_ = null;
  } finally { lock.releaseLock(); }
}
/** Status tugas pemeliharaan (untuk dicek admin). */
function adminTugasStatus() { requireAdmin_('baca'); try { return JSON.parse(PropertiesService.getScriptProperties().getProperty('TUGAS_SELESAI') || '{}'); } catch (e) { return {}; } }
function ensureSnapTrigger_() {
  var pr = PropertiesService.getScriptProperties(), last = Number(pr.getProperty('SNAP_TRIG_CEK') || 0);
  if (Date.now() - last < 3600e3) return;
  pr.setProperty('SNAP_TRIG_CEK', String(Date.now()));
  try { if (!ScriptApp.getProjectTriggers().some(function (t) { return t.getHandlerFunction() === 'autoSnapshot'; })) ScriptApp.newTrigger('autoSnapshot').timeBased().everyMinutes(15).create(); } catch (e) {}
}
/** Tombol "Perbarui data sekarang" di Dashboard. */
/** Tombol "Perbarui data sekarang": satu langkah per panggilan; Dashboard memanggil berulang sampai done. */
function adminSnapshotRebuild(lanjut) {
  requireAdmin_('baca'); var lock = LockService.getScriptLock(); if (!lock.tryLock(20000)) return { done: false, step: 0, total: 0, sibuk: true };
  try { if (!lanjut) snapJobSave_(null); var r = snapStep_(); ensureSnapTrigger_(); return r; } finally { lock.releaseLock(); }
}
function snapInfo_() { var o = snapRead_(); return o ? { at: o.meta.at, ms: o.meta.ms } : null; }

// ====== HALAMAN DEPAN (satu link untuk semua survei) ======
/** Daftar survei MIL Gift Club yang dibuka + status sudah/belum diisi oleh akun IG ini (ronde berjalan). */
function hubList(ig) {
  return cached_(function () {
    var n = normIg_(ig), acc = n ? accessFast_(n, '') : { state: 'ok' }, per = activePeriode_(null), done = {}, kp = {};
    var fx = n ? igIndex_(n) : [];
    var earned = {};   // saldo: tiap jawaban valid (per survei per ronde) bernilai kupon survei itu
    if (fx) fx.forEach(function (x) { if (x[1] === rondeNow_(x[0])) done[x[0]] = x[2] ? 'Valid' : 'Masuk'; if (x[2] && x[4] === per) kp[x[0]] = 1; if (x[2]) earnAdd_(earned, x[0], x[1], x[3]); });
    else igRows_(n).forEach(function (r) { if (r.ronde === rondeNow_(r._v)) done[r._v] = r.status || 'Masuk'; if (r.status === 'Valid' && periodeOf_(r) === per) kp[r._v] = 1; if (r.status === 'Valid') earnAdd_(earned, r._v, r.ronde, r.timestamp); });
    var PF = profilSurvey_(), known = n ? (fx ? fx.some(function (x) { return x[5]; }) : !!profileRow_(igRows_(n), n)) : false;
    var needProfil = !!(PF && n && !known && !profilTried_(fx, fx ? null : igRows_(n), PF.v));
    var list = surveyList_().filter(function (x) {
      if (!x.open || x.status === 'Draf') return false;
      if (PF && x.v === PF.v && n && known && !done[x.v]) return false;   // sudah punya profil -> Survei Profil tidak perlu ditampilkan
      var c = x.custom ? customById_(x.v) : null;
      return !(c && c.schema && (c.schema.giveaway === false || (c.schema.brand && c.schema.brand.mode === 'client')));
    }).map(function (x) {
      var c = x.custom ? customById_(x.v) : null, est = c ? Number(c.schema.estimasi) || Math.max(3, Math.round((c.schema.questions || []).length * 0.4) + (c.schema.profile === false ? 1 : 3)) : x.v === 'v2' ? 6 : 7;
      return { v: x.v, name: x.name, est: est, link: x.link, profil: !!(PF && x.v === PF.v), done: !!done[x.v], valid: done[x.v] === 'Valid', kupon: !!kp[x.v], nilai: kuponOf_(x.v), ronde: x.ronde || 1,
        desc: c ? (String(c.schema.intro || '').slice(0, 140) || 'Survei singkat dari MIL Gift Club.') : x.v === 'v2' ? 'Khusus wanita: belanja fashion, tas & aksesori, dan hijab.' : 'Kebiasaan belanja online kamu di berbagai kategori.' };
    });
    if (PF) list.sort(function (a, b) { return (b.profil ? 1 : 0) - (a.profil ? 1 : 0); });
    return { ok: true, ig: n ? '@' + n : '', kuponAktif: kuponAktif_(), needProfil: needProfil, profil: PF, blocked: acc.state !== 'ok' ? { state: acc.state, until: acc.until ? fmt_(acc.until) : '', email: set_('EMAIL_BUKA_AKSES') } : null,
      list: list, kupon: acc.state === 'ok' ? Object.keys(kp).reduce(function (t, v) { return t + kuponOf_(v); }, 0) : 0, periode: per,
      saldo: n && acc.state === 'ok' ? kuponSaldoFast_(n, earned) : null, katalog: katalogFast_(),
      tukar: n ? tukarMine_(n).slice().reverse().map(function (t) { var o = JSON.parse(JSON.stringify(t)); o.resi = ''; if (o.kurir) o.kurir.lacak = ''; return o; }) : [] };   // resi & link lacak hanya setelah verifikasi 4 digit WA
  });
}

// ====== KUPON & KATALOG HADIAH (gamifikasi) ======
// Nilai kupon per survei: 1 = pendek, 2 = panjang, 3 = sangat panjang (diatur di Pengaturan / pembuat survei).
function kuponOf_(v) {
  if (v === 'v1' || v === 'v2') return Math.max(1, Math.min(3, num_(v === 'v2' ? 'KUPON_V2' : 'KUPON_V1') || 2));
  var c = customById_(v); if (!c) return 1;
  var k = Number(c.schema.kupon); if (k >= 1) return Math.min(3, Math.round(k));
  var est = Number(c.schema.estimasi) || Math.max(3, Math.round((c.schema.questions || []).length * 0.4) + (c.schema.profile === false ? 1 : 3));
  return est <= 5 ? 1 : est <= 10 ? 2 : 3;
}
var KAT_COLS = ['id', 'nama', 'brand', 'kupon', 'stok', 'gambar', 'deskripsi', 'aktif'];
var TUKAR_COLS = ['waktu', 'id_penukaran', 'instagram', 'nomor_wa', 'hadiah_id', 'hadiah', 'kupon', 'status', 'catatan', 'diproses_oleh', 'diperbarui',
  'nama_penerima', 'hp_penerima', 'alamat', 'kota', 'kode_pos', 'batas_kirim', 'tgl_kirim', 'no_resi', 'tag_status', 'tag_link', 'tag_dicek', 'bonus_kupon', 'kurir', 'link_lacak'];
function kurirList_() { try { var l = JSON.parse(String(set_('KURIR_LIST') || '[]')); if (l.length) return l; } catch (e) {} return [{ kode: 'lain', nama: 'Lainnya', warna: '#6B7280', lacak: '', logo: '' }]; }
function kurirOf_(k) { k = String(k || ''); return kurirList_().filter(function (x) { return x.kode === k || x.nama === k; })[0] || (k ? { kode: k, nama: k, warna: '#6B7280', lacak: '', logo: '' } : null); }
var PENERIMA_COLS = ['instagram', 'nomor_wa', 'nama', 'no_hp', 'alamat', 'kota', 'kode_pos', 'dibuat', 'diperbarui'];
var TAG_OK = 'Terverifikasi';
var KAT_CONTOH = [['Sandal Crabus', 'Crabus', 30, 20, 'Sandal nyaman untuk sehari-hari.'], ['Piring Opus One', 'Opus One', 40, 15, 'Piring keramik untuk meja makan.'],
  ['Voucher belanja Rp25.000', '', 10, 100, 'Voucher belanja online.'], ['Voucher belanja Rp50.000', '', 18, 60, 'Voucher belanja online.'], ['Saldo e-wallet Rp100.000', '', 35, 30, 'GoPay / OVO / DANA / ShopeePay.'],
  ['Tumbler', '', 15, 40, 'Tumbler stainless 500 ml.'], ['Totebag kanvas', '', 12, 50, 'Totebag kanvas serbaguna.'], ['Hampers camilan', '', 25, 25, 'Aneka camilan pilihan.'],
  ['Paket skincare', '', 45, 15, 'Paket perawatan wajah.'], ['Earbuds TWS', '', 60, 10, 'Earbuds nirkabel.']];
function katSheet_() {
  var s = sheet_('Katalog Hadiah');
  if (!s) { s = ss_().insertSheet('Katalog Hadiah'); s.getRange(1, 1, 1, KAT_COLS.length).setValues([KAT_COLS]).setFontWeight('bold');
    s.getRange(2, 1, KAT_CONTOH.length, KAT_COLS.length).setValues(KAT_CONTOH.map(function (x, i) { return ['H' + ('00' + (i + 1)).slice(-3), x[0], x[1], x[2], x[3], '', x[4], true]; })); }
  return s;
}
function tukarSheet_() {
  var s = sheet_('Penukaran Hadiah'); if (!s) { s = ss_().insertSheet('Penukaran Hadiah'); s.getRange(1, 1, 1, TUKAR_COLS.length).setValues([TUKAR_COLS]).setFontWeight('bold'); return s; }
  if (s.getLastColumn() < TUKAR_COLS.length) s.getRange(1, 1, 1, TUKAR_COLS.length).setValues([TUKAR_COLS]).setFontWeight('bold');   // kolom baru (data penerima, pengiriman, konten tag)
  return s;
}
function penerimaSheet_() { var s = sheet_('Data Penerima'); if (!s) { s = ss_().insertSheet('Data Penerima'); s.getRange(1, 1, 1, PENERIMA_COLS.length).setValues([PENERIMA_COLS]).setFontWeight('bold'); } return s; }
function penerimaOf_(n) {
  var s = penerimaSheet_(); if (s.getLastRow() < 2) return null;
  var v = s.getRange(2, 1, s.getLastRow() - 1, PENERIMA_COLS.length).getValues();
  for (var i = v.length - 1; i >= 0; i--) if (String(v[i][0]).replace(/^@/, '') === n) { var o = { _row: i + 2 }; PENERIMA_COLS.forEach(function (k, j) { o[k] = v[i][j]; }); o.no_hp = String(o.no_hp).replace(/^'/, ''); o.kode_pos = String(o.kode_pos).replace(/^'/, ''); return o; }
  return null;
}
function penerimaSave_(n, wa, d) {
  var s = penerimaSheet_(), cur = penerimaOf_(n), now = new Date();
  var row = ['@' + n, "'" + wa, safeLen_(d.nama, 120), "'" + d.hp, safeLen_(d.alamat, 500), safeLen_(d.kota, 120), "'" + d.kodepos, cur ? cur.dibuat : now, now];
  if (cur) s.getRange(cur._row, 1, 1, row.length).setValues([row]); else s.appendRow(row);
}
// ---- verifikasi akun lewat DM Instagram (sekali per akun, saat pertama kali menukar kupon) ----
var VER_COLS = ['instagram', 'kode', 'dibuat', 'status', 'diverifikasi_oleh', 'diverifikasi_pada', 'catatan'];
var VER_WAIT = 'Menunggu verifikasi';
function verSheet_() { var s = sheet_('Verifikasi Akun'); if (!s) { s = ss_().insertSheet('Verifikasi Akun'); s.getRange(1, 1, 1, VER_COLS.length).setValues([VER_COLS]).setFontWeight('bold'); } return s; }
function verRows_() { return memo_('ver', function () { var s = verSheet_(); if (s.getLastRow() < 2) return []; return s.getRange(2, 1, s.getLastRow() - 1, VER_COLS.length).getValues().map(function (r, i) { var o = { _row: i + 2 }; VER_COLS.forEach(function (k, j) { o[k] = r[j]; }); return o; }); }); }
function verOf_(n) { var l = verRows_().filter(function (r) { return String(r.instagram).replace(/^@/, '') === n; }); return l.length ? l[l.length - 1] : null; }
function verWajib_() { return bool_(set_('VERIFIKASI_DM')); }
/** Status verifikasi akun: {ok:true} atau {kode} yang harus dikirim lewat DM. Membuat kode baru bila belum ada. */
function verPastikan_(n) {
  if (!verWajib_()) return { ok: true };
  var v = verOf_(n); if (v && v.status === 'Terverifikasi') return { ok: true };
  if (v && v.status === 'Menunggu') return { kode: String(v.kode) };
  var kode = 'MGC-' + String(Math.floor(1000 + Math.random() * 9000));
  verSheet_().appendRow(['@' + n, kode, new Date(), 'Menunggu', '', '', v && v.status === 'Ditolak' ? 'Percobaan ulang' : '']); if (MEMO_) delete MEMO_.ver;
  return { kode: kode };
}
function igDmLink_() { return 'https://ig.me/m/' + String(CONFIG.IG_HANDLE || '@milgiftclub').replace(/^@/, ''); }
/** Tambah n hari kerja (Senin–Jumat, WIB). */
function addWorkdays_(d, n) { var x = new Date(d.getTime()); while (n > 0) { x = new Date(x.getTime() + 864e5); var wd = Number(Utilities.formatDate(x, 'Asia/Jakarta', 'u')); if (wd < 6) n--; } return x; }
var ID_BULAN = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
function tglId_(d) { if (!(d instanceof Date)) d = new Date(d); if (isNaN(d)) return ''; var p = Utilities.formatDate(d, 'Asia/Jakarta', 'd-M-yyyy').split('-'); return p[0] + ' ' + ID_BULAN[Number(p[1]) - 1] + ' ' + p[2]; }
function hangusBulan_() { return Math.max(1, num_('KUPON_HANGUS_BULAN') || 6); }
function plusBulan_(ts, m) { var d = new Date(ts); d.setMonth(d.getMonth() + m); return d.getTime(); }
/** Buku kupon (FIFO): kupon tertua dipakai lebih dulu; kupon yang lewat masa berlaku & belum dipakai = hangus.
 *  lots: [{ts, n, src}] (didapat), uses: [{ts, n}] (ditukar, kecuali Ditolak). */
function kuponLedger_(lots, uses, now) {
  now = now || Date.now(); var m = hangusBulan_();
  var L = lots.filter(function (x) { return x.n > 0; }).map(function (x) { return { ts: x.ts || 0, n: x.n, left: x.n, exp: plusBulan_(x.ts || 0, m), src: x.src || 'survei' }; }).sort(function (a, b) { return a.ts - b.ts; });
  uses.slice().sort(function (a, b) { return a.ts - b.ts; }).forEach(function (u) {
    var need = u.n;
    L.forEach(function (l) { if (need > 0 && l.left > 0 && l.ts <= u.ts && l.exp > u.ts) { var k = Math.min(need, l.left); l.left -= k; need -= k; } });
    L.forEach(function (l) { if (need > 0 && l.left > 0) { var k = Math.min(need, l.left); l.left -= k; need -= k; } });   // data lama: tetap dikurangi
  });
  var r = { dapat: 0, bonus: 0, pakai: 0, hangus: 0, sisa: 0, segera: null, berlaku: m };
  L.forEach(function (l) { r.dapat += l.n; if (l.src === 'bonus') r.bonus += l.n; if (l.left > 0) { if (l.exp <= now) r.hangus += l.left; else { r.sisa += l.left; if (!r.segera || l.exp < r.segera.ts) r.segera = { ts: l.exp, n: l.left, tgl: tglId_(new Date(l.exp)) }; else if (l.exp === r.segera.ts) r.segera.n += l.left; } } });
  uses.forEach(function (u) { r.pakai += u.n; });
  return r;
}
/** earned: { 'survei|ronde': {n, ts} } + penukaran milik akun -> ringkasan saldo. */
function saldoDari_(earned, tk) {
  var lots = Object.keys(earned).map(function (k) { var e = earned[k]; return typeof e === 'number' ? { ts: 0, n: e } : { ts: e.ts || 0, n: e.n }; });
  var uses = [];
  tk.forEach(function (r) {
    if (r.status !== 'Ditolak') uses.push({ ts: r.ts || 0, n: Number(r.kupon) || 0 });
    if (r.tagStatus === TAG_OK && r.bonus > 0) lots.push({ ts: r.tagTs || r.ts || 0, n: r.bonus, src: 'bonus' });
  });
  return kuponLedger_(lots, uses);
}
function earnAdd_(earned, v, ronde, ts) { var k = v + '|' + ronde, n = kuponOf_(v), t = ts instanceof Date ? ts.getTime() : Number(ts) || new Date(ts).getTime() || 0; if (!earned[k] || (t && t < earned[k].ts)) earned[k] = { n: n, ts: t }; }
function katalog_() {
  return memo_('katalog', function () { var s = katSheet_(); if (s.getLastRow() < 2) return [];
    return s.getRange(2, 1, s.getLastRow() - 1, KAT_COLS.length).getValues().filter(function (r) { return r[0]; }).map(function (r, i) {
      return { row: i + 2, id: String(r[0]), nama: String(r[1]), brand: String(r[2] || ''), kupon: Number(r[3]) || 0, stok: Number(r[4]) || 0, gambar: String(r[5] || ''), deskripsi: String(r[6] || ''), aktif: r[7] === true || String(r[7]).toUpperCase() === 'TRUE' }; }); });
}
function publicKatalog_() { return katalog_().filter(function (x) { return x.aktif && x.kupon > 0; }).map(function (x) { return { id: x.id, nama: x.nama, brand: x.brand, kupon: x.kupon, stok: x.stok, gambar: x.gambar, deskripsi: x.deskripsi }; }).sort(function (a, b) { return a.kupon - b.kupon; }); }
function tukarRows_() {
  return memo_('tukar', function () { var s = tukarSheet_(); if (s.getLastRow() < 2) return [];
    return s.getRange(2, 1, s.getLastRow() - 1, TUKAR_COLS.length).getValues().map(function (r, i) { var o = { _row: i + 2 }; TUKAR_COLS.forEach(function (k, j) { o[k] = r[j]; }); return o; }); });
}
function tukarPub_(r, full) {
  var ts = r.waktu instanceof Date ? r.waktu.getTime() : new Date(r.waktu).getTime() || 0;
  var resi = String(r.no_resi || ''), vk = '';
  if (r.status === VER_WAIT) { var vv = verOf_(String(r.instagram).replace(/^@/, '')); vk = vv && vv.status === 'Menunggu' ? String(vv.kode) : ''; }
  return { id: r.id_penukaran, hadiah: r.hadiah, kupon: Number(r.kupon) || 0, status: r.status, waktu: fmt_(r.waktu), ts: ts, batas: r.batas_kirim ? tglId_(r.batas_kirim) : '', resi: resi, adaResi: !!resi, verKode: vk, verDm: vk ? igDmLink_() : '',
    tagStatus: String(r.tag_status || ''), bonus: Number(r.bonus_kupon) || 0, tagTs: r.tag_dicek ? new Date(r.tag_dicek).getTime() : 0,
    kurir: (function () { var k = kurirOf_(r.kurir); return k ? { nama: k.nama, warna: k.warna, logo: k.logo || '', lacak: String(r.link_lacak || '') || k.lacak || '' } : null; })() };
}
function tukarMine_(n) {
  var k = 'tukar2:' + n, c = cacheGet_(k); if (c) return c;
  var l = tukarRows_().filter(function (r) { return String(r.instagram).replace(/^@/, '') === n; }).map(tukarPub_);
  cachePut_(k, l, 120); return l;
}
function tukarRiwayatLama_(n) { return tukarRows_().filter(function (r) { return String(r.instagram).replace(/^@/, '') === n; }).map(function (r) { return { hadiah: r.hadiah, kupon: Number(r.kupon) || 0, status: r.status, waktu: fmt_(r.waktu) }; }).reverse(); }
function kuponSaldo_(n, earned) { return saldoDari_(earned, tukarRows_().filter(function (r) { return String(r.instagram).replace(/^@/, '') === n; }).map(tukarPub_)); }
/** Verifikasi akun (username IG + 4 digit terakhir WA dari survei valid). */
function tukarAuth_(ig, last4) {
  var n = normIg_(ig), d = String(last4 || '').replace(/\D/g, ''); if (!n) return { err: 'Username Instagram belum diisi.' };
  if (accessStatus_(n, '').state !== 'ok') return { err: 'Akun sedang dibatasi, kupon belum bisa ditukar.' };
  var rows = igRows_(n).filter(function (r) { return r.status === 'Valid'; }); if (!rows.length) return { err: 'Belum ada survei valid dari akun ini.' };
  var g = guardCek_(n); if (g) return { err: g };
  var wa = String(rows[rows.length - 1].wa_normal || ''); if (d.length !== 4 || wa.slice(-4) !== d) { guardGagal_(n); return { err: '4 digit terakhir nomor WhatsApp tidak cocok dengan yang diisi di survei.' }; }
  var earned = {}; rows.forEach(function (r) { earnAdd_(earned, r._v, r.ronde, r.timestamp); });
  return { n: n, wa: wa, earned: earned };
}
function sensor_(t, keep) { t = String(t || '').trim(); keep = keep || 3; return t.length <= keep ? t : t.slice(0, keep) + '•'.repeat(Math.min(6, t.length - keep)); }
/** Halaman depan: setelah verifikasi, tampilkan ringkasan data penerima tersimpan (disensor) + saldo. */
function penerimaInfo(ig, last4) {
  return cached_(function () {
    var a = tukarAuth_(ig, last4); if (a.err) return { ok: false, msg: a.err };
    var p = penerimaOf_(a.n), sal = kuponSaldo_(a.n, a.earned);
    return { ok: true, saldo: sal, tersimpan: p ? { nama: sensor_(p.nama, 3), hp: String(p.no_hp).slice(0, 4) + '••••' + String(p.no_hp).slice(-3), alamat: sensor_(p.alamat, 10), kota: String(p.kota || ''), kodepos: sensor_(p.kode_pos, 2) } : null,
      hariKerja: num_('KIRIM_HARI_KERJA') || 10, bonusTag: num_('BONUS_KUPON_TAG') || 1, perluVerifikasi: verWajib_() && !(verOf_(a.n) && verOf_(a.n).status === 'Terverifikasi') };
  });
}
function cekPenerima_(d) {
  d = d || {}; var o = { nama: String(d.nama || '').trim(), hp: String(d.hp || '').replace(/[^\d+]/g, ''), alamat: String(d.alamat || '').trim(), kota: String(d.kota || '').trim(), kodepos: String(d.kodepos || '').replace(/\D/g, '') };
  if (o.nama.length < 3) return { err: 'Isi nama lengkap penerima.' };
  if (!/^(\+?62|0)8\d{7,12}$/.test(o.hp)) return { err: 'Nomor HP penerima belum sesuai (contoh: 081234567890).' };
  if (o.alamat.length < 15) return { err: 'Alamat terlalu singkat. Tulis nama jalan, nomor rumah, RT/RW, kelurahan, dan kecamatan.' };
  if (o.kota.length < 3) return { err: 'Isi kota / kabupaten.' };
  if (!/^\d{5}$/.test(o.kodepos)) return { err: 'Kode pos harus 5 angka.' };
  return o;
}
/** Responden menukar kupon dengan hadiah. penerima: data baru {nama, hp, alamat, kota, kodepos, simpan} atau 'tersimpan'. */
function tukarKupon(ig, last4, id, penerima) {
  if (!kuponAktif_()) return { ok: false, msg: 'Penukaran kupon belum dibuka. Pantau Instagram kami untuk info selanjutnya.' };
  var lock = LockService.getScriptLock(); lock.waitLock(20000);
  try {
    return cached_(function () {
      var a = tukarAuth_(ig, last4); if (a.err) return { ok: false, msg: a.err };
      var n = a.n, wa = a.wa;
      var it = katalog_().filter(function (x) { return x.id === id && x.aktif; })[0]; if (!it) return { ok: false, msg: 'Hadiah tidak ditemukan.' };
      if (it.stok <= 0) return { ok: false, msg: 'Stok hadiah ini sedang habis.' };
      var sal = kuponSaldo_(n, a.earned); if (sal.sisa < it.kupon) return { ok: false, msg: 'Kupon belum cukup: perlu ' + it.kupon + ', saldo kamu ' + sal.sisa + '.' };
      var pd;
      if (penerima === 'tersimpan') { var p = penerimaOf_(n); if (!p) return { ok: false, msg: 'Data penerima tersimpan tidak ditemukan. Isi data penerima dulu.' }; pd = { nama: p.nama, hp: p.no_hp, alamat: p.alamat, kota: p.kota, kodepos: p.kode_pos }; }
      else { pd = cekPenerima_(penerima); if (pd.err) return { ok: false, msg: pd.err }; if (!penerima || penerima.simpan !== false) penerimaSave_(n, wa, pd); }
      var tid = 'T' + Date.now().toString(36).toUpperCase(), now = new Date(), batas = addWorkdays_(now, num_('KIRIM_HARI_KERJA') || 10);
      var ver = verPastikan_(n);
      var o = { waktu: now, id_penukaran: tid, instagram: '@' + n, nomor_wa: "'" + wa, hadiah_id: it.id, hadiah: it.nama, kupon: it.kupon, status: ver.ok ? 'Menunggu' : VER_WAIT, catatan: '', diproses_oleh: '', diperbarui: now,
        nama_penerima: safeLen_(pd.nama, 120), hp_penerima: "'" + String(pd.hp).replace(/^'/, ''), alamat: safeLen_(pd.alamat, 500), kota: safeLen_(pd.kota, 120), kode_pos: "'" + pd.kodepos, batas_kirim: batas, tgl_kirim: '', no_resi: '', tag_status: '', tag_link: '', tag_dicek: '', bonus_kupon: '' };
      o.kode_pos = "'" + String(pd.kodepos).replace(/^'/, '');
      tukarSheet_().appendRow(TUKAR_COLS.map(function (k) { return o[k]; }));
      katSheet_().getRange(it.row, 5).setValue(it.stok - 1);
      if (MEMO_) delete MEMO_.tukar; cacheDel_('tukar2:' + n); cacheDel_('katalog:pub');
      return { ok: true, id: tid, hadiah: it.nama, sisa: sal.sisa - it.kupon, batas: tglId_(batas), hariKerja: num_('KIRIM_HARI_KERJA') || 10, bonusTag: num_('BONUS_KUPON_TAG') || 1, ig: CONFIG.IG_HANDLE,
        verifikasi: ver.ok ? null : { kode: ver.kode, dm: igDmLink_(), ig: CONFIG.IG_HANDLE } };
    });
  } finally { lock.releaseLock(); }
}
/** Riwayat penukaran lengkap (dengan no. resi & link lacak) setelah verifikasi 4 digit WA. */
function tukarSaya(ig, last4) {
  var a = tukarAuth_(ig, last4); if (a.err) return { ok: false, msg: a.err };
  return { ok: true, tukar: tukarMine_(a.n).slice().reverse() };
}
/** Penerima mengirim link konten yang men-tag akun MIL Gift Club -> admin tinggal cek & setujui (+kupon bonus). */
function kirimTagLink(ig, last4, tid, link) {
  if (!kuponAktif_()) return { ok: false, msg: 'Penukaran kupon belum dibuka. Pantau Instagram kami untuk info selanjutnya.' };
  var a = tukarAuth_(ig, last4); if (a.err) return { ok: false, msg: a.err };
  link = String(link || '').trim(); if (!/^https?:\/\/(www\.)?(instagram\.com|tiktok\.com|vt\.tiktok\.com|vm\.tiktok\.com)\//i.test(link)) return { ok: false, msg: 'Tempel link postingan Instagram atau TikTok kamu (diawali https://).' };
  var lock = LockService.getScriptLock(); lock.waitLock(20000);
  try {
    var r = tukarRows_().filter(function (x) { return x.id_penukaran === tid && String(x.instagram).replace(/^@/, '') === a.n; })[0]; if (!r) return { ok: false, msg: 'Penukaran tidak ditemukan.' };
    if (String(r.tag_status) === TAG_OK) return { ok: false, msg: 'Konten untuk penukaran ini sudah terverifikasi.' };
    var s = tukarSheet_(), c = function (k) { return TUKAR_COLS.indexOf(k) + 1; };
    s.getRange(r._row, c('tag_link')).setValue(link); s.getRange(r._row, c('tag_status')).setValue('Menunggu cek'); s.getRange(r._row, c('diperbarui')).setValue(new Date());
    if (MEMO_) delete MEMO_.tukar; cacheDel_('tukar2:' + a.n);
    return { ok: true };
  } finally { lock.releaseLock(); }
}
/** Tanda yang perlu dicek sebelum hadiah dikirim (indikasi satu orang memakai banyak akun, akun baru langsung menukar). */
function tukarFlags_(r) {
  var F = memo_('tukarFlagIdx', function () {
    var hp = {}, al = {}; tukarRows_().forEach(function (x) { var ig = String(x.instagram);
      var h = String(x.hp_penerima || '').replace(/\D/g, '').replace(/^(62|0)/, ''); if (h) (hp[h] = hp[h] || {})[ig] = 1;
      var a = String(x.alamat || '').toLowerCase().replace(/[^a-z0-9]/g, ''); if (a.length > 12) (al[a] = al[a] || {})[ig] = 1; });
    return { hp: hp, al: al };
  }) || { hp: {}, al: {} };
  var out = [], ig = String(r.instagram), others = function (m) { return Object.keys(m || {}).filter(function (x) { return x !== ig; }); };
  var h = String(r.hp_penerima || '').replace(/\D/g, '').replace(/^(62|0)/, ''), a = String(r.alamat || '').toLowerCase().replace(/[^a-z0-9]/g, '');
  var oh = h ? others(F.hp[h]) : [], oa = a.length > 12 ? others(F.al[a]) : [];
  if (oh.length) out.push('No. HP penerima sama dengan ' + oh.slice(0, 3).join(', '));
  if (oa.length) out.push('Alamat sama dengan ' + oa.slice(0, 3).join(', '));
  try {
    var n = ig.replace(/^@/, ''), idx = igIndex_(n), first = 0;
    if (idx) idx.forEach(function (x) { if (x[2] && x[3] && (!first || x[3] < first)) first = x[3]; });
    var t = r.waktu instanceof Date ? r.waktu.getTime() : new Date(r.waktu).getTime();
    if (first && t && t - first < 2 * 864e5) out.push('Akun baru: survei pertama < 2 hari sebelum menukar');
  } catch (e) {}
  return out;
}
/** Dashboard: katalog & daftar penukaran. */
function adminKatalog() {
  requireAdmin_();
  return cached_(function () {
    var now = Date.now();
    try { var names = {}; tukarRows_().forEach(function (r) { names['igrec:' + String(r.instagram).replace(/^@/, '')] = 1; });
      var got = Object.keys(names).length ? CacheService.getScriptCache().getAll(Object.keys(names)) : {}, m = {};
      Object.keys(names).forEach(function (k) { try { m[k.slice(6)] = got[k] ? JSON.parse(got[k]) : null; } catch (e) { m[k.slice(6)] = null; } }); MEMO_.igrec = m; } catch (e) {}
    return { kuponAktif: kuponAktif_(), katalog: katalog_(), tukar: tukarRows_().map(function (r) { var o = {}; TUKAR_COLS.forEach(function (k) { o[k] = iso_(r[k]); }); o._row = r._row; ['nomor_wa', 'hp_penerima', 'kode_pos'].forEach(function (k) { o[k] = String(o[k] == null ? '' : o[k]).replace(/^'/, ''); });
        o.batas = r.batas_kirim ? tglId_(r.batas_kirim) : ''; o.telat = !!(r.batas_kirim && ['Menunggu', 'Diproses'].indexOf(String(r.status)) >= 0 && new Date(r.batas_kirim).getTime() < now); o.cek = tukarFlags_(r); return o; }).reverse(),
      bonusTag: num_('BONUS_KUPON_TAG') || 1, hariKerja: num_('KIRIM_HARI_KERJA') || 10, ig: CONFIG.IG_HANDLE, kurir: kurirList_(),
      kupon: { v1: kuponOf_('v1'), v2: kuponOf_('v2') } };
  });
}
function adminKatalogSave(items) {
  requireAdmin_(); var s = katSheet_(), last = s.getLastRow(), cur = {}; katalog_().forEach(function (x) { cur[x.id] = x.stok; });   // stok hadiah lama tetap dari Sheet (diubah lewat tombol stok), supaya tidak tertimpa penukaran yang baru masuk
  var rows = (items || []).filter(function (x) { return String(x.nama || '').trim(); }).map(function (x, i) {
    return [x.id || ('H' + Date.now().toString(36).toUpperCase() + i), String(x.nama).trim(), String(x.brand || '').trim(), Math.max(1, Number(x.kupon) || 1), Math.max(0, x.id && x.id in cur ? cur[x.id] : Number(x.stok) || 0), String(x.gambar || '').trim(), String(x.deskripsi || '').trim(), x.aktif !== false]; });
  if (last > 1) s.getRange(2, 1, last - 1, KAT_COLS.length).clearContent();
  if (rows.length) s.getRange(2, 1, rows.length, KAT_COLS.length).setValues(rows);
  cacheDel_('katalog:pub');
  return adminKatalog();
}
/** Tambah / kurangi stok satu hadiah langsung (aman dipakai bersamaan dengan penukaran). */
function adminKatalogStok(id, delta) {
  requireAdmin_(); var lock = LockService.getScriptLock(); lock.waitLock(20000);
  try {
    if (MEMO_) delete MEMO_.katalog;
    var it = katalog_().filter(function (x) { return x.id === id; })[0]; if (!it) throw new Error('Hadiah tidak ditemukan. Simpan katalog dulu.');
    var baru = Math.max(0, (Number(it.stok) || 0) + (Number(delta) || 0)); katSheet_().getRange(it.row, 5).setValue(baru);
    cacheDel_('katalog:pub'); if (MEMO_) delete MEMO_.katalog;
  } finally { lock.releaseLock(); }
  return adminKatalog();
}
function adminTukarStatus(row, status, catatan, resi) {
  var who = requireAdmin_(); if (['Menunggu verifikasi', 'Menunggu', 'Diproses', 'Dikirim', 'Diterima', 'Ditolak'].indexOf(status) < 0) throw new Error('Status tidak dikenal');
  var s = tukarSheet_(), r = s.getRange(row, 1, 1, TUKAR_COLS.length).getValues()[0], c = function (k) { return TUKAR_COLS.indexOf(k) + 1; };
  var old = r[c('status') - 1]; cacheDel_('tukar2:' + String(r[c('instagram') - 1]).replace(/^@/, '')); cacheDel_('katalog:pub');
  s.getRange(row, c('status')).setValue(status); s.getRange(row, c('catatan')).setValue(catatan || r[c('catatan') - 1] || ''); s.getRange(row, c('diproses_oleh')).setValue(who); s.getRange(row, c('diperbarui')).setValue(new Date());
  if (status === 'Dikirim' && !r[c('tgl_kirim') - 1]) s.getRange(row, c('tgl_kirim')).setValue(new Date());
  if (resi != null) s.getRange(row, c('no_resi')).setValue(String(resi));
  if ((status === 'Ditolak') !== (old === 'Ditolak')) { var it = katalog_().filter(function (x) { return x.id === String(r[c('hadiah_id') - 1]); })[0]; if (it) katSheet_().getRange(it.row, 5).setValue(it.stok + (status === 'Ditolak' ? 1 : -1)); }   // stok kembali bila ditolak (kupon otomatis kembali)
  MEMO_ = MEMO_ ? {} : MEMO_;
  return adminKatalog();
}
function adminTukarResi(row, resi, kurir, link) {
  var who = requireAdmin_(), s = tukarSheet_(), c = function (k) { return TUKAR_COLS.indexOf(k) + 1; };
  if (resi != null) s.getRange(row, c('no_resi')).setValue(String(resi || '').trim());
  if (kurir != null) s.getRange(row, c('kurir')).setValue(String(kurir || ''));
  if (link != null) s.getRange(row, c('link_lacak')).setValue(String(link || '').trim());
  s.getRange(row, c('diproses_oleh')).setValue(who); s.getRange(row, c('diperbarui')).setValue(new Date());
  cacheDel_('tukar2:' + String(s.getRange(row, c('instagram')).getValue()).replace(/^@/, '')); MEMO_ = MEMO_ ? {} : MEMO_;
  return adminKatalog();
}
/** Tandai konten tag: ok=true -> Terverifikasi + kupon bonus; ok=false -> Tidak sesuai (tanpa bonus). */
function adminTukarTag(row, ok, link) {
  var who = requireAdmin_(), s = tukarSheet_(), c = function (k) { return TUKAR_COLS.indexOf(k) + 1; };
  if (link) s.getRange(row, c('tag_link')).setValue(String(link));
  s.getRange(row, c('tag_status')).setValue(ok ? TAG_OK : 'Tidak sesuai');
  s.getRange(row, c('bonus_kupon')).setValue(ok ? (num_('BONUS_KUPON_TAG') || 1) : 0);
  s.getRange(row, c('tag_dicek')).setValue(new Date()); s.getRange(row, c('diproses_oleh')).setValue(who); s.getRange(row, c('diperbarui')).setValue(new Date());
  cacheDel_('tukar2:' + String(s.getRange(row, c('instagram')).getValue()).replace(/^@/, '')); MEMO_ = MEMO_ ? {} : MEMO_;
  return adminKatalog();
}
/** Daftar verifikasi DM yang menunggu dicek admin. */
function adminVerList() {
  requireAdmin_();
  return cached_(function () {
    var tk = {}; tukarRows_().forEach(function (r) { if (r.status === VER_WAIT) { var n = String(r.instagram).replace(/^@/, ''); (tk[n] = tk[n] || []).push(r.hadiah); } });
    var l = verRows_().map(function (v) { var n = String(v.instagram).replace(/^@/, ''); return { row: v._row, ig: '@' + n, kode: String(v.kode), dibuat: iso_(v.dibuat), status: v.status, oleh: v.diverifikasi_oleh, pada: iso_(v.diverifikasi_pada), hadiah: (tk[n] || []).join(', ') }; }).reverse();
    return { list: l, ig: CONFIG.IG_HANDLE, wajib: verWajib_() };
  });
}
/** ok=true: akun terverifikasi -> penukaran yang tertahan lanjut ke "Menunggu" (siap dikirim). ok=false: ditolak -> penukaran tertahan ditolak (kupon & stok kembali). */
function adminVerSet(row, ok, catatan) {
  var who = requireAdmin_(), s = verSheet_(), c = function (k) { return VER_COLS.indexOf(k) + 1; }, ig = String(s.getRange(row, c('instagram')).getValue()), n = ig.replace(/^@/, '');
  s.getRange(row, c('status')).setValue(ok ? 'Terverifikasi' : 'Ditolak'); s.getRange(row, c('diverifikasi_oleh')).setValue(who); s.getRange(row, c('diverifikasi_pada')).setValue(new Date());
  if (catatan) s.getRange(row, c('catatan')).setValue(safeLen_(String(catatan), 300));
  if (MEMO_) { delete MEMO_.ver; delete MEMO_.tukar; }
  tukarRows_().filter(function (r) { return r.status === VER_WAIT && String(r.instagram).replace(/^@/, '') === n; }).forEach(function (r) {
    adminTukarStatus(r._row, ok ? 'Menunggu' : 'Ditolak', ok ? '' : 'Verifikasi DM Instagram tidak berhasil' + (catatan ? ': ' + catatan : ''));
    if (ok) tukarSheet_().getRange(r._row, TUKAR_COLS.indexOf('batas_kirim') + 1).setValue(addWorkdays_(new Date(), num_('KIRIM_HARI_KERJA') || 10));   // batas kirim dihitung sejak terverifikasi
    if (MEMO_) delete MEMO_.tukar;
  });
  cacheDel_('tukar2:' + n);
  return { ver: adminVerList(), katalog: adminKatalog() };
}
/** Rekap saldo kupon semua akun (didapat, bonus, ditukar, hangus, sisa, hangus terdekat) + disimpan ke tab "Saldo Kupon". */
function adminKuponRekap() {
  requireAdmin_();
  return cached_(function () {
    var by = {}, idx = snapRead_() ? snapGet_('ig') : null;
    if (idx) Object.keys(idx).forEach(function (ig) { idx[ig].forEach(function (x) { if (x[2]) earnAdd_(by[ig] = by[ig] || {}, x[0], x[1], x[3]); }); });
    else readCols_().forEach(function (r) { if (r.status === 'Valid' && r.ig_normal) earnAdd_(by[r.ig_normal] = by[r.ig_normal] || {}, r._v, r.ronde, r.timestamp); });
    // jawaban setelah snapshot dibuat
    if (idx) { var at = new Date(snapRead_().meta.at).getTime(); readCols_().forEach(function (r) { if (r.status === 'Valid' && r.ig_normal && new Date(r.timestamp).getTime() > at) earnAdd_(by[r.ig_normal] = by[r.ig_normal] || {}, r._v, r.ronde, r.timestamp); }); }
    var tk = {}; tukarRows_().forEach(function (r) { var n = String(r.instagram).replace(/^@/, ''); (tk[n] = tk[n] || []).push(tukarPub_(r)); });
    Object.keys(tk).forEach(function (n) { by[n] = by[n] || {}; });
    var rows = Object.keys(by).map(function (n) {
      var sl = saldoDari_(by[n], tk[n] || []), t = tk[n] || [];
      return { ig: '@' + n, survei: Object.keys(by[n]).length, dapat: sl.dapat - sl.bonus, bonus: sl.bonus, pakai: sl.pakai, hangus: sl.hangus, sisa: sl.sisa, segera: sl.segera ? sl.segera.n + ' kupon · ' + sl.segera.tgl : '', ditukar: t.filter(function (x) { return x.status !== 'Ditolak'; }).map(function (x) { return x.hadiah; }).join(', ') };
    }).sort(function (a, b) { return b.sisa - a.sisa || b.dapat - a.dapat; });
    try {
      var H = ['instagram', 'survei_valid', 'kupon_didapat', 'kupon_bonus', 'kupon_ditukar', 'kupon_hangus', 'kupon_sisa', 'hangus_terdekat', 'hadiah_ditukar', 'diperbarui'], sh = sheet_('Saldo Kupon') || ss_().insertSheet('Saldo Kupon'), now = new Date();
      sh.clearContents(); sh.getRange(1, 1, 1, H.length).setValues([H]).setFontWeight('bold');
      if (rows.length) sh.getRange(2, 1, rows.length, H.length).setValues(rows.map(function (r) { return [r.ig, r.survei, r.dapat, r.bonus, r.pakai, r.hangus, r.sisa, r.segera, r.ditukar, now]; }));
    } catch (e) {}
    return { rows: rows, berlaku: hangusBulan_() };
  });
}
function kuponSaldoFast_(n, earned) { return saldoDari_(earned, tukarMine_(n)); }
function katalogFast_() { var c = cacheGet_('katalog:pub'); if (c) return c; var k = publicKatalog_(); cachePut_('katalog:pub', k, 300); return k; }
