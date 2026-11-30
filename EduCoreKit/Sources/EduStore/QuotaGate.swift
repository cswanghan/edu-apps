public enum QuotaGate {
    public static func allowsUse(
        usage: Int,
        freeLimit: Int,
        entitlement: EntitlementSnapshot
    ) -> Bool {
        entitlement.isPro || max(usage, 0) < freeLimit
    }

    public static func allowsItem<ID: Hashable>(
        _ item: ID,
        freeItems: Set<ID>,
        packProductID: String? = nil,
        entitlement: EntitlementSnapshot
    ) -> Bool {
        entitlement.isPro
            || freeItems.contains(item)
            || packProductID.map(entitlement.activeProductIDs.contains) == true
    }
}
