# Grimoji Server

[![style: dart frog lint][dart_frog_lint_badge]][dart_frog_lint_link]
[![License: MIT][license_badge]][license_link]
[![Powered by Dart Frog](https://img.shields.io/endpoint?url=https://tinyurl.com/dartfrog-badge)](https://dart-frog.dev)

The backend server that powers [Grimoji](../README.md)

Public request path:

```bash
HTTPS → Nest edge (owns TLS for api.grimoji.io)
      → container :80 (our Caddy, plain HTTP)
      → dart_frog :8080
```

## Running

```bash
cd server

dart pub get

dart_frog dev

### Test

curl http://localhost:8080
```

> `{"ok":true,"service":"grimoji","version":"x.x.x"}`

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

### Test

```bash
curl -s localhost:80
curl https://api.grimoji.io
```

> `{"ok":true,"service":"grimoji","version":"x.x.x"}`

#### If you see a `308` redirect loop to `https://api.grimoji.io`

The Caddyfile still has a domain block. The file must be only the bare `:80` block from [setup/Caddyfile](./setup/Caddyfile).

## Ship to cloud

> Remember to use your own username ;}

```bash
cd server && dart pub get && dart_frog build

dart compile exe build/bin/server.dart -o build/bin/server

scp build/bin/server <username>@hackclub.app:~/grimoji-server/server.new
scp pubspec.yaml <username>@hackclub.app:~/grimoji-server/

ssh <username>@hackclub.app "mv -f ~/grimoji-server/server.new ~/grimoji-server/server && chmod +x ~/grimoji-server/server && systemctl restart grimoji-server"
```

> Reload service

`systemctl restart grimoji-server`

> Confirm

`systemctl status grimoji-server`

> - grimoji-server.service - grimoji dart server
>
>   Loaded: loaded (/etc/systemd/system/grimoji-server.service; enabled; preset: enabled)
>
>   Active: active (running) since Tue 2026-12-22 09:45:04 UTC; 1min 49s ago
>
> Invocation: ccb1086807f945ee91ae9b2116925213
>
> Main PID: 8227 (dart:server)
>
> Tasks: 2 (limit: 308811)
>
> Memory: 4.6M (peak: 5.6M)
>
> CPU: 13ms

## Test Cloud Setup

```bash
curl -v https://api.grimoji.io
```

> `{"ok":true,"service":"grimoji","version":"0.0.1"}`

## Workflow Setup

### Add Secrets

NEST_HOST = hackclub.app
NEST_USER = username
NEST_SSH_KEY = private key of a dedicated deploy keypair

### How to get SSH Key

#### Generate keypair

```bash
ssh-keygen -t edXXXXX -f ~/.ssh/grimoji_deploy

cat ~/.ssh/grimoji_deploy  # copy this into the secret

cat ~/.ssh/grimoji_deploy.pub # copy this into Nest dashboard
```

#### Assert

```bash
ssh -i ~/.ssh/grimoji_deploy <username@hackclub.app> "echo connected"
```

> connected

### How to Run Workflow

Bump version in [pubspec](./pubspec.yaml), commit and push

![working release](assets/server-release.png)

## Install PostGres

```bash

apt install -y postgresql

sudo -u postgres psql -c "CREATE USER grimoji WITH PASSWORD 'pick-a-real-password';"

sudo -u postgres psql -c "CREATE DATABASE grimoji OWNER grimoji;"

sudo -u postgres psql -d grimoji -c "CREATE EXTENSION pgcrypto;"
```

> CREATE ROLE

CREATE DATABASE

CREATE EXTENSION

## Setup Environment Variables

```bash
echo 'DATABASE_URL=postgres://grimoji:grandma.@localhost:5432/grimoji' >> /root/grimoji-server/.env

echo "JWT_SECRET=$(openssl rand -hex 32)" >> /root/grimoji-server/.env

systemctl daemon-reload && systemctl restart grimoji-server
```

> [dart_frog_lint_badge]: https://img.shields.io/badge/style-dart_frog_lint-1DF9D2.svg
> [dart_frog_lint_link]: https://pub.dev/packages/dart_frog_lint
> [license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
> [license_link]: https://opensource.org/licenses/MIT
