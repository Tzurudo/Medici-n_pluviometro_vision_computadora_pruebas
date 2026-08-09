import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    // Register a MethodChannel for OpenCV ArUco detection.
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(name: "pluviometro/opencv", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      if call.method == "detectAruco" {
        // Expecting argument to be FlutterStandardTypedData with bytes
        if let args = call.arguments as? FlutterStandardTypedData {
          let bytes = args.data
          // TODO: Integrate OpenCV (Swift) here to detect ArUco markers.
          // Return a dictionary ["id": Int, "sidePx": Double, "rotation": Double]
          // For now return nil to allow Dart fallback heuristic.
          result(nil)
        } else {
          result(nil)
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/*
 iOS integration notes:
 - Add OpenCV.framework to the Xcode project and ensure it's embedded.
 - In the handler above, convert `bytes` to UIImage, then to cv::Mat and run
   ArUco detection (using Obj-C++/Swift bridging if necessary).
 - Return a dictionary: ["id": Int, "sidePx": Double, "rotation": Double]
 - See `docs/native_opencv_integration.md` for detailed steps and example code.
*/
