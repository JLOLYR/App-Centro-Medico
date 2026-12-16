# Backend del Centro Médico Ekos (Supabase)

## Qué contiene

| Archivo | Contenido |
|---|---|
| `migrations/…_esquema.sql` | Tablas (profesionales, prestaciones, horarios, bloqueos, pacientes, familia, personal, citas, informes, recetas, notificaciones, registro de accesos) y seguridad por fila. |
| `migrations/…_funciones.sql` | Registro con RUT, cargas familiares, horas disponibles, reserva sin dobles horas, anulación, avisos automáticos y trazabilidad. |
| `migrations/…_almacenamiento.sql` | Bucket privado `documentos` para PDF de informes, recetas y órdenes médicas. |
| `seed.sql` | Catálogo de Ekos (8 profesionales, 48 prestaciones) y horario base L-V 10:00-18:00. Se genera con `dart run tool/generar_seed.dart`. |
| `pruebas/` | 36 pruebas de seguridad sobre PostgreSQL local (`pruebas/ejecutar.sh`). |

## Reglas de acceso (resumen)

- Un paciente ve solo su ficha y la de sus cargas familiares.
- Agenda y anula solo mediante funciones que validan la hora, el profesional y la prestación. Puede anular hasta 2 horas antes.
- Ve informes y recetas únicamente cuando el centro los publica. Los PDF se abren con enlaces que vencen en 5 minutos.
- Si un RUT ya existe en el centro, la cuenta solo se vincula si el celular verificado coincide con el registrado. Si no coincide, se valida en recepción.
- El personal (admin, secretaría, profesionales) gestiona todo desde el panel web. Cada descarga queda registrada.

## Puesta en marcha

1. Cree el proyecto en supabase.com, en la región São Paulo.
2. En **SQL Editor**, ejecute en orden los tres archivos de `migrations/` y luego `seed.sql`.
3. Configure el ingreso de los pacientes en **Authentication › Sign In / Providers › Phone**:
   - Active el proveedor y elija Twilio, Vonage o MessageBird para el envío de SMS.
   - Para probar sin costo, agregue números de prueba con un código fijo en «Test phone numbers».
4. Configure el ingreso del personal:
   1. En **Authentication › Users › Add user**, cree cada usuario con correo y clave.
   2. Registre su rol en **SQL Editor**:
      ```sql
      insert into personal (user_id, nombre, rol, profesional_id)
      values ('<uuid del usuario>', 'Nombre', 'secretaria', null);   -- o 'admin'
      -- profesional: rol 'profesional' y profesional_id 'p1'…'p8'
      ```
5. Compile la app y el panel con la URL y la clave publicable (**Project Settings › API Keys**):
   ```
   flutter build web --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_xxx
   flutter build web -t lib/main_panel.dart --dart-define=...   # panel del personal
   ```
   Sin estas variables, la app funciona en modo demostración.

## Recetas

- **Opción A:** el médico sube el PDF con firma electrónica (Decreto 466 modificado). Si la emitió en el Sistema Nacional de Receta Electrónica del MINSAL, puede registrar además el folio.
- **Opción B (futura):** integración directa con el sistema del MINSAL, si este habilita una API para prestadores privados.

## Cumplimiento

- Los datos de salud son datos sensibles según la Ley 21.719 (vigente desde diciembre de 2026). Por eso el registro exige consentimiento explícito, que queda guardado en `pacientes.consentimiento_en`.
- Cada apertura de documentos queda en `registro_accesos`, en línea con la Ley 20.584.
- Nunca use la clave `secret` ni la `service_role` en la app o en el panel.
