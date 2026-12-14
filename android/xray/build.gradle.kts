plugins {
    id("com.android.library")
    id("kotlin-android")
}

android {
    namespace = "app.duality.xray"
    compileSdk = 34

    defaultConfig {
        minSdk = 23
        targetSdk = 34
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = "11"
    }
}

dependencies {
    // AAR is now included in the app module to avoid AAR-in-AAR issue
    compileOnly(files("libXray/libxray.aar"))
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3")
}
// libxray.aar is put in place by scripts/fetch.sh (the app's fetchDownloads task); this module
// compiles against it, so that task runs first.
tasks.named("preBuild") { dependsOn(":app:fetchDownloads") }
