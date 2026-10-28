"""Vérification locale des archives livrées sans afficher de secret."""

from __future__ import annotations

import json
import pathlib
import sys
import zipfile


ROOT = pathlib.Path(__file__).resolve().parents[1]
secret = json.loads((ROOT / ".local/dev-server.json").read_text(encoding="utf-8"))["service"].encode()
if not secret:
    raise SystemExit("Clé serveur introuvable")

archives = {
    "Client": ROOT / "deliverables/eREA-Client-DEV.apk",
    "Pro": ROOT / "deliverables/eREA-Pro-DEV.apk",
    "Admin": ROOT / "deliverables/eREA-Admin-DEV.zip",
}

for name, path in archives.items():
    with zipfile.ZipFile(path) as bundle:
        failed = bundle.testzip()
        if failed:
            raise SystemExit(f"{name} : archive endommagée")
        for member in bundle.namelist():
            if secret in bundle.read(member):
                raise SystemExit(f"{name} : clé serveur détectée dans le livrable")
    print(f"{name} : intégrité ZIP et absence de clé service vérifiées")

sys.exit(0)
