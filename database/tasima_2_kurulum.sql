-- YENİ (Frankfurt) projede, SQL Editor'da BİR KEZ çalıştırın.
-- Eski projenin 28 Aralık 2026 dökümünden üretildi. Tek işlemdir:
-- hata olursa hiçbir şey oluşmaz.
--
-- Eskisinden bilerek farklı olan tek şey yetkiler: giriş yapmamış (anon)
-- istemciye hiçbir şey verilmez; giriş yapmış istemciye TRUNCATE,
-- REFERENCES ve TRIGGER yetkileri verilmez.
BEGIN;
SET LOCAL check_function_bodies = off;


CREATE TABLE public.rooms (
    id uuid not null default gen_random_uuid(),
    room_code text not null,
    room_name text not null,
    created_at timestamp with time zone default now()
);

CREATE TABLE public.room_members (
    id uuid not null default gen_random_uuid(),
    room_id uuid not null,
    name text not null,
    created_at timestamp with time zone default now(),
    auth_user_id uuid,
    iban text,
    full_name text
);

CREATE TABLE public.room_access (
    room_id uuid not null,
    user_id uuid not null,
    created_at timestamp with time zone not null default now()
);

CREATE TABLE public.expenses (
    id uuid not null default gen_random_uuid(),
    room_id uuid not null,
    title text not null,
    amount numeric(10,2) not null,
    paid_by_member_id uuid not null,
    expense_date date not null,
    emoji text,
    image_url text,
    created_at timestamp with time zone default now(),
    is_from_receipt boolean not null default false,
    split_type text default 'equal'::text
);

CREATE TABLE public.expense_splits (
    id uuid not null default gen_random_uuid(),
    expense_id uuid not null,
    member_id uuid not null,
    amount numeric(10,2),
    created_at timestamp with time zone default now(),
    is_paid boolean not null default false
);

CREATE TABLE public.invite_tokens (
    id uuid not null default gen_random_uuid(),
    room_id uuid not null,
    token text not null,
    expires_at timestamp with time zone not null,
    used_count integer not null default 0,
    max_uses integer not null default 50,
    created_at timestamp with time zone default now()
);

CREATE TABLE public.settlements (
    id uuid not null default gen_random_uuid(),
    room_id uuid not null,
    from_member_id uuid not null,
    to_member_id uuid not null,
    amount numeric(10,2) not null,
    created_at timestamp with time zone not null default now()
);

CREATE TABLE public.settlement_payments (
    id uuid not null default gen_random_uuid(),
    room_id uuid not null,
    from_member_id uuid not null,
    to_member_id uuid not null,
    amount numeric(10,2) not null,
    paid_at timestamp with time zone not null default now()
);

ALTER TABLE public.expense_splits ADD CONSTRAINT expense_splits_custom_amount_check CHECK (((amount IS NULL) OR (amount >= (0)::numeric)));

ALTER TABLE public.expense_splits ADD CONSTRAINT expense_splits_pkey PRIMARY KEY (id);

ALTER TABLE public.expense_splits ADD CONSTRAINT uq_expense_member UNIQUE (expense_id, member_id);

ALTER TABLE public.expenses ADD CONSTRAINT expenses_amount_check CHECK ((amount > (0)::numeric));

ALTER TABLE public.expenses ADD CONSTRAINT expenses_image_url_format CHECK (((image_url IS NULL) OR (image_url ~* '\.(jpg|jpeg|png)$'::text)));

ALTER TABLE public.expenses ADD CONSTRAINT expenses_pkey PRIMARY KEY (id);

ALTER TABLE public.invite_tokens ADD CONSTRAINT chk_expires_after_created CHECK ((expires_at > created_at));

ALTER TABLE public.invite_tokens ADD CONSTRAINT chk_used_within_max CHECK ((used_count <= max_uses));

ALTER TABLE public.invite_tokens ADD CONSTRAINT invite_tokens_max_uses_check CHECK ((max_uses > 0));

ALTER TABLE public.invite_tokens ADD CONSTRAINT invite_tokens_pkey PRIMARY KEY (id);

ALTER TABLE public.invite_tokens ADD CONSTRAINT invite_tokens_token_key UNIQUE (token);

ALTER TABLE public.invite_tokens ADD CONSTRAINT invite_tokens_used_count_check CHECK ((used_count >= 0));

ALTER TABLE public.room_access ADD CONSTRAINT room_access_pkey PRIMARY KEY (user_id, room_id);

ALTER TABLE public.room_members ADD CONSTRAINT room_members_iban_format CHECK (((iban IS NULL) OR (iban ~ '^TR[0-9]{24}$'::text)));

ALTER TABLE public.room_members ADD CONSTRAINT room_members_name_not_blank CHECK ((btrim(name) <> ''::text));

ALTER TABLE public.room_members ADD CONSTRAINT room_members_pkey PRIMARY KEY (id);

ALTER TABLE public.room_members ADD CONSTRAINT uq_room_auth_user UNIQUE (room_id, auth_user_id);

ALTER TABLE public.rooms ADD CONSTRAINT room_code_format CHECK ((room_code ~ '^[A-HJ-NP-Z2-9]{8}$'::text));

ALTER TABLE public.rooms ADD CONSTRAINT rooms_pkey PRIMARY KEY (id);

ALTER TABLE public.rooms ADD CONSTRAINT rooms_room_code_key UNIQUE (room_code);

ALTER TABLE public.settlement_payments ADD CONSTRAINT settlement_payments_amount_check CHECK ((amount > (0)::numeric));

ALTER TABLE public.settlement_payments ADD CONSTRAINT settlement_payments_different_members CHECK ((from_member_id <> to_member_id));

ALTER TABLE public.settlement_payments ADD CONSTRAINT settlement_payments_pkey PRIMARY KEY (id);

ALTER TABLE public.settlements ADD CONSTRAINT settlements_amount_check CHECK ((amount > (0)::numeric));

ALTER TABLE public.settlements ADD CONSTRAINT settlements_pkey PRIMARY KEY (id);

ALTER TABLE public.expense_splits ADD CONSTRAINT expense_splits_expense_id_fkey FOREIGN KEY (expense_id) REFERENCES public.expenses(id) ON DELETE CASCADE;

ALTER TABLE public.expense_splits ADD CONSTRAINT expense_splits_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.room_members(id) ON DELETE CASCADE;

ALTER TABLE public.expenses ADD CONSTRAINT expenses_paid_by_member_id_fkey FOREIGN KEY (paid_by_member_id) REFERENCES public.room_members(id) ON DELETE RESTRICT;

ALTER TABLE public.expenses ADD CONSTRAINT expenses_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.rooms(id) ON DELETE CASCADE;

ALTER TABLE public.invite_tokens ADD CONSTRAINT invite_tokens_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.rooms(id) ON DELETE CASCADE;

ALTER TABLE public.room_access ADD CONSTRAINT room_access_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.rooms(id) ON DELETE CASCADE;

ALTER TABLE public.room_members ADD CONSTRAINT room_members_auth_user_id_fkey FOREIGN KEY (auth_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE public.room_members ADD CONSTRAINT room_members_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.rooms(id) ON DELETE CASCADE;

ALTER TABLE public.settlement_payments ADD CONSTRAINT settlement_payments_from_member_fkey FOREIGN KEY (from_member_id) REFERENCES public.room_members(id) ON DELETE CASCADE;

ALTER TABLE public.settlement_payments ADD CONSTRAINT settlement_payments_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.rooms(id) ON DELETE CASCADE;

ALTER TABLE public.settlement_payments ADD CONSTRAINT settlement_payments_to_member_fkey FOREIGN KEY (to_member_id) REFERENCES public.room_members(id) ON DELETE CASCADE;

ALTER TABLE public.settlements ADD CONSTRAINT settlements_from_member_id_fkey FOREIGN KEY (from_member_id) REFERENCES public.room_members(id) ON DELETE CASCADE;

ALTER TABLE public.settlements ADD CONSTRAINT settlements_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.rooms(id) ON DELETE CASCADE;

ALTER TABLE public.settlements ADD CONSTRAINT settlements_to_member_id_fkey FOREIGN KEY (to_member_id) REFERENCES public.room_members(id) ON DELETE CASCADE;

CREATE INDEX idx_expenses_date ON public.expenses USING btree (expense_date DESC);

CREATE INDEX idx_expenses_paid_by ON public.expenses USING btree (paid_by_member_id);

CREATE INDEX idx_expenses_room_id ON public.expenses USING btree (room_id);

CREATE INDEX idx_invite_tokens_room_id ON public.invite_tokens USING btree (room_id);

CREATE INDEX idx_invite_tokens_token ON public.invite_tokens USING btree (token);

CREATE INDEX idx_room_members_auth_user ON public.room_members USING btree (auth_user_id);

CREATE INDEX idx_room_members_room_id ON public.room_members USING btree (room_id);

CREATE INDEX idx_rooms_room_code ON public.rooms USING btree (room_code);

CREATE INDEX idx_settlement_payments_from_member ON public.settlement_payments USING btree (from_member_id);

CREATE INDEX idx_settlement_payments_room_id ON public.settlement_payments USING btree (room_id);

CREATE INDEX idx_settlement_payments_to_member ON public.settlement_payments USING btree (to_member_id);

CREATE INDEX idx_settlements_room_id ON public.settlements USING btree (room_id);

CREATE INDEX idx_splits_expense_id ON public.expense_splits USING btree (expense_id);

CREATE INDEX idx_splits_member_id ON public.expense_splits USING btree (member_id);

CREATE OR REPLACE FUNCTION public.claim_room_member(p_member_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_room_id uuid;
BEGIN
    SELECT room_id INTO v_room_id FROM public.room_members
    WHERE id = p_member_id;
    IF v_room_id IS NULL OR NOT public.has_room_access(v_room_id) THEN
        RAISE EXCEPTION 'not allowed' USING ERRCODE = '42501';
    END IF;

    UPDATE public.room_members SET auth_user_id = NULL
    WHERE room_id = v_room_id AND auth_user_id = auth.uid() AND id <> p_member_id;

    UPDATE public.room_members SET auth_user_id = auth.uid()
    WHERE id = p_member_id;
END $function$;

CREATE OR REPLACE FUNCTION public.create_invite(p_room_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_token text := replace(gen_random_uuid()::text, '-', '');
BEGIN
    IF NOT public.has_room_access(p_room_id) THEN
        RAISE EXCEPTION 'not allowed' USING ERRCODE = '42501';
    END IF;

    INSERT INTO public.invite_tokens (room_id, token, expires_at, used_count, max_uses)
    VALUES (p_room_id, v_token, now() + interval '7 days', 0, 30);

    RETURN v_token;
END $function$;

CREATE OR REPLACE FUNCTION public.create_room(p_code text, p_name text, p_member_names text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_room_id uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'not authenticated' USING ERRCODE = '28000';
    END IF;
    IF p_code !~ '^[A-Z2-9]{8}$'
       OR length(trim(p_name)) NOT BETWEEN 1 AND 50
       OR cardinality(p_member_names) NOT BETWEEN 1 AND 20 THEN
        RAISE EXCEPTION 'invalid input' USING ERRCODE = '22023';
    END IF;
    IF EXISTS (SELECT 1 FROM public.rooms WHERE room_code = p_code) THEN
        RAISE EXCEPTION 'code taken' USING ERRCODE = '23505';
    END IF;

    INSERT INTO public.rooms (room_code, room_name)
    VALUES (p_code, trim(p_name)) RETURNING id INTO v_room_id;

    INSERT INTO public.room_members (room_id, name)
    SELECT v_room_id, trim(n) FROM unnest(p_member_names) AS n
    WHERE length(trim(n)) > 0;

    INSERT INTO public.room_access (room_id, user_id)
    VALUES (v_room_id, auth.uid());

    RETURN public.room_payload(v_room_id);
END $function$;

CREATE OR REPLACE FUNCTION public.generate_unique_room_code()
 RETURNS text
 LANGUAGE plpgsql
AS $function$
declare
    v_chars    text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    v_candidate text;
    i          int;
begin
    loop
        v_candidate := '';
        for i in 1..8 loop
            v_candidate := v_candidate || substr(v_chars, (floor(random() * length(v_chars)) + 1)::int, 1);
        end loop;
        exit when not exists (select 1 from rooms where room_code = v_candidate);
    end loop;
    return v_candidate;
end;
$function$;

CREATE OR REPLACE FUNCTION public.has_room_access(p_room_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT EXISTS (
        SELECT 1 FROM public.room_access
        WHERE room_id = p_room_id AND user_id = auth.uid()
    );
$function$;

CREATE OR REPLACE FUNCTION public.is_room_member(p_room_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    select exists (
        select 1
        from room_members rm
        where rm.room_id = p_room_id
          and rm.auth_user_id = auth.uid()
    );
$function$;

CREATE OR REPLACE FUNCTION public.join_invite(p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.join_room(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_room_id uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT id INTO v_room_id FROM public.rooms
    WHERE room_code = upper(trim(p_code));
    IF v_room_id IS NULL THEN
        RETURN NULL;
    END IF;

    INSERT INTO public.room_access (room_id, user_id)
    VALUES (v_room_id, auth.uid()) ON CONFLICT DO NOTHING;

    RETURN public.room_payload(v_room_id);
END $function$;

CREATE OR REPLACE FUNCTION public.member_in_room(p_member_id uuid, p_room_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT EXISTS (
        SELECT 1 FROM public.room_members
        WHERE id = p_member_id AND room_id = p_room_id
    );
$function$;

CREATE OR REPLACE FUNCTION public.redeem_invite_token(p_token text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    v_room_id uuid;
begin
    update invite_tokens
       set used_count = used_count + 1
     where token = p_token
       and expires_at > now()
       and used_count < max_uses
    returning room_id into v_room_id;

    if v_room_id is null then
        raise exception 'Bu davet linkinin süresi doldu, oda sahibinden yeni link isteyin';
    end if;

    return v_room_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.room_balances(p_room_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.room_payload(p_room_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT to_jsonb(r) || jsonb_build_object(
        'room_members',
        COALESCE((SELECT jsonb_agg(to_jsonb(m))
                  FROM public.room_members m WHERE m.room_id = r.id), '[]'::jsonb))
    FROM public.rooms r WHERE r.id = p_room_id;
$function$;

CREATE VIEW public.v_member_paid WITH (security_invoker = true) AS
 SELECT room_id,
    member_id,
    sum(amount) AS total_paid
   FROM ( SELECT e.room_id,
            e.paid_by_member_id AS member_id,
            e.amount
           FROM expenses e
        UNION ALL
         SELECT sp.room_id,
            sp.from_member_id AS member_id,
            sp.amount
           FROM settlement_payments sp) payments
  GROUP BY room_id, member_id;

CREATE VIEW public.v_member_share WITH (security_invoker = true) AS
 SELECT room_id,
    member_id,
    sum(amount) AS total_share
   FROM ( SELECT e.room_id,
            es.member_id,
            COALESCE(es.amount, e.amount / NULLIF(( SELECT count(*) AS count
                   FROM expense_splits es2
                  WHERE es2.expense_id = e.id), 0)::numeric) AS amount
           FROM expenses e
             JOIN expense_splits es ON es.expense_id = e.id
        UNION ALL
         SELECT sp.room_id,
            sp.to_member_id AS member_id,
            sp.amount
           FROM settlement_payments sp) shares
  GROUP BY room_id, member_id;

ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.room_members ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.room_access ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.expense_splits ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.invite_tokens ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.settlements ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.settlement_payments ENABLE ROW LEVEL SECURITY;

INSERT INTO storage.buckets (id, name, public) VALUES ('receipts', 'receipts', false)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY splits_all ON public.expense_splits
    AS PERMISSIVE FOR ALL TO authenticated
    USING ((EXISTS ( SELECT 1
   FROM expenses e
  WHERE ((e.id = expense_splits.expense_id) AND has_room_access(e.room_id)))))
    WITH CHECK ((EXISTS ( SELECT 1
   FROM expenses e
  WHERE ((e.id = expense_splits.expense_id) AND has_room_access(e.room_id) AND member_in_room(expense_splits.member_id, e.room_id)))));

CREATE POLICY expenses_all ON public.expenses
    AS PERMISSIVE FOR ALL TO authenticated
    USING (has_room_access(room_id))
    WITH CHECK ((has_room_access(room_id) AND member_in_room(paid_by_member_id, room_id)));

CREATE POLICY invite_tokens_select_same_room ON public.invite_tokens
    AS PERMISSIVE FOR SELECT TO public
    USING (is_room_member(room_id));

CREATE POLICY access_own ON public.room_access
    AS PERMISSIVE FOR SELECT TO authenticated
    USING ((user_id = auth.uid()));

CREATE POLICY members_add ON public.room_members
    AS PERMISSIVE FOR INSERT TO authenticated
    WITH CHECK ((has_room_access(room_id) AND ((auth_user_id IS NULL) OR (auth_user_id = auth.uid()))));

CREATE POLICY members_read ON public.room_members
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (has_room_access(room_id));

CREATE POLICY members_update_self ON public.room_members
    AS PERMISSIVE FOR UPDATE TO authenticated
    USING ((has_room_access(room_id) AND (auth_user_id = auth.uid())))
    WITH CHECK ((has_room_access(room_id) AND (auth_user_id = auth.uid())));

CREATE POLICY rooms_read ON public.rooms
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (has_room_access(id));

CREATE POLICY settlement_payments_read ON public.settlement_payments
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (has_room_access(room_id));

CREATE POLICY settlements_add ON public.settlements
    AS PERMISSIVE FOR INSERT TO authenticated
    WITH CHECK ((has_room_access(room_id) AND member_in_room(from_member_id, room_id) AND member_in_room(to_member_id, room_id)));

CREATE POLICY settlements_read ON public.settlements
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (has_room_access(room_id));

CREATE POLICY receipts_owner_delete ON storage.objects
    AS PERMISSIVE FOR DELETE TO public
    USING (((bucket_id = 'receipts'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));

CREATE POLICY receipts_owner_insert ON storage.objects
    AS PERMISSIVE FOR INSERT TO public
    WITH CHECK (((bucket_id = 'receipts'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));

CREATE POLICY receipts_owner_select ON storage.objects
    AS PERMISSIVE FOR SELECT TO public
    USING (((bucket_id = 'receipts'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));

GRANT USAGE ON SCHEMA public TO authenticated, service_role;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;

GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.expense_splits TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.expenses TO authenticated;

GRANT SELECT ON public.invite_tokens TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.room_access TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.room_members TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.rooms TO authenticated;

GRANT SELECT ON public.settlement_payments TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.settlements TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.v_member_paid TO authenticated;

GRANT DELETE, INSERT, SELECT, UPDATE ON public.v_member_share TO authenticated;

REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.claim_room_member(uuid) TO authenticated;

GRANT EXECUTE ON FUNCTION public.create_invite(uuid) TO authenticated;

GRANT EXECUTE ON FUNCTION public.create_room(text,text,text[]) TO authenticated;

GRANT EXECUTE ON FUNCTION public.generate_unique_room_code() TO authenticated;

GRANT EXECUTE ON FUNCTION public.has_room_access(uuid) TO authenticated;

GRANT EXECUTE ON FUNCTION public.is_room_member(uuid) TO authenticated;

GRANT EXECUTE ON FUNCTION public.join_invite(text) TO authenticated;

GRANT EXECUTE ON FUNCTION public.join_room(text) TO authenticated;

GRANT EXECUTE ON FUNCTION public.member_in_room(uuid,uuid) TO authenticated;

GRANT EXECUTE ON FUNCTION public.room_balances(uuid) TO authenticated;

ALTER PUBLICATION supabase_realtime ADD TABLE public.expense_splits;

ALTER PUBLICATION supabase_realtime ADD TABLE public.expenses;

ALTER PUBLICATION supabase_realtime ADD TABLE public.settlements;

COMMIT;
