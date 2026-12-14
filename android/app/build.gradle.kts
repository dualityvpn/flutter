import java.util.Base64
import java.util.Properties
import java.io.FileInputStream
import java.net.URI
import org.gradle.api.DefaultTask
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.provider.Property
import org.gradle.api.tasks.Input
import org.gradle.api.tasks.OutputDirectory
import org.gradle.api.tasks.TaskAction

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// The application id the app is published under is not in the repository: deps/fetch.sh puts
// android/identity.properties in place from the private assets (README, "What a build
// downloads"). A checkout without it builds with the stand-in android/identity.example.properties
// (com.example.duality); a release build is refused then.
val identityFile = rootProject.file("identity.properties")
val identityExampleFile = rootProject.file("identity.example.properties")
fun loadIdentity(file: java.io.File) = Properties().apply { file.inputStream().use { load(it) } }
val identity = if (identityFile.exists()) {
    loadIdentity(identityFile)
} else {
    logger.warn("android/identity.properties is missing: using android/identity.example.properties (a release build is refused).")
    loadIdentity(identityExampleFile)
}
val publishedApplicationId: String = identity.getProperty("applicationId")
    ?: throw GradleException("android/identity.properties has no applicationId")
val exampleApplicationId: String = loadIdentity(identityExampleFile).getProperty("applicationId")

// The build-time values (`--dart-define-from-file deps/env/<env>.json`) as Flutter hands them
// to Gradle: the `dart-defines` property, comma-separated base64 of `key=value`.
val dartDefines: Map<String, String> = (project.findProperty("dart-defines") as String?)
    .orEmpty()
    .split(",")
    .filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
    .filter { it.contains("=") }
    .associate { it.substringBefore("=") to it.substringAfter("=") }

// android/app/google-services.json is not in the repository; the release workflows write
// it from the secret GOOGLE_SERVICES_JSON. A checkout without it gets a copy of the
// example file, whose values are fake: the app builds, Firebase does not work in it.
// A release build with the example file is refused.
val googleServicesFile = file("google-services.json")
val googleServicesExampleFile = file("google-services.example.json")
if (!googleServicesFile.exists()) {
    logger.warn("android/app/google-services.json is missing: using a copy of google-services.example.json (fake values, Firebase does not work).")
    googleServicesExampleFile.copyTo(googleServicesFile)
}

// What the build takes from outside the repository is listed in deps/downloads.lock (README, "What a
// build downloads"): the geo databases, the tunnel library and the artwork (the real files, or
// the stand-ins from deps/placeholders/). deps/fetch.sh puts them in place and uses no network
// when they already are. It runs before preBuild (the launcher icon is an Android resource,
// the .aar a dependency) and before Flutter bundles assets/ (compileFlutterBuild<Variant>,
// which does not depend on preBuild). A release build refuses the stand-ins.
val fetchDownloads by tasks.registering(Exec::class) {
    workingDir = rootProject.projectDir.parentFile
    commandLine("sh", "deps/fetch.sh")
}
// The product constants lib/generated/product_config.dart are generated from the product
// catalogue that deps/fetch.sh put in catalog/, or are the stand-in from deps/placeholders/ (README,
// "Strings and product constants"). Dart is compiled in compileFlutterBuild<Variant>, after this.
// A release build refuses the stand-in.
val generateProductConfig by tasks.registering(Exec::class) {
    dependsOn(fetchDownloads)
    workingDir = rootProject.projectDir.parentFile
    commandLine("bash", "scripts/generate_l10n.sh", "--constants")
}
tasks.named("preBuild") { dependsOn(fetchDownloads, generateProductConfig) }
tasks.matching { it.name.startsWith("compileFlutterBuild") }.configureEach {
    dependsOn(fetchDownloads, generateProductConfig)
}

gradle.taskGraph.whenReady {
    val buildsRelease = allTasks.any { it.project == project && it.name.endsWith("ReleaseGoogleServices") }
    if (buildsRelease && googleServicesFile.readText() == googleServicesExampleFile.readText()) {
        throw GradleException(
            "android/app/google-services.json is the example file. A release build needs the real one " +
                "(README, \"Inputs that are not in the repository\")."
        )
    }
    if (buildsRelease && publishedApplicationId == exampleApplicationId) {
        throw GradleException(
            "android/identity.properties is missing. A release build needs it from the private assets: " +
                "run `make fetch-real` (README, \"What a build downloads\")."
        )
    }
    if (buildsRelease) {
        fetchDownloads.configure { args("--require-real") }
        generateProductConfig.configure { args("--require-real") }
    }
}

android {
    // The package of the Kotlin code and of R. The application id is another value (below).
    namespace = "app.duality"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.0.12433566"
    
    packaging {
        // compress .so binary libraries
        jniLibs.useLegacyPackaging = true
    }
    
    androidResources {
        // don't compress binary resources
        noCompress += "rcc"
    }
    
    lint {
        checkReleaseBuilds = false
    }
    
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = publishedApplicationId
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Path prefix of the AppsFlyer OneLink invite links claimed in AndroidManifest.xml.
        // Without the value the prefix matches no generated link.
        manifestPlaceholders["appsflyerOneLinkId"] = dartDefines["appsflyer_one_link_id"] ?: "unset"
        // Host of the OneLink invite links claimed in AndroidManifest.xml.
        manifestPlaceholders["appsflyerOneLinkDomain"] =
            dartDefines["appsflyer_one_link_domain"]?.takeIf { it.isNotEmpty() } ?: "invite.example.com"
        // Host of the site's referral links (https://<host>/referral) claimed in AndroidManifest.xml.
        manifestPlaceholders["websiteHost"] =
            dartDefines["website_url"]?.let { URI(it).host } ?: "example.com"
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // exclude coroutine debug resource from release build
            packaging {
                resources.excludes += "DebugProbesKt.bin"
            }
            // android/key.properties (README, "Inputs that are not in the repository").
            signingConfig = signingConfigs.getByName("release")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            resValue("string", "duality_vpn_dev", "dev flavor")
        }
        create("prod") {
            dimension = "default"
            resValue("string", "duality_vpn", "prod flavor")
        }
    }
}

flutter {
    source = "../.."
}

// Components named after the application id. The launcher activity and the Quick Settings tile
// have been <application id>.MainActivity and <application id>.xray.DualityTileService since the
// first release; a home screen icon and a tile added to Quick Settings refer to those names, and
// a launcher or Android drops them when the class is gone. The Kotlin code is in the package
// app.duality, so each variant gets a subclass under the old name, which AndroidManifest.xml
// declares as ${applicationId}.MainActivity and ${applicationId}.xray.DualityTileService.
abstract class GenerateComponentsNamedAfterApplicationId : DefaultTask() {
    @get:Input
    abstract val applicationId: Property<String>

    @get:OutputDirectory
    abstract val outputDirectory: DirectoryProperty

    @TaskAction
    fun generate() {
        val root = outputDirectory.get().asFile
        root.deleteRecursively()
        mapOf(
            "MainActivity" to "app.duality.MainActivity",
            "xray.DualityTileService" to "app.duality.xray.DualityTileService",
        ).forEach { (name, superclass) ->
            val qualifiedName = "${applicationId.get()}.$name"
            val file = root.resolve(qualifiedName.replace('.', '/') + ".java")
            file.parentFile.mkdirs()
            file.writeText(
                "// Generated by android/app/build.gradle.kts. Do not edit.\n" +
                    "package ${qualifiedName.substringBeforeLast('.')};\n\n" +
                    "public class ${qualifiedName.substringAfterLast('.')} extends $superclass {}\n"
            )
        }
    }
}

androidComponents {
    onVariants { variant ->
        val generate = tasks.register<GenerateComponentsNamedAfterApplicationId>(
            "generate${variant.name.replaceFirstChar { it.uppercase() }}ComponentsNamedAfterApplicationId"
        ) {
            applicationId.set(variant.applicationId)
        }
        variant.sources.java?.addGeneratedSourceDirectory(
            generate,
            GenerateComponentsNamedAfterApplicationId::outputDirectory,
        )
    }
}

dependencies {
  // Firebase BoM: the versions of the Firebase libraries below
  implementation(platform("com.google.firebase:firebase-bom:33.16.0"))
  implementation("com.google.firebase:firebase-analytics")

  // Google Play Billing Library - required for Google Play monetization features
  implementation("com.android.billingclient:billing:8.0.0")
  // For AppsFlyer
  implementation("com.android.installreferrer:installreferrer:2.2")
  
  // Security crypto for encrypted shared preferences
  implementation("androidx.security:security-crypto:1.1.0-alpha06")

  // Xray VPN dependencies
  implementation(project(":xray"))
  implementation(files("../xray/libXray/libxray.aar"))  // Custom libxray with xray-core + tun2socks
  implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3")

  // JVM unit tests for the pure NetworkChangeDecider (no Robolectric needed — the
  // decider is framework-free). Runs via e.g. `./gradlew :app:testDevDebugUnitTest`.
  testImplementation("junit:junit:4.13.2")
  testImplementation("org.jetbrains.kotlin:kotlin-test-junit")
}
