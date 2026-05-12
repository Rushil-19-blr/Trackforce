import Foundation

class Observer {
    @objc func notificationFired(notification: Notification) {
        print("Distributed Notification Fired: \(notification.name)")
        print("UserInfo: \(notification.userInfo ?? [:])")
    }
}

let observer = Observer()
DistributedNotificationCenter.default().addObserver(
    observer,
    selector: #selector(Observer.notificationFired(notification:)),
    name: nil,
    object: nil
)

print("Listening for ALL distributed notifications...")
RunLoop.main.run(until: Date(timeIntervalSinceNow: 5))
