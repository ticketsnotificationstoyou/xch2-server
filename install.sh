#!/usr/bin/env bash
# XCH2 Server installer for Ubuntu 22.04+ and Debian 12+.
#
#   sudo bash install.sh                     install or update
#   sudo bash install.sh --uninstall         remove everything
#
# Options:
#   --domain vpn.example.com    domain of this server
#   --port 8443                 another port, when 443 is taken by a website; needs its certificate
#   --cert FILE --cert-key FILE certificate of the website; by default it is found by itself
#   --name "Home"               server name shown in the app
#   --lang en|ru                language of messages
#   --yes                       no questions
set -euo pipefail

REPO="${XCH2_REPO:-ticketsnotificationstoyou/xch2-server}"
BIN=/usr/local/bin/xch2
CONFIG=/etc/xch2
DATA=/var/lib/xch2
UNIT=/etc/systemd/system/xch2.service
SYSCTL=/etc/sysctl.d/90-xch2.conf

DOMAIN="" PORT="" CERT="" CERT_KEY="" NAME="" LANGUAGE="" YES=no ACTION=install
while [ $# -gt 0 ]; do
  case "$1" in
    --domain) DOMAIN="${2:-}"; shift 2 ;;
    --port) PORT="${2:-}"; shift 2 ;;
    --cert) CERT="${2:-}"; shift 2 ;;
    --cert-key) CERT_KEY="${2:-}"; shift 2 ;;
    --name) NAME="${2:-}"; shift 2 ;;
    --lang) LANGUAGE="${2:-}"; shift 2 ;;
    --yes) YES=yes; shift ;;
    --uninstall) ACTION=uninstall; shift ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

t() { if [ "$LANGUAGE" = ru ]; then echo "$2"; else echo "$1"; fi; }
step() { printf '\n\033[1m%s\033[0m\n' "$(t "$1" "$2")"; }
stop() { printf '\n\033[31m%s\033[0m\n' "$(t "$1" "$2")" >&2; exit 1; }
# Questions come from the terminal, so "curl … | bash" works too.
ask() { local answer=""; read -r -p "$1 " answer </dev/tty || true; echo "$answer"; }

if [ -z "$LANGUAGE" ] && [ -r $CONFIG/xch2.env ]; then
  LANGUAGE=$(sed -n 's/^XCH_LANG=//p' $CONFIG/xch2.env)
fi
if [ -z "$LANGUAGE" ] && [ "$YES" = no ]; then
  case "$(ask "Language / Язык: 1 — English, 2 — Русский [1]:")" in 2*) LANGUAGE=ru ;; esac
fi
[ "$LANGUAGE" = ru ] || LANGUAGE=en

[ "$(id -u)" = 0 ] || stop "Run it as root: sudo bash install.sh" "Запустите от root: sudo bash install.sh"

# --- Removal ---

if [ "$ACTION" = uninstall ]; then
  if [ "$YES" = no ]; then
    answer=$(ask "$(t "Remove XCH2 Server with all its keys? All links will stop working. [y/N]" "Удалить XCH2 Server со всеми ключами? Все ссылки перестанут работать. [y/N]")")
    case "$answer" in y|Y|yes|д|Д|да) ;; *) stop "Cancelled, nothing changed." "Отменено, ничего не изменено." ;; esac
  fi
  systemctl disable --now xch2 2>/dev/null || true
  rm -f "$UNIT" "$BIN" "$SYSCTL" /etc/modules-load.d/xch2.conf
  rm -rf "${CONFIG:?}" "${DATA:?}"
  systemctl daemon-reload
  step "XCH2 Server has been removed." "XCH2 Server удалён."
  exit 0
fi

# --- Checks ---

UPDATE=no; [ -r $CONFIG/xch2.env ] && UPDATE=yes

{ command -v apt-get && command -v systemctl; } >/dev/null ||
  stop "Ubuntu 22.04+ or Debian 12+ is needed." "Нужна Ubuntu 22.04+ или Debian 12+."
case "$(uname -m)" in
  x86_64) ARCH=amd64 ;;
  aarch64) ARCH=arm64 ;;
  *) stop "This processor is not supported: $(uname -m)" "Этот процессор не поддерживается: $(uname -m)" ;;
esac
[ -c /dev/net/tun ] || stop "This server has no /dev/net/tun: the hosting does not allow VPN. Choose a KVM plan." \
                            "На сервере нет /dev/net/tun: хостинг не разрешает VPN. Нужен тариф KVM."

step "1/4  Packages" "1/4  Пакеты"
missing=""
for p in iptables iproute2 ca-certificates curl openssl; do dpkg -s $p >/dev/null 2>&1 || missing="$missing $p"; done
if [ -n "$missing" ]; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  # shellcheck disable=SC2086
  apt-get install -y -qq $missing >/dev/null
fi
echo "ok"

# Who listens on a TCP port, empty if nobody.
listener() { ss -Hltnp "sport = :$1" | head -1 | grep -o '"[^"]*"' | head -1 | tr -d '"' || true; }
is_busy() { [ -n "$(ss -Hltn "sport = :$1")" ]; }

# A certbot certificate for the domain, if this server already has one.
find_certificate() {
  local c
  for c in /etc/letsencrypt/live/*/fullchain.pem; do
    [ -f "$c" ] || continue
    if openssl x509 -in "$c" -noout -checkend 86400 >/dev/null 2>&1 &&
       [[ $(openssl x509 -in "$c" -noout -checkhost "$1" 2>/dev/null) == *"does match"* ]]; then
      CERT="$c" CERT_KEY="${c%fullchain.pem}privkey.pem"
      return 0
    fi
  done
  return 1
}

if [ $UPDATE = no ]; then
  step "2/4  Address" "2/4  Адрес"

  # The address this server is seen by from outside.
  ADDRESS=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p')
  case "$ADDRESS" in
    ""|10.*|192.168.*|172.1[6-9].*|172.2[0-9].*|172.3[01].*|100.*)
      ADDRESS=$(curl -4fsS --max-time 10 https://checkip.amazonaws.com || echo "") ;;
  esac

  # Port 443 belongs to a website: work next to it on another port, with its certificate.
  if [ -z "$PORT" ] && is_busy 443; then
    t "Port 443 is used by: $(listener 443). XCH2 will work next to it on another port, with the certificate of your website." \
      "Порт 443 занимает: $(listener 443). XCH2 будет работать рядом на другом порту, с сертификатом вашего сайта."
    [ "$YES" = yes ] || PORT=$(ask "$(t "Port for XCH2 [8443]:" "Порт для XCH2 [8443]:")")
    PORT="${PORT:-8443}"
  fi
  PORT="${PORT:-443}"
  case "$PORT" in *[!0-9]*) stop "The port must be a number: $PORT" "Порт должен быть числом: $PORT" ;; esac
  ! is_busy "$PORT" || stop "Port $PORT is already used by: $(listener "$PORT")" "Порт $PORT уже занимает: $(listener "$PORT")"

  if [ -z "$DOMAIN" ] && [ "$YES" = no ]; then
    if [ "$PORT" = 443 ]; then
      t "Create an A record for your domain that points to ${ADDRESS:-this server}, for example vpn.example.com." \
        "Создайте для домена запись A, которая ведёт на ${ADDRESS:-этот сервер}, например vpn.example.com."
      DOMAIN=$(ask "$(t "Domain of this server:" "Домен этого сервера:")")
    else
      DOMAIN=$(ask "$(t "Domain of your website:" "Домен вашего сайта:")")
    fi
  fi
  while :; do
    DOMAIN=$(echo "$DOMAIN" | tr '[:upper:]' '[:lower:]' | sed -E 's#^https?://##; s#[/ ].*$##')
    [ -n "$DOMAIN" ] || stop "A domain is needed: --domain vpn.example.com" "Нужен домен: --domain vpn.example.com"
    FOUND=$(getent ahostsv4 "$DOMAIN" | awk 'NR==1{print $1}' || true)
    if [ -z "$ADDRESS" ] || [ "$FOUND" = "$ADDRESS" ]; then echo "$DOMAIN → ${FOUND:-?}"; break; fi
    t "$DOMAIN points to ${FOUND:-nowhere}, but this server is $ADDRESS." "$DOMAIN ведёт на ${FOUND:-никуда}, а адрес этого сервера — $ADDRESS."
    t "Fix the A record (if you use Cloudflare, turn its proxy off) and wait a few minutes." \
      "Исправьте запись A (если домен в Cloudflare, выключите там прокси) и подождите несколько минут."
    [ "$YES" = no ] || exit 1
    answer=$(ask "$(t "Enter — check again, or type another domain:" "Enter — проверить ещё раз, или введите другой домен:")")
    [ -z "$answer" ] || DOMAIN="$answer"
  done

  if [ -n "$CERT$CERT_KEY" ]; then
    { [ -r "$CERT" ] && [ -r "$CERT_KEY" ]; } || stop "Certificate files not found: --cert FILE --cert-key FILE" "Файлы сертификата не найдены: --cert ФАЙЛ --cert-key ФАЙЛ"
  elif [ "$PORT" != 443 ]; then
    find_certificate "$DOMAIN" || stop \
      "No certbot certificate for $DOMAIN on this server. Give its files: --domain $DOMAIN --port $PORT --cert FILE --cert-key FILE, or use a separate server." \
      "На сервере нет сертификата certbot для $DOMAIN. Укажите его файлы: --domain $DOMAIN --port $PORT --cert ФАЙЛ --cert-key ФАЙЛ, или возьмите отдельный сервер."
    t "Certificate: $CERT" "Сертификат: $CERT"
  fi
else
  step "2/4  Already installed, updating. Settings and links stay the same." "2/4  Уже установлен, обновляю. Настройки и ссылки остаются прежними."
fi

# --- Program ---

step "3/4  Program" "3/4  Программа"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
FILE="xch2-linux-$ARCH"
HERE=$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2>/dev/null && pwd || echo /nonexistent)
if [ -f "$HERE/dist/$FILE" ]; then
  cp "$HERE/dist/$FILE" "$HERE/dist/SHA256SUMS" "$TMP/"
else
  for f in "$FILE" SHA256SUMS; do
    curl -fsSL --retry 3 -o "$TMP/$f" "https://github.com/$REPO/releases/latest/download/$f" ||
      stop "Couldn't download $f from github.com/$REPO" "Не удалось скачать $f с github.com/$REPO"
  done
fi
(cd "$TMP" && grep " $FILE\$" SHA256SUMS | sha256sum -c --quiet -) ||
  stop "The downloaded file is damaged. Run the installer again." "Скачанный файл повреждён. Запустите установку ещё раз."
install -m 755 "$TMP/$FILE" "$BIN.new"
mv "$BIN.new" "$BIN"
echo "xch2 $("$BIN" version)"

"$BIN" init --domain "${DOMAIN:-}" --name "$NAME" --lang "$LANGUAGE" --port "${PORT:-443}" --cert "$CERT" --cert-key "$CERT_KEY"

# Speed: BBR with fq, path MTU probing (lost ICMP does not stall connections), larger TCP buffers
# for distant clients, no slow start after a pause in a long-lived tunnel connection.
cat > "$SYSCTL" <<'CONF'
net.ipv4.ip_forward = 1
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_notsent_lowat = 131072
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 131072 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
CONF
modprobe tcp_bbr 2>/dev/null || true
grep -qs '^tcp_bbr' /etc/modules-load.d/xch2.conf || echo tcp_bbr > /etc/modules-load.d/xch2.conf
sysctl -q -p "$SYSCTL" 2>/dev/null || true

cat > "$UNIT" <<'CONF'
[Unit]
Description=XCH2 Server
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/xch2 serve
ExecReload=/bin/kill -HUP $MAINPID
Restart=always
RestartSec=3
LimitNOFILE=65536
NoNewPrivileges=yes
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE
ProtectSystem=full
ProtectHome=yes
PrivateTmp=yes

[Install]
WantedBy=multi-user.target
CONF
systemctl daemon-reload
systemctl enable -q xch2
systemctl restart xch2

# --- Certificate and the first link ---

step "4/4  Certificate (up to a minute)" "4/4  Сертификат (до минуты)"
if ! "$BIN" wait; then
  journalctl -u xch2 -n 30 -o cat --no-pager | grep '^certificate' | tail -1 || true
  t "The server is installed, only the certificate is missing. Fix the cause and run the installer again in a few minutes." \
    "Сервер установлен, не хватает только сертификата. Устраните причину и через несколько минут запустите установку ещё раз."
  exit 1
fi
echo "ok"

if [ -z "$(ls $CONFIG/keys)" ]; then
  "$BIN" add phone
  [ "${PORT:-443}" = 443 ] || t "If the hosting panel has a firewall, open TCP port $PORT there." "Если в панели хостинга есть межсетевой экран, откройте в нём TCP-порт $PORT."
  t "The link works on up to 3 devices. Another link: xch2 add NAME. All commands: xch2 help" "Ссылка работает на 3 устройствах. Ещё ссылка: xch2 add ИМЯ. Все команды: xch2 help"
else
  step "Updated." "Обновлено."
  "$BIN" status
fi
