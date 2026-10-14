import java.util.Properties
import java.io.FileInputStream
import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")

if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val keyAliasVal = keystoreProperties.getProperty("keyAlias")?.trim()
val keyPasswordVal = keystoreProperties.getProperty("keyPassword")?.trim()
val storeFileVal = keystoreProperties.getProperty("storeFile")?.trim()
val storePasswordVal = keystoreProperties.getProperty("storePassword")?.trim()
val storeFileObj = if (!storeFileVal.isNullOrEmpty()) file(storeFileVal) else null
val hasReleaseSigning = !keyAliasVal.isNullOrEmpty() &&
    !keyPasswordVal.isNullOrEmpty() &&
    !storePasswordVal.isNullOrEmpty() &&
    storeFileObj != null && storeFileObj.exists()

android {
    namespace = "com.amaltracker.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.amaltracker.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                keyAlias = keyAliasVal
                keyPassword = keyPasswordVal
                storeFile = storeFileObj
                storePassword = storePasswordVal
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // C6 Enforcement: Never fall back to debug signing for release builds
            signingConfig = signingConfigs.getByName("release")
        }
    }

    testOptions {
        unitTests.isReturnDefaultValues = true
    }
}

gradle.taskGraph.whenReady {
    val isReleaseBuildRequested = allTasks.any { task ->
        val name = task.name.lowercase()
        name.contains("release") && (name.contains("assemble") || name.contains("bundle") || name.contains("package"))
    }
    if (isReleaseBuildRequested) {
        if (!hasReleaseSigning) {
            val missing = mutableListOf<String>()
            if (!keystorePropertiesFile.exists()) {
                missing.add("android/key.properties does not exist (expected at: ${keystorePropertiesFile.absolutePath})")
            }
            if (keyAliasVal.isNullOrEmpty()) missing.add("keyAlias is missing or empty in key.properties")
            if (keyPasswordVal.isNullOrEmpty()) missing.add("keyPassword is missing or empty in key.properties")
            if (storePasswordVal.isNullOrEmpty()) missing.add("storePassword is missing or empty in key.properties")
            if (storeFileVal.isNullOrEmpty()) {
                missing.add("storeFile is missing or empty in key.properties")
            } else if (storeFileObj != null && !storeFileObj.exists()) {
                missing.add("keystore file '${storeFileObj.absolutePath}' does not exist")
            }

            throw GradleException(
                """
                |========================================================================================
                | RELEASE BUILD ABORTED (C6 Enforcement):
                | Release builds MUST be signed with production keys and cannot fall back to debug signing.
                |
                | Missing release signing configuration:
                | - ${missing.joinToString("\n| - ")}
                |
                | Please provide a valid android/key.properties file with production keystore details.
                |========================================================================================
                """.trimMargin()
            )
        }

        // Validate production Supabase dart-defines if passed via Flutter CLI
        val dartDefinesRaw = (project.findProperty("dart-defines") as? String) ?: ""
        var hasSupabaseUrl = false
        var hasSupabaseAnonKey = false
        if (dartDefinesRaw.isNotBlank()) {
            val decodedDefines = dartDefinesRaw.split(",").mapNotNull { encoded ->
                try {
                    String(Base64.getDecoder().decode(encoded.trim()), Charsets.UTF_8)
                } catch (e: Exception) {
                    null
                }
            }
            hasSupabaseUrl = decodedDefines.any { def: String ->
                def.startsWith("SUPABASE_URL=") && def.removePrefix("SUPABASE_URL=").isNotBlank()
            }
            hasSupabaseAnonKey = decodedDefines.any { def: String ->
                def.startsWith("SUPABASE_ANON_KEY=") && def.removePrefix("SUPABASE_ANON_KEY=").isNotBlank()
            }
        }

        if (!hasSupabaseUrl || !hasSupabaseAnonKey) {
            val missingDefines = mutableListOf<String>()
            if (!hasSupabaseUrl) missingDefines.add("--dart-define=SUPABASE_URL=https://<project-ref>.supabase.co")
            if (!hasSupabaseAnonKey) missingDefines.add("--dart-define=SUPABASE_ANON_KEY=<public-anon-key>")
            throw GradleException(
                """
                |========================================================================================
                | RELEASE BUILD ABORTED (C6 Enforcement):
                | Release builds MUST include production Supabase environment variables.
                |
                | Missing required dart-defines:
                | - ${missingDefines.joinToString("\n| - ")}
                |
                | Please compile using:
                | flutter build appbundle --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
                |========================================================================================
                """.trimMargin()
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Prayer-time calculation for the home-screen widget. The app's Dart
    // `adhan` package is a port of this library, so both agree to the minute
    // (see PrayerWidgetParityTest). ~28 KB, no transitive dependencies.
    implementation("com.batoulapps.adhan:adhan:1.2.1")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20210307")
    testImplementation("org.mockito:mockito-core:4.11.0")
}