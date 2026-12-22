# Grimoji Server

[![style: dart frog lint][dart_frog_lint_badge]][dart_frog_lint_link]
[![License: MIT][license_badge]][license_link]
[![Powered by Dart Frog](https://img.shields.io/endpoint?url=https://tinyurl.com/dartfrog-badge)](https://dart-frog.dev)

The backend server that powers [Grimoji](../README.md)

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

mkdir -p ~/grimoji-server ~/.config/systemd/user

apt update

apt install -y caddy

```

### Connect Domain To Your IP

> Don't forget to user your own domain :}

![Adding api.grimoji.io on port 80 in the domain form](assets/domain-add-form.png)

![api.grimoji.io successfully added to the container domains](assets/domain-added.png)

#### Confirm

```bash
dig +short api.grimoji.io
```

> `10.x.x.x`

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
curl -I http://api.grimoji.io
```

> HTTP/1.1 308 Permanent Redirect
> Connection: close
> Location: <https://api.grimoji.io/>
> Server: Caddy
> Date: Tue, 22 Dec 2026 09:29:58 GMT

```bash
curl -I https://api.grimoji.io
```

> HTTP/2 308
> alt-svc: h3=":443"; ma=2592000
> date: Tue, 22 Dec 2026 09:32:35 GMT
> location: <https://api.grimoji.io/>
> server: Caddy
> via: 1.1 Caddy
> content-length: 0

## Ship to cloud

> Remember to use your own username ;}

```bash
cd server && dart pub get && dart_frog build

dart compile exe build/bin/server.dart -o build/bin/server

scp build/bin/server <username>@hackclub.app:~/grimoji-server/server

ssh <username>@hackclub.app "chmod +x ~/grimoji-server/server"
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

[dart_frog_lint_badge]: https://img.shields.io/badge/style-dart_frog_lint-1DF9D2.svg
[dart_frog_lint_link]: https://pub.dev/packages/dart_frog_lint
[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://opensource.org/licenses/MIT
