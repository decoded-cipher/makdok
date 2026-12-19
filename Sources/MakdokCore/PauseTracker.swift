/// Decides when sampling should stop because nobody can see the tray.
public struct PauseTracker: Equatable, Sendable {
    public enum Event: Sendable {
        case screenSlept, screenWoke
        case systemWillSleep, systemWoke(screenIsAsleep: Bool)
        case userSwitchedOut, userSwitchedIn
    }

    private var screenAsleep = false
    private var systemAsleep = false
    private var userAway = false

    public init() {}

    public var isPaused: Bool { screenAsleep || systemAsleep || userAway }

    public mutating func handle(_ event: Event) {
        switch event {
        case .screenSlept: screenAsleep = true
        case .screenWoke:
            // A lit screen means the Mac is awake, even if that message was missed.
            screenAsleep = false
            systemAsleep = false
        case .systemWillSleep: systemAsleep = true
        case .systemWoke(let screenIsAsleep):
            systemAsleep = false
            screenAsleep = screenIsAsleep
        case .userSwitchedOut: userAway = true
        case .userSwitchedIn: userAway = false
        }
    }
}
