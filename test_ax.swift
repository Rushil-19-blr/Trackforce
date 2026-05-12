import Cocoa
import ApplicationServices

func test() {
    guard let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.notificationcenterui" }) else {
        print("Notification Center not found")
        return
    }
    
    let axApp = AXUIElementCreateApplication(app.processIdentifier)
    var value: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &value)
    if result == .success, let windows = value as? [AXUIElement] {
        print("Found \(windows.count) windows in Notification Center")
        for window in windows {
            var title: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title)
            print("Window title: \(title ?? "none" as CFTypeRef)")
            
            var role: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXRoleAttribute as CFString, &role)
            print("Role: \(role ?? "none" as CFTypeRef)")
        }
    } else {
        print("No windows found or error: \(result.rawValue)")
    }
}
test()
