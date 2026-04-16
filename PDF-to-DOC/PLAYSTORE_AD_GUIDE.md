# Google Ads & Play Store Publishing Guide

This guide covers the two major steps: integrating **Google AdMob** and preparing your app for the **Google Play Store**.

---

## Part 1: Integrating Google Ads (AdMob)

### Step 1: Set up AdMob Account
1.  Go to [AdMob](https://admob.google.com/) and sign up.
2.  Add your app to AdMob (select Android).
3.  **Important:** Copy your **App ID** (looks like `ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX`).
4.  Create an **Ad Unit** (e.g., Banner or Interstitial) and copy its **Ad Unit ID**.

### Step 2: Update Flutter Project
Add the dependency to your `pubspec.yaml`:
```yaml
dependencies:
  google_mobile_ads: ^5.1.0
```
Then run `flutter pub get`.

### Step 3: Android Configuration
Open `android/app/src/main/AndroidManifest.xml` and add your App ID inside the `<application>` tag:
```xml
<manifest>
    <application>
        <!-- Sample AdMob App ID: ca-app-pub-3940256099942544~3347511713 -->
        <meta-data
            android:name="com.google.android.gms.ads.APPLICATION_ID"
            android:value="YOUR_ADMOB_APP_ID_HERE"/>
    </application>
</manifest>
```

### Step 4: Initialize & Use Ads
In `lib/main.dart`, initialize the SDK:
```dart
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(const MyApp());
}
```

---

## Part 2: Preparing for Google Play Store

### Step 1: Create a Digital Signature (Keystore)
Google requires all apps to be signed. Run this in your terminal:
```powershell
keytool -genkey -v -keystore D:\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
*   **Keep this file safe!** If you lose it, you can never update your app again.

### Step 2: Configure `android/key.properties`
Create a file at `android/key.properties`:
```properties
storePassword=your_password
keyPassword=your_password
keyAlias=upload
storeFile=D:/upload-keystore.jks
```

### Step 3: Update `android/app/build.gradle`
Reference the key in your build configuration (standard Flutter setup).

### Step 4: App Privacy Policy (Mandatory)
Since your app handles files and uses Ads, Google **requires** a Privacy Policy.
*   You must host this on a website (GitHub Pages is a good free option).
*   It must state:
    1.  What data you collect (None/Files processed in-memory).
    2.  That you use Google AdMob (which collects device IDs for ads).

### Step 5: Generate the App Bundle (.aab)
Play Store no longer accepts APKs for new apps. You must use AAB:
```powershell
flutter build appbundle --release
```
The file will be at: `build/app/outputs/bundle/release/app-release.aab`.

---

## Part 3: Play Console Checklist
1.  **Developer Account:** Pay the $25 one-time fee to Google.
2.  **Store Listing:** Provide high-res icon (512x512), feature graphic (1024x500), and at least 2 screenshots.
3.  **Data Safety Section:** You must disclose that the app processes files but doesn't store them, and that AdMob collects device IDs.
4.  **Testing:** Google now requires 20 testers for 14 days for new personal accounts before you can go to Production.

---

**Next Steps:**
1.  Would you like me to add the `google_mobile_ads` dependency and code to your project?
2.  Do you have an AdMob account ready?
