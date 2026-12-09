import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
    private var appMenu: FlutterMethodChannel?
    private var instanceSync: InstanceSyncChannel?
    private var hiddenAtLaunch = false

    @IBAction func showAbout(_ sender: Any?) {
        appMenu?.invokeMethod("showAbout", arguments: nil)
    }

    override func awakeFromNib() {
        let flutterViewController = FlutterViewController()
        let windowFrame = self.frame
        self.contentViewController = flutterViewController
        self.setFrame(windowFrame, display: true)
        
        let messenger = flutterViewController.engine.binaryMessenger
        appMenu = FlutterMethodChannel(name: "flclash/app-menu", binaryMessenger: messenger)
        instanceSync = InstanceSyncChannel(messenger: messenger)
        RegisterGeneratedPlugins(registry: flutterViewController)
        super.awakeFromNib()
    }
    override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
        super.order(place, relativeTo: otherWin)
        // Only the first order hides the window, which Dart shows once it is configured.
        if !hiddenAtLaunch {
            hiddenAtLaunch = true
            setIsVisible(false)
        }
    }
}
