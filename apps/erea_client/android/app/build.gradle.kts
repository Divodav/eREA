import java.util.Properties
import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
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
val releaseSigningReady = !releaseStoreFilePath.isNullOrBlank() &&
    !releaseStorePassword.isNullOrBlank() &&
    !releaseKeyAlias.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank() &&
    rootProject.file(releaseStoreFilePath).isFile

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
    return url.startsWith("https://") && key.isNotBlank() && !key.startsWith("sb_secret_")
}

android {
    namespace = "com.erea.client"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.erea.client"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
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
                "Release signing is not configured. Create apps/erea_client/android/key.properties " +
                    "and provide a dedicated upload keystore outside Git."
            }
            check(releasePublicConfigReady()) {
                "Release public configuration is missing. Build with " +
                    "--dart-define-from-file=../../.local/dev-public.json."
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
