#!/usr/bin/env bash
# =====================================================================
# bootstrap.sh - end-to-end pipeline runner for Linux / macOS
# =====================================================================
set -euo pipefail

# Move to repo root (parent of this script)
cd "$(dirname "$0")/.."

# Load .env if present
if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi
DB_USER="${DB_USER:-aid}"
DB_PASSWORD="${DB_PASSWORD:-aidpw}"
DB_PORT="${DB_PORT:-3306}"

# -------- helpers ----------------------------------------------------
mysql_exec() {
  local file="$1"
  local db="${2:-}"
  echo "  -> running $file"
  local args=(--local-infile=1 -h 127.0.0.1 -P "$DB_PORT" -u "$DB_USER" "-p$DB_PASSWORD")
  [[ -n "$db" ]] && args+=("$db")
  mysql "${args[@]}" < "$file"
}

wait_for_mysql() {
  echo "      waiting for MySQL to be healthy..."
  for _ in {1..30}; do
    if [[ "$(docker inspect -f '{{.State.Health.Status}}' aid-mysql 2>/dev/null || true)" == "healthy" ]]; then
      return 0
    fi
    sleep 2
  done
  echo "MySQL never became healthy" >&2
  exit 1
}

# -------- 1. docker --------------------------------------------------
echo "[1/5] Starting docker stack..."
docker compose -f docker/docker-compose.yml --env-file .env up -d
wait_for_mysql

# -------- 2. source --------------------------------------------------
echo "[2/5] Creating source schema..."
mysql_exec sql/01_source_schema.sql

# -------- 3. load CSVs -----------------------------------------------
if [[ -f data/pp-2025.csv ]]; then
  echo "[3/5] Loading pp-2025.csv..."
  mysql_exec sql/02_load_2025.sql uk_ppd
else
  echo "[3/5] data/pp-2025.csv not found - skipping 2025 load"
fi
if [[ -f data/pp-2024.csv ]]; then
  echo "      Appending pp-2024.csv..."
  mysql_exec sql/03_load_2024_append.sql uk_ppd
fi

# -------- 4. DW schema -----------------------------------------------
echo "[4/5] Building DW star schema..."
mysql_exec sql/10_dw_schema.sql

# -------- 5. ETL -----------------------------------------------------
echo "[5/5] Running pure-SQL ETL..."
mysql_exec sql/etl/01_load_dim_location.sql uk_ppd_dw
mysql_exec sql/etl/02_load_dim_time.sql     uk_ppd_dw
mysql_exec sql/etl/03_load_dim_property.sql uk_ppd_dw
mysql_exec sql/etl/04_load_fact_sales.sql   uk_ppd_dw

# -------- Sanity checks ----------------------------------------------
echo
echo "=== DW vs source sanity check ==="
mysql_exec sql/analysis/dw_vs_source_sanity_check.sql

echo
echo "=== Yearly KPIs ==="
mysql_exec sql/analysis/kpi_yearly_totals.sql uk_ppd_dw

echo
echo "Done."
