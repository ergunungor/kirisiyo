-- Oda para birimi: oda kurulurken seçilir, sonradan değiştirilemez.
-- Eski odalar TRY kalır. Supabase > SQL Editor'de bir kez çalıştırılır.
--
-- "Değiştirilemez": rooms tablosunda UPDATE politikası yok, istemci yazamaz.
-- Geçerli birimler tek yerde: rooms_currency_check. Dosya tekrar çalıştırılabilir.
-- p_currency varsayılanlı olduğu için eski uygulama sürümü çalışmaya devam eder.

BEGIN;

ALTER TABLE public.rooms
    ADD COLUMN IF NOT EXISTS currency text NOT NULL DEFAULT 'TRY';

ALTER TABLE public.rooms DROP CONSTRAINT IF EXISTS rooms_currency_check;
ALTER TABLE public.rooms
    ADD CONSTRAINT rooms_currency_check CHECK (currency IN ('TRY', 'EUR', 'USD', 'GBP', 'RSD', 'BAM', 'MKD', 'ALL', 'MDL', 'GEL', 'AZN', 'CHF', 'PLN', 'CZK', 'HUF', 'RON', 'SEK', 'NOK', 'DKK'));

DROP FUNCTION IF EXISTS public.create_room(text, text, text[]);

CREATE OR REPLACE FUNCTION public.create_room(
    p_code text, p_name text, p_member_names text[], p_currency text DEFAULT 'TRY')
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $$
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

    INSERT INTO public.rooms (room_code, room_name, currency)
    VALUES (p_code, trim(p_name), p_currency) RETURNING id INTO v_room_id;

    INSERT INTO public.room_members (room_id, name)
    SELECT v_room_id, trim(n) FROM unnest(p_member_names) AS n
    WHERE length(trim(n)) > 0;

    INSERT INTO public.room_access (room_id, user_id)
    VALUES (v_room_id, auth.uid());

    RETURN public.room_payload(v_room_id);
END $$;

REVOKE ALL ON FUNCTION public.create_room(text, text, text[], text) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.create_room(text, text, text[], text) TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;
