// File: build.gradle.kts
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

plugins {
    id("com.android.application")
}

android {
    namespace = "org.reeloc10.helloworld"
    compileSdk = 35

    defaultConfig {
        applicationId = "org.reeloc10.helloworld"
        minSdk = 24
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
