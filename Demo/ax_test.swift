import Cocoa

let workspace = NSWorkspace.shared
guard let ncApp = workspace.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.notificationcenterui" }) else {
    print("NotificationCenter not running")
    exit(1)
}

let pid = ncApp.processIdentifier
var observer: AXObserver?

let callback: AXObserverCallback = { observer, element, notification, refcon in
    var role: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
    
    var title: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &title)
    
    var desc: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &desc)
    
    print("Notification Fired: \(notification)")
    print("Role: \(role ?? "nil" as CFTypeRef), Title: \(title ?? "nil" as CFTypeRef), Desc: \(desc ?? "nil" as CFTypeRef)")
}

let result = AXObserverCreate(pid, callback, &observer)
if result == .success, let observer = observer {
    let axApp = AXUIElementCreateApplication(pid)
    
    AXObserverAddNotification(observer, axApp, kAXWindowCreatedNotification as CFString, nil)
    AXObserverAddNotification(observer, axApp, kAXUIElementCreatedNotification as CFString, nil)
    AXObserverAddNotification(observer, axApp, kAXFocusedWindowChangedNotification as CFString, nil)
    AXObserverAddNotification(observer, axApp, kAXLayoutChangedNotification as CFString, nil)
    
    CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(observer), .defaultMode)
    print("Listening for NotificationCenter events... send a notification now!")
    CFRunLoopRun()
} else {
    print("Failed to create observer")
}
