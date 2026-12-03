plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

import java.util.Properties

// CI writes android/key.properties; local release builds use the same path.
// storeFile is resolved relative to android/app/ (where upload-keystore.jks lives).
val keyPropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keyPropertiesFile.exists()

// IzzyOnDroid ≤30 MB: omit libmpv / media_kit native libs from store APKs.
// Pass `-PstoreEmbedOnly=true` together with `--dart-define=NICE_TV_EMBED_ONLY=true`.
val storeEmbedOnly =
    (project.findProperty("storeEmbedOnly") as String?)?.equals(
        "true",
        ignoreCase = true,
    ) == true

android {
    namespace = "tv.nice.nice_tv"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications (java.time APIs on older Android).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "tv.nice.nice_tv"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    packaging {
        jniLibs {
            if (storeEmbedOnly) {
                excludes +=
                    setOf(
                        "**/libmpv.so",
                        "**/libmediakitandroidhelper.so",
                    )
            }
        }
    }

    if (hasReleaseKeystore) {
        val props = Properties()
        keyPropertiesFile.inputStream().use { stream -> props.load(stream) }
        signingConfigs.create("release") {
            storeFile = file(props["storeFile"] as String)
            storePassword = props["storePassword"] as String
            keyAlias = props["keyAlias"] as String
            keyPassword = props["keyPassword"] as String
        }
    }

    buildTypes {
        release {
            // Do not throw during configuration — Gradle evaluates release for
            // assembleDebug / flutter run as well. Fail only when a release
            // task is actually scheduled (see taskGraph.whenReady below).
            if (hasReleaseKeystore) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any { task ->
        val name = task.name
        name.contains("Release") &&
            (
                name.startsWith("assemble") ||
                    name.startsWith("bundle") ||
                    name.startsWith("package") ||
                    name.startsWith("minify")
            )
    }
    if (buildingRelease && !hasReleaseKeystore) {
        throw GradleException(
            "Release signing requires android/key.properties. " +
                "Debug-signed release APKs are rejected by IzzyOnDroid / F-Droid.",
        )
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
