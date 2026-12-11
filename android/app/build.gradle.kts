import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

// prod has no Firebase app (and no google-services.json) until a prod project exists:
// skip config processing and the Crashlytics mapping upload for its variants.
tasks.configureEach {
    if (name.contains("Prod") && (name.contains("GoogleServices") || name.contains("Crashlytics"))) {
        enabled = false
    }
}

// Release signing comes from android/key.properties (gitignored). See docs/environments.md.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    // Kotlin package of MainActivity; independent of the per-flavor applicationId.
    namespace = "com.zg0ul.suuuperXO.suuuperxo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.zg0ul.suuuperxo"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "suuuperXO Dev"
            manifestPlaceholders["joinPathPrefix"] = "/dev/join/"
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
        }
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
            manifestPlaceholders["appName"] = "suuuperXO Staging"
            manifestPlaceholders["joinPathPrefix"] = "/staging/join/"
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
        }
        create("prod") {
            dimension = "environment"
            manifestPlaceholders["appName"] = "suuuperXO"
            manifestPlaceholders["joinPathPrefix"] = "/join/"
            // Test App ID until a real AdMob account exists; Dart requests no ads in prod meanwhile.
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
        }
    }

    signingConfigs {
        if (keyProperties.isNotEmpty()) {
            create("upload") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // ponytail: without key.properties, release falls back to debug keys so local
            // `flutter run --release` works; Play rejects debug-signed bundles on upload.
            signingConfig = signingConfigs.findByName("upload") ?: signingConfigs.getByName("debug")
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
