# Grimoji Server

[![style: dart frog lint][dart_frog_lint_badge]][dart_frog_lint_link]
[![License: MIT][license_badge]][license_link]
[![Powered by Dart Frog](https://img.shields.io/endpoint?url=https://tinyurl.com/dartfrog-badge)](https://dart-frog.dev)

The backend server that powers [Grimoji](../README.md)

## Dependencies

- [Dart 3.14.0](https://docs.flutter.dev/install)
- [Dart Frog CLI](https://pub.dev/packages/dart_frog_cli)
- [**PostgreSQL 13+**](https://www.postgresql.org/download/)
- [**Flyway 13.15.0**](https://www.red-gate.com/hub/product-learning/flyway/installing-and-upgrading-the-flyway-cli/)

## Quick Start

```bash
cd server

dart pub get

cp .env.example .env
```

> Fill in `DATABASE_URL` and `JWT_SECRET` in `.env`; See [Setup Environment Variables](#setup-environment-variables).

Start the dev server:

```bash
dart_frog dev
```

### Verify

```bash
curl http://localhost:8080
```

> `{"ok":true,"service":"grimoji","version":"x.x.x"}`

## Testing

### Create the test database

With a local Postgres:

```bash
createdb -h 127.0.0.1 -U postgres grimoji_test
```

Or with Docker (no local Postgres required):

```bash
docker run -d --name grimoji-test-db \
  -e POSTGRES_USER=grimoji \
  -e POSTGRES_PASSWORD=grimoji \
  -e POSTGRES_DB=grimoji_test \
  -p 127.0.0.1:5432:5432 postgres:17-alpine
```

### Apply migrations with Flyway

```bash
export FLYWAY_URL='jdbc:postgresql://127.0.0.1:5432/grimoji_test'
export FLYWAY_USER='grimoji'
export FLYWAY_PASSWORD='your-local-password'
export FLYWAY_CLEAN_DISABLED=true
export FLYWAY_VALIDATE_ON_MIGRATE=true
```

> From the `server/` folder:

```bash
flyway -locations=filesystem:migrations info
flyway -locations=filesystem:migrations migrate
```

### Export the test env vars

```bash
export TEST_DATABASE_URL=postgres://grimoji:grimoji@127.0.0.1:5432/grimoji_test
export JWT_SECRET=dev-secret
```

### Then run

```bash

# make sure you're in server folder

cd server

dart test
```

## Self-hosting

Public request path:

```bash
HTTPS → Nest edge (owns TLS for api.grimoji.io)
      → container :80 (our Caddy, plain HTTP)
      → dart_frog :8080
```

### Requirements

- Linux x86_64 server with `systemd` and root access
- **PostgreSQL 13+** reachable from the box **without TLS**
- **Caddy**
- **Flyway 13.15.0**
- **`A domain`** you control.

## Setup

### Connect to Server and update

```bash
ssh <you>@hackclub.app

mkdir -p ~/grimoji-server

apt update

apt install -y caddy
```

### Connect Domain To Your IP

> Don't forget to user your own domain :}

At your DNS provider, point the subdomain at the shared Nest ingress:

```bash
CNAME  api.grimoji.io  →  <username>.hackclub.app
```

Then add the domain in the Nest dashboard (target port `80`):

![Adding api.grimoji.io on port 80 in the domain form](assets/domain-add-form.png)

![api.grimoji.io successfully added to the container domains](assets/domain-added.png)

#### Confirm

```bash
dig +short api.grimoji.io
```

> `<username>.hackclub.app.` → `65.108.74.29` (the shared node, not your container's private IP)

### Wire Caddy

```bash
rm /etc/caddy/Caddyfile

nano /etc/caddy/Caddyfile
```

Paste [Caddyfile](./setup/Caddyfile) contents.

### Wire Server

```bash
nano /etc/systemd/system/grimoji-server.service
```

Paste [Service](./setup/grimoji-server.service) contents.

### Save it All

```bash
systemctl daemon-reload
systemctl enable grimoji-server
systemctl reload caddy
```

## Shipping to cloud

### Using Local Build

```bash
cd server && dart pub get && dart_frog build

dart compile exe build/bin/server.dart -o build/bin/server

> Remember to use your own username ;}

scp build/bin/server <username>@hackclub.app:~/grimoji-server/server.new
scp pubspec.yaml <username>@hackclub.app:~/grimoji-server/

ssh <username>@hackclub.app "mv -f ~/grimoji-server/server.new ~/grimoji-server/server && chmod +x ~/grimoji-server/server && systemctl restart grimoji-server"
```

### Using Release Artifact

![Artifact Screenshot](assets/artifacts-screenshot.png)

Download the latest `deploy.tar.gz` artifact and unzip

> For example

```bash
gh release download server-v0.0.3 --repo urGirlkiri/grimoji --pattern deploy.tar.gz
```

```bash
stage=$(mktemp -d ~/grimoji-server/staging.XXXXXXXX)

tar -xzf deploy.tar.gz -C "$stage"

flyway \
  -configFiles=/etc/grimoji/flyway.conf \
  -locations="filesystem:$stage/migrations" \
  migrate

chmod +x "$stage/build/bin/server"
mv -f "$stage/build/bin/server" ~/grimoji-server/server
mv -f "$stage/pubspec.yaml" ~/grimoji-server/pubspec.yaml
rm -rf "$stage"
```

### Reload service

```bash
systemctl restart grimoji-server
```

> Confirm

```bash
systemctl status grimoji-server
```

```text
grimoji-server.service - grimoji dart server
  Loaded: loaded (/etc/systemd/system/grimoji-server.service; enabled; preset: enabled)
  Active: active (running) since Tue 2026-12-22 09:45:04 UTC; 1min 49s ago
Invocation: ccb1086807f945ee91ae9b2116925213
Main PID: 8227 (dart:server)
   Tasks: 2 (limit: 308811)
  Memory: 4.6M (peak: 5.6M)
     CPU: 13ms
```

## Test Cloud Setup

```bash
curl -s localhost:80
curl https://api.grimoji.io
```

> `{"ok":true,"service":"grimoji","version":"x.x.x"}`

### If you see a `308` redirect loop to `https://api.grimoji.io`

The Caddyfile still has a domain block. The file must be only the bare `:80` block from [setup/Caddyfile](./setup/Caddyfile).

## Workflow Setup

### Add Secrets

```text
NEST_HOST = hackclub.app
NEST_USER = username
NEST_SSH_KEY = private key of a dedicated deploy keypair
```

### How to get SSH Key

#### Generate keypair

```bash
ssh-keygen -t ed25519 -f ~/.ssh/grimoji_deploy

cat ~/.ssh/grimoji_deploy  # copy this into the secret

cat ~/.ssh/grimoji_deploy.pub # copy this into Nest dashboard
```

#### Assert

```bash
ssh -i ~/.ssh/grimoji_deploy <username>@hackclub.app "echo connected"
```

> connected

### How to Run Workflow

Bump version in [pubspec](./pubspec.yaml), commit and push

![working release](assets/server-release.png)

## Install Postgres

```bash
apt install -y postgresql

sudo -u postgres psql -c "CREATE USER grimoji WITH PASSWORD 'pick-a-real-password';"

sudo -u postgres psql -c "CREATE DATABASE grimoji OWNER grimoji;"

sudo -u postgres psql -d grimoji -c "CREATE EXTENSION pgcrypto;"
```

```text
CREATE ROLE
CREATE DATABASE
CREATE EXTENSION
```

## Setup Environment Variables

### For local development

```bash
cp server/.env.example server/.env
```

Fill in `DATABASE_URL` and `JWT_SECRET` before starting the server.

> **Note** Process environment variables take precedence over `.env`

| Variable       | Purpose                                           | Where to configure                                          |
| -------------- | ------------------------------------------------- | ----------------------------------------------------------- |
| `DATABASE_URL` | Required PostgreSQL connection URL                | Local `server/.env`; production `/root/grimoji-server/.env` |
| `JWT_SECRET`   | Required server-only token signing secret         | Same environment files, or process environment              |
| `PORT`         | HTTP listener port, `8080` behind container Caddy | Production systemd unit                                     |
| `NEST_HOST`    | SSH gateway, `hackclub.app`                       | GitHub Actions repository secret                            |
| `NEST_USER`    | Nest username                                     | GitHub Actions repository secret                            |
| `NEST_SSH_KEY` | Dedicated deployment private key                  | GitHub Actions repository secret                            |

> **Note** Encode special characters inside credential; `DATABASE_URL`: for example, `@` in a password
> becomes `%40`. This is for the database connection string, flyway uses its separate `/etc/grimoji/flyway.conf` so
> put the literal database password in that file.

### For Nest

> **Note** Make sure you ssh into your server before running the following

```bash
echo 'DATABASE_URL=postgres://grimoji:<password>@localhost:5432/grimoji' >> /root/grimoji-server/.env

echo "JWT_SECRET=$(openssl rand -hex 32)" >> /root/grimoji-server/.env

chmod 600 /root/grimoji-server/.env

systemctl daemon-reload && systemctl restart grimoji-server
```

## Setup Flyway

### Download

```bash
cd /opt

wget https://github.com/flyway/flyway/releases/download/flyway-13.15.0/flyway-commandline-13.15.0-linux-x64.tar.gz
```

> You get something like

```text
HTTP request sent, awaiting response... 200 OK
Length: 378835526 (361M) [application/octet-stream]
Saving to: 'flyway-commandline-13.15.0-linux-x64.tar.gz'

flyway-commandline 100%[==============>] 361.29M  35.8MB/s    in 11s

2026-12-23 20:23:54 (33.2 MB/s) - 'flyway-commandline-13.15.0-linux-x64.tar.gz' saved [378835526/378835526]
```

### Extract

```bash
tar -xzf flyway-commandline-13.15.0-linux-x64.tar.gz

[[ -d "/opt/flyway-13.15.0/" ]] && echo "File exists" || echo "Not found"
```

> File exists

### Make it global and Verify

```bash
ln -s /opt/flyway-13.15.0/flyway /usr/local/bin/flyway

ls -l /usr/local/bin/flyway

flyway -v
```

> Flyway OSS Edition 13.15.0 by Redgate

### Check Db State

```bash
sudo -u postgres psql -d grimoji -c "SHOW server_encoding;"
sudo -u postgres psql -d grimoji -c "\dt public.*"
```

> UTF8

### If no UTF8

#### Create new db

```bash
sudo -u postgres createdb \
  --owner=grimoji \
  --encoding=UTF8 \
  --template=template0 \
  grimoji_utf8
```

> Verify

```bash
sudo -u postgres psql -d grimoji_utf8 -c "SHOW server_encoding;"
```

> UTF8

#### Delete old (optional)

```bash
sudo -u postgres dropdb grimoji
```

> Rename back to grimoji

```bash
systemctl stop grimoji-server

sudo -u postgres psql -d postgres \
  -c 'ALTER DATABASE grimoji_utf8 RENAME TO grimoji;'
```

> Verify

```bash
sudo -u postgres psql -d grimoji -c "SHOW server_encoding;"
```

> UTF8

## Configure Flyway

### Install

```bash
install -d -m 700 /etc/grimoji
nano /etc/grimoji/flyway.conf
```

> Paste

```bash
flyway.url=jdbc:postgresql://127.0.0.1:5432/grimoji
flyway.user=grimoji
flyway.password=YOUR_DATABASE_PASSWORD
flyway.defaultSchema=public
flyway.cleanDisabled=true
flyway.validateOnMigrate=true
```

> Protect it

```bash
chmod 600 /etc/grimoji/flyway.conf
```

### Test Migration

#### Copy to Nest

```bash
ssh kiri@hackclub.app "mkdir -p /root/grimoji-server/migrations"

scp server/migrations/V001__initial_schema.sql \
  kiri@hackclub.app:/root/grimoji-server/migrations/
```

> `V001__initial_s 100%  592     1.5KB/s   00:00`
> **Note:** this might look diff, if we have more migrations

#### Run preview

```bash
flyway \
  -configFiles=/etc/grimoji/flyway.conf \
  -locations=filesystem:/root/grimoji-server/migrations \
  info
```

```text
Database: jdbc:postgresql:******** (PostgreSQL 17.7)
Schema history table "public"."flyway_schema_history" does not exist yet
Schema version: << Empty Schema >>

+-----------+---------+----------------+------+--------------+---------+----------+
| Category  | Version | Description    | Type | Installed On | State   | Undoable |
+-----------+---------+----------------+------+--------------+---------+----------+
| Versioned | 001     | initial schema | SQL  |              | Pending | No       |
+-----------+---------+----------------+------+--------------+---------+----------+
```

#### Apply

```bash
flyway \
  -configFiles=/etc/grimoji/flyway.conf \
  -locations=filesystem:/root/grimoji-server/migrations \
  migrate
```

```text
Environment: default
Database: jdbc:postgresql:******** (PostgreSQL 17.7)
Schema history table "public"."flyway_schema_history" does not exist yet
Successfully validated 1 migration (execution time 00:00.011s)
Creating Schema History table "public"."flyway_schema_history" ...
Current version of schema "public": << Empty Schema >>
Migrating schema "public" to version "001 - initial schema"
Successfully applied 1 migration to schema "public", now at version v001 (execution time 00:00.008s)
```

#### Verify config

```bash
flyway \
  -configFiles=/etc/grimoji/flyway.conf \
  -locations=filesystem:/root/grimoji-server/migrations \
  info
```

```text
Environment: default
Database: jdbc:postgresql:******** (PostgreSQL 17.7)
Schema version: 001

+-----------+---------+----------------+------+---------------------+---------+----------+
| Category  | Version | Description    | Type | Installed On        | State   | Undoable |
+-----------+---------+----------------+------+---------------------+---------+----------+
| Versioned | 001     | initial schema | SQL  | 2026-12-23 21:13:36 | Success | No       |
+-----------+---------+----------------+------+---------------------+---------+----------+
```

## Trigger Workflow

> Just bump version in [pubspec](./pubspec.yaml), commit and push. Expect something like below.

![Successful server deployment](assets/server-deploy-success.png)

![Flyway reports no pending migrations](assets/flyway-deploy-validation.png)

[dart_frog_lint_badge]: https://img.shields.io/badge/style-dart_frog_lint-1DF9D2.svg
[dart_frog_lint_link]: https://pub.dev/packages/dart_frog_lint
[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://opensource.org/licenses/MIT
