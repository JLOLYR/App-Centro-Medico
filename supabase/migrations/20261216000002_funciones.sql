-- =====================================================================
-- Funciones de negocio: cuenta, familia, agenda, reserva y anulación.
-- =====================================================================

-- Normaliza un RUT a «12345678-5» y valida el dígito verificador.
create or replace function public.normalizar_rut(p text)
returns text language plpgsql immutable as $$
declare
  limpio text := upper(regexp_replace(coalesce(p, ''), '[^0-9kK]', '', 'g'));
  cuerpo text; dv text; suma int := 0; factor int := 2; i int; esperado text;
begin
  if length(limpio) < 2 then raise exception 'RUT inválido'; end if;
  cuerpo := left(limpio, -1);
  dv := right(limpio, 1);
  for i in reverse length(cuerpo)..1 loop
    suma := suma + substr(cuerpo, i, 1)::int * factor;
    factor := case when factor = 7 then 2 else factor + 1 end;
  end loop;
  esperado := case 11 - suma % 11 when 11 then '0' when 10 then 'K' else (11 - suma % 11)::text end;
  if dv <> esperado then raise exception 'RUT inválido'; end if;
  return ltrim(cuerpo, '0') || '-' || dv;
end $$;

-- Primer ingreso: vincula la cuenta con su ficha de paciente.
-- La cuenta se crea con RUT y clave; internamente su correo es
-- p<RUT sin guion>@pacientes.centromedicoekos.cl (no se envían correos).
-- Si el RUT ya existe en el centro, solo se vincula cuando el celular
-- informado coincide con el registrado; si no, se valida en recepción.
create or replace function public.vincular_cuenta(
  p_rut text, p_nombre text, p_consiento boolean, p_telefono text default null)
returns public.pacientes language plpgsql security definer
set search_path = public as $$
declare
  v_rut text := public.normalizar_rut(p_rut);
  v_correo text := lower(coalesce(auth.jwt() ->> 'email', ''));
  v_tel text := coalesce(nullif(auth.jwt() ->> 'phone', ''), nullif(trim(p_telefono), ''));
  v_pac public.pacientes;
begin
  if auth.uid() is null then raise exception 'Debe iniciar sesión'; end if;
  if not coalesce(p_consiento, false) then
    raise exception 'Debe aceptar el tratamiento de sus datos de salud';
  end if;
  -- Una cuenta creada con un RUT no puede reclamar otro RUT.
  if v_correo like '%@pacientes.centromedicoekos.cl'
     and split_part(v_correo, '@', 1) <> 'p' || lower(replace(v_rut, '-', '')) then
    raise exception 'El RUT no corresponde a esta cuenta';
  end if;

  select * into v_pac from public.pacientes where user_id = auth.uid();
  if found then return v_pac; end if;

  select * into v_pac from public.pacientes where rut = v_rut for update;
  if found then
    if v_pac.user_id is not null
       or v_tel is null
       or right(regexp_replace(coalesce(v_pac.telefono, ''), '\D', '', 'g'), 8)
          <> right(regexp_replace(v_tel, '\D', '', 'g'), 8) then
      raise exception 'Este RUT ya está registrado en el centro y el celular no coincide. Acérquese a recepción para validar su identidad.';
    end if;
    update public.pacientes
       set user_id = auth.uid(), consentimiento_en = now()
     where id = v_pac.id returning * into v_pac;
  else
    insert into public.pacientes (user_id, rut, nombre, telefono, consentimiento_en)
    values (auth.uid(), v_rut, trim(p_nombre), v_tel, now())
    returning * into v_pac;
  end if;
  return v_pac;
end $$;

-- Agrega una carga familiar nueva. Un RUT ya registrado solo puede vincularse
-- en recepción, para evitar que un tercero acceda a datos ajenos.
create or replace function public.agregar_familiar(p_rut text, p_nombre text, p_parentesco text)
returns public.pacientes language plpgsql security definer
set search_path = public as $$
declare
  v_titular uuid := public.mi_paciente_id();
  v_rut text := public.normalizar_rut(p_rut);
  v_pac public.pacientes;
begin
  if v_titular is null then raise exception 'Debe completar su registro'; end if;
  if exists (select 1 from public.pacientes where rut = v_rut) then
    raise exception 'Este RUT ya está registrado. Solicite el vínculo en recepción.';
  end if;
  insert into public.pacientes (rut, nombre) values (v_rut, trim(p_nombre))
  returning * into v_pac;
  insert into public.vinculos_familiares (titular_id, familiar_id, parentesco)
  values (v_titular, v_pac.id, p_parentesco);
  return v_pac;
end $$;

-- Horas libres de un profesional en un día (zona horaria de Chile).
create or replace function public.horas_disponibles(p_profesional text, p_dia date)
returns setof timestamptz language sql stable security definer
set search_path = public as $$
  with h as (
    select * from public.horarios
     where profesional_id = p_profesional
       and dia_semana = extract(isodow from p_dia)
       and vigente_desde <= p_dia
       and (vigente_hasta is null or vigente_hasta >= p_dia)
  ),
  slots as (
    select t at time zone 'America/Santiago' as inicio,
           (t at time zone 'America/Santiago') + make_interval(mins => h.intervalo_min) as fin
      from h,
           generate_series(p_dia + h.hora_inicio,
                           p_dia + h.hora_fin - make_interval(mins => h.intervalo_min),
                           make_interval(mins => h.intervalo_min)) as t
  )
  select s.inicio from slots s
   where s.inicio > now()
     and exists (select 1 from public.profesionales p where p.id = p_profesional and p.activo)
     and not exists (
       select 1 from public.citas c
        where c.profesional_id = p_profesional and c.estado <> 'anulada'
          and tstzrange(c.inicio, c.fin) && tstzrange(s.inicio, s.fin))
     and not exists (
       select 1 from public.bloqueos b
        where b.profesional_id = p_profesional
          and tstzrange(b.desde, b.hasta) && tstzrange(s.inicio, s.fin))
   order by s.inicio
$$;

-- Horas libres de los próximos días, en una sola consulta (para el calendario).
create or replace function public.agenda_disponible(p_profesional text, p_desde date, p_dias integer default 21)
returns setof timestamptz language sql stable security definer
set search_path = public as $$
  select h from generate_series(p_desde, p_desde + least(p_dias, 60) - 1, interval '1 day') d,
       public.horas_disponibles(p_profesional, d::date) h
$$;

-- Reserva validada. La restricción de exclusión evita dobles reservas
-- aunque dos personas confirmen la misma hora al mismo tiempo.
create or replace function public.reservar_cita(
  p_paciente uuid, p_profesional text, p_prestacion text,
  p_inicio timestamptz, p_modalidad public.modalidad default 'presencial',
  p_orden_path text default null)
returns public.citas language plpgsql security definer
set search_path = public as $$
declare
  v_pre public.prestaciones;
  v_pro public.profesionales;
  v_cita public.citas;
  v_dia date := (p_inicio at time zone 'America/Santiago')::date;
begin
  if not (public.es_personal() or public.puede_ver_paciente(p_paciente)) then
    raise exception 'No autorizado para agendar a esta persona';
  end if;
  select * into v_pre from public.prestaciones where id = p_prestacion and activo;
  select * into v_pro from public.profesionales where id = p_profesional and activo;
  if v_pre.id is null or v_pro.id is null then raise exception 'Prestación o profesional no disponible'; end if;
  if not (v_pre.area = any (v_pro.areas)) then
    raise exception 'El profesional no realiza esta prestación';
  end if;
  if p_modalidad = 'videollamada' and not v_pre.permite_videollamada then
    raise exception 'Esta prestación no se realiza por videollamada';
  end if;
  if not exists (select 1 from public.horas_disponibles(p_profesional, v_dia) h where h = p_inicio) then
    raise exception 'La hora seleccionada ya no está disponible';
  end if;

  insert into public.citas (paciente_id, profesional_id, prestacion_id, inicio, fin,
                            modalidad, orden_path, creada_por)
  values (p_paciente, p_profesional, p_prestacion, p_inicio,
          p_inicio + make_interval(mins => v_pre.duracion_min),
          p_modalidad, p_orden_path, auth.uid())
  returning * into v_cita;

  insert into public.notificaciones (paciente_id, tipo, titulo, mensaje)
  values (p_paciente, 'cita', 'Cita agendada',
          format('%s el %s a las %s hrs.', v_pre.nombre,
                 to_char(p_inicio at time zone 'America/Santiago', 'DD-MM-YYYY'),
                 to_char(p_inicio at time zone 'America/Santiago', 'HH24:MI')));
  return v_cita;
exception when exclusion_violation then
  raise exception 'La hora seleccionada ya no está disponible';
end $$;

-- Anulación por el paciente (hasta 2 horas antes) o por el personal.
create or replace function public.anular_cita(p_cita uuid, p_motivo text default null)
returns public.citas language plpgsql security definer
set search_path = public as $$
declare v_cita public.citas;
begin
  select * into v_cita from public.citas where id = p_cita for update;
  if v_cita.id is null
     or not (public.es_personal() or public.puede_ver_paciente(v_cita.paciente_id)) then
    raise exception 'Cita no encontrada';
  end if;
  if v_cita.estado <> 'programada' then raise exception 'La cita no está vigente'; end if;
  if not public.es_personal() and v_cita.inicio < now() + interval '2 hours' then
    raise exception 'Solo puede anular hasta 2 horas antes. Comuníquese con el centro.';
  end if;
  update public.citas
     set estado = 'anulada', anulada_en = now(), motivo_anulacion = p_motivo
   where id = p_cita returning * into v_cita;
  return v_cita;
end $$;

-- Deja constancia de cada apertura de un documento clínico.
create or replace function public.registrar_acceso(p_tabla text, p_id text, p_accion text default 'ver')
returns void language sql security definer
set search_path = public as $$
  insert into public.registro_accesos (user_id, accion, tabla, registro_id)
  values (auth.uid(), p_accion, p_tabla, p_id)
$$;

-- Aviso automático cuando un informe o una receta queda disponible.
create or replace function public.avisar_documento()
returns trigger language plpgsql security definer
set search_path = public as $$
begin
  if new.estado = 'disponible'
     and (tg_op = 'INSERT' or old.estado is distinct from 'disponible') then
    new.publicado_en := coalesce(new.publicado_en, now());
    insert into public.notificaciones (paciente_id, tipo, titulo, mensaje)
    values (new.paciente_id,
            tg_table_name,
            case tg_table_name when 'informes' then 'Su informe está disponible'
                               else 'Tiene una nueva receta' end,
            case tg_table_name
              when 'informes' then format('El informe de «%s» ya puede verse en «Mis exámenes».', to_jsonb(new) ->> 'examen')
              else 'Su profesional le envió una receta. Revísela en «Mis recetas».' end);
  end if;
  return new;
end $$;

create trigger informes_aviso before insert or update of estado on public.informes
  for each row execute function public.avisar_documento();
create trigger recetas_aviso before insert or update of estado on public.recetas
  for each row execute function public.avisar_documento();

-- Las funciones solo se exponen a usuarios autenticados.
revoke execute on function public.vincular_cuenta, public.agregar_familiar,
  public.reservar_cita, public.anular_cita, public.registrar_acceso from public, anon;
grant execute on function public.horas_disponibles, public.agenda_disponible to anon, authenticated;
