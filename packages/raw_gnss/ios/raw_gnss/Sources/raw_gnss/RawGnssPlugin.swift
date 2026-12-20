import CoreLocation
import Flutter
import UIKit

/// iOS side of raw_gnss: the same "raw_gnss/fixes" stream as Android.
///
/// iOS has no raw GPS provider like Android's LocationManager.GPS_PROVIDER;
/// the closest is Core Location at BestForNavigation with the fitness
/// activity type, no distance filter and no automatic pausing. Speed is
/// Core Location's (GPS Doppler when available).
///
/// Updates keep coming with the screen off because the app declares the
/// "location" background mode and turns on allowsBackgroundLocationUpdates;
/// iOS then shows the blue location indicator. Like on Android, the plugin
/// is registered in every engine, including flutter_foreground_task's.
public class RawGnssPlugin: NSObject, FlutterPlugin, FlutterStreamHandler, CLLocationManagerDelegate {
  private var manager: CLLocationManager?
  private var events: FlutterEventSink?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = RawGnssPlugin()
    let channel = FlutterEventChannel(name: "raw_gnss/fixes", binaryMessenger: registrar.messenger())
    channel.setStreamHandler(instance)
  }

  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.events = events
    DispatchQueue.main.async { self.start() }
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    DispatchQueue.main.async { self.stop() }
    events = nil
    return nil
  }

  private func start() {
    stop()
    let m = CLLocationManager()
    m.delegate = self
    m.desiredAccuracy = kCLLocationAccuracyBestForNavigation
    m.distanceFilter = kCLDistanceFilterNone
    m.activityType = .fitness
    m.pausesLocationUpdatesAutomatically = false
    if Self.hasLocationBackgroundMode {
      m.allowsBackgroundLocationUpdates = true
      m.showsBackgroundLocationIndicator = true
    }
    manager = m
    // Like Android: report a disabled GPS but keep listening, so fixes
    // resume as soon as Location Services come back on.
    if !CLLocationManager.locationServicesEnabled() {
      send(error: "GPS_DISABLED", message: "Location Services are off")
    }
    if isDenied(authorization(of: m)) {
      send(error: "PERMISSION_DENIED", message: "Location permission denied")
    }
    m.startUpdatingLocation()
  }

  private func stop() {
    manager?.stopUpdatingLocation()
    manager?.delegate = nil
    manager = nil
  }

  /// allowsBackgroundLocationUpdates crashes without the Info.plist mode.
  private static var hasLocationBackgroundMode: Bool {
    let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []
    return modes.contains("location")
  }

  private func authorization(of m: CLLocationManager) -> CLAuthorizationStatus {
    if #available(iOS 14.0, *) { return m.authorizationStatus }
    return CLLocationManager.authorizationStatus()
  }

  private func isDenied(_ status: CLAuthorizationStatus) -> Bool {
    status == .denied || status == .restricted
  }

  private func send(error code: String, message: String) {
    events?(FlutterError(code: code, message: message, details: nil))
  }

  // MARK: CLLocationManagerDelegate

  public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let events else { return }
    for loc in locations where loc.horizontalAccuracy >= 0 {
      events(Self.toMap(loc))
    }
  }

  public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    if let e = error as? CLError {
      switch e.code {
      case .denied: send(error: "PERMISSION_DENIED", message: e.localizedDescription)
      case .locationUnknown: break // temporary, Core Location keeps trying
      default: break
      }
    }
  }

  @available(iOS 14.0, *)
  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if isDenied(manager.authorizationStatus) {
      send(error: "PERMISSION_DENIED", message: "Location permission denied")
    }
  }

  static func toMap(_ loc: CLLocation) -> [String: Any] {
    // A monotonic timestamp like Android's elapsedRealtimeNanos: the fix's
    // age subtracted from the system uptime.
    let age = max(0, Date().timeIntervalSince(loc.timestamp))
    let monotonic = ProcessInfo.processInfo.systemUptime - age
    var bearingAccuracy = 0.0
    if #available(iOS 13.4, *), loc.courseAccuracy >= 0 { bearingAccuracy = loc.courseAccuracy }
    var mocked = false
    if #available(iOS 15.0, *) { mocked = loc.sourceInformation?.isSimulatedBySoftware ?? false }
    return [
      "latitude": loc.coordinate.latitude,
      "longitude": loc.coordinate.longitude,
      "timeMs": Int64(loc.timestamp.timeIntervalSince1970 * 1000),
      "elapsedRealtimeNanos": monotonic > 0 ? Int64(monotonic * 1_000_000_000) : 0,
      "accuracy": loc.horizontalAccuracy,
      "altitude": loc.verticalAccuracy > 0 ? loc.altitude : 0.0,
      "altitudeAccuracy": loc.verticalAccuracy > 0 ? loc.verticalAccuracy : 0.0,
      "bearing": loc.course >= 0 ? loc.course : 0.0,
      "bearingAccuracy": bearingAccuracy,
      "hasSpeed": loc.speed >= 0,
      "speed": loc.speed >= 0 ? loc.speed : 0.0,
      "speedAccuracy": loc.speedAccuracy > 0 ? loc.speedAccuracy : 0.0,
      "isMocked": mocked,
    ]
  }
}
