import * as api from './api.js';

// ── Dil ──────────────────────────────────────────────────────────────────────
let lang = localStorage.getItem('kirisiyo.lang') || (navigator.language.startsWith('tr') ? 'tr' : 'en');
const tr = (turkish, english) => (lang === 'tr' ? turkish : english);
const locale = () => tr('tr-TR', 'en-US');
const currencies = {
  TRY: ['₺', 'Türk lirası', 'Turkish lira'],
  EUR: ['€', 'Euro', 'Euro'],
  USD: ['$', 'ABD doları', 'US dollar'],
  GBP: ['£', 'İngiliz sterlini', 'British pound'],
  RSD: ['RSD', 'Sırp dinarı', 'Serbian dinar'],
  BAM: ['KM', 'Bosna markı', 'Bosnian mark'],
  MKD: ['MKD', 'Makedon dinarı', 'Macedonian denar'],
  ALL: ['ALL', 'Arnavutluk leki', 'Albanian lek'],
  MDL: ['MDL', 'Moldova leyi', 'Moldovan leu'],
  GEL: ['₾', 'Gürcistan larisi', 'Georgian lari'],
  AZN: ['₼', 'Azerbaycan manatı', 'Azerbaijani manat'],
  CHF: ['CHF', 'İsviçre frangı', 'Swiss franc'],
  PLN: ['zł', 'Polonya zlotisi', 'Polish zloty'],
  CZK: ['Kč', 'Çek korunası', 'Czech koruna'],
  HUF: ['Ft', 'Macar forinti', 'Hungarian forint'],
  RON: ['RON', 'Romanya leyi', 'Romanian leu'],
  SEK: ['SEK', 'İsveç kronu', 'Swedish krona'],
  NOK: ['NOK', 'Norveç kronu', 'Norwegian krone'],
  DKK: ['DKK', 'Danimarka kronu', 'Danish krone'],
};
const currency = () => current?.room?.currency || 'TRY';
const money = (n) =>
  new Intl.NumberFormat(locale(), { style: 'currency', currency: currency(), currencyDisplay: 'narrowSymbol' }).format(n);
const day = (iso) =>
  new Intl.DateTimeFormat(locale(), { day: 'numeric', month: 'long' }).format(new Date(iso.slice(0, 10) + 'T12:00'));

// ── DOM ──────────────────────────────────────────────────────────────────────
// Metinler her zaman metin düğümü olarak eklenir (HTML yorumlanmaz).
function h(tag, props, ...children) {
  const el = document.createElement(tag);
  for (const [key, value] of Object.entries(props || {})) {
    if (value == null || value === false) continue;
    if (key.startsWith('on')) el.addEventListener(key.slice(2), value);
    else if (key in el && typeof value !== 'string') el[key] = value;
    else el.setAttribute(key, value);
  }
  el.append(...children.flat().filter((c) => c != null && c !== false));
  return el;
}

const app = document.getElementById('app');
// Giriş animasyonu yalnızca başka bir ekrana geçince oynar; arka plan yenilemesi kıpırdatmaz.
let screen = '';
function show(...nodes) {
  app.replaceChildren(...nodes.filter(Boolean));
  const next = `${location.pathname}|${app.querySelector('h1')?.textContent}`;
  app.classList.toggle('enter', next !== screen);
  screen = next;
}

let toastTimer;
function toast(message) {
  const box = document.getElementById('toast');
  box.textContent = message;
  // Açık pencerenin üstünde görünsün diye popover katmanında açılır.
  if (box.showPopover) {
    if (box.matches(':popover-open')) box.hidePopover();
    box.showPopover();
  }
  void box.offsetWidth; // başlangıç durumu çizilsin, geçiş çalışsın
  box.className = 'on';
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    box.className = '';
    toastTimer = setTimeout(() => box.hidePopover?.(), 200);
  }, 2600);
}
const fail = (e) => {
  console.error(e);
  toast(tr('Bir şeyler ters gitti. Bağlantını kontrol edip tekrar dene.', 'Something went wrong. Check your connection and try again.'));
};

/** Gönderim sırasında düğmeyi kilitler; hata olursa mesaj gösterir. */
async function busy(button, work) {
  button.disabled = true;
  try {
    await work();
  } catch (e) {
    fail(e);
  } finally {
    button.disabled = false;
  }
}

function sheet(title, ...children) {
  // Kapanış animasyonu bitsin diye öğe biraz sonra kaldırılır.
  const dialog = h('dialog', { onclose: () => setTimeout(() => dialog.remove(), 300) });
  dialog.append(
    h('div', { class: 'sheet-head' },
      h('h2', null, title),
      h('button', { class: 'icon', type: 'button', 'aria-label': tr('Kapat', 'Close'), onclick: () => dialog.close() }, '✕')),
    ...children.flat().filter(Boolean),
  );
  document.body.append(dialog);
  dialog.showModal();
  return dialog;
}

const button = (label, onclick, kind = '') => h('button', { type: 'button', class: `btn ${kind}`, onclick }, label);
const submit = (label) => h('button', { type: 'submit', class: 'btn' }, label);
const field = (label, props) => h('label', { class: 'field' }, h('span', null, label), h('input', props));
const avatar = (text) => h('span', { class: 'avatar', 'aria-hidden': 'true' }, text);

async function copy(text) {
  try {
    await navigator.clipboard.writeText(text);
    toast(tr('Kopyalandı', 'Copied'));
  } catch {
    toast(text);
  }
}

// ── Hatırlanan odalar ────────────────────────────────────────────────────────
const recents = () => JSON.parse(localStorage.getItem('kirisiyo.rooms') || '[]');
const saveRecents = (list) => localStorage.setItem('kirisiyo.rooms', JSON.stringify(list.slice(0, 10)));
const forget = (code) => saveRecents(recents().filter((r) => r.code !== code));
const remember = (room, member) => {
  forget(room.room_code);
  saveRecents([{ code: room.room_code, name: room.room_name, memberId: member.id, memberName: member.name }, ...recents()]);
};

// ── Ortak parçalar ───────────────────────────────────────────────────────────
function header(...right) {
  return h('header', null,
    h('a', { href: '/', class: 'brand', onclick: link('/') }, h('img', { src: '/icon.png', alt: '', width: '32', height: '32' }), 'Kırışıyo'),
    h('div', { class: 'tools' },
      ...right,
      h('button', {
        type: 'button', class: 'chip',
        onclick: () => {
          lang = tr('en', 'tr');
          localStorage.setItem('kirisiyo.lang', lang);
          route();
        },
      }, tr('EN', 'TR'))));
}
const footer = () => h('footer', null, h('a', { href: '/privacy.html' }, tr('Gizlilik', 'Privacy')));

// ── Yönlendirme ──────────────────────────────────────────────────────────────
let current = null; // açık oda: { code, room, me, data }

function go(path, replace = false) {
  history[replace ? 'replaceState' : 'pushState'](null, '', path);
  route();
}
const link = (path) => (event) => {
  if (event.metaKey || event.ctrlKey) return;
  event.preventDefault();
  go(path);
};

function route() {
  document.documentElement.lang = lang;
  document.querySelectorAll('dialog').forEach((d) => d.close());
  current = null;
  const [first, code] = location.pathname.split('/').filter(Boolean);
  if (first === 'room' && code) return openRoom(code.toUpperCase());
  if (first === 'new') return createView();
  return homeView();
}
addEventListener('popstate', route);

// ── Giriş ────────────────────────────────────────────────────────────────────
function homeView() {
  const input = h('input', {
    class: 'code', maxlength: '8', autocomplete: 'off', autocapitalize: 'characters', spellcheck: 'false',
    placeholder: 'ABCD2345', 'aria-label': tr('Oda kodu', 'Room code'),
  });
  const rooms = recents();
  show(
    header(),
    h('div', { class: 'narrow' },
      h('h1', null, tr('Hesap kırışmaya geldi', 'Split it, settle it')),
      h('p', { class: 'muted' }, tr('Ortak harcamaları tek odada tut. Uygulama indirmeden.', 'Keep shared expenses in one room. No app needed.')),
      h('form', {
        class: 'card', onsubmit: (e) => {
          e.preventDefault();
          const code = input.value.trim().toUpperCase();
          if (code.length !== 8) return toast(tr('Oda kodu 8 karakter.', 'Room codes have 8 characters.'));
          go(`/room/${encodeURIComponent(code)}`);
        },
      }, h('label', { class: 'muted small' }, tr('Oda kodun var mı?', 'Have a room code?')), input, submit(tr('Odaya gir', 'Join room'))),
      button(tr('Yeni oda oluştur', 'Create a new room'), () => go('/new'), 'soft'),
      rooms.length > 0 && h('section', null,
        h('h2', null, tr('Odaların', 'Your rooms')),
        rooms.map((r) => h('a', { href: `/room/${r.code}`, class: 'row', onclick: link(`/room/${r.code}`) },
          avatar(r.name.slice(0, 1).toUpperCase()),
          h('span', { class: 'grow' }, h('b', null, r.name), h('small', null, tr(`${r.memberName} olarak`, `as ${r.memberName}`))),
          h('span', { class: 'muted', 'aria-hidden': 'true' }, '›'))))),
    footer(),
  );
}

function createView() {
  const names = [];
  const list = h('div', { class: 'chips' });
  const room = h('input', { maxlength: '50', required: true, placeholder: tr('Örn: Yaz tatili', 'e.g. Summer trip') });
  const person = h('input', { maxlength: '40', placeholder: tr('Kişi adı', 'Name'), 'aria-label': tr('Kişi adı', 'Name') });
  const draw = () => list.replaceChildren(...names.map((name, i) =>
    h('button', { type: 'button', class: 'chip', 'aria-label': tr(`${name} kişisini çıkar`, `Remove ${name}`), onclick: () => { names.splice(i, 1); draw(); } }, `${name} ✕`)));
  const add = () => {
    const name = person.value.trim();
    if (!name) return;
    if (names.length >= 20) return toast(tr('En fazla 20 kişi.', 'Up to 20 people.'));
    if (names.some((n) => n.toLocaleLowerCase(locale()) === name.toLocaleLowerCase(locale()))) return toast(tr('Bu isim listede.', 'That name is already listed.'));
    names.push(name);
    person.value = '';
    draw();
  };
  person.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); add(); } });
  const unit = h('select', null, Object.entries(currencies).map(([code, [, turkish, english]]) => h('option', { value: code }, `${tr(turkish, english)} (${code})`)));
  const create = submit(tr('Oda oluştur', 'Create room'));
  show(
    header(),
    h('div', { class: 'narrow' },
      h('h1', null, tr('Yeni oda', 'New room')),
      h('form', {
        class: 'card', onsubmit: (e) => {
          e.preventDefault();
          add();
          if (!room.value.trim()) return toast(tr('Oda adı yaz.', 'Enter a room name.'));
          if (!names.length) return toast(tr('En az bir kişi ekle.', 'Add at least one person.'));
          busy(create, async () => {
            const made = await api.createRoom(room.value.trim(), names, unit.value);
            go(`/room/${made.room_code}`);
          });
        },
      },
        h('label', { class: 'field' }, h('span', null, tr('Oda adı', 'Room name')), room),
        h('label', { class: 'field' }, h('span', null, tr('Para birimi (sonradan değişmez)', 'Currency (can’t be changed)')), unit),
        h('div', { class: 'inline' }, person, button(tr('Ekle', 'Add'), add, 'soft')),
        list, create)),
    footer(),
  );
}

// ── Oda ──────────────────────────────────────────────────────────────────────
function message(title, text, ...actions) {
  show(header(), h('div', { class: 'narrow center' }, h('h1', null, title), h('p', { class: 'muted' }, text), ...actions), footer());
}

async function openRoom(code) {
  const path = location.pathname;
  message(tr('Yükleniyor…', 'Loading…'), '');
  try {
    const room = await api.joinRoom(code);
    if (location.pathname !== path) return;
    if (!room) {
      forget(code);
      return message(tr('Oda bulunamadı', 'Room not found'), tr('Kodu kontrol et.', 'Check the code.'), button(tr('Ana sayfa', 'Home'), () => go('/')));
    }
    const saved = recents().find((r) => r.code === room.room_code);
    const me = room.room_members.find((m) => m.id === saved?.memberId);
    if (!me) return pickView(room);
    if (me.auth_user_id !== api.userId()) await api.claimMember(me.id);
    await enter(room, me);
  } catch (e) {
    fail(e);
    if (location.pathname === path) {
      message(tr('Oda açılamadı', 'Couldn’t open the room'), '', button(tr('Tekrar dene', 'Try again'), route));
    }
  }
}

function pickView(room) {
  show(
    header(),
    h('div', { class: 'narrow' },
      h('h1', null, tr('Kimsin?', 'Who are you?')),
      h('p', { class: 'muted' }, tr(`${room.room_name} odasında kendini seç.`, `Pick yourself in ${room.room_name}.`)),
      room.room_members.map((m) => h('button', {
        type: 'button', class: 'row',
        onclick: (e) => busy(e.currentTarget, async () => {
          await api.claimMember(m.id);
          await enter(room, m);
        }),
      }, avatar(m.name.slice(0, 1).toUpperCase()), h('span', { class: 'grow' }, h('b', null, m.name))))),
    footer(),
  );
}

async function enter(room, me) {
  const data = await api.roomData(room.id);
  remember(room, me);
  history.replaceState(null, '', `/room/${room.room_code}`);
  current = { room, me, data };
  roomView();
}

/** Başkalarının eklediklerini almak için; yalnızca değişiklik varsa çizer. */
async function refresh(force = false) {
  const open = current;
  if (!open) return;
  const [room, data] = await Promise.all([api.joinRoom(open.room.room_code), api.roomData(open.room.id)]);
  if (current !== open || !room) return;
  const me = room.room_members.find((m) => m.id === open.me.id) ?? open.me;
  if (!force && JSON.stringify([room, data]) === JSON.stringify([open.room, open.data])) return;
  Object.assign(open, { room, me, data });
  roomView();
}
const quietRefresh = () => {
  if (document.visibilityState === 'visible' && !document.querySelector('dialog[open]')) refresh().catch(console.error);
};
document.addEventListener('visibilitychange', quietRefresh);
setInterval(quietRefresh, 20000);

const nameOf = (id) => current.room.room_members.find((m) => m.id === id)?.name ?? tr('Bilinmeyen', 'Unknown');

const roomUrl = () => `${location.origin}/room/${current.room.room_code}/select-member`;

const invite = () => shareLink(tr('Davet et', 'Invite'),
  tr('Bu linki gönderdiğin kişi odaya girebilir.', 'Anyone you send this link to can join.'),
  tr('Kırışıyo odama katıl', 'Join my Kırışıyo room'));

// Borcu olan kişiye hazır hatırlatma; göndereni kullanıcı seçer.
const nudge = (t) => shareLink(tr(`${t.from_name} kişisini dürt`, `Nudge ${t.from_name}`),
  tr('Bu mesajı istediğin yerden gönder.', 'Send this message wherever you like.'),
  tr(`Selam ${t.from_name}, küçük bir dürtme: "${current.room.room_name}" odasında bana ${money(t.amount)} borcun görünüyor. Buradan bakabilirsin`,
    `Hi ${t.from_name}, a little nudge: you owe me ${money(t.amount)} in "${current.room.room_name}". Take a look`));

async function shareLink(title, note, text) {
  const url = roomUrl();
  if (navigator.share) {
    try {
      return await navigator.share({ title: 'Kırışıyo', text, url });
    } catch (e) {
      if (e.name === 'AbortError') return;
    }
  }
  // Paylaşım menüsü olmayan tarayıcılar: seçenekleri kendimiz gösteriyoruz.
  sheet(title,
    h('p', { class: 'muted' }, note),
    h('p', { class: 'link-box' }, `${text}: ${url}`),
    h('a', { class: 'btn', href: `https://wa.me/?text=${encodeURIComponent(`${text}: ${url}`)}`, target: '_blank', rel: 'noopener noreferrer' }, tr('WhatsApp ile gönder', 'Send on WhatsApp')),
    button(tr('Mesajı kopyala', 'Copy message'), () => copy(`${text}: ${url}`), 'soft'));
}

function roomView() {
  const { room, me, data } = current;
  // İlk çizimden sonra gelen harcamalar yerine kayarak girer.
  const seen = current.seen;
  current.seen = new Set(data.expenses.map((e) => e.id));
  const mine = data.balances.find((b) => b.member_id === me.id);
  const net = Number(mine?.net ?? 0);
  const myDebts = data.transfers.filter((t) => t.from_member_id === me.id);
  const total = data.expenses.reduce((sum, e) => sum + Number(e.amount), 0);
  const list = (items) => items.map((t) => `${t.to_name}: ${money(t.amount)}`).join(', ');
  const incoming = data.transfers.filter((t) => t.to_member_id === me.id);

  show(
    header(h('button', { type: 'button', class: 'chip', onclick: invite }, tr('Davet et', 'Invite'))),
    h('div', { class: 'title' },
      h('h1', null, room.room_name),
      h('button', { type: 'button', class: 'chip', onclick: () => copy(room.room_code) }, `${room.room_code} ⧉`)),
    h('div', { class: 'summary' },
      h('div', { class: `stat main ${net < 0 ? 'debt' : 'credit'}` },
        h('span', null, net < 0 ? tr('Borcun', 'You owe') : net > 0 ? tr('Alacağın', 'You’re owed') : tr('Hesabın kapalı', 'All settled')),
        h('strong', null, money(Math.abs(net))),
        h('small', null, net < 0 ? list(myDebts) : incoming.map((t) => `${t.from_name}: ${money(t.amount)}`).join(', ')),
        myDebts.length > 0 && button(tr('Öde', 'Pay'), paySheet, 'lime')),
      h('div', { class: 'stat ink' }, h('span', null, tr('Toplam harcaman', 'You’ve spent')), h('strong', null, money(data.shares[me.id] ?? 0))),
      h('div', { class: 'stat lilac' }, h('span', null, tr('Odanın toplamı', 'Room total')), h('strong', null, money(total)))),
    h('div', { class: 'columns' },
      h('section', { class: 'card' },
        h('h2', null, tr('Harcamalar', 'Expenses')),
        data.expenses.length === 0 && h('p', { class: 'muted' }, tr('Henüz harcama yok.', 'No expenses yet.')),
        data.expenses.map((e) => h('button', { type: 'button', class: seen && !seen.has(e.id) ? 'row new' : 'row', onclick: () => detailSheet(e) },
          avatar(e.emoji || '🧾'),
          h('span', { class: 'grow' }, h('b', null, e.title), h('small', null, `${tr(`${nameOf(e.paid_by_member_id)} ödedi`, `${nameOf(e.paid_by_member_id)} paid`)} · ${day(e.expense_date)}`)),
          h('b', null, money(e.amount))))),
      h('section', { class: 'card' },
        h('h2', null, tr('Herkes', 'Everyone')),
        data.balances.map((b) => {
          const n = Number(b.net);
          const owesMe = incoming.find((t) => t.from_member_id === b.member_id);
          return h('div', { class: 'row' },
            avatar(b.name.slice(0, 1).toUpperCase()),
            h('span', { class: 'grow' },
              h('b', null, b.member_id === me.id ? tr(`${b.name} (sen)`, `${b.name} (you)`) : b.name),
              owesMe && h('small', null, tr(`sana ${money(owesMe.amount)} borçlu`, `owes you ${money(owesMe.amount)}`)),
              h('small', null, tr(`${money(data.shares[b.member_id] ?? 0)} harcadı`, `Spent ${money(data.shares[b.member_id] ?? 0)}`))),
            owesMe ? h('button', { type: 'button', class: 'chip nudge', onclick: () => nudge(owesMe) }, tr('Dürt', 'Nudge')) : h('b', { class: n > 0 ? 'plus' : n < 0 ? 'minus' : 'muted' }, `${n > 0 ? '+' : n < 0 ? '−' : ''}${money(Math.abs(n))}`));
        }),
        button(tr('Ödeme bilgilerin', 'Your payment details'), paymentSheet, 'soft'),
        h('button', { type: 'button', class: 'text danger', onclick: leave }, tr('Odadan çık', 'Leave room')))),
    footer(),
    h('div', { class: 'dock' }, button(tr('+ Harcama ekle', '+ Add expense'), expenseSheet)),
  );
}

function leave() {
  const yes = button(tr('Odadan çık', 'Leave room'), () => { forget(current.room.room_code); go('/'); });
  sheet(tr('Odadan çıkılsın mı?', 'Leave this room?'),
    h('p', { class: 'muted' }, tr('Tekrar girmek için oda koduna ihtiyacın olacak. Kayıtlar odada kalır.', 'You’ll need the code to get back in. Records stay in the room.')), yes);
}

function detailSheet(expense) {
  let armed = false;
  const remove = button(tr('Harcamayı sil', 'Delete expense'), () => {
    if (!armed) {
      armed = true;
      remove.textContent = tr('Emin misin? Silmek için tekrar dokun', 'Sure? Tap again to delete');
      return;
    }
    busy(remove, async () => {
      await api.deleteExpense(expense.id);
      dialog.close();
      await refresh(true);
    });
  }, 'soft danger');
  const dialog = sheet(`${expense.emoji || '🧾'} ${expense.title}`,
    h('p', { class: 'big' }, money(expense.amount)),
    h('p', { class: 'muted' }, `${tr(`${nameOf(expense.paid_by_member_id)} ödedi`, `${nameOf(expense.paid_by_member_id)} paid`)} · ${day(expense.expense_date)}`),
    expense.expense_splits.map((s) => h('div', { class: 'row' }, h('span', { class: 'grow' }, nameOf(s.member_id)), h('b', null, money(s.amount)))),
    remove);
}

async function paySheet() {
  try {
    await refresh(); // güncel tutar üzerinden ödensin
  } catch (e) {
    return fail(e);
  }
  const { room, me, data } = current;
  const debts = data.transfers.filter((t) => t.from_member_id === me.id);
  if (!debts.length) return toast(tr('Borcun kalmamış.', 'Nothing left to pay.'));
  const copyRow = (label, value) => h('button', { type: 'button', class: 'row', onclick: () => copy(value) },
    h('span', { class: 'grow' }, h('small', null, label), h('b', null, value)), h('span', { 'aria-hidden': 'true' }, '⧉'));
  const paid = button(tr('Ödedim', 'I’ve paid'), () => busy(paid, async () => {
    await api.settle(debts.map((t) => ({ room_id: room.id, from_member_id: t.from_member_id, to_member_id: t.to_member_id, amount: t.amount })));
    dialog.close();
    await refresh(true);
  }));
  const dialog = sheet(tr('Ödeme', 'Payment'),
    debts.map((t) => {
      const to = room.room_members.find((m) => m.id === t.to_member_id);
      return h('div', null,
        h('p', { class: 'muted' }, tr(`${t.to_name} kişisine`, `To ${t.to_name}`)),
        h('p', { class: 'big' }, money(t.amount)),
        to?.iban
          ? [copyRow('IBAN', to.iban), copyRow(tr('Hesap sahibi', 'Account holder'), to.full_name || to.name)]
          : h('p', { class: 'muted' }, tr('Henüz IBAN eklemedi.', 'No IBAN added yet.')));
    }),
    paid,
    h('p', { class: 'muted small center' }, tr('Dokununca borcun ödendi sayılır.', 'This marks your debt as paid.')));
}

function paymentSheet() {
  const { me } = current;
  const name = h('input', { value: me.full_name ?? '', maxlength: '80', autocomplete: 'name' });
  const iban = h('input', { value: me.iban ?? '', maxlength: '34', autocapitalize: 'characters', placeholder: 'TR00 0000 0000 0000 0000 0000 00' });
  const save = submit(tr('Kaydet', 'Save'));
  const dialog = sheet(tr('Ödeme bilgilerin', 'Your payment details'),
    h('p', { class: 'muted' }, tr('Odadaki herkes görebilir. Silmek için alanı boşalt.', 'Everyone in the room can see these. Clear a field to remove it.')),
    h('form', {
      onsubmit: (e) => {
        e.preventDefault();
        const value = iban.value.replace(/\s/g, '').toUpperCase();
        if (value && !/^TR\d{24}$/.test(value)) return toast(tr('IBAN TR ile başlamalı, 26 karakter.', 'IBAN starts with TR and has 26 characters.'));
        busy(save, async () => {
          await api.updatePayment(me.id, name.value.trim(), value);
          dialog.close();
          await refresh(true);
          toast(tr('Kaydedildi', 'Saved'));
        });
      },
    },
      h('label', { class: 'field' }, h('span', null, tr('Ad soyad', 'Full name')), name),
      h('label', { class: 'field' }, h('span', null, 'IBAN'), iban),
      save));
}

/** "1.234,56" ve "1234.56" biçimlerini okur. */
function parseAmount(text) {
  let s = text.replace(/[\s₺$€£₾₼]/g, '');
  if (s.includes(',') && s.includes('.')) {
    const decimal = s.lastIndexOf(',') > s.lastIndexOf('.') ? ',' : '.';
    s = s.split(decimal === ',' ? '.' : ',').join('');
  } else if (lang === 'tr' && /^\d{1,3}(\.\d{3})+$/.test(s)) {
    s = s.split('.').join('');
  }
  return /^\d+([.,]\d{1,2})?$/.test(s) ? Number(s.replace(',', '.')) : NaN;
}

function expenseSheet() {
  const { room, me } = current;
  const members = room.room_members;
  const chosen = new Set(members.map((m) => m.id));
  let payer = me.id;
  let custom = false;
  let emoji = null;

  const amount = h('input', { class: 'amount', inputmode: 'decimal', placeholder: `${currencies[currency()]?.[0] ?? currency()}0`, 'aria-label': tr('Tutar', 'Amount') });
  const title = h('input', { maxlength: '100', placeholder: tr('Örn: Akşam yemeği', 'e.g. Dinner') });
  const today = new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10);
  const date = h('input', { type: 'date', value: today, max: today });

  const pill = (label, pressed, onclick) => h('button', { type: 'button', class: 'chip', 'aria-pressed': String(pressed), onclick }, label);
  const emojis = h('div', { class: 'chips' });
  const payers = h('div', { class: 'chips' });
  const mode = h('div', { class: 'chips' });
  const shares = h('div');
  const inputs = new Map(members.map((m) => [m.id, h('input', { inputmode: 'decimal', class: 'share', placeholder: `${currencies[currency()]?.[0] ?? currency()}0`, 'aria-label': m.name })]));

  /** Kuruşlar ilk kişilere dağıtılır; toplam her zaman tutara eşit. */
  const equalShares = () => {
    const cents = Math.round((parseAmount(amount.value) || 0) * 100);
    const ids = members.map((m) => m.id).filter((id) => chosen.has(id));
    return new Map(ids.map((id, i) => [id, (Math.floor(cents / ids.length) + (i < cents % ids.length ? 1 : 0)) / 100]));
  };
  const draw = () => {
    emojis.replaceChildren(...['🍕', '🛒', '☕', '🚕', '⛽', '🏠', '🎬', '🎉'].map((e) => pill(e, emoji === e, () => { emoji = emoji === e ? null : e; draw(); })));
    payers.replaceChildren(...members.map((m) => pill(m.name, payer === m.id, () => { payer = m.id; draw(); })));
    mode.replaceChildren(
      pill(tr('Eşit', 'Equal'), !custom, () => { custom = false; draw(); }),
      pill(tr('Özel tutar', 'Custom'), custom, () => { custom = true; draw(); }));
    const equal = equalShares();
    shares.replaceChildren(...members.map((m) => {
      const on = chosen.has(m.id);
      return h('div', { class: 'row' },
        h('label', { class: 'grow check' },
          h('input', { type: 'checkbox', checked: on, onchange: () => { on ? chosen.delete(m.id) : chosen.add(m.id); draw(); } }), m.name),
        on && (custom ? inputs.get(m.id) : h('span', { class: 'muted' }, money(equal.get(m.id)))));
    }));
  };
  amount.addEventListener('input', () => { if (!custom) draw(); });

  const save = submit(tr('Kaydet', 'Save'));
  const dialog = sheet(tr('Yeni harcama', 'New expense'),
    h('form', {
      onsubmit: (e) => {
        e.preventDefault();
        const total = parseAmount(amount.value);
        if (!(total > 0) || total > 1000000) return toast(tr('Geçerli bir tutar gir.', 'Enter a valid amount.'));
        if (!title.value.trim()) return toast(tr('Ne için olduğunu yaz.', 'Say what it was for.'));
        if (!date.value) return toast(tr('Tarih seç.', 'Choose a date.'));
        if (!chosen.size) return toast(tr('En az bir kişi seç.', 'Choose at least one person.'));
        const parts = custom
          ? new Map([...chosen].map((id) => [id, parseAmount(inputs.get(id).value) || 0]))
          : equalShares();
        const sum = [...parts.values()].reduce((a, b) => a + b, 0);
        if (Math.abs(sum - total) > 0.009) return toast(tr(`Paylar ${money(sum)}, tutar ${money(total)}.`, `Shares are ${money(sum)}, amount is ${money(total)}.`));
        busy(save, async () => {
          const id = crypto.randomUUID();
          await api.addExpense(
            {
              id, room_id: room.id, title: title.value.trim(), amount: total, paid_by_member_id: payer,
              expense_date: `${date.value}T00:00:00.000`, created_at: new Date().toISOString(),
              emoji, image_url: null, split_type: custom ? 'custom' : 'equal', is_from_receipt: false,
            },
            [...parts].map(([member_id, value]) => ({ id: crypto.randomUUID(), expense_id: id, member_id, amount: value, is_paid: false })));
          dialog.close();
          await refresh(true);
        });
      },
    },
      amount,
      h('label', { class: 'field' }, h('span', null, tr('Ne için?', 'What for?')), title),
      h('label', { class: 'field' }, h('span', null, tr('Tarih', 'Date')), date),
      emojis,
      h('h3', null, tr('Kim ödedi?', 'Who paid?')), payers,
      h('h3', null, tr('Kimler bölüşüyor?', 'Split between')), mode, shares,
      save));
  draw();
  amount.focus();
}

route();
