#!/usr/bin/env node
// ShopStock — one-time CSV import for the client's existing stock and udhaar.
//
// Uses the owner's login and the same RPCs the app uses (save_product,
// save_customer_opening_balance), so rules and audit rows stay consistent.
// Nothing is written with the service-role key.
//
// Usage:
//   SUPABASE_URL=https://<ref>.supabase.co \
//   SUPABASE_ANON_KEY=<anon key> \
//   OWNER_USER=owner OWNER_PASSWORD=<owner password> \
//   node scripts/import_stock.mjs products stock.csv
//
//   ... node scripts/import_stock.mjs udhaar udhaar.csv
//
// Products CSV headers (first row, case-insensitive):
//   name, category, price, cost, qty            (required)
//   low_stock, condition, brand, compatible_models, shelf_location, notes
//
// Udhaar CSV headers:
//   name, phone, amount                          (opening balance owed)
//
// Excel tip: format phone numbers as text so leading zeros are kept.

import { readFileSync } from "node:fs";

const args = process.argv.slice(2);
const dryRun = args.includes("--dry-run");
const positional = args.filter((a) => a !== "--dry-run");
const [modeArg, fileArg] = positional;
const mode = (modeArg ?? "").toLowerCase();
if (!["products", "udhaar"].includes(mode) || !fileArg) {
  console.error(
    "Usage: node scripts/import_stock.mjs <products|udhaar> <file.csv> [--dry-run]",
  );
  process.exit(1);
}

const SUPABASE_URL = (process.env.SUPABASE_URL ?? "").replace(/\/$/, "");
const ANON_KEY = process.env.SUPABASE_ANON_KEY ?? "";
const OWNER_USER = process.env.OWNER_USER ?? "";
const OWNER_PASSWORD = process.env.OWNER_PASSWORD ?? "";
if (
  !dryRun &&
  (!SUPABASE_URL || !ANON_KEY || !OWNER_USER || !OWNER_PASSWORD)
) {
  console.error(
    "Set SUPABASE_URL, SUPABASE_ANON_KEY, OWNER_USER and OWNER_PASSWORD first.",
  );
  process.exit(1);
}

function parseCsv(text) {
  const rows = [];
  let row = [];
  let field = "";
  let inQuotes = false;
  const clean = text.replace(/^\uFEFF/, "");
  for (let i = 0; i < clean.length; i++) {
    const ch = clean[i];
    if (inQuotes) {
      if (ch === '"') {
        if (clean[i + 1] === '"') {
          field += '"';
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field += ch;
      }
    } else if (ch === '"') {
      inQuotes = true;
    } else if (ch === ",") {
      row.push(field);
      field = "";
    } else if (ch === "\n" || ch === "\r") {
      if (ch === "\r" && clean[i + 1] === "\n") i++;
      row.push(field);
      field = "";
      if (row.some((c) => c.trim() !== "")) rows.push(row);
      row = [];
    } else {
      field += ch;
    }
  }
  if (field.length > 0 || row.length > 0) {
    row.push(field);
    if (row.some((c) => c.trim() !== "")) rows.push(row);
  }
  return rows;
}

function normalizeHeader(raw) {
  return String(raw ?? "")
    .trim()
    .toLowerCase()
    .replace(/[\s-]+/g, "_")
    .replace(/[^a-z0-9_]/g, "");
}

function pick(row, aliases) {
  for (const alias of aliases) {
    if (row[alias] !== undefined) return String(row[alias]).trim();
  }
  return "";
}

const CSV_ALIASES = {
  name: ["name", "product", "product_name", "customer", "customer_name"],
  category: ["category", "category_name"],
  price: ["price", "selling_price", "sale_price"],
  cost: ["cost", "buying_price", "cost_price"],
  qty: ["qty", "stock", "quantity", "how_many", "count"],
  lowStock: ["low_stock", "low_stock_threshold", "low_stock_level", "warn_below"],
  condition: ["condition"],
  brand: ["brand"],
  models: ["compatible_models", "models"],
  shelf: ["shelf_location", "shelf"],
  notes: ["notes", "note"],
  phone: ["phone", "phone_number", "mobile"],
  amount: ["amount", "opening_balance", "owed", "balance"],
};

function parseNumber(raw, label, { allowEmpty = false, integer = false } = {}) {
  if (raw === "") {
    if (allowEmpty) return null;
    throw new Error(`${label} is required.`);
  }
  const cleaned = raw.replace(/,/g, "");
  const value = Number(cleaned);
  if (!Number.isFinite(value) || value < 0) {
    throw new Error(`${label} must be a number 0 or more (got "${raw}").`);
  }
  if (integer && !Number.isInteger(value)) {
    throw new Error(`${label} must be a whole number (got "${raw}").`);
  }
  return value;
}

async function signIn() {
  const email = OWNER_USER.includes("@")
    ? OWNER_USER
    : `${OWNER_USER.trim().toLowerCase()}@shop.local`;
  const res = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: { apikey: ANON_KEY, "Content-Type": "application/json" },
    body: JSON.stringify({ email, password: OWNER_PASSWORD }),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok || !data.access_token) {
    throw new Error(
      `Owner sign-in failed: ${data.error_description || data.msg || data.message || res.status}`,
    );
  }
  return data.access_token;
}

function makeApi(token) {
  return async function api(path, { method = "GET", body, prefer } = {}) {
    const headers = {
      apikey: ANON_KEY,
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    };
    if (prefer) headers.Prefer = prefer;
    const res = await fetch(`${SUPABASE_URL}${path}`, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await res.text();
    let data = null;
    try {
      data = text ? JSON.parse(text) : null;
    } catch {
      data = text;
    }
    if (!res.ok) {
      const msg =
        (data && (data.message || data.error_description || data.error || data.msg)) ||
        text ||
        `HTTP ${res.status}`;
      throw new Error(msg);
    }
    return data;
  };
}

function readRows(file, required) {
  const parsed = parseCsv(readFileSync(file, "utf8"));
  if (parsed.length < 2) throw new Error("CSV has no data rows.");
  const headers = parsed[0].map(normalizeHeader);
  const rows = parsed.slice(1).map((cells, index) => {
    const obj = {};
    headers.forEach((h, i) => {
      if (h) obj[h] = cells[i] ?? "";
    });
    const out = { line: index + 2 };
    for (const key of Object.keys(CSV_ALIASES)) {
      out[key] = pick(obj, CSV_ALIASES[key]);
    }
    for (const r of required) {
      if (!out[r]) throw new Error(`Line ${out.line}: ${r} is required.`);
    }
    return out;
  });
  return rows;
}

async function importProducts(api, rows) {
  const [categories, settings] = await Promise.all([
    api("/rest/v1/categories?select=id,name"),
    api("/rest/v1/shop_settings?select=default_low_stock&id=eq.1"),
  ]);
  const categoryIds = new Map(
    (categories ?? []).map((c) => [String(c.name).trim().toLowerCase(), c.id]),
  );
  const defaultLow = Number(settings?.[0]?.default_low_stock ?? 2);

  let ok = 0;
  const failures = [];
  for (const row of rows) {
    try {
      const name = row.name;
      let categoryId = null;
      if (row.category) {
        const key = row.category.toLowerCase();
        categoryId = categoryIds.get(key) ?? null;
        if (!categoryId) {
          const created = await api("/rest/v1/categories", {
            method: "POST",
            body: { name: row.category, sort_order: 50 },
            prefer: "return=representation",
          });
          categoryId = created?.[0]?.id ?? null;
          if (categoryId) categoryIds.set(key, categoryId);
        }
      }
      const price = parseNumber(row.price, "price");
      const cost = row.cost === "" ? 0 : parseNumber(row.cost, "cost");
      const qty = parseNumber(row.qty, "qty", { integer: true });
      const lowStock =
        parseNumber(row.lowStock, "low_stock", { allowEmpty: true, integer: true }) ??
        defaultLow;
      const condition = ["new", "used", "refurbished"].includes(
        row.condition.toLowerCase(),
      )
        ? row.condition.toLowerCase()
        : "new";

      await api("/rest/v1/rpc/save_product", {
        method: "POST",
        body: {
          p_id: null,
          p_fields: {
            name,
            category_id: categoryId,
            track_mode: "quantity",
            brand: row.brand || null,
            compatible_models: row.models || null,
            condition,
            sale_price: price,
            low_stock_threshold: lowStock,
            shelf_location: row.shelf || null,
            notes: row.notes || null,
          },
          p_cost: cost,
          p_initial_qty: qty,
        },
      });
      ok++;
      if (ok % 50 === 0 || ok === rows.length) {
        console.log(`Imported ${ok}/${rows.length} products...`);
      }
    } catch (e) {
      failures.push(`Line ${row.line} (${row.name}): ${e.message}`);
    }
  }
  return { ok, failures };
}

async function importUdhaar(api, rows) {
  let ok = 0;
  const failures = [];
  for (const row of rows) {
    try {
      const phone = row.phone;
      if (!phone) throw new Error("phone is required.");
      const amount =
        row.amount === ""
          ? 0
          : parseNumber(row.amount, "amount");
      await api("/rest/v1/rpc/save_customer_opening_balance", {
        method: "POST",
        body: { p_name: row.name, p_phone: phone, p_amount: amount },
      });
      ok++;
      if (ok % 50 === 0 || ok === rows.length) {
        console.log(`Imported ${ok}/${rows.length} customers...`);
      }
    } catch (e) {
      failures.push(`Line ${row.line} (${row.name}): ${e.message}`);
    }
  }
  return { ok, failures };
}

function validateRows(mode, rows) {
  const errors = [];
  for (const row of rows) {
    try {
      if (mode === "products") {
        parseNumber(row.price, "price");
        if (row.cost !== "") parseNumber(row.cost, "cost");
        parseNumber(row.qty, "qty", { integer: true });
        if (row.lowStock !== "") {
          parseNumber(row.lowStock, "low_stock", { integer: true });
        }
      } else if (row.amount !== "") {
        parseNumber(row.amount, "amount");
      }
    } catch (e) {
      errors.push(`Line ${row.line} (${row.name}): ${e.message}`);
    }
  }
  return errors;
}

async function main() {
  const rows =
    mode === "products"
      ? readRows(fileArg, ["name", "price", "qty"])
      : readRows(fileArg, ["name", "phone"]);
  console.log(`Importing ${rows.length} ${mode} row(s) from ${fileArg} ...`);
  if (dryRun) {
    const errors = validateRows(mode, rows);
    if (errors.length) {
      for (const f of errors) console.error(`  - ${f}`);
      console.error(
        `Dry run found ${errors.length} problem(s) in ${fileArg}. Nothing was written.`,
      );
      process.exitCode = 1;
      return;
    }
    console.log("Dry run OK: rows look valid. Nothing was written.");
    return;
  }
  const token = await signIn();
  const api = makeApi(token);
  const result =
    mode === "products"
      ? await importProducts(api, rows)
      : await importUdhaar(api, rows);
  console.log(`Done: ${result.ok} saved, ${result.failures.length} failed.`);
  if (result.failures.length) {
    for (const f of result.failures) console.error(`  - ${f}`);
    process.exitCode = 1;
  }
}

main().catch((e) => {
  console.error(e.message || String(e));
  process.exit(1);
});
