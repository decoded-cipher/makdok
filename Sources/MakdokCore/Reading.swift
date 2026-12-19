/// The outcome of asking a sampler for a value.
public enum Reading<Value> {
    case value(Value)
    /// The sampler needs one more sample before it can report a difference.
    case warmingUp
    /// The system did not provide the value.
    case unavailable
}

extension Reading: Equatable where Value: Equatable {}
extension Reading: Sendable where Value: Sendable {}

extension Reading {
    /// The value to show next: keeps the old one while warming up, clears it on failure.
    func replacing(_ old: Value?) -> Value? {
        switch self {
        case .value(let new): new
        case .warmingUp: old
        case .unavailable: nil
        }
    }
}
