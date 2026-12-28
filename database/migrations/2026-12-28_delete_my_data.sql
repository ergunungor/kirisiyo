-- Uygulama içinden "Verilerimi sil" (App Store 5.1.1(v)). SQL Editor'da bir kez çalıştırın.
--
-- Yalnızca bu kullanıcının erişebildiği odalar tamamen silinir. Başkalarının da
-- kullandığı odalarda harcamalar durur (diğerlerinin hesabı bozulmasın diye),
-- kullanıcının adı, ad soyadı ve IBAN'ı kaldırılır. Anonim hesap da silinir.
BEGIN;

CREATE OR REPLACE FUNCTION public.delete_my_data()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $$
DECLARE
    v_uid uuid := auth.uid();
    v_own uuid[];
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT coalesce(array_agg(a.room_id), '{}') INTO v_own
    FROM public.room_access a
    WHERE a.user_id = v_uid
      AND NOT EXISTS (
          SELECT 1 FROM public.room_access o
          WHERE o.room_id = a.room_id AND o.user_id <> v_uid
      );

    -- Harcamalar önce: ödeyen üye silinmesini engelleyen kısıt var.
    DELETE FROM public.expenses WHERE room_id = ANY (v_own);
    DELETE FROM public.rooms WHERE id = ANY (v_own);

    UPDATE public.room_members
    SET name = 'Silinen üye', full_name = NULL, iban = NULL, auth_user_id = NULL
    WHERE auth_user_id = v_uid;

    DELETE FROM public.room_access WHERE user_id = v_uid;
    DELETE FROM auth.users WHERE id = v_uid;
END
$$;

REVOKE ALL ON FUNCTION public.delete_my_data() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_my_data() TO authenticated;

COMMIT;
