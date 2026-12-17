-- =====================================================================
-- Recordatorios automáticos de cita (gratuito, con pg_cron de Supabase).
-- Cada hora crea un aviso «Recordatorio de cita» para las citas que
-- comienzan entre 23 y 24 horas más tarde. El aviso aparece en la
-- campana de la app (y, cuando se active, como notificación push).
-- =====================================================================
create extension if not exists pg_cron;

alter table public.citas add column if not exists recordatorio_en timestamptz;

create or replace function public.enviar_recordatorios()
returns integer language plpgsql security definer
set search_path = public as $$
declare n integer;
begin
  with pendientes as (
    update public.citas c
       set recordatorio_en = now()
     where c.estado = 'programada'
       and c.recordatorio_en is null
       and c.inicio between now() + interval '1 hour' and now() + interval '24 hours'
    returning c.*
  )
  insert into public.notificaciones (paciente_id, tipo, titulo, mensaje)
  select p.paciente_id, 'recordatorio', 'Recordatorio de cita',
         format('Le recordamos su cita: %s el %s a las %s hrs. Si no puede asistir, anúlela desde «Mis citas».',
                pr.nombre,
                to_char(p.inicio at time zone 'America/Santiago', 'DD-MM-YYYY'),
                to_char(p.inicio at time zone 'America/Santiago', 'HH24:MI'))
    from pendientes p join public.prestaciones pr on pr.id = p.prestacion_id;
  get diagnostics n = row_count;
  return n;
end $$;

revoke execute on function public.enviar_recordatorios from public, anon, authenticated;

select cron.schedule('recordatorios-citas', '0 * * * *', 'select public.enviar_recordatorios()');
