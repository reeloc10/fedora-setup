// File: app/build.gradle.kts
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

plugins {
    id("com.android.application") version "8.7.0" apply false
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
}
