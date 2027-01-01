-- Odayı kuran kişi odayı tamamen silebilsin.
-- Supabase SQL Editor'da BİR KEZ çalıştırın.
BEGIN;

ALTER TABLE public.rooms
    ADD COLUMN created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL;

-- create_room() çağıranın kimliği yeni odalara kendiliğinden yazılır.
ALTER TABLE public.rooms ALTER COLUMN created_by SET DEFAULT auth.uid();

-- Eski odalar: oda ile erişim kaydı aynı işlemde oluştuğu için zamanları eşittir.
UPDATE public.rooms r
SET created_by = a.user_id
FROM public.room_access a
WHERE a.room_id = r.id AND a.created_at = r.created_at;

CREATE FUNCTION public.delete_room(p_room_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.rooms
        WHERE id = p_room_id AND created_by = auth.uid()
    ) THEN
        RAISE EXCEPTION 'not allowed' USING ERRCODE = '42501';
    END IF;

    -- Harcamalar üyeye RESTRICT ile bağlı; önce onlar silinir.
    DELETE FROM public.expenses WHERE room_id = p_room_id;
    DELETE FROM public.rooms WHERE id = p_room_id;
END $function$;

REVOKE ALL ON FUNCTION public.delete_room(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.delete_room(uuid) TO authenticated;

COMMIT;
