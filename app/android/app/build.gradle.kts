import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "dev.linwood.butterfly"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // Flutter-friendly toggles:
    // - Env: USE_LEGACY_PACKAGING=true
    val useLegacy = (System.getenv("USE_LEGACY_PACKAGING") ?: "false").toBoolean()

    packaging {
        jniLibs {
            useLegacyPackaging = useLegacy
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    val isHaokeQa =
        (findProperty("haokeQa")?.toString()?.toBoolean() == true) ||
            (System.getenv("HAOKE_QA")?.toBoolean() == true) ||
            flutter.versionName.endsWith("-qa")
    flavorDimensions += "default"
    productFlavors {
        create("production") {
            dimension = "default"
            applicationIdSuffix = if (isHaokeQa) ".qa" else ""
        }
        create("development") {
            dimension = "default"
            applicationIdSuffix = if (isHaokeQa) ".qa" else ""
        }
        create("nightly") {
            dimension = "default"
            applicationIdSuffix = if (isHaokeQa) ".nightly.qa" else ".nightly"
        }
    }

    sourceSets {
        getByName("nightly") {
            setRoot("src/development")
        }
    }

    defaultConfig {
        applicationId = "dev.linwood.butterfly"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val envStoreFile = System.getenv("HAOKE_RELEASE_STORE_FILE")?.takeIf { it.isNotBlank() }
    val envKeyAlias = System.getenv("HAOKE_RELEASE_KEY_ALIAS")?.takeIf { it.isNotBlank() }
    val envStorePassword = System.getenv("HAOKE_RELEASE_STORE_PASSWORD")?.takeIf { it.isNotBlank() }
    val envKeyPassword = System.getenv("HAOKE_RELEASE_KEY_PASSWORD")?.takeIf { it.isNotBlank() }
    val hasEnvSigning =
        envStoreFile != null && envKeyAlias != null && envStorePassword != null && envKeyPassword != null

    signingConfigs {
        create("release") {
            keyAlias = envKeyAlias ?: keystoreProperties["keyAlias"] as String?
            keyPassword = envKeyPassword ?: keystoreProperties["keyPassword"] as String?
            storeFile = (envStoreFile ?: keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = envStorePassword ?: keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // Use formal release keystore from process environment or key.properties if available
            signingConfig = if (System.getenv("GENERATE_LEAP_UNSIGNED_BUILD") == "1") {
                null
            } else if (hasEnvSigning || keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
    dependenciesInfo {
        // Disables dependency metadata when building APKs.
        includeInApk = false
        // Disables dependency metadata when building Android App Bundles.
        includeInBundle = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.fromTarget("17")
    }
}

flutter {
    source = "../.."
}
