plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

android {
    namespace = "com.example.carwithin"
    compileSdk {
        version = release(37)
    }

    defaultConfig {
        // Separate application id on purpose: this build is installed next to the official
        // CarWithin release instead of replacing it (different signature, different app slot).
        applicationId = "com.xmz28.carwithin.xiaomi"
        minSdk = 26
        targetSdk = 36
        // Local build numbering: every build bumps versionCode and appends it as the fourth
        // versionName segment (1.0.7 -> 1.0.7.9 -> 1.0.7.10). Use android\tools\bump-version.ps1.
        versionCode = 10
        versionName = "1.0.7.10"

        buildConfigField("String", "OFFICIAL_APPLICATION_ID", "\"com.xmz28.carwithin\"")

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildTypes {
        release {
            optimization {
                enable = false
            }
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
}

dependencies {
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.compose.material3)
    implementation("androidx.compose.animation:animation")
    implementation("androidx.compose.material:material-icons-core:1.7.8")
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    testImplementation(libs.junit)
    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    androidTestImplementation(libs.androidx.espresso.core)
    androidTestImplementation(libs.androidx.junit)
    debugImplementation(libs.androidx.compose.ui.test.manifest)
    debugImplementation(libs.androidx.compose.ui.tooling)
}
