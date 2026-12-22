import UIKit
import Capacitor

// Eigener Bridge-Controller, damit das Widget-Plugin aus dem App-Ziel registriert wird.
class KymViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(WidgetBridgePlugin())
    }
}
