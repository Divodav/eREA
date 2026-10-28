from pathlib import Path
import json, secrets, subprocess, re
root=Path(__file__).resolve().parents[1]
keytool=Path('C:/Program Files/Android/Android Studio/jbr/bin/keytool.exe')
local=root/'.local';local.mkdir(exist_ok=True)
secrets_file=local/'android-signing.json'
passwords=json.loads(secrets_file.read_text()) if secrets_file.exists() else {}
for product in ('client','pro'):
    app=root/'apps'/f'erea_{product}'
    password=passwords.setdefault(product,secrets.token_urlsafe(30))
    store=local/f'erea-{product}-dev.jks'
    if not store.exists():
        subprocess.run([str(keytool),'-genkeypair','-keystore',str(store),'-storepass',password,'-keypass',password,'-alias',f'erea-{product}','-keyalg','RSA','-keysize','3072','-validity','10000','-dname',f'CN=eREA {product.title()} DEV,OU=Development,O=eREA,L=Kinshasa,C=CD'],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    (app/'android'/'key.properties').write_text(f'storeFile={store.as_posix()}\nstorePassword={password}\nkeyAlias=erea-{product}\nkeyPassword={password}\n',encoding='utf-8')
    manifest=app/'android/app/src/main/AndroidManifest.xml'
    text=manifest.read_text(encoding='utf-8')
    text=re.sub(r'android:label="[^"]+"',f'android:label="eREA {product.title()}"',text)
    if f'android:scheme="erea-{product}"' not in text:
        filter=f'''<intent-filter>
          <action android:name="android.intent.action.VIEW"/>
          <category android:name="android.intent.category.DEFAULT"/>
          <category android:name="android.intent.category.BROWSABLE"/>
          <data android:scheme="erea-{product}" android:host="auth-callback"/>
        </intent-filter>
'''.replace('BROWSABLE','BROWSABLE')
        # Android category is BROWSABLE (not BROWSABLE with a different spelling).
        text=text.replace('</activity>',filter+'</activity>')
    for permission in ['android.permission.INTERNET','android.permission.ACCESS_FINE_LOCATION','android.permission.ACCESS_COARSE_LOCATION','android.permission.CAMERA','android.permission.POST_NOTIFICATIONS']+(['android.permission.FOREGROUND_SERVICE','android.permission.FOREGROUND_SERVICE_LOCATION','android.permission.WAKE_LOCK'] if product=='pro' else []):
        if f'android:name="{permission}"' not in text:
            text=text.replace('<application',f'<uses-permission android:name="{permission}"/>\n    <application',1)
    if '<package android:name="com.whatsapp"/>' not in text:
        text=text.replace('<queries>','<queries>\n        <package android:name="com.whatsapp"/>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="tel"/></intent>',1)
    if 'com.google.android.geo.API_KEY' not in text:
        text=text.replace('</application>','<meta-data android:name="com.google.android.geo.API_KEY" android:value="${googleMapsKey}"/>\n    </application>')
    manifest.write_text(text,encoding='utf-8')
    gradle=app/'android/app/build.gradle.kts'
    text=gradle.read_text(encoding='utf-8')
    if 'manifestPlaceholders["googleMapsKey"]' not in text:
        text=text.replace('versionCode = flutter.versionCode','manifestPlaceholders["googleMapsKey"] = System.getenv("EREA_GOOGLE_MAPS_ANDROID_KEY") ?: ""\n        versionCode = flutter.versionCode')
    gradle.write_text(text,encoding='utf-8')
secrets_file.write_text(json.dumps(passwords),encoding='utf-8')
print('Dedicated DEV APK signatures and Android permissions configured. Secrets remain local.')
