#!/usr/bin/env bash
# Recrea la base local, aplica migraciones y seed, y corre las pruebas.
# Requiere un PostgreSQL 15+ local; variables: PGHOST, PGPORT, PGUSER.
set -euo pipefail
cd "$(dirname "$0")/.."
P="psql -v ON_ERROR_STOP=1 -q"
$P -d postgres -c "drop database if exists ekos_prueba" -c "create database ekos_prueba"
for f in pruebas/00_simular_supabase.sql migrations/*.sql seed.sql; do $P -d ekos_prueba -f "$f"; done
$P -d ekos_prueba -f pruebas/01_seguridad.sql 2>&1 | grep -E "ok|FALLA|DEBIÓ|ERROR|PASARON"
