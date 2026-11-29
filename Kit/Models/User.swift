/// A member of the household.
public struct User: Decodable, Hashable, Sendable {
    public let id: Int
    public let username: String
    public let name: String
    public let email: String?
    /// The time of day from which the user is asked how the meals of the day were; `nil` when nobody asks.
    public let mealCheckTime: ClockTime?
}

/// Answer to a successful sign-in.
public struct SignInResult: Decodable, Sendable {
    /// API token for the device.
    public let token: String
    /// The user who signed in.
    public let user: User
}
