import Core
import Network

/// Reads the first answer of the system about the network and stops. Only used after a failed sign in.
struct NetworkConnectivity: ConnectivityChecking {
    func isOnline() async -> Bool {
        for await path in NWPathMonitor() {
            return path.status == .satisfied
        }
        // Cancelled before an answer: do not blame the connection.
        return true
    }
}
