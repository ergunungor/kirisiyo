-- =============================================================================
-- Kırışıyo: oda bazlı erişim güvenliği
--
-- Kural: Bir odanın verisini yalnızca oda kodunu bilip odaya girmiş kullanıcı
-- görebilir ve değiştirebilir. Giriş yapmamış (anon) istemci hiçbir şey göremez.
--
-- ÖNEMLİ: Bu dosya uygulamanın yeni sürümüyle BİRLİKTE yayınlanmalı.
-- Eski istemciler bu kurallardan sonra oda açamaz ve odaya giremez.
--
-- Çalıştırma: Supabase Dashboard > SQL Editor. Tek işlemdir; hata olursa
-- hiçbir şey değişmez.
-- =============================================================================
BEGIN;

-- ── Kim hangi odaya girdi ────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.room_access (
    room_id     uuid NOT NULL REFERENCES public.rooms (id) ON DELETE CASCADE,
    user_id     uuid NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, room_id)
);

-- Daha önce "ben buyum" demiş kullanıcılar erişimini kaybetmesin.
INSERT INTO public.room_access (room_id, user_id)
SELECT DISTINCT room_id, auth_user_id
FROM public.room_members
WHERE auth_user_id IS NOT NULL
ON CONFLICT DO NOTHING;

-- ── Eski politikaların tamamını kaldır ───────────────────────────────────────
DO $$
DECLARE p record;
BEGIN
    FOR p IN
        SELECT policyname, tablename FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename IN ('rooms', 'room_members', 'expenses',
                            'expense_splits', 'settlements', 'room_access')
    LOOP
        EXECUTE format('DROP POLICY %I ON public.%I', p.policyname, p.tablename);
    END LOOP;
END $$;

ALTER TABLE public.rooms          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.room_members   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expense_splits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settlements    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.room_access    ENABLE ROW LEVEL SECURITY;

-- ── Yardımcı kontroller ──────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.has_room_access(p_room_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    SELECT EXISTS (
        SELECT 1 FROM public.room_access
        WHERE room_id = p_room_id AND user_id = auth.uid()
    );
$$;

CREATE OR REPLACE FUNCTION public.member_in_room(p_member_id uuid, p_room_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    SELECT EXISTS (
        SELECT 1 FROM public.room_members
        WHERE id = p_member_id AND room_id = p_room_id
    );
$$;

-- ── Politikalar ──────────────────────────────────────────────────────────────
CREATE POLICY access_own ON public.room_access
    FOR SELECT TO authenticated USING (user_id = auth.uid());

-- Odalar yalnızca create_room() ile açılır; doğrudan yazma yok.
CREATE POLICY rooms_read ON public.rooms
    FOR SELECT TO authenticated USING (public.has_room_access(id));

CREATE POLICY members_read ON public.room_members
    FOR SELECT TO authenticated USING (public.has_room_access(room_id));

CREATE POLICY members_add ON public.room_members
    FOR INSERT TO authenticated
    WITH CHECK (public.has_room_access(room_id)
                AND (auth_user_id IS NULL OR auth_user_id = auth.uid()));

-- Ad Soyad / IBAN: yalnızca kendi üye kaydın.
CREATE POLICY members_update_self ON public.room_members
    FOR UPDATE TO authenticated
    USING (public.has_room_access(room_id) AND auth_user_id = auth.uid())
    WITH CHECK (public.has_room_access(room_id) AND auth_user_id = auth.uid());

CREATE POLICY expenses_all ON public.expenses
    FOR ALL TO authenticated
    USING (public.has_room_access(room_id))
    WITH CHECK (public.has_room_access(room_id)
                AND public.member_in_room(paid_by_member_id, room_id));

CREATE POLICY splits_all ON public.expense_splits
    FOR ALL TO authenticated
    USING (EXISTS (
        SELECT 1 FROM public.expenses e
        WHERE e.id = expense_id AND public.has_room_access(e.room_id)))
    WITH CHECK (EXISTS (
        SELECT 1 FROM public.expenses e
        WHERE e.id = expense_id AND public.has_room_access(e.room_id)
          AND public.member_in_room(member_id, e.room_id)));

CREATE POLICY settlements_read ON public.settlements
    FOR SELECT TO authenticated USING (public.has_room_access(room_id));

CREATE POLICY settlements_add ON public.settlements
    FOR INSERT TO authenticated
    WITH CHECK (public.has_room_access(room_id)
                AND public.member_in_room(from_member_id, room_id)
                AND public.member_in_room(to_member_id, room_id));

-- ── Bakiye görünümleri çağıranın yetkisiyle çalışsın ─────────────────────────
ALTER VIEW public.v_member_paid  SET (security_invoker = true);
ALTER VIEW public.v_member_share SET (security_invoker = true);

-- ── Oda açma ve odaya girme (kod bilen için tek kapı) ────────────────────────
CREATE OR REPLACE FUNCTION public.room_payload(p_room_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
    SELECT to_jsonb(r) || jsonb_build_object(
        'room_members',
        COALESCE((SELECT jsonb_agg(to_jsonb(m))
                  FROM public.room_members m WHERE m.room_id = r.id), '[]'::jsonb))
    FROM public.rooms r WHERE r.id = p_room_id;
$$;

CREATE OR REPLACE FUNCTION public.join_room(p_code text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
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
END $$;

CREATE OR REPLACE FUNCTION public.create_room(
    p_code text, p_name text, p_member_names text[])
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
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
END $$;

-- "Ben buyum" seçimi. Odaya girmiş olmak şart. Telefon değiştiren kişi kendi
-- adını yeniden seçebilsin diye başka cihaza bağlı kayıt da devralınabilir.
DROP FUNCTION IF EXISTS public.claim_room_member(uuid);
CREATE FUNCTION public.claim_room_member(p_member_id uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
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
END $$;

-- ── Yetkiler ─────────────────────────────────────────────────────────────────
REVOKE ALL ON public.rooms, public.room_members, public.expenses,
              public.expense_splits, public.settlements, public.room_access,
              public.v_member_paid, public.v_member_share
    FROM anon;

REVOKE ALL ON FUNCTION
    public.room_payload(uuid), public.join_room(text),
    public.create_room(text, text, text[]), public.claim_room_member(uuid),
    public.has_room_access(uuid), public.member_in_room(uuid, uuid)
    FROM PUBLIC, anon;

-- room_payload yalnızca içeriden çağrılır.
REVOKE ALL ON FUNCTION public.room_payload(uuid) FROM authenticated;

GRANT EXECUTE ON FUNCTION
    public.join_room(text), public.create_room(text, text, text[]),
    public.claim_room_member(uuid), public.has_room_access(uuid),
    public.member_in_room(uuid, uuid)
    TO authenticated;

COMMIT;
