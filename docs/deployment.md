# Deployment

The app runs without Docker in its own Proxmox container. Caddy on another machine terminates HTTPS and proxies to it.

```
phone ──HTTPS──> Caddy ──HTTP──> 192.168.0.171:3000 (Puma with Solid Queue)
```

Replace everything in `<angle brackets>`. Each block says where it runs.

## 1. Create the container

**Proxmox host.** Find the current Debian 13 template and download it:

```sh
pveam update
pveam available --section system | grep debian-13
pveam download local <debian-13-standard_…_amd64.tar.zst>
```

Put your Mac's public key (`cat ~/.ssh/id_ed25519.pub` there) into a file on the Proxmox host, for example `/root/mac.pub`. Then:

```sh
pct create <171> local:vztmpl/<debian-13-standard_…_amd64.tar.zst> \
  --hostname workout --unprivileged 1 --features nesting=1 \
  --cores 2 --memory 2048 --swap 512 --rootfs <local-lvm>:8 \
  --net0 name=eth0,bridge=<vmbr0>,ip=192.168.0.171/24,gw=<192.168.0.1> \
  --nameserver <192.168.0.1> --timezone host \
  --ssh-public-keys /root/mac.pub --onboot 1 --start 1
```

Adapt the container ID (`171`, must be free), storage (`local-lvm`), bridge, gateway, DNS server and the `/24`. Keep `192.168.0.171` out of the router's DHCP range.

`nesting=1` is needed: without it, systemd in Debian 13 can't isolate services.

In the web UI instead: **Create CT** → hostname `workout`, *Unprivileged* and *Nesting* ticked, paste the SSH key → Debian 13 template → disk 8 GB → 2 cores → 2048 MB → static IPv4 `192.168.0.171/24` with gateway. Afterwards **Options → Start at boot**.

## 2. Set up the server

**Mac**, in the checkout. `CADDY_IP` is the address Caddy connects from:

```sh
ssh root@192.168.0.171 'CADDY_IP=<192.168.0.x> bash -s' -- "$(cat ~/.ssh/id_ed25519.pub)" < bin/setup-server
```

This takes a few minutes and can be repeated. It installs prebuilt Ruby from [Fullstaq Ruby](https://github.com/fullstaq-ruby/server-edition), so nothing is compiled except a few gems later. The secrets are made on the server, in `/etc/workout.env`.

With `CADDY_IP`, a firewall rule closes port 3000 to everything but Caddy. Don't leave it out: the app believes the proxy headers of whoever connects, so anybody in the network could fake their address and get around the sign-in rate limit. The rule replaces `/etc/nftables.conf`.

## 3. First deploy

**Mac**, in the checkout with `main`:

```sh
bin/deploy
```

It creates the databases and adds the exercise library.

## 4. First account

**Mac.** The account command is in the [README](../README.md). Run it on the server through `workout`, which sets the app's user, directory, Ruby and environment:

```sh
ssh -t root@192.168.0.171 workout bin/rails users:create
```

## 5. DNS and certificate

Where the app has to work decides this:

| | DNS for `workout.kerkloh.com` | Certificate |
| --- | --- | --- |
| **From the internet** (gym) | your public address; router forwards 80 and 443 to Caddy | automatic, nothing to do |
| **At home and by VPN** (gym) | Caddy's LAN address, at your DNS provider or in the router | DNS-01, see below |

The gym needs one of the two: public access or a VPN on the phone. With public access, the sign-in page is open to everyone, so use a long password. If the router can't reach its own public address from inside, add a local DNS entry that points to Caddy's LAN address.

Without public access Let's Encrypt can't reach Caddy, so the certificate has to come through DNS. That needs a Caddy build with the [module for your DNS provider](https://caddyserver.com/docs/automatic-https#dns-challenge) and an API token. The alternative is `tls internal`, but then every phone has to trust Caddy's own root certificate.

## 6. Caddy

**Caddy server**, in the Caddyfile (usually `/etc/caddy/Caddyfile`):

```caddyfile
workout.kerkloh.com {
	encode zstd gzip
	reverse_proxy 192.168.0.171:3000
}
```

For DNS-01, add this inside the block. Some providers take different options, see the module's page:

```caddyfile
	tls {
		dns <provider> <token>
	}
```

Then:

```sh
caddy validate --config /etc/caddy/Caddyfile
systemctl reload caddy
```

Caddy passes on the host and sets the `X-Forwarded-*` headers by itself. `encode` compresses, which the app doesn't do. If there is another proxy in front of Caddy, set [`trusted_proxies`](https://caddyserver.com/docs/caddyfile/options#trusted-proxies), or all visitors share one address and one rate limit.

## 7. Check

**Mac:**

```sh
curl -i https://workout.kerkloh.com/up                  # 200
curl -m 3 http://192.168.0.171:3000/up                  # times out: only Caddy gets through
ssh root@192.168.0.171 systemctl status workout
```

Then sign in on the phone and add the app to the home screen.

## Updates

**App**, on the **Mac**: commit or merge to `main`, then `bin/deploy`. It

1. builds the new release next to the running one. If gems or assets fail, nothing has changed.
2. stops the app, backs up the databases, migrates and starts the new release. The app is down for a few seconds.
3. asks `/up`. If the migration, the start or this check fails, it shows why, puts the previous release and databases back, and exits with an error. Anything saved in the seconds since the backup is lost then.

It keeps 5 releases and 10 backups.

**System**, on the **container**: `apt update && apt upgrade`.

**Ruby**: change `.ruby-version` and `RUBY_VERSION` in `bin/setup-server`, repeat step 2, then deploy. Rollbacks across the change work, because the old Ruby stays installed.

## Rollback

Without a migration in between, `git revert` and `bin/deploy` is the simplest way. To go back at once, or to undo a migration:

**Mac:** `ssh workout@192.168.0.171`, then in the **container**:

```sh
ls releases backups        # a backup is named after the release it was made for, so it holds the state before it
readlink current

sudo systemctl stop workout.service
ln -sfn /srv/workout/releases/<previous release> current

# Only if the bad release migrated. This loses everything saved since that deploy.
for name in production production_queue; do
  rm -f storage/$name.sqlite3-wal storage/$name.sqlite3-shm
  cp backups/<bad release>/$name.sqlite3 storage/$name.sqlite3
done

sudo systemctl start workout.service
```

Revert the commit on `main` too, or the next deploy brings it back.

## Backups and restore

All data is in `/srv/workout/storage`. `production.sqlite3` is the one that matters; the queue, cache and cable databases can be lost. The backups of `bin/deploy` are on the same disk and only made on deploys, so set up a second kind:

- **Proxmox**: **Datacenter → Backup**, a daily job for this container, ideally to another disk. By hand on the **Proxmox host**: `vzdump <171> --mode snapshot --storage <storage>`. It brings back the whole container, including the secrets.
- **A copy on the Mac.** Never use `cp` on the database of a running app:

  ```sh
  ssh workout@192.168.0.171 "sqlite3 storage/production.sqlite3 \"VACUUM INTO 'copy.sqlite3'\""
  scp workout@192.168.0.171:copy.sqlite3 workout-$(date +%F).sqlite3
  ssh workout@192.168.0.171 rm copy.sqlite3
  ```

To restore such a copy, on the **Mac**:

```sh
scp <copy>.sqlite3 workout@192.168.0.171:restore.sqlite3
ssh workout@192.168.0.171 'sudo systemctl stop workout.service &&
  rm -f storage/production.sqlite3-wal storage/production.sqlite3-shm &&
  mv restore.sqlite3 storage/production.sqlite3 &&
  sudo systemctl start workout.service'
```

If the copy is older than the last migration, run `bin/deploy` afterwards. It migrates.

## Logs and console

**Mac:**

```sh
ssh root@192.168.0.171 journalctl -u workout -f
ssh -t root@192.168.0.171 workout bin/rails console
```

Settings are in `/etc/workout.env`: `APP_HOST`, `SECRET_KEY_BASE`, and optionally `RAILS_LOG_LEVEL`. Run `systemctl restart workout` in the container after a change.

## Forgotten password

The app has no mail server, so its reset emails don't arrive. Set a new password with the account command from the [README](../README.md), like in step 4.

## Common failures

| Symptom | Reason |
| --- | --- |
| `Permission denied (publickey)` in `bin/deploy` | Step 2 ran with another key. Repeat it with the right one. |
| `workout.service` fails with `226/NAMESPACE`, or other services with `243/CREDENTIALS` | `nesting=1` is missing: `pct set <171> --features nesting=1` on the Proxmox host, then restart the container. |
| 403 with an empty page, `Blocked hosts` in the log | The host isn't `APP_HOST` in `/etc/workout.env`. |
| 502 from Caddy | The app is down (see the logs), or Caddy's address isn't `CADDY_IP`: repeat step 2 with the right one. |
| No certificate | Ports 80 and 443 aren't reachable from the internet, or DNS doesn't point there yet. `journalctl -u caddy` says which. |
| `The server has no ruby-…` | See Ruby under [Updates](#updates). |
| `Another deploy is running` after an interrupted one | It is still finishing or putting things back. Wait a minute. |
