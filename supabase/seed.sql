-- Generado por tool/generar_seed.dart. No editar a mano.
-- Catálogo del Centro Médico Ekos y horario base L-V 10:00-18:00.
begin;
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
commit;

