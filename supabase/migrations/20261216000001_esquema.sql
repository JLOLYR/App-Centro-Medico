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
