import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

kotlin {
    jvmToolchain(21)
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21)
    }
}

val signingFile = rootProject.file(
    providers.environmentVariable("WEATHER_SIGNING_FILE").orNull ?: "key.properties"
)
val signing = Properties().apply {
    if (signingFile.isFile) signingFile.inputStream().use { load(it) }
}
val verifyUploadSigning = tasks.register("verifyUploadSigning") {
    doLast {
        val fields = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        check(fields.all { !signing.getProperty(it).isNullOrBlank() }) {
            "Release signing requires WEATHER_SIGNING_FILE or android/key.properties."
        }
        check(signing.getProperty("keyAlias") != "androiddebugkey") {
            "A debug key cannot be used for distribution."
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(verifyUploadSigning)
}

android {
    namespace = "app.weatherinsights.mobile"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion
    buildToolsVersion = "36.1.0"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
        isCoreLibraryDesugaringEnabled = true
    }


    defaultConfig {
        applicationId = "app.weatherinsights.mobile"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("upload") {
            storeFile = signing.getProperty("storeFile")?.let { signingFile.parentFile.resolve(it) }
            storePassword = signing.getProperty("storePassword")
            keyAlias = signing.getProperty("keyAlias")
            keyPassword = signing.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("upload")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}