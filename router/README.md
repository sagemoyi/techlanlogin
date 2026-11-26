# Router Dr.COM Auto Login

This directory contains a BusyBox-compatible shell implementation for Dr.COM / EPortal campus auto-login on SSH-unlocked stock routers.

It is useful when the campus network session belongs to the router and you do not want to keep a Windows laptop running just to submit the portal login.

## Files

- `drcom-router-login.sh` — router-side login script.
- `run-router-login.sh` — cron wrapper that captures shell errors and boot diagnostics.
- `router-config.example` — sanitized config template.

## Install

Copy files to the router:

```sh
mkdir -p /data/campus-login
cp drcom-router-login.sh /data/campus-login/login.sh
cp run-router-login.sh /data/campus-login/run.sh
cp router-config.example /data/campus-login/config
chmod 700 /data/campus-login/login.sh
chmod 700 /data/campus-login/run.sh
chmod 600 /data/campus-login/config
```

Edit `/data/campus-login/config` and fill:

- `PORTAL_PAGE`
- `LOGIN_BASE`
- `USERNAME`
- `PASSWORD`
- `ISP`

Then add cron:

```sh
echo '*/1 * * * * /data/campus-login/run.sh >/dev/null 2>&1' >> /etc/crontabs/root
/etc/init.d/cron restart 2>/dev/null || /etc/init.d/crond restart
```

## Behavior

Every minute the script:

1. Checks `CHECK_URL`.
2. If online, exits without submitting credentials.
3. If offline, fetches the portal page and extracts client IP/MAC hints.
4. Sends the Dr.COM JSONP login request.
5. Writes diagnostic logs to `/data/campus-login/campus-login.log`.

Logs rotate at 512 KiB and retain three older files (`campus-login.log.1` through
`campus-login.log.3`), for about 2 MiB total. Set `MAX_LOG_BYTES` and `LOG_BACKUPS`
(a positive integer) in the config to adjust retention. Each run records the boot ID
and uptime because the router's wall clock may jump after Internet time sync.
Portal replies are recorded even when the JSONP response has no final newline.

The wrapper also records exit codes and shell errors in `runtime.log`, retaining
one rotated file at 256 KiB (about 512 KiB total). During the first 15 minutes
after boot, it records IPv4 addresses, routes, the portal root page's status marker,
and an independent HTTPS probe before each login-script run. These probes only
observe connectivity and do not change the original script's login decisions.
HTTPS failures before clock synchronization may be certificate-time errors;
interpret them together with the other evidence. Neither probe logs credentials.

Read recent diagnostics with:

```sh
tail -n 100 /data/campus-login/campus-login.log
tail -n 100 /data/campus-login/runtime.log
ls -lh /data/campus-login/campus-login.log*
```

The password is not written to the log and curl uses a temporary config file so the password is not exposed in process arguments.

## How to adapt to your campus

Use browser DevTools → Network → Preserve log, log in once manually, and find the request similar to:

```text
/eportal/portal/login?callback=...&login_method=1&user_account=...&user_password=...
```

Match the observed values in `router-config.example`, especially:

- `LOGIN_BASE`
- `ACCOUNT_PREFIX`
- `ISP`
- `JS_VERSION`
