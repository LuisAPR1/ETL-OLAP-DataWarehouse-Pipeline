# Docker stack

A one-service stack that brings up a **MySQL 8** instance correctly
configured for this project (UTF-8, `local_infile`, `secure_file_priv`
pointing at the repo's `/data` folder).

## Start it

```bash
# From the repo root
cp .env.example .env     # tweak passwords if you like
docker compose -f docker/docker-compose.yml --env-file .env up -d
```

Wait a few seconds for the healthcheck to go green:

```bash
docker compose -f docker/docker-compose.yml ps
```

## Connect

```bash
# Host (local mysql client)
mysql --local-infile=1 -h 127.0.0.1 -P 3306 -u aid -p

# From inside the container
docker exec -it aid-mysql mysql -u aid -p
```

Default credentials (override via `.env`):

| Variable              | Default |
|-----------------------|---------|
| `DB_USER`             | `aid`   |
| `DB_PASSWORD`         | `aidpw` |
| `MYSQL_ROOT_PASSWORD` | `rootpw`|
| `DB_PORT`             | `3306`  |

## File layout

```
docker/
├── docker-compose.yml      # single MySQL service
└── mysql/
    ├── my.cnf              # utf8mb4, local_infile, CTE recursion headroom
    └── initdb/
        └── 00_grants.sql   # grants & pre-created DBs (first boot only)
```

## Reset everything

```bash
docker compose -f docker/docker-compose.yml down -v      # wipes volume
```
