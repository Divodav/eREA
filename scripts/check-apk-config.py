"""Checks embedded public configuration in release APKs without printing keys."""

import json
import pathlib
import sys
import zipfile

root = pathlib.Path(__file__).resolve().parents[1]
config = json.loads((root / '.local/dev-public.json').read_text(encoding='utf-8'))
if (config.get('APP_ENV') != 'development' or
        config.get('SUPABASE_URL') != 'https://uxqrnhyvynjsrggkaldl.supabase.co' or
        not config.get('SUPABASE_PUBLISHABLE_KEY') or
        config['SUPABASE_PUBLISHABLE_KEY'].startswith('sb_secret_')):
    raise SystemExit('Configuration publique DEV absente ou invalide.')
needles = {
    'Supabase URL': config['SUPABASE_URL'].encode(),
    'public key': config['SUPABASE_PUBLISHABLE_KEY'].encode(),
}
default_paths = [
    root / 'deliverables/eREA-Client-DEV.apk',
    root / 'deliverables/eREA-Pro-DEV.apk',
]
paths = [pathlib.Path(value).resolve() for value in sys.argv[1:]] or default_paths
failed = False
for path in paths:
    with zipfile.ZipFile(path) as archive:
        app_libraries = [
            archive.read(name)
            for name in archive.namelist()
            if name.endswith('/libapp.so')
        ]
    present = {name: any(value in library for library in app_libraries)
               for name, value in needles.items()}
    print(f'{path.name}: {present}')
    failed |= not app_libraries or not all(present.values())
sys.exit(1 if failed else 0)
