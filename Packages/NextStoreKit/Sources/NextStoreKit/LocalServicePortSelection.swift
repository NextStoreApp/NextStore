/// Chooses the port advertised by this device's own Bonjour service instance.
///
/// Every iPhone, iPad and Mac on the network advertises `_remotepairing._tcp` with its
/// own port, so a port is only taken from an instance that belongs to this device, or
/// from the only instance found.
public enum LocalServicePortSelection {
    public struct Instance: Equatable, Sendable {
        public let name: String
        public let port: UInt16
        public let isOnLoopbackInterface: Bool
        public let addresses: [String]

        public init(name: String, port: UInt16, isOnLoopbackInterface: Bool, addresses: [String]) {
            self.name = name
            self.port = port
            self.isOnLoopbackInterface = isOnLoopbackInterface
            self.addresses = addresses
        }
    }

    public static let loopbackAddresses: Set<String> = ["127.0.0.1", "::1"]

    public static func selectPort(from instances: [Instance], localAddresses: Set<String>) -> UInt16? {
        let valid = instances.filter { $0.port > 0 }
        if let local = valid.first(where: { $0.isOnLoopbackInterface }) {
            return local.port
        }

        let ownAddresses = Set(localAddresses.map(normalize)).union(loopbackAddresses)
        if let local = valid.first(where: { !ownAddresses.isDisjoint(with: $0.addresses.map(normalize)) }) {
            return local.port
        }

        let names = Set(valid.map(\.name))
        return names.count == 1 ? valid.first?.port : nil
    }

    static func normalize(_ address: String) -> String {
        let unscoped = address.split(separator: "%", maxSplits: 1).first.map(String.init) ?? address
        return unscoped.lowercased()
    }
}
