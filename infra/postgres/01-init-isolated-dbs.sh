#!/usr/bin/env bash
# Initializes isolated per-app roles and databases inside the shared Postgres 16
# container on first volume boot. Never uses superuser or BYPASSRLS for apps.

set -euo pipefail

: "${REFUGE_DEMO_DB_PASSWORD:?REFUGE_DEMO_DB_PASSWORD is required}"
: "${BEMA_DEMO_DB_PASSWORD:?BEMA_DEMO_DB_PASSWORD is required}"

psql -v ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  -v refuge_pw="$REFUGE_DEMO_DB_PASSWORD" \
  -v bema_pw="$BEMA_DEMO_DB_PASSWORD" <<'EOSQL'
CREATE ROLE refuge_demo_user LOGIN PASSWORD :'refuge_pw' NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
CREATE ROLE bema_demo_user LOGIN PASSWORD :'bema_pw' NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;

CREATE DATABASE refuge_demo OWNER refuge_demo_user;
CREATE DATABASE bema_demo OWNER bema_demo_user;

REVOKE ALL ON DATABASE refuge_demo FROM PUBLIC;
REVOKE ALL ON DATABASE bema_demo FROM PUBLIC;
REVOKE ALL ON DATABASE refuge_demo FROM bema_demo_user;
REVOKE ALL ON DATABASE bema_demo FROM refuge_demo_user;

GRANT CONNECT, TEMPORARY ON DATABASE refuge_demo TO refuge_demo_user;
GRANT CONNECT, TEMPORARY ON DATABASE bema_demo TO bema_demo_user;
EOSQL

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "refuge_demo" <<'EOSQL'
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA public TO refuge_demo_user;
ALTER DEFAULT PRIVILEGES FOR ROLE refuge_demo_user IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO refuge_demo_user;
EOSQL

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "bema_demo" <<'EOSQL'
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA public TO bema_demo_user;
ALTER DEFAULT PRIVILEGES FOR ROLE bema_demo_user IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO bema_demo_user;
EOSQL
