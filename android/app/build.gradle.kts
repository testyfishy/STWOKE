import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.stwoke.stwoke"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.stwoke.stwoke"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                val storeFilePath = keystoreProperties.getProperty("storeFile")?.trim().orEmpty()
                val resolvedStorePassword = keystoreProperties.getProperty("storePassword")?.trim().orEmpty()
                val resolvedKeyAlias = keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()
                val resolvedKeyPassword = keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()

                require(storeFilePath.isNotEmpty()) { "Missing 'storeFile' in android/key.properties" }
                require(resolvedStorePassword.isNotEmpty()) { "Missing 'storePassword' in android/key.properties" }
                require(resolvedKeyAlias.isNotEmpty()) { "Missing 'keyAlias' in android/key.properties" }
                require(resolvedKeyPassword.isNotEmpty()) { "Missing 'keyPassword' in android/key.properties" }

                storeFile = rootProject.file(storeFilePath)
                storePassword = resolvedStorePassword
                keyAlias = resolvedKeyAlias
                keyPassword = resolvedKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Automatically signs with the release upload keystore when android/key.properties is present.
            // Falls back to debug keys only when android/key.properties is absent so local debug/CI builds still run.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
