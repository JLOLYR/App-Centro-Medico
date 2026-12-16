-- Pruebas de seguridad y de reglas de negocio. Ejecutar tras las migraciones
-- y el seed sobre la simulación local. Termina con ROLLBACK (no deja datos).
\set ON_ERROR_STOP 1
begin;
create schema prueba;
create function prueba.como(p_uid uuid, p_tel text default null, p_correo text default null) returns void language sql as $$
  select set_config('request.jwt.claims',
           json_build_object('sub', p_uid, 'phone', p_tel, 'email', p_correo, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
create function prueba.admin() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;
create function prueba.falla(p_sql text, p_msg text) returns void language plpgsql as $$
begin
  execute p_sql;
  raise exception 'DEBIÓ FALLAR: %', p_msg;
exception when others then
  if sqlerrm like 'DEBIÓ FALLAR%' then raise; end if;
  raise notice 'ok (rechazado): % -> %', p_msg, sqlerrm;
end $$;
create function prueba.igual(a bigint, b bigint, p_msg text) returns void language plpgsql as $$
begin
  if a is distinct from b then raise exception 'FALLA %: % <> %', p_msg, a, b; end if;
  raise notice 'ok: %', p_msg;
end $$;
grant usage on schema prueba to authenticated, anon;
grant execute on all functions in schema prueba to authenticated, anon;

-- Usuarios: Ana y Beto (pacientes), Sofía (secretaria), Riedel (radiólogo).
insert into auth.users values
  ('a0000000-0000-0000-0000-000000000001', '56911111111'),
  ('b0000000-0000-0000-0000-000000000002', '56922222222'),
  ('50000000-0000-0000-0000-000000000003', '56933333333'),
  ('d0000000-0000-0000-0000-000000000004', '56944444444');
insert into public.personal values
  ('50000000-0000-0000-0000-000000000003', 'Sofía', 'secretaria', null),
  ('d0000000-0000-0000-0000-000000000004', 'Helmuth Riedel', 'profesional', 'p1');
-- Paciente antiguo registrado en recepción con otro teléfono.
insert into public.pacientes (rut, nombre, telefono) values ('7654321-6', 'Paciente Antiguo', '+56 9 5555 5555');

-- Lunes próximo a las 10:00 de Chile.
create temp table t (k text primary key, v text);
grant all on t to authenticated;
insert into t values ('lunes', (current_date + (8 - extract(isodow from current_date))::int)::text);

-- 1. Registro de Ana
select prueba.como('a0000000-0000-0000-0000-000000000001', '56911111111');
select prueba.falla($$select public.vincular_cuenta('12.345.678-5', 'Ana', false)$$, 'registro sin consentimiento');
select prueba.falla($$select public.vincular_cuenta('12.345.678-9', 'Ana', true)$$, 'RUT con dígito verificador inválido');
select prueba.falla($$select public.vincular_cuenta('7.654.321-6', 'Ana', true)$$, 'reclamar RUT ajeno con otro teléfono');
insert into t select 'ana', (public.vincular_cuenta('12.345.678-5', 'Ana Pérez', true)).id;
insert into t select 'hijo', (public.agregar_familiar('22.222.222-2', 'Hijo de Ana', 'Hijo')).id;
select prueba.igual((select count(*) from public.pacientes), 2, 'Ana ve su ficha y la de su hijo');
select prueba.falla($$select public.agregar_familiar('7654321-6', 'Otro', 'Padre')$$, 'vincular RUT existente sin recepción');

-- 2. Reserva
select prueba.igual((select count(*) from public.horas_disponibles('p1', (select v::date from t where k='lunes'))), 16, '16 horas libres el lunes');
select prueba.igual((select count(*) from public.agenda_disponible('p1', (select v::date from t where k='lunes'), 7)), 80, '80 horas libres en la semana');
insert into t select 'cita', (public.reservar_cita((select v::uuid from t where k='hijo'), 'p1', 'eco-abd',
  ((select v from t where k='lunes') || ' 10:00')::timestamp at time zone 'America/Santiago')).id;
select prueba.igual((select count(*) from public.horas_disponibles('p1', (select v::date from t where k='lunes'))), 15, 'la hora reservada desaparece');
select prueba.falla($$select public.reservar_cita((select v::uuid from t where k='ana'), 'p2', 'eco-abd', now() + interval '3 days')$$, 'profesional que no realiza la prestación');
update public.citas set estado = 'atendida';
select prueba.igual((select count(*) from public.citas where estado = 'atendida'), 0, 'paciente no puede cambiar el estado de su cita');
select prueba.igual((select count(*) from public.notificaciones), 1, 'aviso de cita agendada');

-- 3. Beto no ve nada de Ana y no puede tomar la misma hora
select prueba.como('b0000000-0000-0000-0000-000000000002', '56922222222');
insert into t select 'beto', (public.vincular_cuenta('11.111.111-1', 'Beto', true)).id;
select prueba.igual((select count(*) from public.pacientes), 1, 'Beto solo ve su ficha');
select prueba.igual((select count(*) from public.citas), 0, 'Beto no ve citas ajenas');
select prueba.igual((select count(*) from public.notificaciones), 0, 'Beto no ve avisos ajenos');
select prueba.falla($$select public.reservar_cita((select v::uuid from t where k='ana'), 'p1', 'eco-abd', now() + interval '3 days')$$, 'Beto agenda a nombre de Ana');
select prueba.falla($$select public.reservar_cita((select v::uuid from t where k='beto'), 'p1', 'eco-abd',
  ((select v from t where k='lunes') || ' 10:00')::timestamp at time zone 'America/Santiago')$$, 'doble reserva de la misma hora');
select prueba.falla($$select public.anular_cita((select v::uuid from t where k='cita'))$$, 'Beto anula cita ajena');

-- 4. El radiólogo sube el informe (en proceso) y luego lo publica
select prueba.como('d0000000-0000-0000-0000-000000000004');
insert into public.informes (paciente_id, profesional_id, examen, archivo_path)
select v::uuid, 'p1', 'Ecografía abdominal', v || '/informes/eco.pdf' from t where k='hijo';
insert into storage.objects (bucket_id, name) select 'documentos', v || '/informes/eco.pdf' from t where k='hijo';
insert into public.recetas (paciente_id, profesional_id, indicaciones, archivo_path)
select v::uuid, 'p1', 'Paracetamol 500 mg cada 8 horas por 3 días', v || '/recetas/r1.pdf' from t where k='hijo';
insert into storage.objects (bucket_id, name) select 'documentos', v || '/recetas/r1.pdf' from t where k='hijo';

select prueba.como('a0000000-0000-0000-0000-000000000001', '56911111111');
select prueba.igual((select count(*) from public.informes), 0, 'informe en proceso no es visible');
select prueba.igual((select count(*) from storage.objects where name like '%/informes/%'), 0, 'PDF en proceso no es descargable');
select prueba.igual((select count(*) from public.recetas), 1, 'Ana ve la receta de su hijo');
select prueba.igual((select count(*) from storage.objects where name like '%/recetas/%'), 1, 'Ana descarga la receta');
select prueba.falla($$insert into public.informes (paciente_id, examen) select v::uuid, 'Falso' from t where k='ana'$$, 'paciente crea un informe');

select prueba.como('d0000000-0000-0000-0000-000000000004');
update public.informes set estado = 'disponible', impresion = 'Sin hallazgos patológicos.';

select prueba.como('a0000000-0000-0000-0000-000000000001', '56911111111');
select prueba.igual((select count(*) from public.informes), 1, 'informe publicado es visible');
select prueba.igual((select count(*) from storage.objects where name like '%/informes/%'), 1, 'PDF publicado es descargable');
select prueba.igual((select count(*) from public.notificaciones), 3, 'avisos de cita, receta e informe');
select prueba.falla($$update public.notificaciones set titulo = 'x'$$, 'paciente modifica el texto de un aviso');
update public.notificaciones set leida = true;
select prueba.igual((select count(*) from public.notificaciones where leida), 3, 'paciente marca avisos como leídos');

select prueba.como('b0000000-0000-0000-0000-000000000002', '56922222222');
select prueba.igual((select count(*) from public.informes) + (select count(*) from public.recetas), 0, 'Beto no ve exámenes ni recetas ajenas');
select prueba.igual((select count(*) from storage.objects), 0, 'Beto no descarga PDF ajenos');
select prueba.falla($$insert into storage.objects (bucket_id, name) select 'documentos', v || '/ordenes/x.pdf' from t where k='ana'$$, 'Beto sube a carpeta ajena');
insert into storage.objects (bucket_id, name) select 'documentos', v || '/ordenes/orden.pdf' from t where k='beto';

-- 4b. Cuenta con RUT y clave (correo interno)
select prueba.admin();
insert into auth.users values ('c0000000-0000-0000-0000-000000000005', null);
select prueba.como('c0000000-0000-0000-0000-000000000005', null, 'p76543216@pacientes.centromedicoekos.cl');
select prueba.falla($$select public.vincular_cuenta('11.111.111-1', 'Otro', true)$$, 'cuenta de un RUT reclama otro RUT');
select prueba.falla($$select public.vincular_cuenta('7.654.321-6', 'Antiguo', true, '+56 9 1111 1111')$$, 'RUT existente con celular distinto');
select prueba.igual((select count(*) from public.vincular_cuenta('7.654.321-6', 'Antiguo', true, '9 5555 5555')), 1, 'RUT existente con su celular registrado se vincula');

-- 5. Anulación y visitante sin sesión
select prueba.como('a0000000-0000-0000-0000-000000000001', '56911111111');
select prueba.igual((select count(*) from public.anular_cita((select v::uuid from t where k='cita'), 'No puedo asistir') where estado = 'anulada'), 1, 'Ana anula la cita de su hijo');
select prueba.igual((select count(*) from public.horas_disponibles('p1', (select v::date from t where k='lunes'))), 16, 'la hora vuelve a quedar libre');

select prueba.admin();
select set_config('role', 'anon', true);
select prueba.igual((select count(*) from public.prestaciones), 48, 'visitante ve el catálogo');
select prueba.igual((select count(*) from public.pacientes), 0, 'visitante no ve pacientes');
select prueba.falla($$select public.reservar_cita(gen_random_uuid(), 'p1', 'eco-abd', now())$$, 'visitante reserva');
select prueba.admin();
select 'TODAS LAS PRUEBAS PASARON' as resultado;
rollback;
