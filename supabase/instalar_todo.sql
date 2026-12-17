-- =====================================================================
-- Centro Médico Ekos · Instalación completa (pegar entera en SQL Editor
-- de Supabase y presionar «Run»). Ejecutar UNA sola vez.
-- Generado desde supabase/migrations y supabase/seed.sql.
-- =====================================================================

-- >>> supabase/migrations/20261216000001_esquema.sql
-- =====================================================================
-- Centro Médico Ekos: esquema principal (citas, exámenes, recetas)
-- Supabase / PostgreSQL 15+. Todas las tablas con seguridad por fila (RLS).
-- =====================================================================

create extension if not exists btree_gist with schema extensions;

-- ---------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------
create type public.area as enum (
  'ecografia', 'medicinaGeneral', 'matrona', 'kinesiologia',
  'fonoaudiologia', 'psicologia', 'podologia', 'masoterapia'
);
create type public.modalidad as enum ('presencial', 'videollamada');
create type public.estado_cita as enum ('programada', 'atendida', 'anulada');
create type public.estado_documento as enum ('en_proceso', 'disponible');
create type public.rol_personal as enum ('admin', 'secretaria', 'profesional');

-- ---------------------------------------------------------------------
-- Catálogo (lectura pública)
-- ---------------------------------------------------------------------
create table public.profesionales (
  id            text primary key,
  nombre        text not null,
  especialidad  text not null,
  areas         public.area[] not null,
  foto_url      text,
  activo        boolean not null default true
);

create table public.prestaciones (
  id                    text primary key,
  nombre                text not null,
  area                  public.area not null,
  categoria             text,
  precio_particular     integer check (precio_particular >= 0),
  preparacion           text,
  requiere_orden        boolean not null default false,
  permite_videollamada  boolean not null default false,
  duracion_min          integer not null default 30 check (duracion_min between 10 and 240),
  activo                boolean not null default true
);

-- Horario semanal de cada profesional (hora local de Chile).
create table public.horarios (
  id              bigint generated always as identity primary key,
  profesional_id  text not null references public.profesionales on delete cascade,
  dia_semana      smallint not null check (dia_semana between 1 and 7), -- 1 = lunes
  hora_inicio     time not null,
  hora_fin        time not null,
  intervalo_min   integer not null default 30 check (intervalo_min between 10 and 240),
  vigente_desde   date not null default current_date,
  vigente_hasta   date,
  check (hora_fin > hora_inicio)
);

-- Vacaciones, permisos o bloques cerrados.
create table public.bloqueos (
  id              bigint generated always as identity primary key,
  profesional_id  text not null references public.profesionales on delete cascade,
  desde           timestamptz not null,
  hasta           timestamptz not null,
  motivo          text,
  check (hasta > desde)
);

-- ---------------------------------------------------------------------
-- Personas
-- ---------------------------------------------------------------------
-- Un paciente puede tener cuenta propia (user_id) o ser carga de otro.
create table public.pacientes (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid unique references auth.users on delete set null,
  rut               text not null unique,
  nombre            text not null,
  telefono          text,
  correo            text,
  prevision         text,
  fecha_nacimiento  date,
  consentimiento_en timestamptz,   -- aceptación del tratamiento de datos (Ley 21.719)
  creado_en         timestamptz not null default now()
);

create table public.vinculos_familiares (
  titular_id   uuid not null references public.pacientes on delete cascade,
  familiar_id  uuid not null references public.pacientes on delete cascade,
  parentesco   text not null,
  creado_en    timestamptz not null default now(),
  primary key (titular_id, familiar_id),
  check (titular_id <> familiar_id)
);

-- Secretaría, administración y profesionales que usan el panel.
create table public.personal (
  user_id         uuid primary key references auth.users on delete cascade,
  nombre          text not null,
  rol             public.rol_personal not null,
  profesional_id  text references public.profesionales,
  check (rol <> 'profesional' or profesional_id is not null)
);

-- ---------------------------------------------------------------------
-- Atención
-- ---------------------------------------------------------------------
create table public.citas (
  id                uuid primary key default gen_random_uuid(),
  paciente_id       uuid not null references public.pacientes on delete cascade,
  profesional_id    text not null references public.profesionales,
  prestacion_id     text not null references public.prestaciones,
  inicio            timestamptz not null,
  fin               timestamptz not null,
  modalidad         public.modalidad not null default 'presencial',
  estado            public.estado_cita not null default 'programada',
  sala              text,
  orden_path        text,              -- orden médica subida por el paciente
  creada_por        uuid,
  creada_en         timestamptz not null default now(),
  anulada_en        timestamptz,
  motivo_anulacion  text,
  check (fin > inicio),
  -- Impide dos citas vigentes que se superpongan para un mismo profesional.
  constraint citas_sin_superposicion exclude using gist (
    profesional_id with =, tstzrange(inicio, fin) with &&
  ) where (estado <> 'anulada')
);
create index on public.citas (paciente_id, inicio desc);

create table public.informes (
  id              uuid primary key default gen_random_uuid(),
  paciente_id     uuid not null references public.pacientes on delete cascade,
  cita_id         uuid references public.citas on delete set null,
  profesional_id  text references public.profesionales,
  examen          text not null,
  fecha           date not null default current_date,
  estado          public.estado_documento not null default 'en_proceso',
  hallazgos       text,
  impresion       text,
  archivo_path    text,     -- PDF en el bucket privado «documentos»
  publicado_en    timestamptz,
  subido_por      uuid,
  creado_en       timestamptz not null default now()
);
create index on public.informes (paciente_id, fecha desc);

create table public.recetas (
  id              uuid primary key default gen_random_uuid(),
  paciente_id     uuid not null references public.pacientes on delete cascade,
  cita_id         uuid references public.citas on delete set null,
  profesional_id  text not null references public.profesionales,
  fecha           date not null default current_date,
  estado          public.estado_documento not null default 'disponible',
  indicaciones    text,
  folio_minsal    text,     -- folio del Sistema Nacional de Receta Electrónica, si aplica
  archivo_path    text,     -- PDF firmado electrónicamente
  vigente_hasta   date,
  publicado_en    timestamptz,
  subido_por      uuid,
  creado_en       timestamptz not null default now()
);
create index on public.recetas (paciente_id, fecha desc);

create table public.notificaciones (
  id           uuid primary key default gen_random_uuid(),
  paciente_id  uuid not null references public.pacientes on delete cascade,
  tipo         text not null default 'general',
  titulo       text not null,
  mensaje      text not null,
  leida        boolean not null default false,
  creada_en    timestamptz not null default now()
);
create index on public.notificaciones (paciente_id, creada_en desc);

-- Registro de accesos a datos clínicos (trazabilidad, Ley 21.719 y Ley 20.584).
create table public.registro_accesos (
  id           bigint generated always as identity primary key,
  user_id      uuid,
  accion       text not null,
  tabla        text not null,
  registro_id  text,
  en           timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Funciones de apoyo para las políticas
-- ---------------------------------------------------------------------
create or replace function public.rol_actual()
returns public.rol_personal language sql stable security definer
set search_path = public as $$
  select rol from public.personal where user_id = auth.uid()
$$;

create or replace function public.es_personal()
returns boolean language sql stable security definer
set search_path = public as $$
  select exists (select 1 from public.personal where user_id = auth.uid())
$$;

create or replace function public.es_admin_o_secretaria()
returns boolean language sql stable security definer
set search_path = public as $$
  select coalesce(public.rol_actual() in ('admin', 'secretaria'), false)
$$;

create or replace function public.mi_paciente_id()
returns uuid language sql stable security definer
set search_path = public as $$
  select id from public.pacientes where user_id = auth.uid()
$$;

-- El titular y sus cargas familiares.
create or replace function public.pacientes_accesibles()
returns setof uuid language sql stable security definer
set search_path = public as $$
  select id from public.pacientes where user_id = auth.uid()
  union
  select v.familiar_id
    from public.vinculos_familiares v
    join public.pacientes p on p.id = v.titular_id
   where p.user_id = auth.uid()
$$;

create or replace function public.puede_ver_paciente(p uuid)
returns boolean language sql stable security definer
set search_path = public as $$
  select p in (select public.pacientes_accesibles())
$$;

-- ---------------------------------------------------------------------
-- Seguridad por fila
-- ---------------------------------------------------------------------
alter table public.profesionales       enable row level security;
alter table public.prestaciones        enable row level security;
alter table public.horarios            enable row level security;
alter table public.bloqueos            enable row level security;
alter table public.pacientes           enable row level security;
alter table public.vinculos_familiares enable row level security;
alter table public.personal            enable row level security;
alter table public.citas               enable row level security;
alter table public.informes            enable row level security;
alter table public.recetas             enable row level security;
alter table public.notificaciones      enable row level security;
alter table public.registro_accesos    enable row level security;

-- Catálogo: lectura pública, escritura de administración o secretaría.
create policy catalogo_lectura on public.profesionales for select using (true);
create policy catalogo_lectura on public.prestaciones  for select using (true);
create policy catalogo_lectura on public.horarios      for select using (true);
create policy catalogo_gestion on public.profesionales for all
  using (public.es_admin_o_secretaria()) with check (public.es_admin_o_secretaria());
create policy catalogo_gestion on public.prestaciones for all
  using (public.es_admin_o_secretaria()) with check (public.es_admin_o_secretaria());
create policy catalogo_gestion on public.horarios for all
  using (public.es_admin_o_secretaria()) with check (public.es_admin_o_secretaria());
create policy bloqueos_gestion on public.bloqueos for all
  using (public.es_personal()) with check (public.es_admin_o_secretaria()
    or profesional_id = (select profesional_id from public.personal where user_id = auth.uid()));

-- Pacientes
create policy pacientes_lectura on public.pacientes for select
  using (public.es_personal() or public.puede_ver_paciente(id));
create policy pacientes_edicion_propia on public.pacientes for update
  using (user_id = auth.uid() or public.es_admin_o_secretaria())
  with check (user_id = auth.uid() or public.es_admin_o_secretaria());
create policy pacientes_alta_personal on public.pacientes for insert
  with check (public.es_admin_o_secretaria());

create policy vinculos_lectura on public.vinculos_familiares for select
  using (public.es_personal() or titular_id = public.mi_paciente_id());
create policy vinculos_eliminar on public.vinculos_familiares for delete
  using (public.es_admin_o_secretaria() or titular_id = public.mi_paciente_id());
create policy vinculos_gestion on public.vinculos_familiares for insert
  with check (public.es_admin_o_secretaria());

create policy personal_lectura on public.personal for select
  using (user_id = auth.uid() or public.rol_actual() = 'admin');
create policy personal_gestion on public.personal for all
  using (public.rol_actual() = 'admin') with check (public.rol_actual() = 'admin');

-- Citas: el paciente ve las suyas y las de su familia; reserva y anula
-- solo mediante las funciones reservar_cita y anular_cita.
create policy citas_lectura on public.citas for select
  using (public.es_personal() or public.puede_ver_paciente(paciente_id));
create policy citas_gestion on public.citas for all
  using (public.es_personal()) with check (public.es_personal());

-- Informes y recetas: el paciente ve solo los publicados.
create policy informes_lectura on public.informes for select
  using (public.es_personal()
         or (estado = 'disponible' and public.puede_ver_paciente(paciente_id)));
create policy informes_gestion on public.informes for all
  using (public.es_personal()) with check (public.es_personal());

create policy recetas_lectura on public.recetas for select
  using (public.es_personal()
         or (estado = 'disponible' and public.puede_ver_paciente(paciente_id)));
create policy recetas_gestion on public.recetas for all
  using (public.es_personal()) with check (public.es_personal());

create policy notificaciones_lectura on public.notificaciones for select
  using (public.puede_ver_paciente(paciente_id));
create policy notificaciones_marcar on public.notificaciones for update
  using (public.puede_ver_paciente(paciente_id))
  with check (public.puede_ver_paciente(paciente_id));
create policy notificaciones_personal on public.notificaciones for insert
  with check (public.es_personal());

create policy accesos_admin on public.registro_accesos for select
  using (public.rol_actual() = 'admin');

-- Los pacientes solo pueden cambiar el campo «leida» de sus notificaciones
-- y sus datos de contacto.
revoke update on public.notificaciones from authenticated;
grant update (leida) on public.notificaciones to authenticated;
revoke update on public.pacientes from authenticated;
grant update (correo, telefono, prevision, fecha_nacimiento) on public.pacientes to authenticated;

-- >>> supabase/migrations/20261216000002_funciones.sql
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

-- >>> supabase/migrations/20261216000003_almacenamiento.sql
-- =====================================================================
-- Bucket privado «documentos». Estructura de rutas:
--   {paciente_id}/informes/{archivo}.pdf
--   {paciente_id}/recetas/{archivo}.pdf
--   {paciente_id}/ordenes/{archivo}   (órdenes médicas subidas al agendar)
-- La app descarga con enlaces firmados de corta duración.
-- =====================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('documentos', 'documentos', false, 10485760,
        array['application/pdf', 'image/jpeg', 'image/png'])
on conflict (id) do nothing;

-- El paciente solo descarga documentos ya publicados o sus propias órdenes.
create policy documentos_lectura on storage.objects for select to authenticated
using (
  bucket_id = 'documentos' and (
    public.es_personal()
    or exists (select 1 from public.informes i
                where i.archivo_path = name and i.estado = 'disponible'
                  and public.puede_ver_paciente(i.paciente_id))
    or exists (select 1 from public.recetas r
                where r.archivo_path = name and r.estado = 'disponible'
                  and public.puede_ver_paciente(r.paciente_id))
    or ((storage.foldername(name))[2] = 'ordenes'
        and public.puede_ver_paciente(((storage.foldername(name))[1])::uuid))
  )
);

-- El paciente solo sube órdenes médicas a su carpeta o a la de su familia.
create policy documentos_subida on storage.objects for insert to authenticated
with check (
  bucket_id = 'documentos' and (
    public.es_personal()
    or ((storage.foldername(name))[2] = 'ordenes'
        and public.puede_ver_paciente(((storage.foldername(name))[1])::uuid))
  )
);

create policy documentos_gestion on storage.objects for update to authenticated
using (bucket_id = 'documentos' and public.es_personal());
create policy documentos_borrado on storage.objects for delete to authenticated
using (bucket_id = 'documentos' and public.es_personal());

-- >>> supabase/migrations/20261217000004_recordatorios.sql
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

-- >>> supabase/seed.sql
-- Generado por tool/generar_seed.dart. No editar a mano.
-- Catálogo del Centro Médico Ekos y horario base L-V 10:00-18:00.
insert into public.profesionales (id, nombre, especialidad, areas) values
  ('p1', 'Helmuth Riedel Stolzenbach', 'Médico radiólogo', '{ecografia}'),
  ('p2', 'José Luis Consuegra', 'Médico general', '{medicinaGeneral}'),
  ('p3', 'Esther Manríquez', 'Matrona', '{matrona}'),
  ('p4', 'María José Piutrin', 'Kinesióloga', '{kinesiologia}'),
  ('p5', 'Nicole Padilla Amigo', 'Fonoaudióloga', '{fonoaudiologia}'),
  ('p6', 'Tatiana López Durán', 'Psicóloga', '{psicologia}'),
  ('p7', 'Pamela Pincheira', 'Podóloga', '{podologia}'),
  ('p8', 'Marisela Olivera Gerlach', 'Masoterapeuta', '{masoterapia}')
on conflict (id) do update set nombre = excluded.nombre, especialidad = excluded.especialidad, areas = excluded.areas;

insert into public.prestaciones (id, nombre, area, categoria, precio_particular, preparacion, requiere_orden, permite_videollamada) values
  ('eco-mam', 'Ecografía mamaria', 'ecografia', null, 35000, 'No aplique cremas, talco ni desodorante en la zona. Traiga mamografías y ecografías previas.', true, false),
  ('eco-abd', 'Ecografía abdominal', 'ecografia', null, 35000, 'Ayuno de 6 horas. Puede beber agua en poca cantidad. No fumar ni mascar chicle.', true, false),
  ('eco-cerv', 'Ecografía cervical', 'ecografia', null, 32000, 'No requiere preparación especial.', true, false),
  ('eco-tiro', 'Ecografía tiroidea', 'ecografia', null, 32000, 'No requiere preparación especial.', true, false),
  ('eco-me', 'Ecografía músculo esquelética', 'ecografia', null, 35000, 'No requiere preparación. Use ropa que permita descubrir la zona a examinar.', true, false),
  ('eco-pelv', 'Ecografía pelviana', 'ecografia', null, 32000, 'Beba 1 litro de agua una hora antes del examen y no orine hasta terminarlo (vejiga llena).', true, false),
  ('eco-prost', 'Ecografía prostática', 'ecografia', null, 32000, 'Beba 1 litro de agua una hora antes del examen y no orine hasta terminarlo (vejiga llena).', true, false),
  ('eco-test', 'Ecografía testicular', 'ecografia', null, 32000, 'No requiere preparación especial.', true, false),
  ('eco-carot', 'Ecografía doppler carotídea', 'ecografia', null, 45000, 'No requiere preparación especial.', true, false),
  ('eco-ext', 'Ecografía doppler de extremidades (venoso y arterial)', 'ecografia', null, 50000, 'No requiere preparación. Use ropa holgada.', true, false),
  ('mg-consulta', 'Consulta de medicina general', 'medicinaGeneral', null, 25000, null, false, false),
  ('mg-cronicas', 'Control de enfermedades crónicas', 'medicinaGeneral', null, 25000, 'Traiga sus exámenes recientes y la lista de medicamentos que usa.', false, false),
  ('mg-peso', 'Tratamiento y control de peso', 'medicinaGeneral', null, 25000, null, false, false),
  ('mat-gine', 'Examen ginecológico', 'matrona', null, 20000, null, false, false),
  ('mat-emb', 'Examen y control de embarazo', 'matrona', null, 20000, 'Traiga su carné de control prenatal y exámenes previos.', false, false),
  ('mat-doppler', 'Doppler de latidos fetales', 'matrona', null, 15000, null, false, false),
  ('mat-eco-go', 'Ecotomografía ginecológica y obstétrica', 'matrona', null, 30000, null, false, false),
  ('mat-eco-tv', 'Ecotomografía transvaginal', 'matrona', null, 30000, 'Asista con la vejiga vacía.', false, false),
  ('mat-pap', 'Examen de Papanicolaou (PAP)', 'matrona', null, 15000, 'No debe estar menstruando. Evite relaciones sexuales, duchas vaginales y óvulos 48 horas antes.', false, false),
  ('mat-flujo', 'Cultivo de flujo vaginal', 'matrona', null, 18000, 'Evite relaciones sexuales, duchas vaginales y óvulos 48 horas antes.', false, false),
  ('mat-ets', 'Exámenes de ETS', 'matrona', null, 25000, null, false, false),
  ('mat-vph', 'Examen de virus papiloma humano (VPH)', 'matrona', null, 30000, null, false, false),
  ('mat-anti', 'Control de métodos anticonceptivos', 'matrona', null, 18000, null, false, false),
  ('kine-me', 'Rehabilitación músculo esquelética', 'kinesiologia', null, 18000, 'Use ropa deportiva y traiga sus exámenes de imagen.', false, false),
  ('kine-resp', 'Rehabilitación respiratoria', 'kinesiologia', null, 18000, null, false, false),
  ('kine-lesion', 'Lesiones musculoesqueléticas de extremidades', 'kinesiologia', null, 18000, 'Use ropa deportiva.', false, false),
  ('kine-dolor', 'Dolor articular', 'kinesiologia', null, 18000, 'Use ropa deportiva.', false, false),
  ('kine-asma', 'Kinesiterapia en asma', 'kinesiologia', null, 18000, null, false, false),
  ('fono-lenguaje', 'Trastornos del lenguaje y habla', 'fonoaudiologia', null, 22000, null, false, false),
  ('fono-infantil', 'Fonoaudiología infantil', 'fonoaudiologia', null, 22000, null, false, false),
  ('fono-estim', 'Estimulación temprana', 'fonoaudiologia', null, 22000, null, false, false),
  ('psi-ansiedad', 'Atención psicológica: ansiedad y estrés', 'psicologia', null, 25000, null, false, false),
  ('psi-animo', 'Atención psicológica: sintomatología depresiva', 'psicologia', null, 25000, null, false, false),
  ('psi-duelo', 'Acompañamiento en duelos', 'psicologia', null, 25000, null, false, false),
  ('psi-autoestima', 'Problemas de autoestima', 'psicologia', null, 25000, null, false, false),
  ('psi-demencia', 'Orientación en demencias', 'psicologia', null, 25000, null, false, false),
  ('psi-vif', 'Violencia intrafamiliar', 'psicologia', null, 25000, null, false, false),
  ('psi-habitos', 'Incorporación de estilo de vida saludable', 'psicologia', null, 25000, null, false, false),
  ('pod-oni', 'Onicotomía (corte de uñas)', 'podologia', null, 15000, null, false, false),
  ('pod-encarnada', 'Onicocriptosis (uña encarnada)', 'podologia', null, 20000, null, false, false),
  ('pod-surcos', 'Limpieza de surcos periungueales', 'podologia', null, 12000, null, false, false),
  ('pod-callos', 'Resecado, pulido e hidratación (callosidades)', 'podologia', null, 15000, null, false, false),
  ('pod-distrofia', 'Desbastado y pulido de onicodistrofia', 'podologia', null, 15000, null, false, false),
  ('pod-orto', 'Ortonixia y reconstrucción ungueal', 'podologia', null, null, null, false, false),
  ('maso-descontr', 'Masaje descontracturante', 'masoterapia', null, 20000, null, false, false),
  ('maso-relaj', 'Masaje relajante', 'masoterapia', null, 20000, null, false, false),
  ('maso-mixto', 'Masaje mixto', 'masoterapia', null, 22000, null, false, false),
  ('maso-express', 'Masaje express', 'masoterapia', null, 12000, null, false, false)
on conflict (id) do update set nombre = excluded.nombre, area = excluded.area, categoria = excluded.categoria, precio_particular = excluded.precio_particular, preparacion = excluded.preparacion, requiere_orden = excluded.requiere_orden, permite_videollamada = excluded.permite_videollamada;

-- Horario base (ajustar en el panel según la agenda real de cada profesional).
insert into public.horarios (profesional_id, dia_semana, hora_inicio, hora_fin)
select p.id, d, '10:00', '18:00' from public.profesionales p, generate_series(1, 5) d
where not exists (select 1 from public.horarios h where h.profesional_id = p.id);

