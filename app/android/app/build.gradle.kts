import java.util.Properties

plugins {
    id("com.android.application")
    // No Kotlin plugin here: with android.builtInKotlin=false (gradle.properties),
    // the Flutter Gradle Plugin applies it, as in Flutter's app template.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing key, see docs/RELEASING.md. Read from the ENVELO_* environment
// variables (CI), or else from the untracked android/key.properties (local).
val keyProperties =
    Properties().apply {
        val file = rootProject.file("key.properties")
        if (file.exists()) file.inputStream().use { load(it) }
    }

fun signingValue(
    environmentVariable: String,
    property: String,
): String? =
    System.getenv(environmentVariable)?.takeIf { it.isNotBlank() }
        ?: keyProperties.getProperty(property)?.takeIf { it.isNotBlank() }

val releaseKeystore = signingValue("ENVELO_KEYSTORE_PATH", "storeFile")

android {
    namespace = "io.github.florianruen.envelo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.florianruen.envelo"
        // Android 8.0: >95 % of devices, modern crypto and notification APIs.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseKeystore != null) {
            create("release") {
                fun required(
                    environmentVariable: String,
                    property: String,
                ) = signingValue(environmentVariable, property)
                    ?: throw GradleException(
                        "Release keystore set but $environmentVariable " +
                            "(or $property in key.properties) is missing.",
                    )
                storeFile = file(releaseKeystore)
                storePassword = required("ENVELO_KEYSTORE_PASSWORD", "storePassword")
                keyAlias = required("ENVELO_KEY_ALIAS", "keyAlias")
                keyPassword = required("ENVELO_KEY_PASSWORD", "keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (releaseKeystore != null) {
                    signingConfigs.getByName("release")
                } else {
                    // No key here: sign with the debug key so that
                    // `flutter run --release` keeps working. Such an APK cannot
                    // update a published release.
                    logger.warn("Envelo: no release key, release builds are signed with the debug key.")
                    signingConfigs.getByName("debug")
                }
        }
    }
}

dependencies {
    // FileProvider, to hand downloaded updates to the Android installer.
    implementation("androidx.core:core:1.19.1")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
