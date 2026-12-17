import Foundation

/// Listens to notifications that other apps send.
@MainActor
enum AppNotifications {
    static func stream(named name: String) -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let listener = Listener { continuation.yield() }
        // macOS normally holds these back while an app is in the background, which Sonorus always is.
        DistributedNotificationCenter.default().addObserver(
            listener,
            selector: #selector(Listener.received),
            name: Notification.Name(name),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
        continuation.onTermination = { _ in
            Task { @MainActor in DistributedNotificationCenter.default().removeObserver(listener) }
        }
        return stream
    }

    private final class Listener: NSObject, Sendable {
        private let action: @Sendable () -> Void
        init(action: @escaping @Sendable () -> Void) { self.action = action }
        @objc func received() { action() }
    }
}
