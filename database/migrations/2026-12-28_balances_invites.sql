-- =============================================================================
-- 1) Eksik kalan settlement_payments güvenliği
-- 2) Bakiye ve "kim kime ne gönderecek" hesabı tek yerde: room_balances()
-- 3) Süreli davet linki: create_invite() / join_invite()
--
-- 2026-12-27_secure_rls.sql uygulandıktan sonra çalıştırılır.
-- Mevcut uygulamayı bozmaz: yalnızca ekleme ve kısıtlama yapar.
-- =============================================================================
BEGIN;

-- ── 1) settlement_payments: oda üyesi okur, istemci yazamaz ─────────────────
ALTER TABLE public.settlement_payments ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.settlement_payments FROM anon;
REVOKE INSERT, UPDATE, DELETE ON public.settlement_payments FROM authenticated;
DROP POLICY IF EXISTS settlement_payments_read ON public.settlement_payments;
CREATE POLICY settlement_payments_read ON public.settlement_payments
    FOR SELECT TO authenticated USING (public.has_room_access(room_id));

-- ── 2) Bakiyeler ────────────────────────────────────────────────────────────
-- Çağıranın yetkisiyle çalışır (RLS geçerli). Algoritma, Dart tarafındaki
-- _simplifyDebts ile aynı: en büyük borçlu en büyük alacaklıyla eşleşir.
CREATE OR REPLACE FUNCTION public.room_balances(p_room_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SET search_path = '' AS $$
DECLARE
    v_balances  jsonb;
    v_debtors   jsonb;
    v_creditors jsonb;
    v_transfers jsonb := '[]'::jsonb;
    i int := 0;
    j int := 0;
    v_debt   numeric;
    v_credit numeric;
    v_amount numeric;
BEGIN
    IF NOT public.has_room_access(p_room_id) THEN
        RAISE EXCEPTION 'not allowed' USING ERRCODE = '42501';
    END IF;

    WITH net AS (
        SELECT m.id, m.name,
               COALESCE((SELECT p.total_paid FROM public.v_member_paid p
                         WHERE p.room_id = m.room_id AND p.member_id = m.id), 0)
             - COALESCE((SELECT s.total_share FROM public.v_member_share s
                         WHERE s.room_id = m.room_id AND s.member_id = m.id), 0)
             + COALESCE((SELECT sum(x.amount) FROM public.settlements x
                         WHERE x.room_id = m.room_id AND x.from_member_id = m.id), 0)
             - COALESCE((SELECT sum(x.amount) FROM public.settlements x
                         WHERE x.room_id = m.room_id AND x.to_member_id = m.id), 0)
               AS amount
        FROM public.room_members m
        WHERE m.room_id = p_room_id
    )
    SELECT
        COALESCE(jsonb_agg(jsonb_build_object(
            'member_id', id, 'name', name, 'net', round(amount, 2))
            ORDER BY name, id), '[]'::jsonb),
        COALESCE(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'v', -amount)
            ORDER BY amount, id) FILTER (WHERE amount < -0.01), '[]'::jsonb),
        COALESCE(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'v', amount)
            ORDER BY amount DESC, id) FILTER (WHERE amount > 0.01), '[]'::jsonb)
    INTO v_balances, v_debtors, v_creditors
    FROM net;

    WHILE i < jsonb_array_length(v_debtors)
      AND j < jsonb_array_length(v_creditors) LOOP
        v_debt   := (v_debtors   -> i ->> 'v')::numeric;
        v_credit := (v_creditors -> j ->> 'v')::numeric;
        v_amount := LEAST(v_debt, v_credit);

        IF v_amount > 0.01 THEN
            v_transfers := v_transfers || jsonb_build_object(
                'from_member_id', v_debtors   -> i ->> 'id',
                'from_name',      v_debtors   -> i ->> 'name',
                'to_member_id',   v_creditors -> j ->> 'id',
                'to_name',        v_creditors -> j ->> 'name',
                'amount',         round(v_amount, 2));
        END IF;

        v_debtors   := jsonb_set(v_debtors,   ARRAY[i::text, 'v'], to_jsonb(v_debt - v_amount));
        v_creditors := jsonb_set(v_creditors, ARRAY[j::text, 'v'], to_jsonb(v_credit - v_amount));

        IF v_debt - v_amount <= 0.01 THEN i := i + 1; END IF;
        IF v_credit - v_amount <= 0.01 THEN j := j + 1; END IF;
    END LOOP;

    RETURN jsonb_build_object('balances', v_balances, 'transfers', v_transfers);
END $$;

-- ── 3) Davet linki ──────────────────────────────────────────────────────────
-- Anahtarlar yalnızca create_invite() ile üretilir.
DROP POLICY IF EXISTS invite_tokens_insert_same_room ON public.invite_tokens;
REVOKE ALL ON public.invite_tokens FROM anon;
REVOKE INSERT, UPDATE, DELETE ON public.invite_tokens FROM authenticated;

-- Eski fonksiyon erişim vermiyordu ve uygulama kullanmıyor: kapatılır.
REVOKE ALL ON FUNCTION public.redeem_invite_token(text)
    FROM PUBLIC, anon, authenticated;

-- 7 gün geçerli, en fazla 30 yeni kişi.
CREATE OR REPLACE FUNCTION public.create_invite(p_room_id uuid)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_token text := replace(gen_random_uuid()::text, '-', '');
BEGIN
    IF NOT public.has_room_access(p_room_id) THEN
        RAISE EXCEPTION 'not allowed' USING ERRCODE = '42501';
    END IF;

    INSERT INTO public.invite_tokens (room_id, token, expires_at, used_count, max_uses)
    VALUES (p_room_id, v_token, now() + interval '7 days', 0, 30);

    RETURN v_token;
END $$;

-- Linke tıklayan odaya katılır. Geçersiz ya da süresi dolmuşsa NULL döner.
-- Zaten odada olan biri linki tekrar açarsa kullanım hakkı harcanmaz.
CREATE OR REPLACE FUNCTION public.join_invite(p_token text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_room_id uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT room_id INTO v_room_id FROM public.invite_tokens
    WHERE token = p_token;
    IF v_room_id IS NULL THEN
        RETURN NULL;
    END IF;

    IF NOT public.has_room_access(v_room_id) THEN
        UPDATE public.invite_tokens SET used_count = used_count + 1
        WHERE token = p_token AND expires_at > now() AND used_count < max_uses;
        IF NOT FOUND THEN
            RETURN NULL;
        END IF;
        INSERT INTO public.room_access (room_id, user_id)
        VALUES (v_room_id, auth.uid()) ON CONFLICT DO NOTHING;
    END IF;

    RETURN public.room_payload(v_room_id);
END $$;

REVOKE ALL ON FUNCTION
    public.room_balances(uuid), public.create_invite(uuid), public.join_invite(text)
    FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION
    public.room_balances(uuid), public.create_invite(uuid), public.join_invite(text)
    TO authenticated;

COMMIT;
