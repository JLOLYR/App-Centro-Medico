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
