#!/bin/bash

set -e

STEAM_ROOT="$HOME/.local/share/Steam"
HEROIC_DIR="$HOME/.config/heroic"
LIBRARY="$HEROIC_DIR/sideload_apps/library.json"
GAMESCONFIG="$HEROIC_DIR/GamesConfig"

mkdir -p "$(dirname "$LIBRARY")"
mkdir -p "$GAMESCONFIG"

echo "🔎 Detecting Steam libraries..."

LIBS=("$STEAM_ROOT/steamapps")

if [ -f "$STEAM_ROOT/steamapps/libraryfolders.vdf" ]; then
    mapfile -t EXTRA_LIBS < <(grep -oP '"path"\s+"\K[^"]+' "$STEAM_ROOT/steamapps/libraryfolders.vdf")
    for p in "${EXTRA_LIBS[@]}"; do
        LIBS+=("$p/steamapps")
    done
fi

echo "📂 Libraries found:"
printf " - %s\n" "${LIBS[@]}"

# preparar library.json
if [ ! -f "$LIBRARY" ]; then
    echo '{ "games": [] }' > "$LIBRARY"
fi

cp "$LIBRARY" "$LIBRARY.bak"

TMP=$(mktemp)
cat "$LIBRARY" > "$TMP"

# 🔥 MAPA REAL DE EXISTENTES POR APPID
declare -A EXISTING_APPIDS

while read -r title appname; do
    EXISTING_APPIDS["$appname"]=1
done < <(jq -r '.games[] | "\(.title)|\(.app_name)"' "$LIBRARY" 2>/dev/null | tr '|' ' ')

gen_id() {
    echo -n "$1" | md5sum | cut -c1-22
}

clean_duplicates() {
    echo "🧹 Cleaning duplicates..."

    # dejar solo uno por app_name
    jq '.games |= unique_by(.app_name)' "$TMP" > "$TMP.clean"
    mv "$TMP.clean" "$TMP"

    # limpiar configs huérfanas
    for f in "$GAMESCONFIG"/*.json; do
        [ -f "$f" ] || continue
        id=$(basename "$f" .json)

        EXISTS=$(jq -r --arg id "$id" '.games[] | select(.app_name==$id)' "$TMP")

        if [ -z "$EXISTS" ]; then
            echo "🗑 Removing orphan config: $id"
            rm -f "$f"
        fi
    done
}

add_game() {
    local appid="$1"
    local name="$2"

    ID=$(gen_id "$appid")

    # 🔥 SI EXISTE → eliminarlo para recrearlo limpio
    if [[ -n "${EXISTING_APPIDS[$ID]}" ]]; then
        echo "♻️ Recreating: $name"

        jq --arg id "$ID" '.games |= map(select(.app_name != $id))' "$TMP" > "$TMP.new"
        mv "$TMP.new" "$TMP"

        rm -f "$GAMESCONFIG/$ID.json"
    else
        echo "➕ Adding: $name"
    fi

    jq ".games += [{
        \"runner\": \"sideload\",
        \"app_name\": \"$ID\",
        \"title\": \"$name\",
        \"install\": {
            \"executable\": \"/usr/bin/steam\",
            \"platform\": \"linux\",
            \"is_dlc\": false
        },
        \"folder_name\": \"/usr/bin\",
        \"is_installed\": true,
        \"canRunOffline\": true,
        \"launchFullScreen\": false
    }]" "$TMP" > "$TMP.new" && mv "$TMP.new" "$TMP"

    CFG="$GAMESCONFIG/$ID.json"

    cat > "$CFG" <<EOF
{
  "$ID": {
    "launcherArgs": "steam://rungameid/$appid",
    "wineVersion": {
      "bin": "$HOME/.config/heroic/tools/proton/GE-Proton-latest/proton",
      "name": "Proton - GE-Proton-latest",
      "type": "proton"
    },
    "winePrefix": "$HOME/Games/Heroic/Prefixes/default/$name"
  },
  "version": "v0",
  "explicit": true
}
EOF
}

echo "🚀 Scanning Steam games..."

for lib in "${LIBS[@]}"; do
    for f in "$lib"/*.acf; do
        [ -f "$f" ] || continue

        appid=$(grep '"appid"' "$f" | cut -d '"' -f4)
        name=$(grep '"name"' "$f" | cut -d '"' -f4)

        [ -z "$appid" ] && continue
        [ -z "$name" ] && continue

        add_game "$appid" "$name"
    done
done

# 🔥 LIMPIEZA FINAL REAL
clean_duplicates

mv "$TMP" "$LIBRARY"

echo "🧹 Clearing Heroic cache..."

rm -rf "$HEROIC_DIR/store_cache" 2>/dev/null || true
rm -rf "$HEROIC_DIR/metadata" 2>/dev/null || true

mkdir -p "$HEROIC_DIR/store_cache"

echo "🔁 Restarting Heroic clean..."

pkill heroic 2>/dev/null || true
sleep 2

nohup heroic >/dev/null 2>&1 &

echo "⏳ Waiting for Heroic to rebuild cache..."
sleep 6

echo "✅ Done. Clean library, no duplicates, fresh cache."
