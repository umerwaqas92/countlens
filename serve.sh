#!/bin/bash
# Start/refresh the local CountLens web servers (HTTP + HTTPS).
# Re-detects the Mac's current LAN IP and regenerates the self-signed
# certificate when the IP changes (DHCP), then prints the links to open.
set -u

APP_DIR="$(cd "$(dirname "$0")" && pwd)"
WEB_DIR="$APP_DIR/build/web"
TLS_DIR="$APP_DIR/.serve_tls"
HTTP_PORT=53317
HTTPS_PORT=53318
HOST="$(scutil --get LocalHostName 2>/dev/null || hostname -s)"

# Current LAN IP: the interface that owns the default route.
IFACE="$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')"
IP="$(ipconfig getifaddr "$IFACE" 2>/dev/null)"
[ -z "$IP" ] && IP="$(ipconfig getifaddr en0 2>/dev/null)"
[ -z "$IP" ] && IP="$(ipconfig getifaddr en1 2>/dev/null)"

if [ -z "$IP" ]; then
  echo "No LAN IP found. Connect to Wi-Fi / Ethernet and run this again."
  exit 1
fi
if [ ! -d "$WEB_DIR" ]; then
  echo "Missing $WEB_DIR — run: flutter build web --release"
  exit 1
fi

mkdir -p "$TLS_DIR"

# Keep IPs we have seen before so earlier links keep working after a switch.
SEEN_FILE="$TLS_DIR/ips.txt"
touch "$SEEN_FILE"
if ! grep -qx "$IP" "$SEEN_FILE"; then echo "$IP" >> "$SEEN_FILE"; fi
# Drop IPs the Mac no longer answers on (keep the current one).
LIVE_FILE="$TLS_DIR/ips.live.txt"
: > "$LIVE_FILE"
while read -r old_ip; do
  [ -z "$old_ip" ] && continue
  if [ "$old_ip" = "$IP" ] || ifconfig | grep -q "inet $old_ip "; then
    echo "$old_ip" >> "$LIVE_FILE"
  fi
done < "$SEEN_FILE"
mv "$LIVE_FILE" "$SEEN_FILE"

# Rebuild the certificate if it is missing, expired soon, or lacks an IP.
NEED_CERT=0
if [ ! -f "$TLS_DIR/cert.pem" ] || [ ! -f "$TLS_DIR/key.pem" ]; then
  NEED_CERT=1
else
  SAN="$(openssl x509 -in "$TLS_DIR/cert.pem" -noout -text 2>/dev/null | grep -A1 'Subject Alternative Name')"
  for ip in $(cat "$SEEN_FILE"); do
    echo "$SAN" | grep -q "IP Address:$ip" || NEED_CERT=1
  done
  echo "$SAN" | grep -q "DNS:$HOST.local" || NEED_CERT=1
  # Renew when less than 3 days remain.
  openssl x509 -in "$TLS_DIR/cert.pem" -noout -checkend 259200 >/dev/null 2>&1 || NEED_CERT=1
fi

if [ "$NEED_CERT" = "1" ]; then
  SAN_LIST="DNS:localhost,DNS:$HOST.local,IP:127.0.0.1"
  for ip in $(cat "$SEEN_FILE"); do SAN_LIST="$SAN_LIST,IP:$ip"; done
  openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 365 \
    -keyout "$TLS_DIR/key.pem" -out "$TLS_DIR/cert.pem" \
    -subj "/CN=CountLens Local ($HOST)" \
    -addext "subjectAltName=$SAN_LIST" >/dev/null 2>&1
  echo "Certificate refreshed for: $SAN_LIST"
fi

# Restart the two servers.
for port in $HTTP_PORT $HTTPS_PORT; do
  pids="$(lsof -ti tcp:$port -sTCP:LISTEN 2>/dev/null)"
  [ -n "$pids" ] && kill $pids 2>/dev/null
done
sleep 1

PYTHON="$(command -v python3)"
nohup "$PYTHON" -m http.server "$HTTP_PORT" --bind 0.0.0.0 --directory "$WEB_DIR" >/dev/null 2>&1 &
nohup "$PYTHON" "$APP_DIR/tool/serve_https.py" "$WEB_DIR" "$TLS_DIR/cert.pem" "$TLS_DIR/key.pem" "$HTTPS_PORT" >/dev/null 2>&1 &
sleep 2

echo
echo "CountLens is live (LAN IP: $IP)"
echo "  Web (HTTP):   http://$IP:$HTTP_PORT"
echo "  Web (HTTPS):  https://$IP:$HTTPS_PORT   <- live camera on phones (accept cert warning)"
echo "  APK:          http://$IP:$HTTP_PORT/CountLens.apk"
echo "  Stable name:  http://$HOST.local:$HTTP_PORT  /  https://$HOST.local:$HTTPS_PORT"
echo
curl -s -m 4 -o /dev/null -w "  Check HTTP  %{http_code}\n" "http://$IP:$HTTP_PORT/" || true
curl -s -m 4 -k -o /dev/null -w "  Check HTTPS %{http_code}\n" "https://$IP:$HTTPS_PORT/" || true
