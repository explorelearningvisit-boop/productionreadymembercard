plugins {
    id("com.android.application")
}

android {
    namespace = "com.badgym.runner_hud"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.badgym.runner_hud"
        minSdk = 26
        targetSdk = 35
        versionCode = 20
        versionName = "3.1.0"
        manifestPlaceholders["appLabel"] = "BAD GYM Cloud v${versionName} (#${versionCode})"
    }

    testOptions {
        unitTests.isReturnDefaultValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}
