'use strict';
/* =========================================================
   Personal Finance Dashboard — Interactive HTML Prototype
   Data mockup konsisten dengan docs/ (IDR integer, anti double-counting)
   ========================================================= */
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const later = (fn, ms = 380) => setTimeout(fn, ms);

const TODAY = '2026-12-18';
const YESTERDAY = '2026-12-17';
const DAYS_LEFT = 13;
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const DAYS = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

/* ---------- Icons (Lucide-style, stroke) ---------- */
const ICONS = {
  home: '<path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 22V12h6v10"/>',
  list: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
  wallet: '<path d="M21 12V7H5a2 2 0 0 1 0-4h14v4"/><path d="M3 5v14a2 2 0 0 0 2 2h16v-5"/><path d="M18 12a2 2 0 0 0 0 4h4v-4Z"/>',
  pie: '<path d="M21.21 15.89A10 10 0 1 1 8 2.83"/><path d="M22 12A10 10 0 0 0 12 2v10z"/>',
  settings: '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  arrowDown: '<path d="M17 7 7 17M17 17H7V7"/>',
  arrowUp: '<path d="M7 17 17 7M7 7h10v10"/>',
  transfer: '<path d="m16 3 4 4-4 4M20 7H4M8 21l-4-4 4-4M4 17h16"/>',
  eye: '<path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/>',
  eyeOff: '<path d="M9.88 9.88a3 3 0 1 0 4.24 4.24M10.73 5.08A10.43 10.43 0 0 1 12 5c7 0 10 7 10 7a13.16 13.16 0 0 1-1.67 2.68M6.61 6.61A13.53 13.53 0 0 0 2 12s3 7 10 7a9.74 9.74 0 0 0 5.39-1.61M2 2l20 20"/>',
  moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/>',
  back: '<path d="m15 18-6-6 6-6"/>',
  chevron: '<path d="m9 18 6-6-6-6"/>',
  search: '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
  target: '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/>',
  shield: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
  lock: '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
  fingerprint: '<path d="M12 10a2 2 0 0 0-2 2c0 1.02-.1 2.51-.26 4"/><path d="M14 13.12c0 2.38 0 6.38-1 8.88"/><path d="M17.29 21.02c.12-.6.43-2.3.5-3.02"/><path d="M2 12a10 10 0 0 1 18-6"/><path d="M2 16h.01"/><path d="M21.8 16c.2-2 .131-5.354 0-6"/><path d="M5 19.5C5.5 18 6 15 6 12a6 6 0 0 1 .34-2"/><path d="M8.65 22c.21-.66.45-1.32.57-2"/><path d="M9 6.8a6 6 0 0 1 9 5.2v2"/>',
  download: '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M7 10l5 5 5-5M12 15V3"/>',
  upload: '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M17 8l-5-5-5 5M12 3v12"/>',
  trash: '<path d="M3 6h18M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>',
  edit: '<path d="M12 20h9M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4Z"/>',
  check: '<path d="M20 6 9 17l-5-5"/>',
  x: '<path d="M18 6 6 18M6 6l12 12"/>',
  info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
  utensils: '<path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2M7 2v20M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3Zm0 0v7"/>',
  zap: '<path d="M13 2 3 14h9l-1 8 10-12h-9l1-8z"/>',
  bag: '<path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4Z"/><path d="M3 6h18M16 10a4 4 0 0 1-8 0"/>',
  car: '<path d="M19 17h2c.6 0 1-.4 1-1v-3c0-.9-.7-1.7-1.5-1.9C18.7 10.6 16 10 16 10s-1.3-1.4-2.2-2.3c-.5-.4-1.1-.7-1.8-.7H5c-.6 0-1.1.4-1.4.9l-1.4 2.9A3.7 3.7 0 0 0 2 12v4c0 .6.4 1 1 1h2"/><circle cx="7" cy="17" r="2"/><path d="M9 17h6"/><circle cx="17" cy="17" r="2"/>',
  film: '<rect x="2" y="2" width="20" height="20" rx="2.18"/><path d="M7 2v20M17 2v20M2 12h20M2 7h5M2 17h5M17 17h5M17 7h5"/>',
  heart: '<path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z"/>',
  briefcase: '<rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/>',
  laptop: '<path d="M20 16V7a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v9m16 0H4m16 0 1.28 2.55a1 1 0 0 1-.9 1.45H3.62a1 1 0 0 1-.9-1.45L4 16"/>',
  gift: '<rect x="3" y="8" width="18" height="4" rx="1"/><path d="M12 8v13M19 12v7a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-7M7.5 8a2.5 2.5 0 0 1 0-5C10 3 12 8 12 8s2-5 4.5-5a2.5 2.5 0 0 1 0 5"/>',
  card: '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/>',
  coins: '<circle cx="8" cy="8" r="6"/><path d="M18.09 10.37A6 6 0 1 1 10.34 18M7 6h1v4M16.71 13.88l.7.71-2.82 2.82"/>',
  trending: '<path d="m22 7-8.5 8.5-5-5L2 17"/><path d="M16 7h6v6"/>',
  trendDown: '<path d="m22 17-8.5-8.5-5 5L2 7"/><path d="M16 17h6v-6"/>',
  bank: '<path d="M3 22h18M6 18v-7M10 18v-7M14 18v-7M18 18v-7M12 2l8 5H4Z"/>',
  smartphone: '<rect x="5" y="2" width="14" height="20" rx="2"/><path d="M12 18h.01"/>',
  banknote: '<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="2"/><path d="M6 12h.01M18 12h.01"/>',
  piggy: '<path d="M19 5c-1.5 0-2.8 1.4-3 2-3.5-1.5-11-.3-11 5 0 1.8 0 3 2 4.5V20h4v-2h3v2h4v-4c1-.5 1.7-1 2-2h2v-4h-2c0-1-.5-1.5-1-2V5z"/><path d="M2 9v1c0 1.1.9 2 2 2h1"/><path d="M16 11h.01"/>',
  plane: '<path d="M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z"/>',
  sparkles: '<path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z"/>',
  alert: '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4M12 17h.01"/>',
  clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
  file: '<path d="M14.5 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7.5L14.5 2z"/><path d="M14 2v6h6"/>',
  backspace: '<path d="M20 5H9l-7 7 7 7h11a2 2 0 0 0 2-2V7a2 2 0 0 0-2-2Z"/><path d="m18 9-6 6M12 9l6 6"/>',
  refresh: '<path d="M3 12a9 9 0 0 1 15-6.7L21 8M21 3v5h-5M21 12a9 9 0 0 1-15 6.7L3 16M8 16H3v5"/>',
  undo: '<path d="M3 7v6h6"/><path d="M21 17a9 9 0 0 0-9-9 9 9 0 0 0-6 2.3L3 13"/>',
  gem: '<path d="M6 3h12l4 6-10 13L2 9Z"/><path d="M11 3 8 9l4 13 4-13-3-6M2 9h20"/>',
  hand: '<path d="M18 11V6a2 2 0 0 0-4 0v1M14 10V4a2 2 0 0 0-4 0v2M10 10.5V6a2 2 0 0 0-4 0v8"/><path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.86-5.99-2.34l-3.6-3.6a2 2 0 0 1 2.83-2.82L7 15"/>',
  tap: '<path d="M9 9V4.5a1.5 1.5 0 0 1 3 0V12"/><path d="M12 11.5V10a1.5 1.5 0 0 1 3 0v2M15 11a1.5 1.5 0 0 1 3 0v1.5M18 12a1.5 1.5 0 0 1 3 0v3a7 7 0 0 1-7 7h-1.5a6 6 0 0 1-4.6-2.15L4.4 16.5a1.5 1.5 0 0 1 2.2-2L9 17V9"/>',
};
function I(name, size = 20, sw = 2) {
  return `<svg class="ic" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round">${ICONS[name] || ''}</svg>`;
}

/* ---------- Master data ---------- */
const CATS = {
  food: { name: 'Makanan & Minuman', short: 'Makanan', icon: 'utensils', color: '#F43F5E', type: 'expense' },
  bills: { name: 'Tagihan & Utilitas', short: 'Tagihan', icon: 'zap', color: '#F59E0B', type: 'expense' },
  shopping: { name: 'Belanja', short: 'Belanja', icon: 'bag', color: '#8B5CF6', type: 'expense' },
  transport: { name: 'Transportasi', short: 'Transport', icon: 'car', color: '#0EA5E9', type: 'expense' },
  fun: { name: 'Hiburan', short: 'Hiburan', icon: 'film', color: '#EC4899', type: 'expense' },
  health: { name: 'Kesehatan', short: 'Kesehatan', icon: 'heart', color: '#14B8A6', type: 'expense' },
  debt: { name: 'Pembayaran Utang', short: 'Bayar Utang', icon: 'card', color: '#64748B', type: 'expense', hidden: true },
  salary: { name: 'Gaji', short: 'Gaji', icon: 'briefcase', color: '#10B981', type: 'income' },
  freelance: { name: 'Freelance', short: 'Freelance', icon: 'laptop', color: '#06B6D4', type: 'income' },
  bonus: { name: 'Bonus & Hadiah', short: 'Bonus', icon: 'gift', color: '#22C55E', type: 'income' },
};
const expenseCats = () => Object.keys(CATS).filter(k => CATS[k].type === 'expense' && !CATS[k].hidden);
const incomeCats = () => Object.keys(CATS).filter(k => CATS[k].type === 'income');

const ACC_META = {
  bank: { label: 'Rekening Bank', icon: 'bank', c1: '#0F766E', c2: '#14B8A6' },
  savings: { label: 'Tabungan', icon: 'piggy', c1: '#4338CA', c2: '#818CF8' },
  ewallet: { label: 'E-Wallet', icon: 'smartphone', c1: '#0369A1', c2: '#38BDF8' },
  cash: { label: 'Uang Tunai', icon: 'banknote', c1: '#B45309', c2: '#FBBF24' },
};
const ASSET_KINDS = {
  gold: { label: 'Emas', icon: 'coins', color: '#F59E0B' },
  stock: { label: 'Saham', icon: 'trending', color: '#10B981' },
  fund: { label: 'Reksa Dana', icon: 'pie', color: '#6366F1' },
  crypto: { label: 'Kripto', icon: 'gem', color: '#8B5CF6' },
  vehicle: { label: 'Kendaraan', icon: 'car', color: '#0EA5E9' },
  property: { label: 'Properti', icon: 'home', color: '#EC4899' },
};
const GOAL_ICONS = { target: '#0D9488', laptop: '#6366F1', plane: '#EC4899', home: '#4F46E5', car: '#0EA5E9', gift: '#F59E0B' };

const NW_HIST = [26100000, 27900000, 29600000, 31200000, 32800000]; // Jul–Nov
const MONTH_HIST = [
  { m: 'Jul', inc: 9600000, exp: 4900000 }, { m: 'Agu', inc: 9800000, exp: 5300000 },
  { m: 'Sep', inc: 9400000, exp: 4600000 }, { m: 'Okt', inc: 10200000, exp: 5600000 },
  { m: 'Nov', inc: 9900000, exp: 4800000 },
];
const YEAR_BASE = { inc: 106400000, exp: 54200000 }; // Jan–Nov 2026
const YEAR_CAT_BASE = { food: 14200000, bills: 12100000, shopping: 9800000, transport: 6900000, fun: 5200000, health: 6000000 };

function initialData() {
  return {
    accounts: [
      { id: 'bca', name: 'BCA Utama', type: 'bank', bal: 12500000, c1: '#0F766E', c2: '#14B8A6', num: '4821' },
      { id: 'mandiri', name: 'Mandiri Payroll', type: 'savings', bal: 5000000, c1: '#4338CA', c2: '#818CF8', num: '9034' },
      { id: 'gopay', name: 'GoPay', type: 'ewallet', bal: 750000, c1: '#0369A1', c2: '#38BDF8', num: '0812' },
      { id: 'cash', name: 'Dompet Tunai', type: 'cash', bal: 500000, c1: '#B45309', c2: '#FBBF24', num: 'CASH' },
    ],
    tx: [
      { id: 't1', type: 'expense', amt: 85000, acc: 'gopay', cat: 'food', date: '2026-12-18', time: '12:30', title: 'Kopi & Makan Siang' },
      { id: 't2', type: 'expense', amt: 150000, acc: 'mandiri', cat: 'transport', date: '2026-12-18', time: '08:15', title: 'Bensin & Tol' },
      { id: 't3', type: 'transfer', amt: 500000, acc: 'bca', to: 'gopay', date: '2026-12-17', time: '19:00', title: 'Top-Up GoPay' },
      { id: 't4', type: 'expense', amt: 1100000, acc: 'bca', cat: 'bills', date: '2026-12-17', time: '10:00', title: 'Listrik & Internet' },
      { id: 't5', type: 'expense', amt: 150000, acc: 'gopay', cat: 'fun', date: '2026-12-15', time: '20:00', title: 'Nonton Bioskop' },
      { id: 't6', type: 'expense', amt: 450000, acc: 'mandiri', cat: 'food', date: '2026-12-14', time: '19:30', title: 'Makan Malam Keluarga' },
      { id: 't7', type: 'expense', amt: 850000, acc: 'mandiri', cat: 'shopping', date: '2026-12-12', time: '16:00', title: 'Sepatu Lari' },
      { id: 't8', type: 'expense', amt: 615000, acc: 'bca', cat: 'food', date: '2026-12-10', time: '11:00', title: 'Belanja Bulanan' },
      { id: 't9', type: 'expense', amt: 400000, acc: 'gopay', cat: 'transport', date: '2026-12-09', time: '08:00', title: 'KRL & Ojek Online' },
      { id: 't10', type: 'expense', amt: 450000, acc: 'cash', cat: 'food', date: '2026-12-07', time: '13:00', title: 'Makan Siang Mingguan' },
      { id: 't11', type: 'expense', amt: 250000, acc: 'bca', cat: 'fun', date: '2026-12-05', time: '09:00', title: 'Netflix & Spotify' },
      { id: 't12', type: 'income', amt: 800000, acc: 'mandiri', cat: 'freelance', date: '2026-12-03', time: '15:00', title: 'Proyek Desain Logo' },
      { id: 't13', type: 'income', amt: 9200000, acc: 'bca', cat: 'salary', date: '2026-12-01', time: '09:00', title: 'Gaji Desember' },
    ],
    budgets: { overall: 5500000, cats: { food: 1800000, bills: 1200000, shopping: 750000, transport: 800000, fun: 600000 } },
    goals: [
      { id: 'g1', name: 'Dana Darurat', icon: 'shield', color: '#0D9488', target: 25000000, saved: 12500000, deadline: 'Des 2027', months: 12, linked: 'BCA Utama',
        contribs: [{ date: '2026-12-02', amt: 2500000, note: 'Alokasi gaji Desember' }, { date: '2026-11-02', amt: 2500000, note: 'Alokasi gaji November' }, { date: '2026-10-02', amt: 2500000, note: 'Alokasi gaji Oktober' }] },
      { id: 'g2', name: 'DP Rumah', icon: 'home', color: '#4F46E5', target: 50000000, saved: 8000000, deadline: 'Des 2029', months: 36, linked: 'Mandiri Payroll',
        contribs: [{ date: '2026-12-03', amt: 1000000, note: 'Tabungan rutin' }] },
      { id: 'g3', name: 'Liburan Jepang', icon: 'plane', color: '#EC4899', target: 15000000, saved: 15000000, deadline: 'Okt 2026', months: 0, linked: 'BCA Utama', done: true,
        contribs: [{ date: '2026-10-01', amt: 3000000, note: 'Pelunasan target' }] },
    ],
    assets: [
      { id: 'a1', name: 'Emas Antam 10 gram', kind: 'gold', value: 14250000, cost: 12000000 },
      { id: 'a2', name: 'Saham BBCA (7 lot)', kind: 'stock', value: 7000000, cost: 6300000 },
    ],
    liabilities: [
      { id: 'l1', name: 'Kartu Kredit Mandiri', icon: 'card', initial: 3500000, remaining: 2000000, note: 'Jatuh tempo 25 Des' },
      { id: 'l2', name: 'Cicilan Laptop 0%', icon: 'laptop', initial: 9000000, remaining: 3000000, note: 'Sisa 2 dari 6 cicilan' },
    ],
  };
}

/* ---------- State ---------- */
const state = {
  data: initialData(),
  theme: 'light', privacy: false, period: 'month',
  cur: { name: 'onboard', params: {} }, stack: [],
  q: '', ftype: 'all', facc: 'all', itab: 'overview',
  donutSel: null, barSel: 5, nwSel: 5, shown: {}, nudged: false,
  draft: null, form: {}, sheetFn: null, formHint: null, dlg: [],
  lastDeleted: null, pin: '', ob: 0, afterLock: 'home',
  settings: { pin: true, bio: true, autoBackup: true, autolock: '1m' },
  lastBackup: '18 Des 2026 • 09:00',
};
const D = () => state.data;
const acc = id => D().accounts.find(a => a.id === id);

/* ---------- Formatting ---------- */
const nf = n => Math.round(Math.abs(n)).toLocaleString('id-ID');
const rp = n => (n < 0 ? '-' : '') + 'Rp' + nf(n);
const money = n => (state.privacy ? 'Rp ••••••' : rp(n));
const signed = n => (state.privacy ? 'Rp ••••••' : (n > 0 ? '+' : n < 0 ? '-' : '') + 'Rp' + nf(n));
function shortRaw(n) {
  const a = Math.abs(n); let s;
  if (a >= 1e9) s = (Math.round(a / 1e7) / 100).toString().replace('.', ',') + 'M';
  else if (a >= 1e6) s = (Math.round(a / 1e4) / 100).toString().replace('.', ',') + 'jt';
  else if (a >= 1e3) s = (Math.round(a / 100) / 10).toString().replace('.', ',') + 'rb';
  else s = String(a);
  return (n < 0 ? '-' : '') + 'Rp' + s;
}
const short = n => (state.privacy ? 'Rp •••' : shortRaw(n));
const pct = (v, d = 1) => (v === null || v === undefined || !isFinite(v) ? '—' : v.toFixed(d).replace('.', ',') + '%');
function fdate(s) { const [y, m, d] = s.split('-').map(Number); return `${d} ${MONTHS[m - 1]} ${y}`; }
function dayLabel(s) {
  if (s === TODAY) return 'Hari ini';
  if (s === YESTERDAY) return 'Kemarin';
  const dt = new Date(s + 'T00:00:00');
  return `${DAYS[dt.getDay()]}, ${fdate(s)}`;
}
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const nowTime = () => { const d = new Date(); return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0'); };

/* ---------- Derived calculations ---------- */
const liquid = () => D().accounts.reduce((s, a) => s + a.bal, 0);
const otherAssets = () => D().assets.reduce((s, a) => s + a.value, 0);
const totalLiab = () => D().liabilities.reduce((s, l) => s + l.remaining, 0);
const netWorth = () => liquid() + otherAssets() - totalLiab();
const sortedTx = () => [...D().tx].sort((a, b) => (b.date + b.time).localeCompare(a.date + a.time));
function txIn(period) {
  return D().tx.filter(t => (period === 'day' ? t.date === TODAY : period === 'month' ? t.date.startsWith('2026-12') : t.date.startsWith('2026')));
}
function flow(period) {
  let inc = 0, exp = 0;
  for (const t of txIn(period)) { if (t.type === 'income') inc += t.amt; else if (t.type === 'expense') exp += t.amt; }
  if (period === 'year') { inc += YEAR_BASE.inc; exp += YEAR_BASE.exp; }
  return { inc, exp, net: inc - exp, rate: inc > 0 ? (inc - exp) / inc * 100 : null };
}
function catSpend(period = 'month') {
  const m = {};
  for (const t of txIn(period)) if (t.type === 'expense') m[t.cat] = (m[t.cat] || 0) + t.amt;
  if (period === 'year') for (const [k, v] of Object.entries(YEAR_CAT_BASE)) m[k] = (m[k] || 0) + v;
  return m;
}
function status(p) {
  if (p > 100) return { k: 'over', label: 'Lewat batas', color: 'var(--expense)', icon: 'alert' };
  if (p >= 80) return { k: 'warn', label: 'Hampir habis', color: 'var(--warn)', icon: 'alert' };
  return { k: 'ok', label: 'Aman', color: 'var(--income)', icon: 'check' };
}
function budgetRows() {
  const cs = catSpend('month');
  return Object.entries(D().budgets.cats).map(([cat, limit]) => { const spent = cs[cat] || 0; return { cat, limit, spent, pct: spent / limit * 100 }; });
}
function overallBudget() { const spent = flow('month').exp; const limit = D().budgets.overall; return { spent, limit, pct: spent / limit * 100 }; }

function insights() {
  const f = flow('month'), out = [];
  if (f.rate !== null) {
    if (f.rate >= 30) out.push({ tone: 'good', icon: 'sparkles', title: `Mantap! Kamu menabung ${pct(f.rate, 0)} dari pemasukan bulan ini`, text: `Dari ${short(f.inc)} yang masuk, tersisa ${short(f.net)} untuk ditabung.`, act: 'itabGo', v: 'overview' });
    else if (f.rate >= 0) out.push({ tone: 'warn', icon: 'info', title: `Rasio tabunganmu ${pct(f.rate, 0)} bulan ini`, text: 'Target sehat minimal 20–30%. Coba kurangi pengeluaran tidak penting.', act: 'itabGo', v: 'overview' });
    else out.push({ tone: 'bad', icon: 'alert', title: 'Pengeluaran melebihi pemasukan', text: `Defisit ${short(-f.net)} bulan ini.`, act: 'itabGo', v: 'overview' });
  }
  const rows = budgetRows();
  rows.filter(b => b.pct > 100).forEach(b => out.push({ tone: 'bad', icon: 'alert', title: `Budget ${CATS[b.cat].short} lewat ${short(b.spent - b.limit)}`, text: 'Tahan dulu pengeluaran kategori ini sampai akhir bulan ya.', act: 'itabGo', v: 'budget' }));
  const warn = rows.filter(b => b.pct >= 80 && b.pct <= 100);
  if (warn.length) out.push({ tone: 'warn', icon: 'pie', title: `${warn.length} budget hampir habis`, text: warn.map(b => `${CATS[b.cat].short} ${pct(b.pct, 0)}`).join(' • '), act: 'itabGo', v: 'budget' });
  const cs = Object.entries(catSpend('month')).sort((a, b) => b[1] - a[1]);
  if (cs.length) out.push({ tone: 'info', icon: 'pie', title: `Pengeluaran terbesar: ${CATS[cs[0][0]].short}`, text: `${pct(cs[0][1] / f.exp * 100, 0)} dari total pengeluaran bulan ini (${short(cs[0][1])}).`, act: 'tab', to: 'insights' });
  return out;
}

function applyTx(t, s) {
  const a = acc(t.acc);
  if (t.type === 'income') a.bal += s * t.amt;
  else if (t.type === 'expense') a.bal -= s * t.amt;
  else if (t.type === 'transfer') { a.bal -= s * t.amt; acc(t.to).bal += s * t.amt; }
}

/* ---------- Charts ---------- */
function scalePts(vals, w, h, pad = 6) {
  const mn = Math.min(...vals), mx = Math.max(...vals), r = mx - mn || 1;
  return vals.map((v, i) => [pad + i * (w - 2 * pad) / (vals.length - 1), pad + (h - 2 * pad) * (1 - (v - mn) / r)]);
}
function smoothPath(p) {
  let d = `M${p[0][0]},${p[0][1]}`;
  for (let i = 0; i < p.length - 1; i++) {
    const p0 = p[i - 1] || p[i], p1 = p[i], p2 = p[i + 1], p3 = p[i + 2] || p2;
    d += ` C${p1[0] + (p2[0] - p0[0]) / 6},${p1[1] + (p2[1] - p0[1]) / 6} ${p2[0] - (p3[0] - p1[0]) / 6},${p2[1] - (p3[1] - p1[1]) / 6} ${p2[0]},${p2[1]}`;
  }
  return d;
}
function sparkline(vals, w = 321, h = 58) {
  const p = scalePts(vals, w, h, 6), line = smoothPath(p), last = p[p.length - 1];
  const area = `${line} L${last[0]},${h} L${p[0][0]},${h} Z`;
  return `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs><linearGradient id="spk" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".35"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>
    <path d="${area}" fill="url(#spk)"/><path class="draw" d="${line}" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/>
    <circle class="pulse" cx="${last[0]}" cy="${last[1]}" r="4.5" fill="#fff"/><circle cx="${last[0]}" cy="${last[1]}" r="4.5" fill="#fff"/></svg>`;
}
function ring(p, color, size = 64, sw = 7, label = '', track = 'var(--surface2)') {
  const r = (size - sw) / 2, c = 2 * Math.PI * r, v = Math.min(100, Math.max(0, p || 0)), h = size / 2;
  return `<div class="ring" style="width:${size}px;height:${size}px"><svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">
    <circle cx="${h}" cy="${h}" r="${r}" fill="none" style="stroke:${track}" stroke-width="${sw}"/>
    <circle class="ring-fg" cx="${h}" cy="${h}" r="${r}" fill="none" style="stroke:${color};--c:${c}" stroke-width="${sw}" stroke-linecap="round" stroke-dasharray="${c}" stroke-dashoffset="${c * (1 - v / 100)}" transform="rotate(-90 ${h} ${h})"/></svg>
    <div class="ring-lbl">${label}</div></div>`;
}
function donut(entries, total, sel, size = 152, sw = 22) {
  const h = size / 2, r = (size - sw) / 2, c = 2 * Math.PI * r; let off = 0;
  const segs = entries.map(([k, v], i) => {
    const len = v / total * c, gap = entries.length > 1 ? 3 : 0;
    const s = `<circle class="seg-arc ${sel !== null && sel !== i ? 'dim' : ''}" data-act="donutSel" data-i="${i}" cx="${h}" cy="${h}" r="${r}" fill="none" style="stroke:${CATS[k].color}" stroke-width="${sel === i ? sw + 8 : sw}" stroke-dasharray="${Math.max(0.1, len - gap)} ${c}" stroke-dashoffset="${-off}" transform="rotate(-90 ${h} ${h})"/>`;
    off += len; return s;
  }).join('');
  return `<svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}"><circle cx="${h}" cy="${h}" r="${r}" fill="none" style="stroke:var(--surface2)" stroke-width="${sw}"/>${segs}</svg>`;
}
function barChart(data, sel) {
  const w = 321, h = 150, base = h - 22, max = Math.max(...data.flatMap(d => [d.inc, d.exp])), gw = w / data.length;
  const bars = data.map((d, i) => {
    const cx = i * gw + gw / 2, ih = d.inc / max * (base - 10), eh = d.exp / max * (base - 10), on = i === sel;
    return `<g class="bar-g" data-act="barSel" data-i="${i}">
      <rect class="bar-hit" x="${i * gw + 3}" y="0" width="${gw - 6}" height="${h}" rx="10" style="fill:${on ? 'var(--surface2)' : 'transparent'}"/>
      <rect class="bar-r" x="${cx - 13}" y="${base - ih}" width="12" height="${ih}" rx="4" style="fill:var(--income);opacity:${on || sel === null ? 1 : .45};animation-delay:${i * .06}s"/>
      <rect class="bar-r" x="${cx + 1}" y="${base - eh}" width="12" height="${eh}" rx="4" style="fill:var(--expense);opacity:${on || sel === null ? 1 : .45};animation-delay:${i * .06 + .03}s"/>
      <text x="${cx}" y="${h - 4}" text-anchor="middle" font-size="11" font-weight="${on ? 700 : 500}" style="fill:${on ? 'var(--text)' : 'var(--muted)'}">${d.m}</text></g>`;
  }).join('');
  return `<div class="chart"><svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${bars}</svg></div>`;
}
function lineChart(vals, labels, sel) {
  const w = 321, h = 150, ch = h - 24, p = scalePts(vals, w, ch, 14), line = smoothPath(p), last = p[p.length - 1];
  const area = `${line} L${last[0]},${ch} L${p[0][0]},${ch} Z`;
  return `<div class="chart"><svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs><linearGradient id="nwg" x1="0" x2="0" y1="0" y2="1"><stop offset="0" style="stop-color:var(--primary)" stop-opacity=".3"/><stop offset="1" style="stop-color:var(--primary)" stop-opacity="0"/></linearGradient></defs>
    <path d="${area}" fill="url(#nwg)"/><path class="draw" d="${line}" fill="none" style="stroke:var(--primary)" stroke-width="3" stroke-linecap="round" stroke-dasharray="1000"/>
    ${p.map((pt, i) => `<line x1="${pt[0]}" x2="${pt[0]}" y1="${pt[1]}" y2="${ch}" style="stroke:var(--primary);opacity:${i === sel ? .35 : 0}" stroke-dasharray="3 3"/>
      <circle class="line-pt" data-act="nwSel" data-i="${i}" cx="${pt[0]}" cy="${pt[1]}" r="${i === sel ? 7 : 4.5}" style="fill:${i === sel ? 'var(--primary)' : 'var(--surface)'};stroke:var(--primary)" stroke-width="2.5"/>
      <circle data-act="nwSel" data-i="${i}" cx="${pt[0]}" cy="${pt[1]}" r="16" fill="transparent" style="cursor:pointer"/>
      <text x="${pt[0]}" y="${h - 4}" text-anchor="middle" font-size="11" font-weight="${i === sel ? 700 : 500}" style="fill:${i === sel ? 'var(--text)' : 'var(--muted)'}">${labels[i]}</text>`).join('')}
  </svg></div>`;
}

/* ---------- Shared UI helpers ---------- */
function count(key, val) {
  const from = state.shown[key] ?? 0; state.shown[key] = val;
  return `<span class="count" data-count="${val}" data-from="${from}">${money(val)}</span>`;
}
function header(title, { back = false, right = '' } = {}) {
  return `<header class="appbar">${back ? `<button class="icon-btn tap" data-act="back" aria-label="Kembali">${I('back', 22)}</button>` : ''}<h1>${title}</h1><div class="appbar-r">${right}</div></header>`;
}
function emptyState(icon, title, text, btn = '', act = '') {
  return `<div class="empty"><div class="empty-art">${I(icon, 36, 1.8)}</div><b>${title}</b><p>${text}</p>${btn ? `<button class="btn btn-primary tap" data-act="${act}">${btn}</button>` : ''}</div>`;
}
function txMeta(t) {
  if (t.type === 'transfer') return { icon: 'transfer', color: '#3B82F6', cls: 'trf', dir: 'transfer', sub: `${acc(t.acc).name} → ${acc(t.to).name}`, amtStr: money(t.amt) };
  const c = CATS[t.cat], inc = t.type === 'income';
  return { icon: c.icon, color: c.color, cls: inc ? 'inc' : 'exp', dir: inc ? 'arrowDown' : 'arrowUp', sub: `${c.short} • ${acc(t.acc).name}`, amtStr: inc ? signed(t.amt) : signed(-t.amt) };
}
function txRow(t, swipe = false, nudge = false) {
  const m = txMeta(t);
  const row = `<div class="tx-row" data-act="tx" data-id="${t.id}"><span class="tx-ic" style="--c:${m.color}">${I(m.icon, 19)}<em class="tx-dir ${m.cls}">${I(m.dir, 10, 3)}</em></span>
    <div class="tx-main"><b>${esc(t.title)}</b><small>${esc(m.sub)}</small></div><div class="tx-amt ${m.cls}">${m.amtStr}<small>${t.date === TODAY ? t.time : fdate(t.date).replace(' 2026', '')}</small></div></div>`;
  if (!swipe) return row;
  return `<div class="swipe ${nudge ? 'nudge' : ''}" data-id="${t.id}"><div class="swipe-actions"><button class="sa edit" data-act="editTx" data-id="${t.id}">${I('edit', 18)}Edit</button><button class="sa del" data-act="delTx" data-id="${t.id}">${I('trash', 18)}Hapus</button></div>${row}</div>`;
}
function seg(items, cur, act) {
  const i = Math.max(0, items.findIndex(x => x[0] === cur));
  return `<div class="seg">${items.map((x, j) => `<button class="${j === i ? 'on' : ''}" data-act="${act}" data-v="${x[0]}" data-i="${j}">${x[1]}</button>`).join('')}<span class="seg-ind" style="--i:${i}"></span></div>`;
}
function catChip(k, on, act, key = '', badge = '') {
  const c = CATS[k];
  return `<button class="cat-chip ${on ? 'on' : ''}" style="--c:${c.color}" data-act="${act}" data-k="${key}" data-v="${k}"><span>${I(c.icon, 18)}</span>${c.short}${badge ? `<em>${badge}</em>` : ''}</button>`;
}
function accChip(a, on, act, disabled = false) {
  return `<button class="acc-chip ${on ? 'on' : ''} ${disabled ? 'disabled' : ''}" data-act="${act}" data-v="${a.id}" style="--c:${a.c2}"><span class="ac-ic">${I(ACC_META[a.type].icon, 16)}</span><span><b>${esc(a.name)}</b><small>${money(a.bal)}</small></span></button>`;
}
const sw = (on, act, extra = '') => `<button class="switch ${on ? 'on' : ''}" data-act="${act}" ${extra} aria-pressed="${on}"><i></i></button>`;
function setRow(icon, color, title, sub, right, act = '', extra = '') {
  return `<div class="set-row ${act ? 'tap' : ''}" ${act ? `data-act="${act}" ${extra}` : ''}><span class="set-ic" style="--c:${color}">${I(icon, 18)}</span><div class="set-main"><b>${title}</b>${sub ? `<small>${sub}</small>` : ''}</div>${right}</div>`;
}

/* =========================================================
   SCREENS
   ========================================================= */
const OB = [
  { icon: 'wallet', title: 'Semua uangmu dalam satu layar', text: 'Saldo rekening, e-wallet, aset, dan utang terkumpul jadi satu angka: kekayaan bersihmu.', chips: [['+Rp9,2jt', 'Gaji masuk', 'inc'], ['Rp35jt', 'Kekayaan bersih', 'pri']] },
  { icon: 'pie', title: 'Budget yang gampang dipahami', text: 'Warna, ikon, dan kalimat sederhana memberi tahu kapan pengeluaranmu aman atau mulai kebablasan.', chips: [['89%', 'Makanan • Hampir habis', 'warn'], ['69%', 'Transport • Aman', 'inc']] },
  { icon: 'shield', title: 'Privat & aman, 100% offline', text: 'Data terenkripsi di HP-mu sendiri. Kunci dengan PIN atau sidik jari, dan backup kapan saja.', chips: [['AES-256', 'Terenkripsi', 'pri'], ['Offline', 'Tanpa server', 'inc']] },
];
function sOnboard() {
  const s = OB[state.ob];
  return `<div class="onb">
    <div class="onb-top"><span class="brand">${I('wallet', 20)} Personal Finance</span>${state.ob < 2 ? '<button class="link-btn" data-act="obSkip">Lewati</button>' : ''}</div>
    <div class="onb-art">
      <div class="onb-ring r2"></div><div class="onb-ring r1"></div><div class="onb-orb"></div>
      <div class="onb-icon">${I(s.icon, 60, 1.6)}</div>
      <div class="onb-chip c1"><b class="t-${s.chips[0][2]}">${s.chips[0][0]}</b><small>${s.chips[0][1]}</small></div>
      <div class="onb-chip c2"><b class="t-${s.chips[1][2]}">${s.chips[1][0]}</b><small>${s.chips[1][1]}</small></div>
    </div>
    <div class="onb-text"><h2>${s.title}</h2><p>${s.text}</p></div>
    <div class="onb-dots">${OB.map((_, i) => `<i class="${i === state.ob ? 'on' : ''}"></i>`).join('')}</div>
    <button class="btn btn-primary btn-block tap" data-act="obNext">${state.ob < 2 ? 'Lanjut' : 'Mulai Sekarang'} ${I('chevron', 18)}</button>
  </div>`;
}

function sLock() {
  const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'bio', '0', 'del'];
  return `<div class="lock">
    <div class="lock-logo">${I('wallet', 32, 1.8)}</div>
    <h2>Selamat datang kembali</h2><p>Masukkan PIN atau gunakan sidik jari</p>
    <div class="pin-dots" id="pinDots">${[0, 1, 2, 3, 4, 5].map(i => `<i class="${i < state.pin.length ? 'on' : ''}"></i>`).join('')}</div>
    <div class="pin-msg" id="pinMsg">PIN demo: <b>123456</b></div>
    <div class="pinpad">${keys.map(k => k === 'bio'
      ? `<button class="pk bio" id="bioBtn" data-act="bio" aria-label="Sidik jari">${state.settings.bio && state.settings.pin ? I('fingerprint', 28) : ''}</button>`
      : k === 'del' ? `<button class="pk" data-act="pin" data-k="del">${I('backspace', 24)}</button>`
        : `<button class="pk" data-act="pin" data-k="${k}">${k}</button>`).join('')}</div>
    <div class="lock-foot">${I('shield', 14)} Database terenkripsi SQLCipher • Offline</div>
  </div>`;
}

function sHome() {
  const nw = netWorth(), prev = NW_HIST[NW_HIST.length - 1], delta = nw - prev;
  const f = flow(state.period);
  const pl = { day: 'Hari Ini', month: 'Bulan Ini', year: 'Tahun Ini' }[state.period];
  const cs = Object.entries(catSpend(state.period)).sort((a, b) => b[1] - a[1]);
  const tot = cs.reduce((s, e) => s + e[1], 0);
  const maxF = Math.max(f.inc, f.exp, 1);
  const sel = state.donutSel !== null && state.donutSel < cs.length ? state.donutSel : null;
  const ov = overallBudget(), ovs = status(ov.pct);
  const brs = budgetRows().sort((a, b) => b.pct - a.pct).slice(0, 3);

  return `
  <header class="home-head"><div class="avatar">WF</div><div class="hello"><small>Selamat siang 👋</small><b>Walid Fadilah</b></div>
    <div class="appbar-r"><button class="icon-btn tap" data-act="theme" aria-label="Ganti tema">${I(state.theme === 'dark' ? 'sun' : 'moon', 19)}</button></div></header>

  <section class="hero" data-act="go" data-to="networth">
    <div class="hero-blob b1"></div><div class="hero-blob b2"></div>
    <div class="hero-top"><span class="hero-label">${I('gem', 14)} Kekayaan Bersih <i class="info-i" data-act="explain" data-k="nw">${I('info', 14)}</i></span>
      <button class="glass-btn tap" data-act="privacy" aria-label="Sembunyikan saldo">${I(state.privacy ? 'eyeOff' : 'eye', 17)}</button></div>
    <div class="hero-amount">${count('nw', nw)}</div>
    <span class="hero-delta ${delta >= 0 ? 'up' : 'down'}">${I(delta >= 0 ? 'trending' : 'trendDown', 14)} ${delta >= 0 ? '+' : ''}${short(delta)} (${pct(delta / prev * 100)}) dari bulan lalu</span>
    <div class="hero-spark">${sparkline([...NW_HIST, nw])}</div>
    <div class="hero-split">
      <div><span>Rekening</span><b>${short(liquid())}</b></div>
      <div><span>Aset lain</span><b>${short(otherAssets())}</b></div>
      <div><span>Utang</span><b>-${short(totalLiab())}</b></div>
    </div>
  </section>

  <div class="quick">
    <button class="qa tap" data-act="add" data-mode="income"><span class="qa-ic inc">${I('arrowDown', 22)}</span>Pemasukan</button>
    <button class="qa tap" data-act="add" data-mode="expense"><span class="qa-ic exp">${I('arrowUp', 22)}</span>Pengeluaran</button>
    <button class="qa tap" data-act="add" data-mode="transfer"><span class="qa-ic trf">${I('transfer', 22)}</span>Transfer</button>
    <button class="qa tap" data-act="itabGo" data-v="budget"><span class="qa-ic ind">${I('pie', 22)}</span>Budget</button>
  </div>

  <div class="ins-scroll">${insights().map(x => `<button class="ins tone-${x.tone} tap" data-act="${x.act}" data-v="${x.v || ''}" data-to="${x.to || ''}"><span class="ins-ic">${I(x.icon, 19)}</span><div><b>${x.title}</b><p>${x.text}</p></div></button>`).join('')}</div>

  ${seg([['day', 'Hari ini'], ['month', 'Bulan ini'], ['year', 'Tahun ini']], state.period, 'period')}

  <section class="card">
    <div class="card-h"><h3>Arus Kas ${pl}</h3><span class="pill p-pri">${f.rate === null ? 'Belum ada pemasukan' : 'Tabungan ' + pct(f.rate, 0)}</span></div>
    <div class="cf-line"><div><small>${I('arrowDown', 13, 2.5)} Pemasukan</small><b class="t-inc">${signed(f.inc)}</b></div><div class="bar"><i style="width:${f.inc / maxF * 100}%;--c:var(--income)"></i></div></div>
    <div class="cf-line"><div><small>${I('arrowUp', 13, 2.5)} Pengeluaran</small><b class="t-exp">${signed(-f.exp)}</b></div><div class="bar"><i style="width:${f.exp / maxF * 100}%;--c:var(--expense)"></i></div></div>
    <div class="cf-net"><span>Sisa uang (masuk − keluar)</span><b>${signed(f.net)}</b></div>
  </section>

  <section class="card">
    <div class="card-h"><h3>Ke mana uangmu pergi?</h3><span class="muted sm">Tap untuk detail</span></div>
    ${tot === 0 ? emptyState('pie', 'Belum ada pengeluaran', 'Pengeluaran yang kamu catat akan tampil di sini per kategori.', 'Catat Pengeluaran', 'addExpense') : `
    <div class="donut-wrap">
      <div class="donut-box">${donut(cs, tot, sel)}<div class="donut-center">${sel === null ? `<small>Total keluar</small><b>${short(tot)}</b>` : `<small>${CATS[cs[sel][0]].short}</small><b>${short(cs[sel][1])}</b><small>${pct(cs[sel][1] / tot * 100, 0)}</small>`}</div></div>
      <div class="dl">${cs.slice(0, 6).map(([k, v], i) => `<button class="dl-row ${sel === i ? 'sel' : ''}" data-act="donutSel" data-i="${i}"><span class="dot" style="background:${CATS[k].color}"></span><span>${CATS[k].short}</span><b>${pct(v / tot * 100, 0)}</b></button>`).join('')}</div>
    </div>`}
  </section>

  <section class="card">
    <div class="card-h"><h3>Budget Desember</h3><button class="link-btn" data-act="itabGo" data-v="budget">Lihat semua ${I('chevron', 14)}</button></div>
    <div class="bm-row"><div class="bm-top">${I('wallet', 16)} Total bulanan <span class="pill p-${ovs.k}">${I(ovs.icon, 11, 3)} ${ovs.label}</span></div>
      <div class="bar"><i style="width:${Math.min(100, ov.pct)}%;--c:${ovs.color}"></i></div>
      <div class="bm-foot"><span>${short(ov.spent)} dari ${short(ov.limit)}</span><span>${ov.limit - ov.spent >= 0 ? `Sisa ${short(ov.limit - ov.spent)}` : `Lewat ${short(ov.spent - ov.limit)}`}</span></div></div>
    ${brs.map(b => { const st = status(b.pct), c = CATS[b.cat]; return `<div class="bm-row"><div class="bm-top"><span style="color:${c.color}">${I(c.icon, 16)}</span> ${c.short}<span class="pill p-${st.k}">${I(st.icon, 11, 3)} ${pct(b.pct, 0)}</span></div><div class="bar"><i style="width:${Math.min(100, b.pct)}%;--c:${st.color}"></i></div></div>`; }).join('')}
  </section>

  <div class="sec-head"><h4>Transaksi Terbaru</h4><button class="link-btn" data-act="tab" data-to="activity">Lihat semua ${I('chevron', 14)}</button></div>
  <div class="tx-list">${sortedTx().slice(0, 5).map(t => txRow(t)).join('')}</div>`;
}

function sActivity() {
  const f = flow('month');
  return `${header('Aktivitas', { right: `<button class="icon-btn tap" data-act="exportCsv" aria-label="Ekspor CSV">${I('download', 19)}</button>` })}
  <div class="act-sum"><div><small>Masuk • Des</small><b class="t-inc">${short(f.inc)}</b></div><div><small>Keluar • Des</small><b class="t-exp">${short(f.exp)}</b></div><div><small>Sisa</small><b>${short(f.net)}</b></div></div>
  <label class="search">${I('search', 18)}<input data-input="q" placeholder="Cari transaksi, kategori, rekening…" value="${esc(state.q)}"></label>
  <div class="chip-row">${[['all', 'Semua'], ['income', 'Pemasukan'], ['expense', 'Pengeluaran'], ['transfer', 'Transfer']].map(([k, l]) => `<button class="fchip f-${k} ${state.ftype === k ? 'on' : ''}" data-act="ftype" data-v="${k}">${l}</button>`).join('')}</div>
  <div class="chip-row">${[['all', 'Semua rekening'], ...D().accounts.map(a => [a.id, a.name])].map(([k, l]) => `<button class="fchip ${state.facc === k ? 'on' : ''}" data-act="facc" data-v="${k}">${esc(l)}</button>`).join('')}</div>
  <p class="hint-line">${I('hand', 14)} Geser transaksi ke kiri untuk <b>Edit</b> atau <b>Hapus</b></p>
  <div id="actList">${actList()}</div>`;
}
function searchText(t) {
  return [t.title, t.cat ? CATS[t.cat].name : 'transfer', acc(t.acc).name, t.to ? acc(t.to).name : '', String(t.amt)].join(' ').toLowerCase();
}
function actList() {
  const q = state.q.trim().toLowerCase();
  const list = sortedTx().filter(t => (state.ftype === 'all' || t.type === state.ftype) && (state.facc === 'all' || t.acc === state.facc || t.to === state.facc) && (!q || searchText(t).includes(q)));
  if (!list.length) return emptyState('search', 'Tidak ada transaksi', 'Coba kata kunci lain atau ubah filter di atas.', 'Reset filter', 'resetFilter');
  const groups = {};
  list.forEach(t => (groups[t.date] = groups[t.date] || []).push(t));
  let first = !state.nudged; state.nudged = true;
  return `<div class="tx-list">${Object.entries(groups).map(([d, ts]) => {
    const net = ts.reduce((s, t) => s + (t.type === 'income' ? t.amt : t.type === 'expense' ? -t.amt : 0), 0);
    return `<div class="tg-head"><span>${dayLabel(d)}</span><span class="${net > 0 ? 't-inc' : net < 0 ? 't-exp' : ''}">${net === 0 ? '—' : signed(net)}</span></div>${ts.map(t => { const h = txRow(t, true, first); first = false; return h; }).join('')}`;
  }).join('')}</div>`;
}

function impactLines(t) {
  const a = acc(t.acc);
  if (t.type === 'transfer') return [`Saldo <b>${esc(a.name)}</b> berkurang ${money(t.amt)}, saldo <b>${esc(acc(t.to).name)}</b> bertambah ${money(t.amt)}`, 'Total saldo & kekayaan bersih <b>tidak berubah</b>', 'Tidak dihitung sebagai pemasukan maupun pengeluaran'];
  if (t.type === 'income') return [`Saldo <b>${esc(a.name)}</b> bertambah ${money(t.amt)}`, `Kekayaan bersih naik ${money(t.amt)}`, `Menambah pemasukan bulan ${MONTHS[+t.date.slice(5, 7) - 1]}`];
  if (t.cat === 'debt') return [`Saldo <b>${esc(a.name)}</b> berkurang ${money(t.amt)}`, 'Sisa utang ikut berkurang — <b>kekayaan bersih tetap</b>'];
  const out = [`Saldo <b>${esc(a.name)}</b> berkurang ${money(t.amt)}`];
  const lim = D().budgets.cats[t.cat];
  if (lim) { const sp = catSpend('month')[t.cat] || 0; out.push(`Memakai <b>${pct(t.amt / lim * 100)}</b> budget ${CATS[t.cat].short} (total terpakai ${pct(sp / lim * 100, 0)})`); }
  out.push('Mengurangi sisa arus kas bulan ini');
  return out;
}
function sTxDetail(p) {
  const t = D().tx.find(x => x.id === p.id);
  if (!t) return header('Detail', { back: true }) + emptyState('file', 'Transaksi tidak ditemukan', 'Mungkin sudah dihapus.', 'Kembali', 'back');
  const m = txMeta(t), lbl = { income: 'Pemasukan', expense: 'Pengeluaran', transfer: 'Transfer' }[t.type];
  const rows = [['Rekening', t.type === 'transfer' ? `${acc(t.acc).name} → ${acc(t.to).name}` : acc(t.acc).name], t.type !== 'transfer' ? ['Kategori', CATS[t.cat].name] : null, ['Tanggal', `${dayLabel(t.date)} • ${t.time}`], ['Catatan', t.title]].filter(Boolean);
  return `${header('Detail Transaksi', { back: true })}
  <section class="detail-hero ${m.cls}"><span class="dh-ic" style="--c:${m.color}">${I(m.icon, 32)}</span><span class="pill p-${m.cls}">${I(m.dir, 12, 3)} ${lbl}</span><div class="dh-amt">${m.amtStr}</div><p>${esc(t.title)}</p></section>
  <section class="card list-card">${rows.map(r => `<div class="kv"><span>${r[0]}</span><b>${esc(r[1])}</b></div>`).join('')}</section>
  <section class="card impact"><div class="card-h"><h3>${I('sparkles', 16)} Dampak transaksi ini</h3></div><ul>${impactLines(t).map(x => `<li>${x}</li>`).join('')}</ul></section>
  <div class="btn-row"><button class="btn btn-soft tap" data-act="editTx" data-id="${t.id}">${I('edit', 18)} Edit</button><button class="btn btn-danger tap" data-act="delTx" data-id="${t.id}">${I('trash', 18)} Hapus</button></div>`;
}

function bankCard(a, big = false) {
  const m = ACC_META[a.type];
  return `<div class="bank-card ${big ? 'big' : 'tap'}" ${big ? '' : `data-act="go" data-to="accdetail" data-id="${a.id}"`} style="--c1:${a.c1};--c2:${a.c2}">
    <div class="bc-top"><span class="bc-type">${I(m.icon, 14)} ${m.label}</span>${a.type === 'cash' ? I('banknote', 22) : '<span class="bc-chip"></span>'}</div>
    <div class="bc-name">${esc(a.name)}</div><div class="bc-bal">${money(a.bal)}</div><div class="bc-num">${a.type === 'cash' ? 'UANG TUNAI' : '•••• ' + a.num}</div></div>`;
}
function sAccounts() {
  const L = liquid(), accs = D().accounts, pos = accs.reduce((s, a) => s + Math.max(0, a.bal), 0) || 1;
  return `${header('Rekening', { right: `<button class="icon-btn tap" data-act="openAccount" aria-label="Tambah rekening">${I('plus', 20)}</button>` })}
  <section class="acc-total"><small>Total saldo semua rekening <i class="info-i" data-act="explain" data-k="liquid">${I('info', 13)}</i></small><div class="acc-total-amt">${count('liq', L)}</div><span>${accs.length} rekening aktif • otomatis dihitung ke kekayaan bersih</span></section>
  <div class="cards-scroll">${accs.map(a => bankCard(a)).join('')}</div>
  <div class="quick q3">
    <button class="qa tap" data-act="add" data-mode="transfer"><span class="qa-ic trf">${I('transfer', 22)}</span>Transfer</button>
    <button class="qa tap" data-act="go" data-to="networth"><span class="qa-ic ind">${I('gem', 22)}</span>Aset & Utang</button>
    <button class="qa tap" data-act="openAccount"><span class="qa-ic pri">${I('plus', 22)}</span>Rekening Baru</button>
  </div>
  <section class="card"><div class="card-h"><h3>Sebaran saldo</h3><span class="muted sm">${short(L)}</span></div>
    <div class="stack-bar">${accs.map(a => `<i style="width:${Math.max(0, a.bal) / pos * 100}%;background:${a.c2}"></i>`).join('')}</div>
    ${accs.map(a => `<div class="acc-row" data-act="go" data-to="accdetail" data-id="${a.id}"><span class="tx-ic" style="--c:${a.c2}">${I(ACC_META[a.type].icon, 18)}</span><div class="ar-main"><b>${esc(a.name)}</b><small>${ACC_META[a.type].label}</small></div><div class="ar-r"><b class="${a.bal < 0 ? 't-exp' : ''}">${money(a.bal)}</b><small>${pct(Math.max(0, a.bal) / pos * 100, 0)} dari total</small></div></div>`).join('')}
  </section>
  <section class="card nw-mini tap" data-act="go" data-to="networth"><span class="ins-ic">${I('gem', 20)}</span><div><small>Kekayaan bersih (rekening + aset − utang)</small><b>${money(netWorth())}</b></div>${I('chevron', 18)}</section>`;
}
function sAccDetail(p) {
  const a = acc(p.id);
  if (!a) return header('Rekening', { back: true }) + emptyState('wallet', 'Rekening tidak ditemukan', '', 'Kembali', 'back');
  const txs = sortedTx().filter(t => t.acc === a.id || t.to === a.id);
  const mon = txs.filter(t => t.date.startsWith('2026-12'));
  const mIn = mon.reduce((s, t) => s + ((t.type === 'income' && t.acc === a.id) || (t.type === 'transfer' && t.to === a.id) ? t.amt : 0), 0);
  const mOut = mon.reduce((s, t) => s + ((t.type === 'expense' && t.acc === a.id) || (t.type === 'transfer' && t.acc === a.id) ? t.amt : 0), 0);
  return `${header(esc(a.name), { back: true })}
  ${bankCard(a, true)}
  <div class="stat-grid"><div class="stat"><small>${I('arrowDown', 13, 2.5)} Masuk bulan ini</small><b class="t-inc">${signed(mIn)}</b></div><div class="stat"><small>${I('arrowUp', 13, 2.5)} Keluar bulan ini</small><b class="t-exp">${signed(-mOut)}</b></div></div>
  <div class="btn-row"><button class="btn btn-primary tap" data-act="add" data-mode="transfer" data-from="${a.id}">${I('transfer', 18)} Transfer</button><button class="btn btn-soft tap" data-act="add" data-mode="expense" data-from="${a.id}">${I('plus', 18)} Catat</button></div>
  <div class="sec-head"><h4>Riwayat transaksi</h4><span class="muted sm">${txs.length} transaksi</span></div>
  <div class="tx-list">${txs.length ? txs.map(t => txRow(t)).join('') : emptyState('list', 'Belum ada transaksi', 'Transaksi untuk rekening ini akan muncul di sini.')}</div>`;
}

function sInsights() {
  return `${header('Insights', { right: `<button class="icon-btn tap" data-act="go" data-to="networth" aria-label="Aset & utang">${I('gem', 19)}</button>` })}
  ${seg([['overview', 'Ringkasan'], ['budget', 'Budget'], ['goals', 'Target']], state.itab, 'itab')}
  ${state.itab === 'overview' ? insOverview() : state.itab === 'budget' ? insBudget() : insGoals()}`;
}
function insOverview() {
  const f = flow('month');
  const months = [...MONTH_HIST, { m: 'Des', inc: f.inc, exp: f.exp }], s = months[state.barSel];
  const nwVals = [...NW_HIST, netWorth()], labels = ['Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'], ns = state.nwSel;
  const nd = ns > 0 ? nwVals[ns] - nwVals[ns - 1] : 0;
  const cs = Object.entries(catSpend('month')).sort((a, b) => b[1] - a[1]), mx = cs.length ? cs[0][1] : 1;
  const srText = f.rate === null ? 'Belum ada pemasukan bulan ini.' : f.rate >= 30 ? 'Keren! Di atas target sehat 20–30%. Pertahankan ya.' : f.rate >= 0 ? 'Masih positif, tapi bisa ditingkatkan ke 20–30%.' : 'Pengeluaran lebih besar dari pemasukan.';
  return `
  <section class="card sr-card">${ring(f.rate ?? 0, 'var(--income)', 98, 11, `<b>${pct(f.rate, 0)}</b><small>ditabung</small>`)}
    <div><h3>Rasio Tabungan <i class="info-i" data-act="explain" data-k="savings">${I('info', 13)}</i></h3><p>${srText}</p><div class="mini-kv"><span>Masuk <b class="t-inc">${short(f.inc)}</b></span><span>Keluar <b class="t-exp">${short(f.exp)}</b></span></div></div></section>
  <section class="card"><div class="card-h"><h3>Pemasukan vs Pengeluaran</h3><span class="muted sm">6 bulan</span></div>
    <div class="chart-tip"><b>${s.m} 2026</b> • <span class="t-inc">Masuk ${short(s.inc)}</span> • <span class="t-exp">Keluar ${short(s.exp)}</span> • Sisa <b>${short(s.inc - s.exp)}</b></div>
    ${barChart(months, state.barSel)}
    <div class="legend"><span><i style="background:var(--income)"></i>Pemasukan</span><span><i style="background:var(--expense)"></i>Pengeluaran</span><span>${I('tap', 13)} Tap batang</span></div></section>
  <section class="card"><div class="card-h"><h3>Tren Kekayaan Bersih</h3><button class="link-btn" data-act="go" data-to="networth">Detail ${I('chevron', 14)}</button></div>
    <div class="chart-tip"><b>${labels[ns]} 2026 • ${money(nwVals[ns])}</b>${ns > 0 ? ` • <span class="${nd >= 0 ? 't-inc' : 't-exp'}">${nd >= 0 ? '▲' : '▼'} ${short(Math.abs(nd))} dari ${labels[ns - 1]}</span>` : ''}</div>
    ${lineChart(nwVals, labels, ns)}</section>
  <section class="card"><div class="card-h"><h3>Kategori terbesar</h3><span class="muted sm">Desember</span></div>
    ${cs.map(([k, v]) => `<div class="rank-row"><span class="tx-ic" style="--c:${CATS[k].color}">${I(CATS[k].icon, 16)}</span><div><div class="rank-top"><span>${CATS[k].short}</span><b>${short(v)} <span class="muted">• ${pct(v / f.exp * 100, 0)}</span></b></div><div class="bar"><i style="width:${v / mx * 100}%;--c:${CATS[k].color}"></i></div></div></div>`).join('')}</section>`;
}
function budgetRow(b) {
  const c = CATS[b.cat], st = status(b.pct);
  return `<div class="bud-row tap ${st.k === 'over' ? 'over' : ''}" data-act="openBudget" data-cat="${b.cat}"><span class="tx-ic" style="--c:${c.color}">${I(c.icon, 19)}</span>
    <div class="br-main"><div class="br-top"><b>${c.short}</b><span class="pill p-${st.k}">${I(st.icon, 11, 3)} ${st.label}</span></div>
    <div class="bar"><i style="width:${Math.min(100, b.pct)}%;--c:${st.color}"></i></div>
    <div class="br-foot"><span>${short(b.spent)} dari ${short(b.limit)}</span><b style="color:${st.color}">${pct(b.pct, 0)}</b></div></div></div>`;
}
function insBudget() {
  const ov = overallBudget(), st = status(ov.pct), rem = ov.limit - ov.spent;
  return `
  <section class="card bud-hero">${ring(ov.pct, st.color, 108, 12, `<b>${pct(ov.pct, 0)}</b><small>terpakai</small>`)}
    <div><small class="muted">Budget total Desember</small><div class="bh-amt">${short(ov.spent)} <span>/ ${short(ov.limit)}</span></div><span class="pill p-${st.k}">${I(st.icon, 11, 3)} ${st.label}</span>
    <p class="muted sm">${rem >= 0 ? `Sisa ${short(rem)} untuk ${DAYS_LEFT} hari lagi.<br>Aman belanja ± <b class="t-pri">${short(Math.floor(rem / DAYS_LEFT))}/hari</b>` : `Sudah lewat ${short(-rem)} dari budget.`}</p></div></section>
  <div class="legend-status"><span class="pill p-ok">${I('check', 11, 3)} Aman &lt;80%</span><span class="pill p-warn">${I('alert', 11, 3)} Hampir habis 80–100%</span><span class="pill p-over">${I('alert', 11, 3)} Lewat &gt;100%</span></div>
  <div class="list">${budgetRows().sort((a, b) => b.pct - a.pct).map(budgetRow).join('')}</div>
  <button class="btn btn-primary btn-block tap" data-act="openBudget">${I('plus', 18)} Buat Budget Baru</button>`;
}
function goalCard(g) {
  const p = g.saved / g.target * 100, per = Math.ceil(Math.max(0, g.target - g.saved) / Math.max(1, g.months));
  return `<div class="goal-card tap" data-act="go" data-to="goaldetail" data-id="${g.id}" style="--c:${g.color}">${ring(p, g.color, 66, 7, `<b>${pct(Math.min(p, 100), 0)}</b>`)}
    <div class="gc-main"><div class="gc-top"><span class="gc-ic">${I(g.icon, 15)}</span><b>${esc(g.name)}</b></div><div class="gc-amt">${short(g.saved)} <span>/ ${short(g.target)}</span></div>
    <small>${g.done ? '✓ Tercapai — selamat!' : `Target ${g.deadline} • ±${short(per)}/bulan`}</small></div>${I('chevron', 18)}</div>`;
}
function insGoals() {
  const act = D().goals.filter(g => !g.done), done = D().goals.filter(g => g.done);
  return `
  <section class="card goals-sum"><div><small>Terkumpul di ${act.length} target aktif</small><b>${short(act.reduce((s, g) => s + g.saved, 0))}</b></div><span class="ins-ic">${I('target', 24)}</span></section>
  <p class="hint-line">${I('info', 14)} Target hanya pelacak — uangnya tetap di rekening, jadi tidak dihitung dua kali.</p>
  ${act.length ? act.map(goalCard).join('') : emptyState('target', 'Belum ada target', 'Buat target pertamamu, misalnya dana darurat.')}
  <button class="btn btn-primary btn-block tap" data-act="openGoal">${I('plus', 18)} Target Baru</button>
  ${done.length ? `<h4 class="sec-t">Sudah tercapai 🎉</h4>${done.map(goalCard).join('')}` : ''}`;
}
function sGoalDetail(p) {
  const g = D().goals.find(x => x.id === p.id);
  if (!g) return header('Target', { back: true }) + emptyState('target', 'Target tidak ditemukan', '', 'Kembali', 'back');
  const pc = g.saved / g.target * 100, rem = Math.max(0, g.target - g.saved), per = Math.ceil(rem / Math.max(1, g.months));
  return `${header(esc(g.name), { back: true })}
  <section class="goal-hero" style="--c:${g.color}">${ring(pc, '#fff', 132, 12, `<b style="font-size:24px">${pct(Math.min(pc, 100), 0)}</b><small>tercapai</small>`, 'rgba(255,255,255,.22)')}
    <div class="gh-amt">${money(g.saved)} <span>/ ${short(g.target)}</span></div>
    <span class="pill" style="background:rgba(255,255,255,.18);color:#fff">${g.done ? '✓ Target tercapai' : `Sisa ${short(rem)} • ${g.deadline}`}</span></section>
  <section class="card"><div class="milestones">${[25, 50, 75, 100].map(m => `<div class="ms ${pc >= m ? 'on' : ''}"><i>${pc >= m ? I('check', 12, 3) : ''}</i><span>${m}%</span></div>`).join('')}</div></section>
  <section class="card list-card">
    <div class="kv"><span>Perlu menabung</span><b>${g.done ? '—' : short(per) + ' / bulan'}</b></div>
    <div class="kv"><span>Target waktu</span><b>${g.deadline}</b></div>
    <div class="kv"><span>Disimpan di</span><b>${esc(g.linked)}</b></div></section>
  ${g.done ? '' : `<button class="btn btn-primary btn-block tap" data-act="openContrib" data-id="${g.id}">${I('plus', 18)} Tambah Kontribusi</button>`}
  <div class="sec-head"><h4>Riwayat kontribusi</h4><span class="muted sm">${g.contribs.length}x</span></div>
  <div class="tx-list">${g.contribs.length ? g.contribs.map(c => `<div class="tx-row" style="cursor:default"><span class="tx-ic" style="--c:${g.color}">${I('piggy', 18)}</span><div class="tx-main"><b>${esc(c.note)}</b><small>${fdate(c.date)}</small></div><div class="tx-amt inc">${signed(c.amt)}</div></div>`).join('') : emptyState('piggy', 'Belum ada kontribusi', 'Tambahkan kontribusi pertama untuk mulai melihat progres.')}</div>`;
}

function sNetWorth() {
  const L = liquid(), O = otherAssets(), T = L + O, Li = totalLiab(), N = T - Li;
  return `${header('Aset & Utang', { back: true, right: `<button class="icon-btn tap" data-act="explain" data-k="nw" aria-label="Penjelasan">${I('info', 19)}</button>` })}
  <section class="nw-hero"><small>Kekayaan bersih kamu</small><div class="nw-amt">${count('nw2', N)}</div>
    <div class="eq"><div class="eq-b inc"><small>Total aset</small><b>${short(T)}</b></div><span class="eq-op">−</span><div class="eq-b exp"><small>Utang</small><b>${short(Li)}</b></div><span class="eq-op">=</span><div class="eq-b pri"><small>Bersih</small><b>${short(N)}</b></div></div>
    <div class="stack-bar lg"><i style="width:${Math.max(0, L) / T * 100}%;background:#2DD4BF"></i><i style="width:${O / T * 100}%;background:#A5B4FC"></i></div>
    <div class="legend light"><span><i style="background:#2DD4BF"></i>Rekening ${short(L)}</span><span><i style="background:#A5B4FC"></i>Aset lain ${short(O)}</span></div></section>

  <div class="sec-head"><h4>Kas & Rekening</h4><span>${short(L)}</span></div>
  <div class="ro-card tap" data-act="tab" data-to="accounts">${I('lock', 18)}<div><b>${D().accounts.length} rekening • ${money(L)}</b><small>Diambil otomatis dari menu Rekening agar tidak dihitung dua kali</small></div>${I('chevron', 16)}</div>

  <div class="sec-head"><h4>Aset lain</h4><button class="link-btn" data-act="openAsset">${I('plus', 15)} Tambah</button></div>
  ${D().assets.map(a => { const k = ASSET_KINDS[a.kind], g = a.value - a.cost, gp = a.cost ? g / a.cost * 100 : null; return `<div class="asset-row tap" data-act="openValuation" data-id="${a.id}"><span class="tx-ic" style="--c:${k.color}">${I(k.icon, 19)}</span><div class="ar-main"><b>${esc(a.name)}</b><small>${k.label} • modal ${short(a.cost)}</small></div><div class="ar-r"><b>${money(a.value)}</b><span class="gain ${g >= 0 ? 'up' : 'down'}">${g >= 0 ? '▲' : '▼'} ${gp === null ? '—' : pct(Math.abs(gp))}</span></div></div>`; }).join('')}
  <p class="hint-line">${I('tap', 14)} Tap aset untuk memperbarui nilai pasarnya.</p>

  <div class="sec-head"><h4>Utang</h4><span class="t-exp">-${short(Li)}</span></div>
  ${D().liabilities.map(l => { const paid = (l.initial - l.remaining) / l.initial * 100; return `<div class="liab-card"><div class="lc-top"><span class="tx-ic" style="--c:#F43F5E">${I(l.icon, 19)}</span><div><b>${esc(l.name)}</b><small>${esc(l.note)}</small></div><b class="t-exp">${money(l.remaining)}</b></div>
    <div class="bar"><i style="width:${paid}%;--c:var(--income)"></i></div>
    <div class="lc-foot"><span>Terbayar ${pct(paid, 0)} dari ${short(l.initial)}</span>${l.remaining > 0 ? `<button class="btn-mini tap" data-act="openPay" data-id="${l.id}">Bayar</button>` : `<span class="pill p-ok">${I('check', 11, 3)} Lunas</span>`}</div></div>`; }).join('')}`;
}

function sSettings() {
  const s = state.settings;
  return `${header('Pengaturan')}
  <section class="profile"><div class="avatar lg">WF</div><div><b>Walid Fadilah</b><small>${I('shield', 13)} Data tersimpan lokal & terenkripsi</small></div></section>
  <h4 class="sec-t">Tampilan</h4>
  <section class="card set-card">
    ${setRow('moon', '#6366F1', 'Mode gelap', 'Nyaman dipakai malam hari', sw(state.theme === 'dark', 'theme'))}
    ${setRow('eyeOff', '#0EA5E9', 'Sembunyikan saldo', 'Tampilkan Rp •••••• di tempat umum', sw(state.privacy, 'privacy'))}
    ${setRow('coins', '#F59E0B', 'Mata uang', 'Rupiah (IDR) • tanpa desimal', '<span class="muted sm">IDR</span>')}
  </section>
  <h4 class="sec-t">Keamanan</h4>
  <section class="card set-card">
    ${setRow('lock', '#0D9488', 'Kunci dengan PIN', 'PIN 6 digit saat membuka aplikasi', sw(s.pin, 'setPin'))}
    ${setRow('fingerprint', '#10B981', 'Sidik jari / Face Unlock', s.pin ? 'Buka aplikasi lebih cepat' : 'Aktifkan PIN terlebih dahulu', sw(s.bio && s.pin, 'setBio'))}
    <div class="set-row col"><div class="set-top"><span class="set-ic" style="--c:#8B5CF6">${I('clock', 18)}</span><div class="set-main"><b>Kunci otomatis</b><small>Setelah aplikasi ditinggalkan</small></div></div>
      <div class="chip-row">${[['0', 'Segera'], ['30s', '30 detik'], ['1m', '1 menit'], ['5m', '5 menit']].map(([k, l]) => `<button class="fchip ${s.autolock === k ? 'on' : ''}" data-act="autolock" data-v="${k}">${l}</button>`).join('')}</div></div>
    ${setRow('shield', '#F43F5E', 'Kunci aplikasi sekarang', 'Coba layar PIN & sidik jari', I('chevron', 18), 'lockNow')}
  </section>
  <h4 class="sec-t">Data</h4>
  <section class="card set-card">
    ${setRow('upload', '#0EA5E9', 'Backup & Restore', `Terakhir: ${state.lastBackup}`, I('chevron', 18), 'go', 'data-to="backup"')}
    ${setRow('download', '#10B981', 'Ekspor laporan CSV', 'Buka di Excel / Google Sheets', I('chevron', 18), 'exportCsv')}
    ${setRow('pie', '#EC4899', 'Kategori', `${Object.keys(CATS).length - 1} kategori pemasukan & pengeluaran`, `<span class="muted sm">${Object.keys(CATS).length - 1}</span>`)}
  </section>
  <p class="foot-note">Personal Finance v1.0.0 • Offline-first • Tanpa server</p>`;
}
function sBackup() {
  const d = D(), s = state.settings;
  return `${header('Backup & Restore', { back: true })}
  <section class="bk-hero"><div class="bk-ic">${I('shield', 26)}</div><div><small>Backup terakhir</small><b>${state.lastBackup}</b><span>${d.accounts.length} rekening • ${d.tx.length} transaksi • ${d.assets.length} aset • ${d.goals.length} target</span></div></section>
  <div class="bk-actions">
    <button class="bk-btn tap" data-act="openBackup"><span class="bk-bi" style="--c:var(--primary)">${I('upload', 22)}</span><b>Buat Backup</b><small>Simpan file ke folder pilihanmu</small></button>
    <button class="bk-btn tap" data-act="restore"><span class="bk-bi" style="--c:var(--primary2)">${I('download', 22)}</span><b>Pulihkan</b><small>Pilih file backup (.json)</small></button>
  </div>
  <section class="card set-card">
    ${setRow('refresh', '#10B981', 'Backup otomatis mingguan', 'Simpan 5 file terbaru • Documents/MyWalletBackups', sw(s.autoBackup, 'setAuto'))}
  </section>
  <section class="card tips-card"><h3>${I('sparkles', 16)} Biar datamu tidak hilang</h3><ol><li>Backup rutin minimal sebulan sekali.</li><li>Simpan file di Google Drive atau komputer — jangan hanya di HP.</li><li>Ingat passphrase-mu; tanpa itu file terenkripsi tidak bisa dibuka.</li></ol></section>
  <button class="link-btn center" data-act="restoreBad">Simulasikan file backup rusak ${I('chevron', 14)}</button>`;
}

const SCREENS = { onboard: sOnboard, lock: sLock, home: sHome, activity: sActivity, txdetail: sTxDetail, accounts: sAccounts, accdetail: sAccDetail, insights: sInsights, networth: sNetWorth, goaldetail: sGoalDetail, settings: sSettings, backup: sBackup };
const TABS = ['home', 'activity', 'accounts', 'insights', 'settings'];
const FULL = ['onboard', 'lock'];

/* =========================================================
   NAVIGATION & RENDERING
   ========================================================= */
function go(name, params = {}, opts = {}) {
  const from = state.cur.name;
  const anim = opts.anim || (TABS.includes(name) && TABS.includes(from) ? 'fade' : FULL.includes(from) ? 'fade' : 'push');
  if (TABS.includes(name)) state.stack = [];
  else if (!FULL.includes(from) && !opts.replace) state.stack.push(state.cur);
  state.cur = { name, params };
  mount(anim);
}
function back() {
  state.cur = state.stack.pop() || { name: 'home', params: {} };
  mount('pop');
}
function screenClass() {
  const n = state.cur.name;
  return `screen ${FULL.includes(n) ? 'flush' : ''} ${TABS.includes(n) ? '' : 'no-nav'}`;
}
function mount(anim) {
  closeSheet(); closeDialog();
  const view = $('#view'), olds = $$('.screen', view);
  const el = document.createElement('div');
  el.className = `${screenClass()} anim-${anim}`;
  el.innerHTML = SCREENS[state.cur.name](state.cur.params);
  view.appendChild(el);
  olds.forEach(o => { o.classList.add('out-' + anim); o.style.pointerEvents = 'none'; setTimeout(() => o.remove(), 340); });
  afterRender(el); updateChrome();
}
function render() {
  const el = $$('#view .screen').pop();
  if (!el) return;
  const st = el.scrollTop;
  el.className = `${screenClass()} static`;
  el.innerHTML = SCREENS[state.cur.name](state.cur.params);
  el.scrollTop = st;
  afterRender(el); updateChrome();
}
function afterRender(el) { animateCounts(el); initSwipes(el); }
function animateCounts(root) {
  if (state.privacy) return;
  $$('[data-count]', root).forEach(el => {
    const to = +el.dataset.count, from = +el.dataset.from;
    if (from === to) return;
    const t0 = performance.now(), dur = 900;
    const step = now => { const k = Math.min(1, (now - t0) / dur), e = 1 - Math.pow(1 - k, 3); el.textContent = rp(Math.round(from + (to - from) * e)); if (k < 1) requestAnimationFrame(step); };
    requestAnimationFrame(step);
  });
}
function updateChrome() {
  const n = state.cur.name, isTab = TABS.includes(n), nav = $('#nav');
  nav.classList.toggle('hide', !isTab);
  if (isTab) { const i = TABS.indexOf(n); nav.style.setProperty('--i', i); $$('.nav-it', nav).forEach((b, j) => b.classList.toggle('on', j === i)); }
  $('#fab').classList.toggle('hide', !(n === 'home' || n === 'activity'));
  $('#phone').classList.toggle('on-dark', n === 'lock');
  document.body.classList.toggle('dark-page', state.theme === 'dark');
}
function renderNav() {
  const items = [['home', 'home', 'Home'], ['activity', 'list', 'Aktivitas'], ['accounts', 'wallet', 'Rekening'], ['insights', 'pie', 'Insights'], ['settings', 'settings', 'Pengaturan']];
  $('#nav').innerHTML = `<span class="nav-ind"></span>${items.map(([k, ic, l]) => `<button class="nav-it" data-act="tab" data-to="${k}">${I(ic, 22)}<span>${l}</span></button>`).join('')}`;
  $('#fab').innerHTML = I('plus', 28, 2.4);
}

/* ---------- Swipe to edit / delete ---------- */
function initSwipes(root) {
  const W = 136;
  $$('.swipe', root).forEach(sw => {
    const row = $('.tx-row', sw); let x0 = null, base = 0, dx = 0, moved = false;
    const move = e => {
      if (x0 === null) return;
      const d = e.clientX - x0; if (Math.abs(d) > 6) moved = true;
      dx = Math.max(-W - 24, Math.min(0, base + d));
      row.style.transform = `translateX(${dx}px)`;
    };
    const up = () => {
      window.removeEventListener('pointermove', move); window.removeEventListener('pointerup', up);
      if (x0 === null) return; x0 = null; row.style.transition = '';
      const open = dx < -W / 2; row.style.transform = open ? `translateX(-${W}px)` : ''; sw.dataset.open = open ? '1' : '';
      if (moved) { state.swipeMoved = true; setTimeout(() => (state.swipeMoved = false), 60); }
    };
    row.addEventListener('pointerdown', e => {
      $$('.swipe[data-open="1"]', root).forEach(o => { if (o !== sw) { $('.tx-row', o).style.transform = ''; o.dataset.open = ''; } });
      x0 = e.clientX; base = sw.dataset.open ? -W : 0; dx = base; moved = false; row.style.transition = 'none';
      window.addEventListener('pointermove', move); window.addEventListener('pointerup', up);
    });
    sw.addEventListener('animationend', () => sw.classList.remove('nudge'));
  });
}

/* =========================================================
   OVERLAYS (sheet, dialog, toast, confetti)
   ========================================================= */
function openSheet(fn) {
  state.sheetFn = fn; renderSheet();
  $('#sheet').scrollTop = 0;
  requestAnimationFrame(() => { $('#sheet').classList.add('open'); $('#scrim').classList.add('show'); });
}
function renderSheet() { const s = $('#sheet'), st = s.scrollTop; s.innerHTML = state.sheetFn(); s.scrollTop = st; }
function closeSheet() { $('#sheet').classList.remove('open'); if (!$('#dialog').classList.contains('show')) $('#scrim').classList.remove('show'); state.formHint = null; }
function showDialog({ icon = 'info', tone = 'pri', title, text = '', body = '', actions = [{ label: 'Mengerti' }] }) {
  state.dlg = actions.map(a => a.fn || null);
  $('#dialog').innerHTML = `<div class="dlg-ic t-bg-${tone}">${I(icon, 28)}</div><h3>${title}</h3>${text ? `<p>${text}</p>` : ''}${body}
    <div class="dlg-actions">${actions.map((a, i) => `<button class="btn ${a.cls || 'btn-primary'} tap" data-act="dlg" data-i="${i}">${a.label}</button>`).join('')}</div>`;
  $('#dialog').classList.add('show'); $('#scrim').classList.add('show', 'for-dlg');
}
function closeDialog() {
  $('#dialog').classList.remove('show'); $('#scrim').classList.remove('for-dlg');
  if (!$('#sheet').classList.contains('open')) $('#scrim').classList.remove('show');
}
function showProgress(title, steps, done) {
  state.dlg = []; const T = 650;
  $('#dialog').innerHTML = `<div class="dlg-ic t-bg-pri"><span class="spinner"></span></div><h3>${title}</h3><ul class="steps">${steps.map((s, i) => `<li id="st${i}"><i></i>${s}</li>`).join('')}</ul>`;
  $('#dialog').classList.add('show'); $('#scrim').classList.add('show', 'for-dlg');
  steps.forEach((_, i) => setTimeout(() => { $('#st' + i)?.classList.add('active'); if (i > 0) { $('#st' + (i - 1))?.classList.remove('active'); $('#st' + (i - 1))?.classList.add('done'); } }, i * T));
  setTimeout(() => { const l = $('#st' + (steps.length - 1)); l?.classList.remove('active'); l?.classList.add('done'); setTimeout(() => { closeDialog(); setTimeout(done, 220); }, 420); }, steps.length * T);
}
let toastT;
function toast(msg, { sub = '', tone = 'ok', undo = false } = {}) {
  const el = $('#toast');
  el.className = 'toast t-' + tone;
  el.innerHTML = `<span class="toast-ic">${I(tone === 'bad' ? 'alert' : tone === 'info' ? 'info' : 'check', 16, 2.6)}</span><div><b>${msg}</b>${sub ? `<small>${sub}</small>` : ''}</div>${undo ? '<button data-act="undo">Urungkan</button>' : ''}`;
  el.style.bottom = TABS.includes(state.cur.name) ? '102px' : '24px';
  requestAnimationFrame(() => el.classList.add('show'));
  clearTimeout(toastT); toastT = setTimeout(() => el.classList.remove('show'), undo ? 5000 : 3400);
}
function confetti() {
  const box = $('#confetti'), cols = ['#14B8A6', '#6366F1', '#F59E0B', '#F43F5E', '#22C55E', '#38BDF8'];
  box.innerHTML = Array.from({ length: 56 }, (_, i) => `<i style="left:${Math.random() * 100}%;background:${cols[i % 6]};animation-delay:${Math.random() * .45}s;--r:${Math.random() * 720 - 360}deg;--x:${Math.random() * 90 - 45}px"></i>`).join('');
  setTimeout(() => (box.innerHTML = ''), 2600);
}
function shake(sel) { const el = $(sel); if (!el) return; el.classList.remove('shake'); void el.offsetWidth; el.classList.add('shake'); }
function sheetHead(title, sub = '') {
  return `<div class="sheet-handle"></div><div class="sheet-head"><div><h2>${title}</h2>${sub ? `<p>${sub}</p>` : ''}</div><button class="icon-btn tap" data-act="closeSheet" aria-label="Tutup">${I('x', 18)}</button></div>`;
}
function moneyField(label, key, ph = '0') {
  const v = state.form[key];
  return `<label class="field" id="fld-${key}"><span>${label}</span><div class="money-in"><em>Rp</em><input inputmode="numeric" data-input="money" data-k="${key}" placeholder="${ph}" value="${v ? nf(v) : ''}"></div></label>`;
}
function textField(label, key, ph) {
  return `<label class="field" id="fld-${key}"><span>${label}</span><input class="input" data-input="text" data-k="${key}" placeholder="${ph}" value="${esc(state.form[key] || '')}"></label>`;
}
function quickChips(key, vals) {
  return `<div class="chip-row">${vals.map(([v, l]) => `<button class="fchip ${state.form[key] === v ? 'on' : ''}" data-act="formSet" data-k="${key}" data-v="${v}" data-num="1">${l}</button>`).join('')}</div>`;
}
const hintBox = fn => `<div class="form-hint" id="formHint">${fn()}</div>`;

/* ---------- Add / edit transaction sheet ---------- */
function openAddTx(opts = {}) {
  const t = opts.editId ? D().tx.find(x => x.id === opts.editId) : null;
  const mode = t ? t.type : opts.mode || 'expense';
  const d = t
    ? { mode, amount: String(t.amt), acc: t.acc, to: t.to || null, cat: t.cat || null, note: t.title, editId: t.id }
    : { mode, amount: '', acc: opts.from || (mode === 'income' ? 'bca' : mode === 'transfer' ? 'bca' : 'gopay'), to: null, cat: null, note: '', editId: null };
  fixDraft(d); state.draft = d;
  openSheet(sheetAddTx);
}
function fixDraft(d) {
  if (d.mode === 'income' && (!d.cat || CATS[d.cat].type !== 'income')) d.cat = 'salary';
  if (d.mode === 'expense' && (!d.cat || CATS[d.cat].type !== 'expense')) d.cat = 'food';
  if (d.mode === 'transfer' && (!d.to || d.to === d.acc)) d.to = D().accounts.find(a => a.id !== d.acc).id;
}
function effBal(id) {
  let b = acc(id).bal; const d = state.draft;
  if (d && d.editId) {
    const o = D().tx.find(t => t.id === d.editId);
    if (o) { if (o.type === 'income' && o.acc === id) b -= o.amt; if (o.type === 'expense' && o.acc === id) b += o.amt; if (o.type === 'transfer') { if (o.acc === id) b += o.amt; if (o.to === id) b -= o.amt; } }
  }
  return b;
}
function draftHint() {
  const d = state.draft, amt = +d.amount || 0, a = acc(d.acc);
  if (!amt) return `${I('info', 14)} Ketik nominal dengan keypad di bawah`;
  if (d.mode === 'income') return `<span class="t-inc">${I('trending', 14)} Saldo ${esc(a.name)} jadi <b>${money(effBal(a.id) + amt)}</b></span>`;
  const after = effBal(a.id) - amt;
  if (after < 0) return `<span class="warn">${I('alert', 14)} Saldo ${esc(a.name)} akan minus ${short(-after)} — tetap bisa disimpan</span>`;
  if (d.mode === 'transfer') { const t = acc(d.to); return `<span class="t-trf">${I('transfer', 14)} ${esc(a.name)} <b>${short(after)}</b> → ${esc(t.name)} <b>${short(effBal(t.id) + amt)}</b></span>`; }
  const lim = D().budgets.cats[d.cat];
  if (lim) {
    let sp = catSpend('month')[d.cat] || 0;
    if (d.editId) { const o = D().tx.find(t => t.id === d.editId); if (o && o.type === 'expense' && o.cat === d.cat) sp -= o.amt; }
    const p = (sp + amt) / lim * 100, st = status(p);
    return `<span style="color:${st.color}">${I('pie', 14)} Budget ${CATS[d.cat].short} jadi <b>${pct(p, 0)}</b> — ${st.label}</span>`;
  }
  return `${I('wallet', 14)} Sisa saldo ${esc(a.name)}: <b>${money(after)}</b>`;
}
function sheetAddTx() {
  const d = state.draft, modes = ['expense', 'income', 'transfer'], mi = modes.indexOf(d.mode);
  const M = { expense: ['Pengeluaran', 'exp', '−', 'arrowUp'], income: ['Pemasukan', 'inc', '+', 'arrowDown'], transfer: ['Transfer', 'trf', '', 'transfer'] };
  const [lbl, cls, sign] = M[d.mode];
  return sheetHead(d.editId ? 'Edit Transaksi' : 'Catat Transaksi', d.editId ? 'Perubahan langsung memperbarui saldo & laporan' : 'Hari ini • 18 Desember 2026') + `
  <div class="seg seg-mode m-${d.mode}">${modes.map((m, i) => `<button class="${i === mi ? 'on' : ''}" data-act="draftMode" data-v="${m}" data-i="${i}">${I(M[m][3], 15, 2.4)} ${M[m][0]}</button>`).join('')}<span class="seg-ind" style="--i:${mi}"></span></div>
  <div class="amt-disp t-${cls}" id="amtDisp"><span class="amt-s">${sign}</span><span class="amt-rp">Rp</span><span id="amtVal">${d.amount ? nf(+d.amount) : '0'}</span></div>
  <div class="amt-hint" id="amtHint">${draftHint()}</div>
  ${d.mode === 'transfer' ? '' : `<div class="field-label">Kategori</div><div class="cat-grid">${(d.mode === 'income' ? incomeCats() : expenseCats()).map(k => catChip(k, d.cat === k, 'draftCat')).join('')}</div>`}
  <div class="field-label">${d.mode === 'income' ? 'Masuk ke rekening' : d.mode === 'transfer' ? 'Dari rekening' : 'Bayar pakai'}</div>
  <div class="chip-scroll">${D().accounts.map(a => accChip(a, d.acc === a.id, 'draftAcc')).join('')}</div>
  ${d.mode === 'transfer' ? `<div class="field-label">Ke rekening</div><div class="chip-scroll">${D().accounts.map(a => accChip(a, d.to === a.id, 'draftTo', a.id === d.acc)).join('')}</div>
    <div class="rule-note">${I('info', 15)}<span>Transfer hanya memindahkan saldo — <b>tidak</b> dihitung sebagai pemasukan atau pengeluaran.</span></div>` : ''}
  <input class="input" data-input="note" placeholder="Catatan (opsional), mis. Makan siang tim" value="${esc(d.note)}">
  <div class="keypad">${['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', 'del'].map(k => `<button class="key" data-act="key" data-k="${k}">${k === 'del' ? I('backspace', 22) : k}</button>`).join('')}</div>
  <button class="btn btn-primary btn-block tap" data-act="saveTx">${I('check', 18, 2.6)} ${d.editId ? 'Simpan Perubahan' : 'Simpan ' + lbl}</button>`;
}
function saveTx() {
  const d = state.draft, amt = +d.amount || 0;
  if (amt <= 0) { shake('#amtDisp'); $('#amtHint').innerHTML = `<span class="err">${I('alert', 14)} Nominal harus lebih dari Rp0</span>`; return; }
  if (d.mode === 'transfer' && d.acc === d.to) { $('#amtHint').innerHTML = `<span class="err">${I('alert', 14)} Rekening asal & tujuan tidak boleh sama</span>`; return; }
  const title = d.note.trim() || (d.mode === 'transfer' ? `Transfer ke ${acc(d.to).name}` : CATS[d.cat].name);
  const fields = { type: d.mode, amt, acc: d.acc, to: d.mode === 'transfer' ? d.to : null, cat: d.mode === 'transfer' ? null : d.cat, title };
  if (d.editId) {
    const o = D().tx.find(t => t.id === d.editId); applyTx(o, -1); Object.assign(o, fields); applyTx(o, 1);
  } else {
    const t = { id: 't' + Date.now(), date: TODAY, time: nowTime(), ...fields }; D().tx.push(t); applyTx(t, 1);
  }
  closeSheet(); render();
  let sub = '';
  if (d.mode === 'income') sub = `Kekayaan bersih kini ${short(netWorth())}`;
  else if (d.mode === 'transfer') sub = `${acc(d.acc).name} → ${acc(d.to).name} • total saldo tetap ${short(liquid())}`;
  else { const lim = D().budgets.cats[d.cat]; sub = lim ? `Budget ${CATS[d.cat].short} kini ${pct((catSpend('month')[d.cat] || 0) / lim * 100, 0)}` : `Saldo ${acc(d.acc).name}: ${short(acc(d.acc).bal)}`; }
  toast(`${d.editId ? 'Perubahan disimpan' : { expense: 'Pengeluaran', income: 'Pemasukan', transfer: 'Transfer' }[d.mode] + ' ' + rp(amt) + ' tersimpan'}`, { sub, tone: d.mode === 'transfer' ? 'info' : 'ok' });
}
function deleteTx(id) {
  const t = D().tx.find(x => x.id === id); if (!t) return;
  applyTx(t, -1); D().tx = D().tx.filter(x => x.id !== id); state.lastDeleted = t;
  if (state.cur.name === 'txdetail') back(); else render();
  later(() => toast('Transaksi dihapus', { sub: `${esc(t.title)} • saldo dikembalikan`, undo: true, tone: 'bad' }), 120);
}

/* ---------- Budget / Goal / Asset / Debt / Account / Backup sheets ---------- */
function openBudget(cat) {
  const cats = D().budgets.cats;
  const c = cat || expenseCats().find(k => !cats[k]) || 'food';
  state.form = { cat: c, limit: cats[c] || 500000 }; state.formHint = budgetHint; openSheet(sheetBudget);
}
function budgetHint() {
  const f = state.form, sp = catSpend('month')[f.cat] || 0;
  if (!f.limit) return `${I('info', 14)} Isi batas pengeluaran per bulan`;
  const p = sp / f.limit * 100, st = status(p);
  return `<span>${I('pie', 14)} Pengeluaran ${CATS[f.cat].short} bulan ini <b>${short(sp)}</b> → <b style="color:${st.color}">${pct(p, 0)} (${st.label})</b></span>`;
}
function sheetBudget() {
  const cats = D().budgets.cats, f = state.form;
  return sheetHead(cats[f.cat] ? 'Ubah Budget' : 'Buat Budget Baru', 'Batas pengeluaran per kategori • Desember 2026') +
    `<div class="field-label">Pilih kategori</div><div class="cat-grid">${expenseCats().map(k => catChip(k, f.cat === k, 'formCat', 'cat', cats[k] ? 'ada' : 'baru')).join('')}</div>` +
    moneyField('Batas per bulan', 'limit') + quickChips('limit', [[300000, '300rb'], [500000, '500rb'], [1000000, '1jt'], [2000000, '2jt']]) + hintBox(budgetHint) +
    `<button class="btn btn-primary btn-block tap" data-act="saveBudget">${I('check', 18, 2.6)} Simpan Budget</button>`;
}
function openGoal() { state.form = { name: '', target: 20000000, months: 12, icon: 'laptop' }; state.formHint = goalHint; openSheet(sheetGoal); }
function goalHint() {
  const f = state.form;
  if (!f.target) return `${I('info', 14)} Isi target nominal`;
  return `<span>${I('sparkles', 14)} Perlu menabung sekitar <b class="t-pri">${short(Math.ceil(f.target / f.months))}/bulan</b> selama ${f.months} bulan</span>`;
}
function sheetGoal() {
  const f = state.form;
  return sheetHead('Target Keuangan Baru', 'Contoh: dana darurat, gadget, liburan') +
    textField('Nama target', 'name', 'mis. Upgrade MacBook') +
    `<div class="field-label">Ikon</div><div class="icon-grid">${Object.keys(GOAL_ICONS).map(ic => `<button class="icon-opt ${f.icon === ic ? 'on' : ''}" data-act="formSet" data-k="icon" data-v="${ic}">${I(ic, 20)}</button>`).join('')}</div>` +
    moneyField('Target nominal', 'target') + quickChips('target', [[5000000, '5jt'], [10000000, '10jt'], [20000000, '20jt'], [50000000, '50jt']]) +
    `<div class="field-label">Ingin tercapai dalam</div>` + quickChips('months', [[6, '6 bulan'], [12, '1 tahun'], [24, '2 tahun'], [36, '3 tahun']]) + hintBox(goalHint) +
    `<button class="btn btn-primary btn-block tap" data-act="saveGoal">${I('check', 18, 2.6)} Simpan Target</button>`;
}
function openContrib(id) { state.form = { goal: id, amt: 500000 }; state.formHint = contribHint; openSheet(sheetContrib); }
function contribHint() {
  const g = D().goals.find(x => x.id === state.form.goal), a = state.form.amt || 0;
  const np = (g.saved + a) / g.target * 100;
  return `<span>${I('target', 14)} Progres jadi <b class="t-pri">${pct(Math.min(np, 100), 0)}</b> (${short(g.saved + a)} dari ${short(g.target)})</span>`;
}
function sheetContrib() {
  const g = D().goals.find(x => x.id === state.form.goal);
  return sheetHead(`Kontribusi • ${esc(g.name)}`, 'Dicatat sebagai alokasi — saldo rekening tidak berubah') +
    moneyField('Nominal kontribusi', 'amt') + quickChips('amt', [[250000, '250rb'], [500000, '500rb'], [1000000, '1jt'], [2000000, '2jt']]) + hintBox(contribHint) +
    `<button class="btn btn-primary btn-block tap" data-act="saveContrib">${I('check', 18, 2.6)} Simpan Kontribusi</button>`;
}
function openAsset() { state.form = { name: '', kind: 'fund', value: 2500000, cost: 2500000 }; state.formHint = assetHint; openSheet(sheetAsset); }
function assetHint() { return `<span>${I('trending', 14)} Kekayaan bersih jadi <b class="t-inc">${short(netWorth() + (state.form.value || 0))}</b></span>`; }
function sheetAsset() {
  const f = state.form;
  return sheetHead('Tambah Aset', 'Untuk aset non-tunai: emas, saham, kendaraan, dll.') +
    textField('Nama aset', 'name', 'mis. Reksa Dana Pasar Uang') +
    `<div class="field-label">Jenis aset</div><div class="cat-grid">${Object.entries(ASSET_KINDS).map(([k, v]) => `<button class="cat-chip ${f.kind === k ? 'on' : ''}" style="--c:${v.color}" data-act="formSet" data-k="kind" data-v="${k}"><span>${I(v.icon, 18)}</span>${v.label}</button>`).join('')}</div>` +
    moneyField('Nilai saat ini', 'value') + moneyField('Harga beli / modal (opsional)', 'cost') +
    `<div class="rule-note">${I('info', 15)}<span>Rekening bank, e-wallet & uang tunai dikelola di menu <b>Rekening</b> agar tidak dihitung dua kali.</span></div>` + hintBox(assetHint) +
    `<button class="btn btn-primary btn-block tap" data-act="saveAsset">${I('check', 18, 2.6)} Simpan Aset</button>`;
}
function openValuation(id) { const a = D().assets.find(x => x.id === id); state.form = { asset: id, value: a.value }; state.formHint = valHint; openSheet(sheetValuation); }
function valHint() {
  const a = D().assets.find(x => x.id === state.form.asset), v = state.form.value || 0, d = v - a.value;
  return `<span>${I(d >= 0 ? 'trending' : 'trendDown', 14)} ${d === 0 ? 'Belum ada perubahan' : `Nilai ${d > 0 ? 'naik' : 'turun'} <b class="${d > 0 ? 't-inc' : 't-exp'}">${short(Math.abs(d))}</b> • kekayaan bersih ikut ${d > 0 ? 'naik' : 'turun'}`}</span>`;
}
function sheetValuation() {
  const a = D().assets.find(x => x.id === state.form.asset), k = ASSET_KINDS[a.kind];
  return sheetHead('Perbarui Nilai Aset', esc(a.name)) +
    `<div class="kv"><span>Nilai sebelumnya</span><b>${money(a.value)}</b></div><div class="kv"><span>Harga beli</span><b>${money(a.cost)}</b></div><div class="kv"><span>Jenis</span><b>${k.label}</b></div>` +
    moneyField('Nilai pasar terbaru', 'value') + hintBox(valHint) +
    `<button class="btn btn-primary btn-block tap" data-act="saveValuation">${I('check', 18, 2.6)} Simpan Nilai Baru</button>`;
}
function openPay(id) { const l = D().liabilities.find(x => x.id === id); state.form = { liab: id, amt: Math.min(1000000, l.remaining), acc: 'bca' }; state.formHint = payHint; openSheet(sheetPay); }
function payHint() {
  const l = D().liabilities.find(x => x.id === state.form.liab), a = state.form.amt || 0, ac = acc(state.form.acc);
  if (a > l.remaining) return `<span class="err">${I('alert', 14)} Melebihi sisa utang (${short(l.remaining)})</span>`;
  return `<span>${I('info', 14)} Sisa utang jadi <b>${short(l.remaining - a)}</b>, saldo ${esc(ac.name)} jadi <b>${short(ac.bal - a)}</b>. Kekayaan bersih <b>tetap</b>.</span>`;
}
function sheetPay() {
  const l = D().liabilities.find(x => x.id === state.form.liab);
  return sheetHead(`Bayar ${esc(l.name)}`, `Sisa utang ${money(l.remaining)}`) +
    moneyField('Nominal pembayaran', 'amt') + quickChips('amt', [[500000, '500rb'], [1000000, '1jt'], [l.remaining, 'Lunasi']]) +
    `<div class="field-label">Bayar dari rekening</div><div class="chip-scroll">${D().accounts.map(a => accChip(a, state.form.acc === a.id, 'formAcc')).join('')}</div>` + hintBox(payHint) +
    `<button class="btn btn-primary btn-block tap" data-act="savePay">${I('check', 18, 2.6)} Bayar Sekarang</button>`;
}
function openAccount() { state.form = { name: '', type: 'bank', open: 0 }; state.formHint = null; openSheet(sheetAccount); }
function sheetAccount() {
  const f = state.form;
  return sheetHead('Rekening Baru', 'Bank, e-wallet, tabungan, atau uang tunai') +
    textField('Nama rekening', 'name', 'mis. Bank Jago') +
    `<div class="field-label">Jenis</div><div class="cat-grid">${Object.entries(ACC_META).map(([k, v]) => `<button class="cat-chip ${f.type === k ? 'on' : ''}" style="--c:${v.c2}" data-act="formSet" data-k="type" data-v="${k}"><span>${I(v.icon, 18)}</span>${v.label.replace('Rekening ', '')}</button>`).join('')}</div>` +
    moneyField('Saldo awal', 'open') + `<div class="form-hint" id="formHint">${I('info', 14)} Saldo awal otomatis dihitung ke total saldo & kekayaan bersih</div>` +
    `<button class="btn btn-primary btn-block tap" data-act="saveAccount">${I('check', 18, 2.6)} Simpan Rekening</button>`;
}
function openBackup() { state.form = { enc: true, pass: '' }; state.formHint = null; openSheet(sheetBackup); }
function sheetBackup() {
  const f = state.form;
  return sheetHead('Buat Backup', 'File disimpan lewat pemilih folder Android (SAF)') +
    `<div class="set-row" style="border:none">${'<span class="set-ic" style="--c:#0D9488">' + I('lock', 18) + '</span>'}<div class="set-main"><b>Enkripsi dengan passphrase</b><small>Direkomendasikan bila disimpan di cloud</small></div>${sw(f.enc, 'formToggle', 'data-k="enc"')}</div>` +
    (f.enc ? textField('Passphrase (min. 8 karakter)', 'pass', 'Buat passphrase yang mudah kamu ingat') : `<div class="rule-note" style="background:var(--warn-soft);color:var(--warn)">${I('alert', 15)}<span>Tanpa enkripsi, siapa pun yang menemukan file ini bisa membaca datamu.</span></div>`) +
    `<div class="form-hint" id="formHint">${I('file', 14)} ${D().accounts.length} rekening • ${D().tx.length} transaksi • ${D().assets.length} aset • ${D().goals.length} target</div>` +
    `<button class="btn btn-primary btn-block tap" data-act="runBackup">${I('upload', 18)} Buat Backup Sekarang</button>`;
}

/* ---------- Backup / restore / export ---------- */
function hash(str) { let h = 5381; for (let i = 0; i < str.length; i++) h = ((h << 5) + h + str.charCodeAt(i)) | 0; return (h >>> 0).toString(16); }
function buildBackup() {
  const data = JSON.parse(JSON.stringify(D()));
  return { app_id: 'personal_finance_dashboard', format_version: 1, db_schema_version: 1, exported_at: new Date().toISOString(), encrypted: false, checksum: hash(JSON.stringify(data)), data };
}
function downloadFile(name, content, type) {
  const url = URL.createObjectURL(new Blob([content], { type }));
  const a = document.createElement('a'); a.href = url; a.download = name; document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
function runBackup() {
  const f = state.form;
  if (f.enc && (f.pass || '').length < 8) { $('#formHint').innerHTML = `<span class="err">${I('alert', 14)} Passphrase minimal 8 karakter</span>`; shake('#fld-pass'); return; }
  closeSheet();
  showProgress('Membuat backup…', ['Membaca semua data lokal', 'Menghitung checksum', f.enc ? 'Mengenkripsi AES-256-GCM' : 'Menyusun file JSON', 'Menyimpan ke folder pilihan'], () => {
    const fname = `mywallet_backup_20261218_${nowTime().replace(':', '')}.json`;
    downloadFile(fname, JSON.stringify(buildBackup(), null, 2), 'application/json');
    state.lastBackup = `Hari ini • ${nowTime()}`; render();
    showDialog({ icon: 'check', tone: 'inc', title: 'Backup berhasil!', text: `File <b>${fname}</b> sudah tersimpan.`,
      body: `<div class="dlg-list"><div><span>Rekening</span><b>${D().accounts.length}</b></div><div><span>Transaksi</span><b>${D().tx.length}</b></div><div><span>Aset & utang</span><b>${D().assets.length + D().liabilities.length}</b></div><div><span>Target</span><b>${D().goals.length}</b></div></div><p class="dlg-note">Demo: file diunduh sebagai JSON biasa agar bisa dicoba dipulihkan di prototype ini.</p>`,
      actions: [{ label: 'Selesai' }] });
  });
}
function restoreError(reason) {
  showDialog({ icon: 'alert', tone: 'bad', title: 'Gagal memulihkan backup', text: `${reason} <b>Data kamu saat ini tetap aman</b> — tidak ada yang berubah.`, actions: [{ label: 'Tutup', cls: 'btn-soft' }, { label: 'Pilih file lain', fn: () => $('#restoreInput').click() }] });
}
function previewRestore(o) {
  const d = o.data, when = o.exported_at ? new Date(o.exported_at).toLocaleString('id-ID', { dateStyle: 'medium', timeStyle: 'short' }) : '—';
  showDialog({ icon: 'download', tone: 'warn', title: 'Pulihkan backup ini?', text: 'Semua data saat ini akan <b>diganti</b> dengan isi file backup.',
    body: `<div class="dlg-list"><div><span>Dibuat</span><b>${when}</b></div><div><span>Rekening</span><b>${d.accounts.length}</b></div><div><span>Transaksi</span><b>${d.tx.length}</b></div><div><span>Aset • Utang</span><b>${d.assets.length} • ${d.liabilities.length}</b></div><div><span>Checksum</span><b class="t-inc">✓ Valid</b></div></div>`,
    actions: [{ label: 'Batal', cls: 'btn-soft' }, { label: 'Ganti & Pulihkan', cls: 'btn-danger-solid', fn: () => {
      showProgress('Memulihkan data…', ['Validasi format & versi skema', 'Cek integritas relasi data', 'Membuat cadangan pengaman', 'Memulihkan secara atomik'], () => {
        state.data = JSON.parse(JSON.stringify(d)); state.shown = {};
        go('home', {}, { anim: 'fade' }); later(() => { toast('Data berhasil dipulihkan', { sub: `${d.tx.length} transaksi • ${d.accounts.length} rekening` }); confetti(); }, 300);
      });
    } }] });
}
function exportCsv() {
  const head = ['Tanggal', 'Waktu', 'Jenis', 'Judul', 'Kategori', 'Rekening', 'Ke Rekening', 'Nominal (IDR)'];
  const q = v => `"${String(v ?? '').replace(/"/g, '""')}"`;
  const rows = sortedTx().map(t => [t.date, t.time, { income: 'Pemasukan', expense: 'Pengeluaran', transfer: 'Transfer' }[t.type], t.title, t.cat ? CATS[t.cat].name : '', acc(t.acc).name, t.to ? acc(t.to).name : '', t.type === 'expense' ? -t.amt : t.amt].map(q).join(','));
  downloadFile('laporan_transaksi_des2026.csv', '\ufeff' + [head.map(q).join(','), ...rows].join('\r\n'), 'text/csv;charset=utf-8');
  toast('Laporan CSV diekspor', { sub: `${rows.length} transaksi • bisa dibuka di Excel / Sheets`, tone: 'info' });
}

/* ---------- Explanations (mudah dipahami) ---------- */
function explain(k) {
  const L = liquid(), O = otherAssets(), Li = totalLiab();
  if (k === 'nw') showDialog({ icon: 'gem', title: 'Apa itu kekayaan bersih?', text: 'Semua yang kamu punya dikurangi semua yang kamu utang.',
    body: `<div class="eq-dlg"><div class="p-inc">Aset<b>${short(L + O)}</b></div><span>−</span><div class="p-exp">Utang<b>${short(Li)}</b></div><span>=</span><div class="p-pri">Bersih<b>${short(L + O - Li)}</b></div></div><p class="dlg-note">Aset = saldo rekening (${short(L)}) + aset lain seperti emas & saham (${short(O)}).</p>` });
  else if (k === 'savings') { const f = flow('month'); showDialog({ icon: 'pie', title: 'Rasio tabungan', text: 'Berapa persen pemasukan yang tidak terpakai.', body: `<div class="dlg-list"><div><span>(Masuk − Keluar) ÷ Masuk</span><b></b></div><div><span>(${short(f.inc)} − ${short(f.exp)}) ÷ ${short(f.inc)}</span><b class="t-inc">${pct(f.rate)}</b></div></div><p class="dlg-note">Transfer antar rekening tidak dihitung. Target sehat: 20–30% atau lebih.</p>` }); }
  else if (k === 'liquid') showDialog({ icon: 'wallet', title: 'Total saldo rekening', text: 'Jumlah saldo semua rekening bank, tabungan, e-wallet, dan uang tunai.', body: `<div class="dlg-list">${D().accounts.map(a => `<div><span>${esc(a.name)}</span><b>${short(a.bal)}</b></div>`).join('')}</div>` });
}

/* ---------- Guide panels ---------- */
const FLOWS = [
  { title: 'Tambah Pemasukan', color: '#10B981', steps: 'Home → Pemasukan → ketik nominal → Simpan → kekayaan bersih naik', run: () => { toTab('home'); later(() => openAddTx({ mode: 'income' })); } },
  { title: 'Tambah Pengeluaran', color: '#F43F5E', steps: 'Home → tombol + → nominal & kategori → Simpan → budget ter-update', run: () => { toTab('home'); later(() => openAddTx({ mode: 'expense' })); } },
  { title: 'Transfer Antar Rekening', color: '#3B82F6', steps: 'Rekening → pilih kartu BCA → Transfer → tujuan & nominal → Simpan', run: () => toTab('accounts') },
  { title: 'Lihat, Edit & Hapus', color: '#0D9488', steps: 'Aktivitas → tap / geser transaksi → Edit atau Hapus (+ Urungkan)', run: () => { state.nudged = false; toTab('activity'); } },
  { title: 'Buat Budget', color: '#F59E0B', steps: 'Insights → Budget → Buat Budget → kategori & batas → Simpan', run: () => { state.itab = 'budget'; toTab('insights'); } },
  { title: 'Kelola Aset', color: '#6366F1', steps: 'Aset & Utang → Tambah aset → Simpan → kekayaan bersih naik', run: () => { toTab('accounts'); later(() => go('networth')); } },
  { title: 'Target Keuangan', color: '#EC4899', steps: 'Insights → Target → Target Baru → Simpan → Tambah Kontribusi', run: () => { state.itab = 'goals'; toTab('insights'); } },
  { title: 'Backup & Restore', color: '#64748B', steps: 'Pengaturan → Backup & Restore → Buat / Pulihkan → Konfirmasi', run: () => { toTab('settings'); later(() => go('backup')); } },
];
function toTab(name) { if (state.cur.name !== name) go(name, {}, { anim: 'fade' }); else { closeSheet(); render(); } }
function renderPanels() {
  $('#guide').innerHTML = `<div class="g-brand"><span>${I('wallet', 22)}</span><div><b>Personal Finance Dashboard</b><small>Interactive Prototype • Android</small></div></div>
    <p class="g-intro">Prototype ini bisa diklik seperti aplikasi asli dan datanya benar-benar berubah. Pilih salah satu alur di bawah, atau jelajahi bebas.</p>
    <div class="g-title">8 alur utama</div>
    <div class="g-flows">${FLOWS.map((f, i) => `<button class="g-flow" data-act="flow" data-i="${i}"><span class="g-num" style="--c:${f.color}">${i + 1}</span><div><b>${f.title}</b><small>${f.steps}</small></div>${I('chevron', 16)}</button>`).join('')}</div>
    <div class="g-ctrl"><button class="btn btn-soft tap" data-act="theme">${I('moon', 16)} Light / Dark mode</button><button class="btn btn-soft tap" data-act="restart">${I('refresh', 16)} Dari awal</button><button class="btn btn-soft tap" data-act="reset">${I('undo', 16)} Reset data</button></div>`;
  $('#tips').innerHTML = `<div class="g-title">Coba interaksi ini</div>
    <div class="tip-list">
      <div class="tip"><span>${I('eye', 16)}</span><div><b>Ikon mata</b> di kartu kekayaan menyembunyikan semua saldo.</div></div>
      <div class="tip"><span>${I('tap', 16)}</span><div><b>Tap donut, batang & titik grafik</b> untuk melihat angka detail.</div></div>
      <div class="tip"><span>${I('hand', 16)}</span><div><b>Geser transaksi ke kiri</b> di Aktivitas untuk Edit / Hapus.</div></div>
      <div class="tip"><span>${I('sparkles', 16)}</span><div><b>Kartu insight</b> di Home menjelaskan kondisi keuanganmu dengan kalimat sederhana.</div></div>
      <div class="tip"><span>${I('info', 16)}</span><div><b>Ikon (i)</b> menjelaskan arti istilah seperti kekayaan bersih.</div></div>
      <div class="tip"><span>${I('fingerprint', 16)}</span><div><b>Layar kunci</b>: PIN 123456 atau tap sidik jari.</div></div>
    </div>
    <div class="g-title">Arti warna</div>
    <div class="legend-box">
      <div><i style="background:var(--income-soft);color:var(--income)">${I('arrowDown', 13, 2.6)}</i> Pemasukan (+)</div>
      <div><i style="background:var(--expense-soft);color:var(--expense)">${I('arrowUp', 13, 2.6)}</i> Pengeluaran (−)</div>
      <div><i style="background:var(--transfer-soft);color:var(--transfer)">${I('transfer', 13, 2.6)}</i> Transfer (tidak dihitung)</div>
      <div><i style="background:var(--warn-soft);color:var(--warn)">${I('alert', 13, 2.6)}</i> Budget hampir habis</div>
    </div>
    <div class="g-title">Data konsisten</div>
    <div class="eq-note">Rekening <b>Rp18,75jt</b> + aset lain <b>Rp21,25jt</b> − utang <b>Rp5jt</b> = kekayaan bersih <b>Rp35jt</b>.<br>Pemasukan Des <b>Rp10jt</b> − pengeluaran <b>Rp4,5jt</b> = sisa <b>Rp5,5jt</b> (55%).</div>`;
}

/* =========================================================
   ACTIONS
   ========================================================= */
function segSwitch(el, cb) {
  const s = el.closest('.seg'), i = +el.dataset.i;
  s.querySelector('.seg-ind').style.setProperty('--i', i);
  $$('button', s).forEach((b, j) => b.classList.toggle('on', j === i));
  setTimeout(cb, 170);
}
function unlock() {
  const dots = $('#pinDots'); dots?.classList.add('ok'); $('#pinMsg').textContent = 'Berhasil dibuka';
  later(() => { state.pin = ''; go(state.afterLock, {}, { anim: 'fade' }); state.afterLock = 'home'; }, 450);
}
const ACT = {
  go: d => { if (d.to === 'insights' && d.tab) state.itab = d.tab; go(d.to, { id: d.id }); },
  tab: d => toTab(d.to),
  back: () => back(),
  itabGo: d => { state.itab = d.v || 'overview'; toTab('insights'); },
  theme: () => { state.theme = state.theme === 'dark' ? 'light' : 'dark'; updateChrome(); if (!FULL.includes(state.cur.name)) render(); renderPanels(); },
  privacy: () => { state.privacy = !state.privacy; render(); toast(state.privacy ? 'Saldo disembunyikan' : 'Saldo ditampilkan', { tone: 'info' }); },
  period: (d, el) => segSwitch(el, () => { state.period = d.v; state.donutSel = null; render(); }),
  itab: (d, el) => segSwitch(el, () => { state.itab = d.v; render(); $$('#view .screen').pop().scrollTop = 0; }),
  donutSel: d => { const i = +d.i; state.donutSel = state.donutSel === i ? null : i; render(); },
  barSel: d => { state.barSel = +d.i; render(); },
  nwSel: d => { state.nwSel = +d.i; render(); },
  explain: d => explain(d.k),
  add: d => openAddTx({ mode: d.mode, from: d.from }),
  addExpense: () => openAddTx({ mode: 'expense' }),
  tx: d => go('txdetail', { id: d.id }),
  editTx: d => openAddTx({ editId: d.id }),
  delTx: d => { const t = D().tx.find(x => x.id === d.id); showDialog({ icon: 'trash', tone: 'bad', title: 'Hapus transaksi ini?', text: `<b>${esc(t.title)}</b> (${money(t.amt)}) akan dihapus dan saldo ${esc(acc(t.acc).name)} dikembalikan otomatis.`, actions: [{ label: 'Batal', cls: 'btn-soft' }, { label: 'Ya, hapus', cls: 'btn-danger-solid', fn: () => deleteTx(d.id) }] }); },
  undo: () => { const t = state.lastDeleted; if (!t) return; D().tx.push(t); applyTx(t, 1); state.lastDeleted = null; $('#toast').classList.remove('show'); render(); later(() => toast('Transaksi dikembalikan', { sub: esc(t.title) }), 200); },
  ftype: d => { state.ftype = d.v; render(); },
  facc: d => { state.facc = d.v; render(); },
  resetFilter: () => { state.q = ''; state.ftype = 'all'; state.facc = 'all'; render(); },
  closeSheet: () => closeSheet(),
  dlg: d => { const fn = state.dlg[+d.i]; closeDialog(); if (fn) setTimeout(fn, 150); },

  draftMode: (d, el) => segSwitch(el, () => { state.draft.mode = d.v; fixDraft(state.draft); renderSheet(); }),
  draftCat: d => { state.draft.cat = d.v; renderSheet(); },
  draftAcc: d => { state.draft.acc = d.v; fixDraft(state.draft); renderSheet(); },
  draftTo: d => { state.draft.to = d.v; renderSheet(); },
  key: d => {
    const dr = state.draft; let a = dr.amount;
    if (d.k === 'del') a = a.slice(0, -1); else if (a.length < 12) a = (a + d.k).replace(/^0+/, '');
    dr.amount = a;
    const v = $('#amtVal'); v.textContent = a ? nf(+a) : '0'; v.classList.remove('bump'); void v.offsetWidth; v.classList.add('bump');
    $('#amtHint').innerHTML = draftHint();
  },
  saveTx: () => saveTx(),

  formSet: d => { state.form[d.k] = d.num ? +d.v : d.v; renderSheet(); },
  formCat: d => { state.form.cat = d.v; state.form.limit = D().budgets.cats[d.v] || state.form.limit; renderSheet(); },
  formAcc: d => { state.form.acc = d.v; renderSheet(); },
  formToggle: d => { state.form[d.k] = !state.form[d.k]; renderSheet(); },
  openBudget: d => openBudget(d.cat),
  saveBudget: () => {
    const f = state.form; if (!f.limit) { shake('#fld-limit'); return; }
    const isNew = !D().budgets.cats[f.cat]; D().budgets.cats[f.cat] = f.limit; closeSheet();
    if (state.cur.name !== 'insights' || state.itab !== 'budget') { state.itab = 'budget'; toTab('insights'); } else render();
    later(() => toast(`Budget ${CATS[f.cat].short} ${isNew ? 'dibuat' : 'diperbarui'}`, { sub: `Batas ${rp(f.limit)} per bulan` }), 200);
  },
  openGoal: () => openGoal(),
  saveGoal: () => {
    const f = state.form;
    if (!f.name.trim()) { shake('#fld-name'); $('#formHint').innerHTML = `<span class="err">${I('alert', 14)} Beri nama targetmu dulu</span>`; return; }
    if (!f.target) { shake('#fld-target'); return; }
    const dl = new Date(2026, 11 + f.months, 1);
    const g = { id: 'g' + Date.now(), name: f.name.trim(), icon: f.icon, color: GOAL_ICONS[f.icon], target: f.target, saved: 0, months: f.months, deadline: `${MONTHS[dl.getMonth()]} ${dl.getFullYear()}`, linked: 'BCA Utama', contribs: [] };
    D().goals.push(g); closeSheet(); go('goaldetail', { id: g.id });
    later(() => toast('Target dibuat! 🎯', { sub: 'Sekarang tambahkan kontribusi pertamamu' }), 300);
  },
  openContrib: d => openContrib(d.id),
  saveContrib: () => {
    const f = state.form, g = D().goals.find(x => x.id === f.goal);
    if (!f.amt) { shake('#fld-amt'); return; }
    const before = g.saved / g.target * 100;
    g.saved += f.amt; g.contribs.unshift({ date: TODAY, amt: f.amt, note: 'Kontribusi baru' });
    const after = g.saved / g.target * 100;
    if (after >= 100) g.done = true;
    closeSheet(); render();
    const ms = [25, 50, 75, 100].filter(m => before < m && after >= m).pop();
    if (ms) { confetti(); later(() => toast(ms === 100 ? 'Target tercapai! 🎉' : `Milestone ${ms}% tercapai! 🎉`, { sub: `${esc(g.name)} • ${short(g.saved)}` }), 200); }
    else later(() => toast(`Kontribusi ${rp(f.amt)} tercatat`, { sub: `Progres ${pct(after, 0)}` }), 200);
  },
  openAsset: () => openAsset(),
  saveAsset: () => {
    const f = state.form;
    if (!f.name.trim()) { shake('#fld-name'); $('#formHint').innerHTML = `<span class="err">${I('alert', 14)} Isi nama aset</span>`; return; }
    if (!f.value) { shake('#fld-value'); return; }
    D().assets.push({ id: 'a' + Date.now(), name: f.name.trim(), kind: f.kind, value: f.value, cost: f.cost || f.value });
    closeSheet(); if (state.cur.name !== 'networth') go('networth'); else render();
    later(() => toast(`Aset ${rp(f.value)} ditambahkan`, { sub: `Kekayaan bersih kini ${short(netWorth())}` }), 250);
  },
  openValuation: d => openValuation(d.id),
  saveValuation: () => {
    const f = state.form, a = D().assets.find(x => x.id === f.asset); if (!f.value) { shake('#fld-value'); return; }
    const dlt = f.value - a.value; a.value = f.value; closeSheet(); render();
    later(() => toast('Nilai aset diperbarui', { sub: `${dlt >= 0 ? 'Naik' : 'Turun'} ${short(Math.abs(dlt))} • riwayat valuasi tersimpan`, tone: dlt >= 0 ? 'ok' : 'info' }), 200);
  },
  openPay: d => openPay(d.id),
  savePay: () => {
    const f = state.form, l = D().liabilities.find(x => x.id === f.liab);
    if (!f.amt || f.amt > l.remaining) { shake('#fld-amt'); $('#formHint').innerHTML = payHint(); return; }
    l.remaining -= f.amt; acc(f.acc).bal -= f.amt;
    D().tx.push({ id: 't' + Date.now(), type: 'expense', amt: f.amt, acc: f.acc, cat: 'debt', date: TODAY, time: nowTime(), title: `Bayar ${l.name}` });
    closeSheet(); render();
    if (l.remaining === 0) { confetti(); later(() => toast(`${esc(l.name)} lunas! 🎉`, { sub: 'Satu utang berkurang dari daftarmu' }), 200); }
    else later(() => toast(`Pembayaran ${rp(f.amt)} tercatat`, { sub: `Sisa utang ${short(l.remaining)} • kekayaan bersih tetap` }), 200);
  },
  openAccount: () => openAccount(),
  saveAccount: () => {
    const f = state.form; if (!f.name.trim()) { shake('#fld-name'); $('#formHint').innerHTML = `<span class="err">${I('alert', 14)} Isi nama rekening</span>`; return; }
    if (D().accounts.some(a => a.name.toLowerCase() === f.name.trim().toLowerCase())) { shake('#fld-name'); $('#formHint').innerHTML = `<span class="err">${I('alert', 14)} Nama rekening sudah dipakai</span>`; return; }
    const m = ACC_META[f.type];
    D().accounts.push({ id: 'acc' + Date.now(), name: f.name.trim(), type: f.type, bal: f.open || 0, c1: m.c1, c2: m.c2, num: String(1000 + Math.floor(Math.random() * 9000)) });
    closeSheet(); if (state.cur.name !== 'accounts') toTab('accounts'); else render();
    later(() => toast(`Rekening ${esc(f.name.trim())} ditambahkan`, { sub: `Saldo awal ${rp(f.open || 0)}` }), 250);
  },
  openBackup: () => openBackup(),
  runBackup: () => runBackup(),
  restore: () => $('#restoreInput').click(),
  restoreBad: () => restoreError('Checksum tidak cocok — file kemungkinan rusak atau terpotong.'),
  exportCsv: () => exportCsv(),

  setPin: () => { state.settings.pin = !state.settings.pin; render(); toast(state.settings.pin ? 'Kunci PIN aktif' : 'Kunci PIN dimatikan', { tone: 'info' }); },
  setBio: () => { if (!state.settings.pin) { toast('Aktifkan PIN terlebih dahulu', { tone: 'bad' }); return; } state.settings.bio = !state.settings.bio; render(); },
  setAuto: () => { state.settings.autoBackup = !state.settings.autoBackup; render(); },
  autolock: d => { state.settings.autolock = d.v; render(); },
  lockNow: () => { state.afterLock = state.cur.name; state.pin = ''; go('lock', {}, { anim: 'fade' }); },
  pin: d => {
    if (d.k === 'del') state.pin = state.pin.slice(0, -1);
    else if (state.pin.length < 6) state.pin += d.k;
    const dots = $('#pinDots'); dots.classList.remove('bad');
    $$('i', dots).forEach((x, i) => x.classList.toggle('on', i < state.pin.length));
    if (state.pin.length === 6) {
      if (state.pin === '123456') unlock();
      else { dots.classList.add('bad'); shake('#pinDots'); const m = $('#pinMsg'); m.classList.add('bad'); m.textContent = 'PIN salah — sisa 4 percobaan'; later(() => { state.pin = ''; dots.classList.remove('bad'); $$('i', dots).forEach(x => x.classList.remove('on')); }, 600); }
    }
  },
  bio: () => {
    if (!(state.settings.bio && state.settings.pin)) return;
    const b = $('#bioBtn'); b.classList.add('scanning'); $('#pinMsg').textContent = 'Memindai sidik jari…';
    later(() => { b.classList.remove('scanning'); $$('#pinDots i').forEach(x => x.classList.add('on')); unlock(); }, 1100);
  },
  obNext: () => { if (state.ob < 2) { state.ob++; mount('push'); } else { state.ob = 0; state.pin = ''; go('lock', {}, { anim: 'fade' }); } },
  obSkip: () => { state.ob = 0; state.pin = ''; go('lock', {}, { anim: 'fade' }); },
  flow: d => { closeSheet(); closeDialog(); if (FULL.includes(state.cur.name)) state.cur = { name: 'home', params: {} }; FLOWS[+d.i].run(); },
  restart: () => { state.ob = 0; state.pin = ''; state.stack = []; go('onboard', {}, { anim: 'fade' }); },
  reset: () => { state.data = initialData(); state.shown = {}; state.q = ''; state.ftype = 'all'; state.facc = 'all'; state.donutSel = null; state.nudged = false; if (FULL.includes(state.cur.name)) state.cur = { name: 'home', params: {} }; go('home', {}, { anim: 'fade' }); later(() => toast('Data demo dikembalikan', { tone: 'info' }), 300); },
};

/* ---------- Global listeners ---------- */
document.addEventListener('click', e => {
  const el = e.target.closest('[data-act]');
  if (!el) return;
  if (state.swipeMoved && el.dataset.act === 'tx') return;
  const fn = ACT[el.dataset.act];
  if (fn) { e.preventDefault(); e.stopPropagation(); fn(el.dataset, el, e); }
});
document.addEventListener('input', e => {
  const el = e.target, k = el.dataset.input; if (!k) return;
  if (k === 'q') { state.q = el.value; $('#actList').innerHTML = actList(); initSwipes($('#actList')); }
  else if (k === 'note') state.draft.note = el.value;
  else if (k === 'text') { state.form[el.dataset.k] = el.value; }
  else if (k === 'money') {
    const digits = el.value.replace(/\D/g, '').slice(0, 13);
    state.form[el.dataset.k] = +digits || 0;
    el.value = digits ? (+digits).toLocaleString('id-ID') : '';
    $$('.chip-row .fchip[data-k="' + el.dataset.k + '"]').forEach(c => c.classList.toggle('on', +c.dataset.v === state.form[el.dataset.k]));
  }
  if (state.formHint && $('#formHint')) $('#formHint').innerHTML = state.formHint();
});
$('#scrim').addEventListener('click', () => { if ($('#dialog').classList.contains('show')) { if (state.dlg.length) closeDialog(); } else closeSheet(); });
document.addEventListener('keydown', e => {
  if (e.key === 'Escape') { if ($('#dialog').classList.contains('show') && state.dlg.length) closeDialog(); else closeSheet(); }
  if ($('#sheet').classList.contains('open') && state.sheetFn === sheetAddTx && document.activeElement?.tagName !== 'INPUT') {
    if (/^[0-9]$/.test(e.key)) ACT.key({ k: e.key });
    else if (e.key === 'Backspace') ACT.key({ k: 'del' });
    else if (e.key === 'Enter') saveTx();
  }
});
$('#restoreInput').addEventListener('change', async e => {
  const f = e.target.files[0]; e.target.value = ''; if (!f) return;
  let o; try { o = JSON.parse(await f.text()); } catch { restoreError('File ini bukan JSON yang valid.'); return; }
  const keys = ['accounts', 'tx', 'budgets', 'goals', 'assets', 'liabilities'];
  if (!o || o.app_id !== 'personal_finance_dashboard' || !o.data || !keys.every(k => k in o.data)) { restoreError('Format file tidak dikenali sebagai backup aplikasi ini.'); return; }
  if (o.db_schema_version > 1) { restoreError('File dibuat oleh versi aplikasi yang lebih baru. Perbarui aplikasi terlebih dahulu.'); return; }
  if (o.checksum && hash(JSON.stringify(o.data)) !== o.checksum) { restoreError('Checksum tidak cocok — file kemungkinan rusak atau diubah.'); return; }
  if (!o.data.tx.every(t => Number.isInteger(t.amt) && t.amt > 0 && o.data.accounts.some(a => a.id === t.acc))) { restoreError('Ada transaksi dengan nominal atau rekening yang tidak valid.'); return; }
  previewRestore(o);
});

/* ---------- Boot ---------- */
renderNav();
renderPanels();
mount('fade');
