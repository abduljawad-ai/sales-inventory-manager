#!/usr/bin/env bash
# Runs migrations + SQL tests in a throwaway local Postgres that mimics Supabase.
# Usage: supabase/tests/run.sh
set -euo pipefail
cd "$(dirname "$0")/../.."   # repo root

IMAGE=${PG_IMAGE:-postgres:16-alpine}
NAME=${PG_TEST_NAME:-shopstock-pg-test}
PORT=${PG_TEST_PORT:-55432}

cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker rm -f "$NAME" >/dev/null 2>&1 || true
docker run -d --name "$NAME" \
  -e POSTGRES_PASSWORD=postgres \
  -p "$PORT:5432" \
  "$IMAGE" >/dev/null

for _ in $(seq 1 60); do
  if docker exec "$NAME" pg_isready -U postgres >/dev/null 2>&1; then break; fi
  sleep 0.5
done
docker exec "$NAME" pg_isready -U postgres >/dev/null

run_sql() {
  docker exec -i "$NAME" psql -U postgres -d postgres \
    -v ON_ERROR_STOP=1 -X -q "$@"
}

echo "== applying supabase/tests/00_stubs.sql"
run_sql < supabase/tests/00_stubs.sql

for f in supabase/migrations/*.sql; do
  echo "== applying $f"
  run_sql < "$f"
done

for f in supabase/tests/*_test.sql; do
  echo "== running $f"
  run_sql < "$f"
done

echo "ALL SQL TESTS PASSED"
