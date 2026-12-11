// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// [FirebaseOptions] per flavor. Originally FlutterFire-generated; now hand-maintained
/// because each flavor has its own registered Firebase apps (docs/environments.md).
/// Dev and staging both live in the `suuuperxo-dev` project for now, but as separate
/// apps so Crashlytics and Analytics never mix the two. Android and iOS only.
class DefaultFirebaseOptions {
  static FirebaseOptions forFlavor(String? flavor) {
    if (kIsWeb || (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS)) {
      throw UnsupportedError('Firebase is configured for Android and iOS only.');
    }
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    return switch (flavor) {
      'dev' => isIos ? iosDev : androidDev,
      'staging' => isIos ? iosStaging : androidStaging,
      'prod' => isIos ? iosProd : androidProd,
      _ => throw StateError('No Firebase apps for flavor "$flavor".'),
    };
  }

  static const _apiKeyAndroid = 'AIzaSyCYXEHal9H14eeM5cw_KRIaiTMsaVr5Dv8';
  static const _apiKeyIos = 'AIzaSyBoNGnWyyrAr5gT6NgIj_yYq1OVeOLmWm0';

  static const FirebaseOptions androidDev = FirebaseOptions(
    apiKey: _apiKeyAndroid,
    appId: '1:9303332921:android:c8099ebddf33b20d0395e8',
    messagingSenderId: '9303332921',
    projectId: 'suuuperxo-dev',
    storageBucket: 'suuuperxo-dev.firebasestorage.app',
  );

  static const FirebaseOptions androidStaging = FirebaseOptions(
    apiKey: _apiKeyAndroid,
    appId: '1:9303332921:android:bd7ca6b8cc8728200395e8',
    messagingSenderId: '9303332921',
    projectId: 'suuuperxo-dev',
    storageBucket: 'suuuperxo-dev.firebasestorage.app',
  );

  static const FirebaseOptions iosDev = FirebaseOptions(
    apiKey: _apiKeyIos,
    appId: '1:9303332921:ios:d1026afe912e5bc90395e8',
    messagingSenderId: '9303332921',
    projectId: 'suuuperxo-dev',
    storageBucket: 'suuuperxo-dev.firebasestorage.app',
    iosBundleId: 'com.zg0ul.suuuperxo.dev',
  );

  static const FirebaseOptions iosStaging = FirebaseOptions(
    apiKey: _apiKeyIos,
    appId: '1:9303332921:ios:c484096fa6d6cd610395e8',
    messagingSenderId: '9303332921',
    projectId: 'suuuperxo-dev',
    storageBucket: 'suuuperxo-dev.firebasestorage.app',
    iosBundleId: 'com.zg0ul.suuuperxo.staging',
  );
  static const FirebaseOptions androidProd = FirebaseOptions(
    apiKey: 'AIzaSyACzdX1ueKeH4kahNhr_v11mSWyBhKYGuc',
    appId: '1:211187181566:android:f49005ab97deef5ce7c2af',
    messagingSenderId: '211187181566',
    projectId: 'suuuperxo',
    storageBucket: 'suuuperxo.firebasestorage.app',
  );

  static const FirebaseOptions iosProd = FirebaseOptions(
    apiKey: 'AIzaSyAjUH1Hl5p5lfpBiub-aW45K3EuxQbvhOA',
    appId: '1:211187181566:ios:5153b5ef4224ba4fe7c2af',
    messagingSenderId: '211187181566',
    projectId: 'suuuperxo',
    storageBucket: 'suuuperxo.firebasestorage.app',
    iosBundleId: 'com.zg0ul.suuuperxo',
  );
}
