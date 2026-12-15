import OSLog

/// Release builds avoid persisting a separate history of menu bar activity.
public enum Log {
    private static let logger = Logger(subsystem: HivebarCoreInfo.bundleId, category: "app")
    public static func info(_ message: String) {
        #if DEBUG
        logger.debug("\(message, privacy: .private)")
        #endif
    }
    public static func error(_ message: String) {
        logger.error("\(message, privacy: .private)")
    }
}
