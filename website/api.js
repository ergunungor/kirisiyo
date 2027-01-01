// Supabase'e doğrudan REST ile bağlanır; kütüphane yok.
// Anahtar herkese açık "publishable" anahtardır; erişimi veritabanındaki RLS sınırlar.
const URL_ = 'https://dgqwlafsoxuounfqrojh.supabase.co';
const KEY = 'sb_publishable_VEuqhyYWUm6JL4CniYO_6g_lSXNj3Ar';
const STORE = 'kirisiyo.session.fra';

let session = JSON.parse(localStorage.getItem(STORE) || 'null');
let pending = null;

async function auth(path, body) {
  const res = await fetch(`${URL_}/auth/v1/${path}`, {
    method: 'POST',
    headers: { apikey: KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  if (!res.ok) throw Object.assign(new Error('auth'), { status: res.status });
  const data = await res.json();
  session = {
    access: data.access_token,
    refresh: data.refresh_token,
    expires: data.expires_at,
    user: data.user.id,
  };
  localStorage.setItem(STORE, JSON.stringify(session));
}

// Aynı anda tek oturum açma/yenileme isteği.
function ensureSession() {
  if (session && session.expires - 60 > Date.now() / 1000) return null;
  pending ??= (async () => {
    if (session) {
      try {
        return await auth('token?grant_type=refresh_token', { refresh_token: session.refresh });
      } catch (e) {
        if (e.status !== 400 && e.status !== 401) throw e;
      }
    }
    await auth('signup', {});
  })().finally(() => { pending = null; });
  return pending;
}

async function rest(path, { method = 'GET', body, prefer } = {}) {
  await ensureSession();
  const res = await fetch(`${URL_}/rest/v1/${path}`, {
    method,
    headers: {
      apikey: KEY,
      Authorization: `Bearer ${session.access}`,
      'Content-Type': 'application/json',
      ...(prefer && { Prefer: prefer }),
    },
    body: body && JSON.stringify(body),
  });
  const text = await res.text();
  const data = text ? JSON.parse(text) : null;
  if (!res.ok) throw Object.assign(new Error(data?.message || res.statusText), { code: data?.code });
  return data;
}

const rpc = (name, params) => rest(`rpc/${name}`, { method: 'POST', body: params });
const id = encodeURIComponent;

export const userId = () => session?.user;
export async function joinRoom(code) {
  const room = await rpc('join_room', { p_code: code });
  // Veritabanı üye sırası vermiyor; güncellenen kayıt sona kaymasın.
  room?.room_members.sort((a, b) => a.created_at.localeCompare(b.created_at) || a.name.localeCompare(b.name, 'tr'));
  return room;
}
export const claimMember = (memberId) => rpc('claim_room_member', { p_member_id: memberId });

export async function createRoom(name, memberNames, currency = 'TRY') {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = [...crypto.getRandomValues(new Uint8Array(8))].map((n) => chars[n % 32]).join('');
    try {
      const extra = currency === 'TRY' ? {} : { p_currency: currency };
      return await rpc('create_room', { p_code: code, p_name: name, p_member_names: memberNames, ...extra });
    } catch (e) {
      if (e.code !== '23505') throw e;
    }
  }
  throw new Error('code');
}

export async function roomData(roomId) {
  const [expenses, balances, shares] = await Promise.all([
    rest(`expenses?select=*,expense_splits(*)&room_id=eq.${id(roomId)}&order=expense_date.desc,created_at.desc`),
    rpc('room_balances', { p_room_id: roomId }),
    rest(`v_member_share?select=member_id,total_share&room_id=eq.${id(roomId)}`),
  ]);
  return {
    expenses,
    balances: balances.balances,
    transfers: balances.transfers,
    shares: Object.fromEntries(shares.map((s) => [s.member_id, Number(s.total_share)])),
  };
}

export async function addExpense(expense, splits) {
  await rest('expenses', { method: 'POST', body: expense });
  try {
    await rest('expense_splits', { method: 'POST', body: splits });
  } catch (e) {
    await deleteExpense(expense.id).catch(() => {}); // paysız harcama kalmasın
    throw e;
  }
}

export async function deleteExpense(expenseId) {
  const rows = await rest(`expenses?id=eq.${id(expenseId)}`, { method: 'DELETE', prefer: 'return=representation' });
  if (!rows.length) throw new Error('not deleted');
}

export const settle = (rows) => rest('settlements', { method: 'POST', body: rows });

export const updatePayment = (memberId, fullName, iban) =>
  rest(`room_members?id=eq.${id(memberId)}`, {
    method: 'PATCH',
    body: { full_name: fullName || null, iban: iban || null },
  });
