# Deployment

How Titik Bogor runs on its server, and what to type to set it up, update it and fix it.
Everything here was written for one small Ubuntu server (1 vCPU, 2 GB RAM) and a domain name.
The same files work on any Linux server that has Docker.

## What runs where

One server, five containers, started by Docker Compose from the `deploy/` folder.

| Container | What it does |
|---|---|
| `web` | Caddy. Gets and renews the https certificate, serves static files, hands PHP requests to `app` |
| `app` | PHP-FPM: the API (`/api/v1`), the admin panel (`/admin`), the docs (`/docs`), the privacy page (`/privacy`) |
| `worker` | The queue worker: sends pushes and announcements |
| `scheduler` | Runs the nightly jobs (`data:prune`, `points:check`) and `routing:check --probe` every three hours |
| `db` | PostgreSQL 17 with PostGIS. Not reachable from the internet, only from the other containers |

Files on the server (the user is `titikbogor`):

| Path | What |
|---|---|
| `~/titik-bogor` | The code, cloned from GitHub |
| `~/titik-bogor/deploy/.env` | The server's settings and passwords. Never committed, never pasted in a chat |
| `~/backups` | Database backups |
| Docker volumes | `pgdata` (the database), `storage` (Laravel's storage folder), `caddy_data` (the certificate) |

Why there is no `TRUSTED_PROXIES` setting: Caddy talks to PHP directly (FastCGI), so Laravel sees the
visitor's real IP address and knows the connection is https. Set it only if a proxy such as
Cloudflare is ever put in front of Caddy.

## 1. Prepare a new server (once)

Ubuntu 24.04, logged in with SSH as a normal user (not root).

```bash
# updates and 2 GB of swap (building the image needs more memory than 2 GB at its peak)
sudo apt-get update && sudo apt-get -y upgrade
sudo timedatectl set-timezone Asia/Jakarta
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

# firewall: SSH, http, https
sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw allow 443/tcp && sudo ufw allow 443/udp
sudo ufw --force enable
```

Then install Docker from Docker's own repository (https://docs.docker.com/engine/install/ubuntu/),
run `sudo usermod -aG docker $USER`, and log in again.

The server reads the code from GitHub with a read-only **deploy key**:

```bash
ssh-keygen -t ed25519 -C "titik-bogor-server-deploy" -f ~/.ssh/github_deploy -N ""
cat ~/.ssh/github_deploy.pub     # GitHub: repo Settings > Deploy keys > Add (write access OFF)
printf 'Host github.com\n  IdentityFile ~/.ssh/github_deploy\n  IdentitiesOnly yes\n' >> ~/.ssh/config
chmod 600 ~/.ssh/config
ssh -T git@github.com
```

The domain needs an **A record** pointing to the server's IP address. With DuckDNS, set the IP on
https://www.duckdns.org. Check it with `nslookup your-domain` before the first deploy: Caddy can only get its
certificate when the name already points to the server.

## 2. First deploy

```bash
cd ~
git clone git@github.com:YOUR-GITHUB-NAME/titik-bogor.git
cd titik-bogor/deploy
bash make-env.sh               # asks for the domain; makes .env with a new app key and database password
nano .env                      # fill in CONTACT_EMAIL and ORS_API_KEY (Ctrl+O, Enter, Ctrl+X to save)
bash deploy.sh                 # builds and starts everything; the first build takes several minutes
```

Then, still in `~/titik-bogor/deploy`:

```bash
# the four categories and the badges (safe to run again; it never switches a badge on or off)
docker compose exec -u www-data app php artisan db:seed --force

# the cafes (from backend/database/data/cafes.csv)
docker compose exec -u www-data app php artisan cafes:import

# your admin account; it asks for the password. Use a real email address, not an example one.
docker compose exec -u www-data app php artisan app:create-admin --name="Your Name" --username=your_username --email=you@your-domain.com

# the go-live check: it must end with "Ready"
docker compose exec -u www-data app php artisan security:check
```

Check from your own computer:

- `https://YOUR-DOMAIN/api/v1/health` shows `{"data":{"status":"ok"}}`
- `https://YOUR-DOMAIN/privacy` shows the privacy policy (this is the link for Google Play)
- `https://YOUR-DOMAIN/admin` shows the admin sign-in

Nightly database backup at 02:15:

```bash
mkdir -p ~/backups
(crontab -l 2>/dev/null; echo "15 2 * * * bash $HOME/titik-bogor/deploy/backup.sh >> $HOME/backups/backup.log 2>&1") | crontab -
bash ~/titik-bogor/deploy/backup.sh      # try it once now
```

## 3. Everyday

Always from `~/titik-bogor/deploy`.

| Task | Command |
|---|---|
| Put the latest `main` live | `bash deploy.sh` |
| See what runs | `docker compose ps` |
| Watch the logs | `docker compose logs -f --tail=100 app` (or `web`, `worker`, `scheduler`, `db`) |
| Restart one thing | `docker compose restart worker` |
| Run an artisan command | `docker compose exec -u www-data app php artisan ...` |
| Take the API offline for a moment | `docker compose exec -u www-data app php artisan down`, then `... up` |
| Free disk space from old images | `docker image prune -f` |
| Update the server's system | `sudo apt-get update && sudo apt-get -y upgrade`, and `sudo reboot` now and then |

Always use `-u www-data` with artisan. Without it, files are created as root and the app can no longer write to them.

The containers restart by themselves after a reboot.

### Backups

`bash backup.sh` writes `~/backups/titik-bogor-DATE.dump` and removes copies older than 14 days.
A backup that only lives on the server is lost together with the server, so copy them to your computer now and then
(from PowerShell on your PC):

```powershell
scp "titik:backups/*.dump" C:\Dev\backups\
```

Restore into the running database (this replaces what is in it):

```bash
docker compose exec -T db sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists --no-owner' < ~/backups/FILE.dump
```

### Send email (verification and "forgot password" codes)

The app emails a 6-digit code when somebody signs up or forgets their password. The plain way that needs no own domain is Gmail:

1. Make a new Gmail account just for the app (for example `titikbogor.app@gmail.com`). Do not use your personal one.
2. In that account turn on 2-Step Verification, then make an app password (Google Account, Security, 2-Step Verification, App passwords). Google shows 16 letters once. Treat it like a password: it never goes in git or in a chat.
3. On the server:
   ```bash
   cd ~/titik-bogor/deploy
   nano .env
   ```
   Fill in `MAIL_USERNAME` (the Gmail address), `MAIL_PASSWORD` (the 16 letters, without spaces) and `MAIL_FROM_ADDRESS` (the same Gmail address). Save with Ctrl+O, Enter, Ctrl+X.
4. Restart, so the app and the queue worker read the new settings, and send yourself a test:
   ```bash
   docker compose up -d --force-recreate app worker
   docker compose exec -u www-data app php artisan mail:test you@example.com
   ```
   It must end with "Sent". Check the inbox and the spam folder.

Gmail allows about 500 emails a day for a normal account, which is plenty for now. Move to a real mail service on your own domain before many people use the app (see the backlog).

If `mail:test` says the connection failed, the server may block outgoing mail ports: tell me the exact message.

### Switch on push notifications

1. Copy the Firebase service account file to the server (from PowerShell on your PC):
   `scp C:\path\to\firebase-credentials.json titik:firebase-credentials.json`
2. On the server, from `deploy/`:
   ```bash
   docker compose cp ~/firebase-credentials.json app:/var/www/html/storage/app/firebase-credentials.json
   docker compose exec app chown www-data:www-data /var/www/html/storage/app/firebase-credentials.json
   shred -u ~/firebase-credentials.json
   ```
3. In `.env` set `PUSH_ENABLED=true`, then `docker compose up -d --force-recreate app worker scheduler`.

The file lives in the `storage` volume, so it survives deploys.

### Change the domain

Point the new name's DNS record to the server, change `APP_DOMAIN` and `APP_URL` in `.env`, run `bash deploy.sh`.
The mobile app has the address built in, so it needs a new release build too.

## 4. When something is wrong

| What you see | Look at |
|---|---|
| The browser says the connection is not secure, or `web` keeps restarting | `docker compose logs web`. Almost always the domain does not point to this server yet (`nslookup`), or ports 80/443 are closed (ufw and the provider's firewall) |
| 502 or 500 on every page | `docker compose logs app` and `docker compose ps` |
| `security:check` fails | It prints what to change; edit `.env`, then `docker compose up -d --force-recreate app` |
| Admin page has no styling | `docker compose exec app ls public/css/filament`. If it is empty, rebuild: `docker compose build --no-cache app web` |
| Pushes or announcements never leave | `docker compose logs worker`; jobs that failed: `docker compose exec -u www-data app php artisan queue:failed` |
| Build is killed or the server freezes | Not enough memory. Check swap with `free -h` |
| `permission denied` for docker | You are not in the docker group yet: `sudo usermod -aG docker $USER`, then log in again |

## 5. Not covered yet

- Watching the server from outside (for example a free uptime monitor on `/up`).
- Keeping backups somewhere other than the server and your computer.
- Moving from a free DuckDNS name to a domain of your own before a public Play Store release.
