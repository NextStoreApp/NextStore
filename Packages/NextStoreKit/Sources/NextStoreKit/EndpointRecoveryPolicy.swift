public enum EndpointRecoveryPolicy {
    /// A forced endpoint refresh is warranted when the RemotePairing port changed or
    /// the operation failed because the device endpoint was unavailable/unreachable.
    public static func shouldForceRefresh(portChanged: Bool, errorIsEndpointRelated: Bool) -> Bool {
        portChanged || errorIsEndpointRelated
    }

    public static func shouldRefreshAfterStart(wasUnconfigured: Bool, isRemotePairing: Bool, usesLocalVPN: Bool) -> Bool {
        wasUnconfigured && isRemotePairing && usesLocalVPN
    }

    public static func shouldRetryVPNFailure(isReadinessCheck: Bool, usesLocalVPN: Bool, hasPortOverride: Bool) -> Bool {
        isReadinessCheck && usesLocalVPN && !hasPortOverride
    }
}
