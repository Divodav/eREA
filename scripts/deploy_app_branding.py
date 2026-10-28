import os
import shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = r"C:/Users/kango/Documents/Mes/REA"
SRC_DIR = os.path.join(ROOT, ".local/generated_brand_assets")
USER_MEDIA_DIR = r"C:/Users/kango/.gemini/antigravity/brain/cf207138-7448-41c3-b4d7-e143decc02b6/.user_uploaded"

icon_512_path = os.path.join(SRC_DIR, "icon_512.png")
logo_light_path = os.path.join(SRC_DIR, "logo.png")
logo_dark_path = os.path.join(SRC_DIR, "logo_dark.png")
logo_yellow_path = os.path.join(SRC_DIR, "logo_yellow.png")

icon_512 = Image.open(icon_512_path).convert("RGBA")
logo_light = Image.open(logo_light_path).convert("RGBA")
logo_dark = Image.open(logo_dark_path).convert("RGBA")

# 1. Créer une icône Pro distincte (fond noir onyx #111015, squircle, monogramme blanc/doré et badge PRO)
pro_icon_512 = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
draw_pro = ImageDraw.Draw(pro_icon_512)
draw_pro.rounded_rectangle([0, 0, 512, 512], radius=112, fill=(17, 16, 21, 255)) # Onyx #111015

e_mark_dark = Image.open(os.path.join(USER_MEDIA_DIR, "media_1792138477007_7d995ae8.png")).convert("RGBA")
e_crop_dark = e_mark_dark.crop((190, 413, 323, 558))
scale_factor = 300 / e_crop_dark.height
target_w = int(e_crop_dark.width * scale_factor)
e_crop_resized = e_crop_dark.resize((target_w, 300), Image.Resampling.LANCZOS)
pos_x = (512 - target_w) // 2
pos_y = (512 - 300) // 2 - 15
pro_icon_512.paste(e_crop_resized, (pos_x, pos_y), e_crop_resized)

# Badge PRO doré
badge_box = [320, 395, 475, 455]
draw_pro.rounded_rectangle(badge_box, radius=16, fill=(252, 186, 0, 255))
try:
    font = ImageFont.truetype("arialbd.ttf", 36)
except:
    font = ImageFont.load_default()
bbox = draw_pro.textbbox((0, 0), "PRO", font=font)
tw = bbox[2] - bbox[0]
th = bbox[3] - bbox[1]
tx = badge_box[0] + (badge_box[2] - badge_box[0] - tw) // 2
ty = badge_box[1] + (badge_box[3] - badge_box[1] - th) // 2 - 4
draw_pro.text((tx, ty), "PRO", fill=(17, 16, 21, 255), font=font)
pro_icon_512.save(os.path.join(SRC_DIR, "icon_pro_512.png"), "PNG", optimize=True)

# 2. Tailles standards Android pour mipmap
MIPMAP_DENSITIES = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
}

FOREGROUND_DENSITIES = {
    'mipmap-mdpi': 108,
    'mipmap-hdpi': 162,
    'mipmap-xhdpi': 216,
    'mipmap-xxhdpi': 324,
    'mipmap-xxxhdpi': 432,
}

def create_circular_icon(src_img):
    mask = Image.new("L", src_img.size, 0)
    draw_mask = ImageDraw.Draw(mask)
    draw_mask.ellipse((0, 0, src_img.size[0], src_img.size[1]), fill=255)
    round_img = Image.new("RGBA", src_img.size, (0, 0, 0, 0))
    round_img.paste(src_img, (0, 0), mask)
    return round_img

def create_adaptive_foreground(src_mark, size, is_pro=False):
    fg = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    target_h = int(size * 0.54)
    scale = target_h / src_mark.height
    target_w = int(src_mark.width * scale)
    resized_mark = src_mark.resize((target_w, target_h), Image.Resampling.LANCZOS)
    x = (size - target_w) // 2
    y = (size - target_h) // 2
    fg.paste(resized_mark, (x, y), resized_mark)
    if is_pro:
        # Ajout du badge PRO à l'échelle
        badge_scale = size / 512.0
        bw = int(155 * badge_scale)
        bh = int(60 * badge_scale)
        bx = int(320 * badge_scale)
        by = int(395 * badge_scale)
        draw_fg = ImageDraw.Draw(fg)
        draw_fg.rounded_rectangle([bx, by, bx + bw, by + bh], radius=int(16 * badge_scale), fill=(252, 186, 0, 255))
        try:
            f_pro = ImageFont.truetype("arialbd.ttf", int(36 * badge_scale))
        except:
            f_pro = ImageFont.load_default()
        bbox = draw_fg.textbbox((0, 0), "PRO", font=f_pro)
        tw = bbox[2] - bbox[0]
        th = bbox[3] - bbox[1]
        tx = bx + (bw - tw) // 2
        ty = by + (bh - th) // 2 - int(3 * badge_scale)
        draw_fg.text((tx, ty), "PRO", fill=(17, 16, 21, 255), font=f_pro)
    return fg

e_mark_client = Image.open(os.path.join(USER_MEDIA_DIR, "media_1792138477021_3d63b268.png")).convert("RGBA").crop((190, 413, 323, 558))

for product in ['client', 'pro']:
    res_dir = os.path.join(ROOT, f"legacy_flutter/apps/erea_{product}/android/app/src/main/res")
    is_pro = (product == 'pro')
    base_icon = pro_icon_512 if is_pro else icon_512
    mark_for_fg = e_crop_dark if is_pro else e_mark_client
    
    # Remplacer les icônes mipmap standards et rondes
    for folder, size in MIPMAP_DENSITIES.items():
        target_folder = os.path.join(res_dir, folder)
        os.makedirs(target_folder, exist_ok=True)
        
        resized = base_icon.resize((size, size), Image.Resampling.LANCZOS)
        resized.save(os.path.join(target_folder, "ic_launcher.png"), "PNG", optimize=True)
        
        circular = create_circular_icon(resized)
        circular.save(os.path.join(target_folder, "ic_launcher_round.png"), "PNG", optimize=True)
        
    # Remplacer les foregrounds adaptatifs
    for folder, size in FOREGROUND_DENSITIES.items():
        target_folder = os.path.join(res_dir, folder)
        fg_img = create_adaptive_foreground(mark_for_fg, size, is_pro)
        fg_img.save(os.path.join(target_folder, "ic_launcher_foreground.png"), "PNG", optimize=True)
        
    # Mettre à jour ic_launcher.xml pour l'icône adaptative
    anydpi_folder = os.path.join(res_dir, "mipmap-anydpi-v26")
    os.makedirs(anydpi_folder, exist_ok=True)
    
    bg_color = "@color/erea_icon_background"
    adaptive_xml = f'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="{bg_color}"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>'''
    with open(os.path.join(anydpi_folder, "ic_launcher.xml"), "w", encoding="utf-8") as f:
        f.write(adaptive_xml)
    with open(os.path.join(anydpi_folder, "ic_launcher_round.xml"), "w", encoding="utf-8") as f:
        f.write(adaptive_xml)
        
    # Mettre à jour erea_brand.xml avec la bonne couleur de fond
    values_folder = os.path.join(res_dir, "values")
    os.makedirs(values_folder, exist_ok=True)
    brand_color_hex = "#111015" if is_pro else "#FCBA00"
    brand_xml = f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="erea_icon_background">{brand_color_hex}</color>
    <color name="erea_splash_background">#0F0F11</color>
</resources>'''
    with open(os.path.join(values_folder, "erea_brand.xml"), "w", encoding="utf-8") as f:
        f.write(brand_xml)
        
    # 3. Splash Screen Natif Android (quand on ouvre l'app)
    # Préparer splash_logo.png
    splash_logo = logo_dark.resize((500, int(500 * (logo_dark.height / logo_dark.width))), Image.Resampling.LANCZOS)
    for draw_folder in ['drawable', 'drawable-v21', 'drawable-nodpi']:
        df = os.path.join(res_dir, draw_folder)
        os.makedirs(df, exist_ok=True)
        splash_logo.save(os.path.join(df, "splash_logo.png"), "PNG", optimize=True)
        
    # Écrire launch_background.xml avec le logo centré sur fond sombre officiel #0F0F11
    launch_bg_xml = '''<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item>
        <shape>
            <solid android:color="#0F0F11" />
        </shape>
    </item>
    <item
        android:width="240dp"
        android:height="100dp"
        android:gravity="center">
        <bitmap
            android:gravity="center"
            android:src="@drawable/splash_logo" />
    </item>
</layer-list>'''
    for draw_folder in ['drawable', 'drawable-v21']:
        df = os.path.join(res_dir, draw_folder)
        with open(os.path.join(df, "launch_background.xml"), "w", encoding="utf-8") as f:
            f.write(launch_bg_xml)

# 4. Synchroniser tous les assets images dans tous les modules
image_targets = [
    os.path.join(ROOT, "legacy_flutter/packages/erea_ui/assets/images"),
    os.path.join(ROOT, "legacy_flutter/packages/erea_mobile/assets/images"),
    os.path.join(ROOT, "legacy_flutter/apps/erea_client/assets/images"),
    os.path.join(ROOT, "legacy_flutter/apps/erea_pro/assets/images"),
    os.path.join(ROOT, "apps/erea_client/assets/images"),
    os.path.join(ROOT, "apps/erea_pro/assets/images"),
]

assets_to_copy = [
    "logo.png", "logo_dark.png", "logo_yellow.png",
    "icon_512.png", "icon_192.png", "favicon.png",
    "logo_card_dark.png", "logo_card_light.png", "logo_card_yellow.png"
]

for target in image_targets:
    os.makedirs(target, exist_ok=True)
    for asset in assets_to_copy:
        src = os.path.join(SRC_DIR, asset)
        if os.path.exists(src):
            shutil.copy2(src, os.path.join(target, asset))

print("All branding assets, launcher icons, and splash screens successfully synchronized across all apps!")
