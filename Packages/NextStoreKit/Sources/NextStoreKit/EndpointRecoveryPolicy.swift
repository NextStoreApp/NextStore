public enum EndpointRecoveryPolicy {
    /// A forced endpoint refresh is warranted when the RemotePairing port changed or
    /// the operation failed because the device endpoint was unavailable/unreachable.
    public static func shouldForceRefresh(portChanged: Bool, errorIsEndpointRelated: Bool) -> Bool {
        portChanged || errorIsEndpointRelated
    }
}
