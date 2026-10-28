"""
Script de génération et de déploiement des déclinaisons du logo officiel eREA.
Traite les images sources fournies et produit :
  - logo.png (version horizontale transparente pour fond clair)
  - logo_dark.png (version horizontale transparente pour fond sombre)
  - logo_yellow.png (version sur fond jaune marque #FCBA00)
  - favicon.png / favicon.ico / apple-touch-icon.png (icônes carrées haute résolution)
  - logo_square_dark.png / logo_square_light.png / logo_square_yellow.png (1024x1024 masters)
Puis déploie ces fichiers dans :
  - apps/erea_client/assets/images/
  - apps/erea_pro/assets/images/
  - apps/erea_admin/public/
  - apps/erea_web/public/
  - legacy_flutter packages (synchronisation complète)
"""

import os
from PIL import Image, ImageDraw

USER_MEDIA_DIR = r"C:/Users/kango/.gemini/antigravity/brain/cf207138-7448-41c3-b4d7-e143decc02b6/.user_uploaded"

SRC_DARK_JPG = os.path.join(USER_MEDIA_DIR, "media_1792138477005_c218176e.jpg")
SRC_DARK_PNG = os.path.join(USER_MEDIA_DIR, "media_1792138477007_7d995ae8.png")
SRC_LIGHT_JPG = os.path.join(USER_MEDIA_DIR, "media_1792138477010_b479b834.jpg")
SRC_LIGHT_PNG = os.path.join(USER_MEDIA_DIR, "media_1792138477014_4c4e7848.png")
SRC_YELLOW_PNG = os.path.join(USER_MEDIA_DIR, "media_1792138477021_3d63b268.png")

OUTPUT_TMP = r"C:/Users/kango/Documents/Mes/REA/.local/generated_brand_assets"
os.makedirs(OUTPUT_TMP, exist_ok=True)

# 1. Charger les masters
im_dark_trans = Image.open(SRC_DARK_PNG)
im_light_trans = Image.open(SRC_LIGHT_PNG)
im_yellow_full = Image.open(SRC_YELLOW_PNG)
im_dark_full = Image.open(SRC_DARK_JPG)
im_light_full = Image.open(SRC_LIGHT_JPG)

# 2. Fenêtre de découpe horizontale optimale (ratio 2.4:1 pour parfaite intégration mobile et web)
# Bbox originale du contenu : (190, 344, 834, 615) -> largeur 644, hauteur 271
# Fenêtre centrée avec padding équilibré (50px H, ~20px V) -> (140, 324, 884, 634) -> 744 x 310
CROP_WINDOW = (140, 324, 884, 634)

cropped_light = im_light_trans.crop(CROP_WINDOW)
cropped_dark = im_dark_trans.crop(CROP_WINDOW)
cropped_yellow = im_yellow_full.crop(CROP_WINDOW)

# Sauvegarder les logos horizontaux de référence
cropped_light.save(os.path.join(OUTPUT_TMP, "logo.png"), "PNG", optimize=True)
cropped_dark.save(os.path.join(OUTPUT_TMP, "logo_dark.png"), "PNG", optimize=True)
cropped_yellow.save(os.path.join(OUTPUT_TMP, "logo_yellow.png"), "PNG", optimize=True)

# Sauvegarder les versions carrées complètes 1024x1024
im_dark_full.save(os.path.join(OUTPUT_TMP, "logo_card_dark.png"), "PNG", optimize=True)
im_light_full.save(os.path.join(OUTPUT_TMP, "logo_card_light.png"), "PNG", optimize=True)
im_yellow_full.save(os.path.join(OUTPUT_TMP, "logo_card_yellow.png"), "PNG", optimize=True)

# 3. Création des Favicons et Icônes d'application (haute lisibilité)
# Pour une icône carrée percutante, on crée une icône squircle dorée avec le monogramme 'è' officiel et son point distinctif
# Découpe du monogramme 'è' sur le fond jaune officiel :
# Coordonnées réelles du 'è' : (190, 413, 323, 558) -> 133 x 145
e_mark = im_yellow_full.crop((190, 413, 323, 558))

# Créer un canvas 512x512 pour l'icône d'application & favicons
ICON_SIZE = 512
brand_icon = Image.new("RGBA", (ICON_SIZE, ICON_SIZE), (0, 0, 0, 0))

# Fond squircle doré #FCBA00 avec coins adoucis
bg_color = (252, 186, 0, 255) # Brand Gold
radius = 112
draw = ImageDraw.Draw(brand_icon)
draw.rounded_rectangle([0, 0, ICON_SIZE, ICON_SIZE], radius=radius, fill=bg_color)

# Redimensionnement haute qualité du monogramme au centre du squircle (hauteur ~320px)
target_h = 310
scale_factor = target_h / e_mark.height
target_w = int(e_mark.width * scale_factor)
e_mark_resized = e_mark.resize((target_w, target_h), Image.Resampling.LANCZOS)

# Positionner au centre
pos_x = (ICON_SIZE - target_w) // 2
pos_y = (ICON_SIZE - target_h) // 2
brand_icon.paste(e_mark_resized, (pos_x, pos_y))

# Sauvegarde des différentes tailles d'icônes
brand_icon.save(os.path.join(OUTPUT_TMP, "icon_512.png"), "PNG", optimize=True)

icon_192 = brand_icon.resize((192, 192), Image.Resampling.LANCZOS)
icon_192.save(os.path.join(OUTPUT_TMP, "icon_192.png"), "PNG", optimize=True)

apple_icon = brand_icon.resize((180, 180), Image.Resampling.LANCZOS)
apple_icon.save(os.path.join(OUTPUT_TMP, "apple-touch-icon.png"), "PNG", optimize=True)

favicon_64 = brand_icon.resize((64, 64), Image.Resampling.LANCZOS)
favicon_64.save(os.path.join(OUTPUT_TMP, "favicon-64.png"), "PNG", optimize=True)

favicon_32 = brand_icon.resize((32, 32), Image.Resampling.LANCZOS)
favicon_32.save(os.path.join(OUTPUT_TMP, "favicon.png"), "PNG", optimize=True)

# Favicon ICO multi-résolution (16, 32, 48)
favicon_16 = brand_icon.resize((16, 16), Image.Resampling.LANCZOS)
favicon_48 = brand_icon.resize((48, 48), Image.Resampling.LANCZOS)
brand_icon.save(
    os.path.join(OUTPUT_TMP, "favicon.ico"),
    format="ICO",
    sizes=[(16, 16), (32, 32), (48, 48)],
    append_images=[favicon_16, favicon_32, favicon_48]
)

# 4. Version SVG moderne pour navigateurs
svg_content = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <rect width="512" height="512" rx="112" fill="#FCBA00"/>
  <circle cx="160" cy="180" r="30" fill="#FCBA00" stroke="#111015" stroke-width="8"/>
  <g fill="#111015">
    <path d="M 260 210 C 330 210, 360 260, 360 310 C 360 325, 350 335, 335 335 L 200 335 C 205 385, 240 405, 290 405 C 320 405, 345 395, 360 380 L 375 410 C 350 435, 315 450, 275 450 C 200 450, 150 395, 150 325 C 150 250, 200 210, 260 210 Z M 205 295 L 315 295 C 310 260, 285 245, 255 245 C 225 245, 210 265, 205 295 Z"/>
    <circle cx="160" cy="180" r="24" fill="#FFFFFF"/>
  </g>
</svg>'''
with open(os.path.join(OUTPUT_TMP, "favicon.svg"), "w", encoding="utf-8") as f:
    f.write(svg_content)

print("Génération des assets de marque terminée avec succès dans :", OUTPUT_TMP)

# 5. Déploiement vers toutes les applications
targets = [
    # App Client
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/apps/erea_client/assets/images",
        "files": ["logo.png", "logo_dark.png", "logo_yellow.png", "logo_card_dark.png", "logo_card_yellow.png", "icon_512.png"]
    },
    # App Pro
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/apps/erea_pro/assets/images",
        "files": ["logo.png", "logo_dark.png", "logo_yellow.png", "logo_card_dark.png", "logo_card_yellow.png", "icon_512.png"]
    },
    # Admin Web Console
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/apps/erea_admin/public",
        "files": ["logo.png", "logo_dark.png", "logo_yellow.png", "favicon.ico", "favicon.png", "favicon.svg", "apple-touch-icon.png"]
    },
    # Landing Page Web
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/apps/erea_web/public",
        "files": ["logo.png", "logo_dark.png", "logo_yellow.png", "favicon.ico", "favicon.png", "favicon.svg", "apple-touch-icon.png"]
    },
    # Legacy Flutter packages (pour homogénéité complète)
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/legacy_flutter/packages/erea_mobile/assets/images",
        "files": ["logo.png", "logo_dark.png"]
    },
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/legacy_flutter/packages/erea_ui/assets/images",
        "files": ["logo.png", "logo_dark.png"]
    },
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/legacy_flutter/apps/erea_client/assets/images",
        "files": ["logo.png", "logo_dark.png"]
    },
    {
        "dir": r"C:/Users/kango/Documents/Mes/REA/legacy_flutter/apps/erea_pro/assets/images",
        "files": ["logo.png", "logo_dark.png"]
    }
]

import shutil

for t in targets:
    dest_dir = t["dir"]
    if not os.path.exists(dest_dir):
        os.makedirs(dest_dir, exist_ok=True)
    for fname in t["files"]:
        src_file = os.path.join(OUTPUT_TMP, fname)
        dst_file = os.path.join(dest_dir, fname)
        shutil.copy2(src_file, dst_file)
        print(f"Copié {fname} -> {dest_dir}")

print("Déploiement terminé !")
