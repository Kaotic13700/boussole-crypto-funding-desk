plugins { id("com.android.application") }

// L'identifiant est définitif : Google ne permet plus de le changer après la première mise en ligne.
android {
    namespace = "fr.cgtdaher.app"
    compileSdk = 36
    defaultConfig {
        applicationId = "fr.cgtdaher.app"
        minSdk = 24          // Android 7, 2016
        targetSdk = 36       // Android 16, exigé par Google depuis le 31 août 2026
        versionCode = (System.getenv("NUMERO") ?: "1").toInt()
        versionName = "1.0"
        resourceConfigurations += "fr"
    }
    // La clé de signature ne se trouve jamais dans le projet : elle vient des secrets de la fabrique.
    signingConfigs {
        create("magasin") {
            System.getenv("CLE_FICHIER")?.let {
                storeFile = file(it)
                storePassword = System.getenv("CLE_MOT")
                keyAlias = System.getenv("CLE_ALIAS")
                keyPassword = System.getenv("CLE_MOT")
            }
        }
    }
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            if (System.getenv("CLE_FICHIER") != null) signingConfig = signingConfigs.getByName("magasin")
        }
    }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    lint { abortOnError = true; warningsAsErrors = false }
}
dependencies { implementation("com.google.androidbrowserhelper:androidbrowserhelper:2.7.4") }
