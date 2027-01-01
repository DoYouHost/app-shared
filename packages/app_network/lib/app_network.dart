/// The home Wi-Fi name, network changes and the location permission behind them.
///
/// The plugin declares `ACCESS_NETWORK_STATE` and `ACCESS_WIFI_STATE` only. An
/// application that reads the name adds to its own manifest:
///
/// ```xml
/// <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
/// <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
/// <!-- Only to read it while no screen of the application is visible. -->
/// <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
/// ```
///
/// Without them every read answers [WifiSsidMissing.permission] (or
/// [WifiSsidMissing.backgroundPermission]) and no dialog can be shown.
library;

export 'src/home_wifi_permission.dart';
export 'src/wifi_network.dart';
