import java.util.Properties
import java.util.Base64

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeyProperties = Properties()
val releaseKeyPropertiesFile = rootProject.file("key.properties")
if (releaseKeyPropertiesFile.isFile) {
    releaseKeyPropertiesFile.inputStream().use(releaseKeyProperties::load)
}
val releaseStoreFilePath = releaseKeyProperties.getProperty("storeFile")
val releaseStorePassword = releaseKeyProperties.getProperty("storePassword")
val releaseKeyAlias = releaseKeyProperties.getProperty("keyAlias")
val releaseKeyPassword = releaseKeyProperties.getProperty("keyPassword")
val releaseMapsKey = releaseKeyProperties.getProperty("googleMapsApiKey")
val releaseStoreFile = releaseStoreFilePath?.let { rootProject.file(it) }
val releaseSigningReady = !releaseStoreFilePath.isNullOrBlank() &&
    !releaseStorePassword.isNullOrBlank() &&
    !releaseKeyAlias.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank() &&
    releaseStoreFile != null &&
    releaseStoreFile.isFile &&
    !releaseStoreFile.name.contains("dev", ignoreCase = true)

fun releasePublicConfigReady(): Boolean {
    val encoded = project.findProperty("dart-defines")?.toString().orEmpty()
    val defines = encoded.split(',').mapNotNull { item ->
        runCatching { String(Base64.getDecoder().decode(item), Charsets.UTF_8) }.getOrNull()
    }.mapNotNull { item ->
        val separator = item.indexOf('=')
        if (separator > 0) item.substring(0, separator) to item.substring(separator + 1) else null
    }.toMap()
    val url = defines["SUPABASE_URL"].orEmpty()
    val key = defines["SUPABASE_PUBLISHABLE_KEY"].orEmpty()
    val mapsEnabled = defines["GOOGLE_MAPS_ENABLED"].toBoolean()
    val mapsKeyReady = !mapsEnabled || !releaseMapsKey.isNullOrBlank()
    return defines["APP_ENV"] == "production" &&
        url == "https://jlhxekawyooctjoigbbe.supabase.co" &&
        key.startsWith("sb_publishable_") &&
        mapsKeyReady
}

android {
    namespace = "com.erea.pro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.erea.pro"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        manifestPlaceholders["googleMapsKey"] = System.getenv("EREA_GOOGLE_MAPS_ANDROID_KEY") ?: ""
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (releaseSigningReady) {
        signingConfigs {
            create("release") {
                storeFile = rootProject.file(releaseStoreFilePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            manifestPlaceholders["googleMapsKey"] = releaseMapsKey ?: ""
            if (releaseSigningReady) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

tasks.configureEach {
    if ((name.startsWith("assemble") || name.startsWith("bundle")) &&
        name.endsWith("Release", ignoreCase = true)) {
        doFirst {
            check(releaseSigningReady) {
                "Production release signing is not configured. Set apps/erea_pro/android/key.properties " +
                    "to a valid production upload keystore outside Git (DEV keystores are rejected)."
            }
            check(releasePublicConfigReady()) {
                "Release must use PROD Supabase configuration and a Maps key when Maps are enabled. Build with " +
                    "--dart-define-from-file=../../.local/prod-public.json."
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
