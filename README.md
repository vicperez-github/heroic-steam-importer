# 🎮 Steam → Heroic Auto Import Script

This script automatically imports all your installed Steam games into Heroic Games Launcher as sideloaded entries.

It is designed to:
- Detect all Steam libraries (including secondary drives)
- Import games automatically
- Remove duplicates safely
- Rebuild Heroic’s internal configuration
- Restart Heroic and refresh its cache

---

## 🚀 Features

- ✅ Auto-detects Steam libraries (`libraryfolders.vdf`)
- ✅ Imports all installed games
- ✅ Deduplicates using AppID-based IDs
- ✅ Recreates broken or duplicated entries cleanly
- ✅ Cleans orphaned configs
- ✅ Resets Heroic cache automatically
- ✅ Restarts Heroic for you

---

## ⚠️ IMPORTANT LIMITATIONS (READ THIS)

### 🖼️ 1. Covers (Artwork) are NOT automatically applied

After importing, **games will appear without artwork**.

👉 You MUST manually do this inside Heroic:

- Open each imported game
- Click **"Scan for installed game"** (or similar option)
- Heroic will then fetch metadata and artwork

⚠️ This must be done **one by one per game**.

---

### ⏳ 2. Heroic needs time to rebuild its database

After the script runs:

- Heroic will start with a **clean cache**
- Your previously existing games may **temporarily disappear**

👉 This is **expected behavior**

### ❗ VERY IMPORTANT:

- **DO NOT panic**
- **DO NOT rerun the script immediately**

Heroic is rebuilding its internal database in the background.

⏱️ Wait a few seconds (or up to ~10–20 seconds depending on library size)

➡️ Your previous games will reappear automatically.

---

## 🧠 Why this happens

Heroic uses:
- Internal config files
- Cached metadata
- Background indexing

This script intentionally:
- Clears cache
- Rebuilds entries

So Heroic must:
- Re-index everything
- Reload metadata

---

## 🛠️ Usage

```bash
chmod +x heroic-import.sh
./heroic-import.sh
