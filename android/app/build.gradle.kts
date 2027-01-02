import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// APP_FLAVOR arrives via --dart-define (workflow flavor input); read it
// back from the dart-defines Gradle property so the god3rd build gets
// its own applicationId instead of overwriting the manga app.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.mapNotNull { encoded ->
            runCatching {
                val decoded =
                    String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
                val idx = decoded.indexOf('=')
                if (idx <= 0) null
                else decoded.substring(0, idx) to decoded.substring(idx + 1)
            }.getOrNull()
        }
        ?.toMap()
        ?: emptyMap()
val isGod3rd = dartDefines["APP_FLAVOR"] == "god3rd"

android {
    // Fixed namespace/applicationId: flutter create in CI only fills in
    // missing platform files, so this committed template is what every
    // build uses. Same package + same signing key below means new APKs
    // install over the old app and keep its data (favorites/history).
    namespace = "com.example.eh_kazumi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.eh_kazumi"
        if (isGod3rd) {
            applicationIdSuffix = ".god3rd"
        }
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // Fixed release key committed with the project (personal
            // test repo): CI runners are ephemeral, so the default
            // debug key changed every build and updates could not be
            // installed over the previous version.
            storeFile = file("manga-release.p12")
            storePassword = "eh-manga-release"
            keyAlias = "eh-manga"
            keyPassword = "eh-manga-release"
            storeType = "PKCS12"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// AGP 9 removed the android.kotlinOptions DSL; set the Kotlin JVM
// target through the Kotlin plugin's compilerOptions instead.
kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
