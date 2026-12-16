// Genera supabase/seed.sql con el catálogo de Ekos (profesionales y
// prestaciones) desde lib/data/demo_data.dart, para mantener una sola fuente.
// Uso: dart run tool/generar_seed.dart > supabase/seed.sql
// ignore_for_file: avoid_print
import 'package:app_centro_medico/data/demo_data.dart';

String q(String? s) => s == null ? 'null' : "'${s.replaceAll("'", "''")}'";

void main() {
  final b = StringBuffer()
    ..writeln('-- Generado por tool/generar_seed.dart. No editar a mano.')
    ..writeln('-- Catálogo del Centro Médico Ekos y horario base L-V 10:00-18:00.')
    ..writeln('begin;');
  b.writeln('insert into public.profesionales (id, nombre, especialidad, areas) values');
  b.writeln(profesionales.map((p) {
    final areas = p.areas.map((a) => a.name).join(',');
    return "  (${q(p.id)}, ${q(p.nombre)}, ${q(p.especialidad)}, '{$areas}')";
  }).join(',\n'));
  b.writeln('on conflict (id) do update set nombre = excluded.nombre, '
      'especialidad = excluded.especialidad, areas = excluded.areas;\n');

  b.writeln('insert into public.prestaciones (id, nombre, area, categoria, '
      'precio_particular, preparacion, requiere_orden, permite_videollamada) values');
  b.writeln(prestaciones.map((p) =>
      "  (${q(p.id)}, ${q(p.nombre)}, '${p.area.name}', ${q(p.categoria)}, "
      "${p.precioParticular ?? 'null'}, ${q(p.preparacion)}, ${p.requiereOrden}, "
      '${p.permiteVideollamada})').join(',\n'));
  b.writeln('on conflict (id) do update set nombre = excluded.nombre, area = excluded.area, '
      'categoria = excluded.categoria, precio_particular = excluded.precio_particular, '
      'preparacion = excluded.preparacion, requiere_orden = excluded.requiere_orden, '
      'permite_videollamada = excluded.permite_videollamada;\n');

  b.writeln('-- Horario base (ajustar en el panel según la agenda real de cada profesional).');
  b.writeln('insert into public.horarios (profesional_id, dia_semana, hora_inicio, hora_fin)');
  b.writeln("select p.id, d, '10:00', '18:00' from public.profesionales p, generate_series(1, 5) d");
  b.writeln('where not exists (select 1 from public.horarios h where h.profesional_id = p.id);');
  b.writeln('commit;');
  print(b);
}
