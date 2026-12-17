#!/usr/bin/env bash
# Actualiza RajneeTools/data/Market.lua con los precios de Umbral Market (EU · PvP · Horda, casa 113)
# y publica una versión nueva si los datos han cambiado. Uso: tools/update_market.sh (desde la raíz del repo)
set -euo pipefail
cd "$(dirname "$0")/.."
export UMBRAL_DIR="${UMBRAL_DIR:-/tmp/umbral}"
mkdir -p "$UMBRAL_DIR"
UA="RajneeTools/1.0 (personal WoW addon; github mruizmarc/rajnee-tols)"
B="https://umbralmarket.com/api/forever/v1"
curl -sf -m 90 --compressed -A "$UA" "$B/items?region=eu&set=A&faction=horde" -o "$UMBRAL_DIR/items.json"
curl -sf -m 120 --compressed -A "$UA" "$B/history?region=eu&house=113" -o "$UMBRAL_DIR/history.json"
for p in tailoring enchanting first-aid; do curl -sf -m 60 --compressed -A "$UA" "$B/recipes?profession=$p" -o "$UMBRAL_DIR/rec-$p.json"; done
OLD=$(grep -m1 -o 'at = [0-9]*' RajneeTools/data/Market.lua || true)
python3 -I tools/umbral_market.py RajneeTools/data/Market.lua
NEW=$(grep -m1 -o 'at = [0-9]*' RajneeTools/data/Market.lua)
if [ "$OLD" = "$NEW" ]; then echo "Sin datos nuevos ($NEW)"; git checkout -- RajneeTools/data/Market.lua; exit 0; fi
# subir el último número de la versión
V=$(grep -m1 '^## Version:' RajneeTools/RajneeTools.toc | sed 's/^## Version:[[:space:]]*//' | tr -d '\r')
NV=$(echo "$V" | awk -F. '{printf "%d.%d.%d", $1, $2, $3+1}')
sed -i "s/^## Version: .*/## Version: $NV/" RajneeTools/RajneeTools.toc
sed -i "s/RT.version = \"$V\"/RT.version = \"$NV\"/" RajneeTools/Core.lua
WHEN=$(date -u -d @"${NEW#at = }" '+%Y-%m-%d %H:%M UTC')
printf -- '- Precios de la AH actualizados (EU · PvP · Horda, datos de %s). Data by Umbral Market.\n' "$WHEN" > NOTES.md
git add RajneeTools/data/Market.lua RajneeTools/RajneeTools.toc RajneeTools/Core.lua NOTES.md
git -c user.name="Rajnee" -c user.email="rajnee-raid@users.noreply.github.com" commit -qm "$NV: precios de la AH ($WHEN)"
git -c push.negotiate=true push origin HEAD:main
echo "Publicada $NV con datos de $WHEN"
