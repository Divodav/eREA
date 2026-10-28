"""Produce native vector launcher artwork from the retained Montserrat font."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

root = Path(__file__).resolve().parent.parent
font = TTFont(root/'apps/erea_client/assets/fonts/Montserrat-Variable.ttf')
glyphs = font.getGlyphSet(location={'wght': 700})
cmap = font.getBestCmap()
units = font['head'].unitsPerEm

def outline(text, size, baseline):
    scale = size/units
    width = sum(glyphs[cmap[ord(c)]].width for c in text)*scale
    x = (108-width)/2
    pen = SVGPathPen(glyphs)
    for char in text:
        glyph = glyphs[cmap[ord(char)]]
        glyph.draw(TransformPen(pen,(scale,0,0,-scale,x,baseline)))
        x += glyph.width*scale
    return pen.getCommands()

for product in ['client','pro']:
    res=root/f'apps/erea_{product}/android/app/src/main/res'
    bg,fg=('#FFC400','#111111') if product=='client' else ('#111111','#FFC400')
    vectors = '\n'.join(f'<path android:fillColor="{fg}" android:pathData="{path}"/>' for path in [outline('eREA',26,59),outline(product.upper(),9,75)])
    vector=f'''<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
<path android:fillColor="{bg}" android:pathData="M0,0H108V108H0Z"/>
{vectors}
</vector>'''
    (res/'drawable/erea_icon.xml').write_text(vector,encoding='utf8')
    for folder in ['mipmap-anydpi','mipmap-anydpi-v26']:
        (res/folder).mkdir(exist_ok=True)
    (res/'mipmap-anydpi/ic_launcher.xml').write_text(vector,encoding='utf8')
    (res/'mipmap-anydpi-v26/ic_launcher.xml').write_text(f'''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/erea_icon_background"/><foreground android:drawable="@drawable/erea_icon"/></adaptive-icon>''',encoding='utf8')
    (res/'values/erea_brand.xml').write_text(f'<resources><color name="erea_icon_background">{bg}</color></resources>',encoding='utf8')
    splash=f'''<layer-list xmlns:android="http://schemas.android.com/apk/res/android"><item><shape><solid android:color="{bg}"/></shape></item><item android:gravity="center" android:width="108dp" android:height="108dp" android:drawable="@drawable/erea_icon"/></layer-list>'''
    for folder in ['drawable','drawable-v21']:
        (res/folder/'launch_background.xml').write_text(splash,encoding='utf8')
print('Client and Pro launcher vectors generated from the retained graphic charter.')
