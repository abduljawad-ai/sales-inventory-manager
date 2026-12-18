#!/usr/bin/env bash
# Local preview seed — NOT for production.
# Creates the owner + one employee login and a few demo products in the local
# Supabase stack so every screen is testable straight away.
#
# Usage: supabase/local_seed.sh [--no-demo]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

OWNER_USER="${OWNER_USER:-owner}"
OWNER_PASS="${OWNER_PASS:-owner1234}"
EMPLOYEE_USER="${EMPLOYEE_USER:-ali}"
EMPLOYEE_PASS="${EMPLOYEE_PASS:-ali1234}"

SUPABASE=(npx --yes supabase@latest)

status_env="$("${SUPABASE[@]}" status -o env 2>/dev/null || true)"
if [ -z "$status_env" ]; then
  echo "Local Supabase is not running. Start it first (see README)." >&2
  exit 1
fi
eval "$(grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY)=' <<<"$status_env" | sed 's/^/export /')"

DB_CONTAINER="$(docker ps --filter 'name=supabase_db_' --format '{{.Names}}' | head -1)"
if [ -z "$DB_CONTAINER" ]; then
  echo "Could not find the local Supabase database container." >&2
  exit 1
fi

create_user() {
  local username="$1" password="$2" full_name="$3" role="$4"
  local email="${username}@shop.local"
  local id

  id="$(curl -fsS "$API_URL/auth/v1/admin/users?per_page=1000" \
    -H "apikey: $SERVICE_ROLE_KEY" \
    -H "Authorization: Bearer $SERVICE_ROLE_KEY" |
    jq -r --arg email "$email" '.users[]? | select(.email == $email) | .id' | head -1 || true)"

  if [ -z "$id" ]; then
    local payload response
    payload="$(jq -n --arg email "$email" --arg password "$password" \
      '{email: $email, password: $password, email_confirm: true}')"
    response="$(curl -sS -X POST "$API_URL/auth/v1/admin/users" \
      -H "apikey: $SERVICE_ROLE_KEY" \
      -H "Authorization: Bearer $SERVICE_ROLE_KEY" \
      -H 'Content-Type: application/json' -d "$payload")"
    id="$(jq -r '.id // empty' <<<"$response")"
    if [ -z "$id" ]; then
      echo "Could not create $username: $response" >&2
      exit 1
    fi
  else
    # Keep the documented local password working after reruns.
    curl -fsS -X PUT "$API_URL/auth/v1/admin/users/$id" \
      -H "apikey: $SERVICE_ROLE_KEY" \
      -H "Authorization: Bearer $SERVICE_ROLE_KEY" \
      -H 'Content-Type: application/json' \
      -d "$(jq -n --arg password "$password" '{password: $password}')" >/dev/null
  fi

  docker exec -i "$DB_CONTAINER" psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q <<SQL
insert into profiles (id, full_name, role, active)
values ('$id', '$full_name', '$role', true)
on conflict (id) do update
  set full_name = excluded.full_name, role = excluded.role, active = true;
SQL

  echo "  $username / $password  ($role)"
}

echo "Creating local preview logins:"
create_user "$OWNER_USER" "$OWNER_PASS" "Shop Owner" admin
create_user "$EMPLOYEE_USER" "$EMPLOYEE_PASS" "Ali" employee

if [ "${1:-}" = "--no-demo" ]; then
  exit 0
fi

# Demo products (only when the catalog is empty, so real edits are never touched).
existing="$(docker exec -i "$DB_CONTAINER" psql -U postgres -d postgres -tAc 'select count(*) from products' | tr -d '[:space:]')"
if [ "$existing" != "0" ]; then
  echo "Catalog already has products — skipping demo items."
  exit 0
fi

TOKEN="$(curl -fsS "$API_URL/auth/v1/token?grant_type=password" \
  -H "apikey: $ANON_KEY" -H 'Content-Type: application/json' \
  -d "$(jq -n --arg email "${OWNER_USER}@shop.local" --arg password "$OWNER_PASS" '{email: $email, password: $password}')" |
  jq -r '.access_token')"

categories="$(curl -fsS "$API_URL/rest/v1/categories?select=id,name" \
  -H "apikey: $ANON_KEY" -H "Authorization: Bearer $TOKEN")"
cat_id() { jq -r --arg n "$1" '.[] | select(.name == $n) | .id' <<<"$categories"; }

save_product() {
  local fields="$1" cost="$2" qty="$3"
  local body
  body="$(jq -n --argjson fields "$fields" --argjson cost "$cost" --argjson qty "$qty" \
    '{p_id: null, p_fields: $fields, p_cost: $cost, p_initial_qty: $qty}')"
  local response
  response="$(curl -sS -X POST "$API_URL/rest/v1/rpc/save_product" \
    -H "apikey: $ANON_KEY" -H "Authorization: Bearer $TOKEN" \
    -H 'Content-Type: application/json' -d "$body")"
  if ! jq -e 'type == "string"' <<<"$response" >/dev/null 2>&1; then
    echo "Demo product failed: $response" >&2
    exit 1
  fi
}

echo "Adding demo products:"
save_product "$(jq -n --arg c "$(cat_id 'Panels / Displays')" \
  '{name: "Samsung A12 panel", category_id: $c, brand: "Samsung", compatible_models: "A12, A12 Nacho", sale_price: 4500, low_stock_threshold: 2}')" 3200 4
save_product "$(jq -n --arg c "$(cat_id 'Back Covers / Frames')" \
  '{name: "iPhone 11 back cover", category_id: $c, brand: "Apple", compatible_models: "iPhone 11", sale_price: 1200, low_stock_threshold: 2}')" 700 10
save_product "$(jq -n --arg c "$(cat_id 'Charging Jacks / Ports')" \
  '{name: "Type-C charging port", category_id: $c, compatible_models: "Most Android phones", sale_price: 800, low_stock_threshold: 3}')" 450 6
save_product "$(jq -n --arg c "$(cat_id 'Batteries')" \
  '{name: "Battery for Redmi 9", category_id: $c, brand: "Xiaomi", compatible_models: "Redmi 9", sale_price: 1500, low_stock_threshold: 2}')" 900 2
save_product "$(jq -n --arg c "$(cat_id 'Used Phones')" \
  '{name: "Samsung A52 (used)", category_id: $c, track_mode: "unit", brand: "Samsung", condition: "used", imei: "358900000000001", sale_price: 42000, low_stock_threshold: 1, shelf_location: "Shelf 1"}')" 35000 1

echo
echo "Ready. Sign in with:"
echo "  Owner:    $OWNER_USER / $OWNER_PASS"
echo "  Employee: $EMPLOYEE_USER / $EMPLOYEE_PASS"
