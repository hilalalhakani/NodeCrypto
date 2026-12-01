import ComposableArchitecture
import Foundation
import Keychain
import SharedModels

public extension SharedKey where Self == LocalUserSession {
    static var user: Self { Self() }
}

/// One atomic keychain record keeps the active session and the device's demo profile together.
public struct LocalUserSession: SharedKey {
    public typealias Value = User?
    public var id: KeychainKey { .user }

    private struct Record: Codable {
        let profile: User
        let isSignedIn: Bool
    }

    @Dependency(\.keychainManager) private var keychain
    public init() {}

    public func rememberedProfile() throws -> User? { try read()?.profile }

    public func subscribe(context: LoadContext<Value>, subscriber: SharedSubscriber<Value>) -> SharedSubscription {
        SharedSubscription {}
    }

    public func load(context: LoadContext<Value>, continuation: LoadContinuation<Value>) {
        do {
            let record = try read()
            continuation.resume(returning: record?.isSignedIn == true ? record?.profile : nil)
        } catch {
            continuation.resume(throwing: error)
        }
    }

    public func save(_ value: Value, context: SaveContext, continuation: SaveContinuation) {
        do {
            if let value {
                try write(Record(profile: value, isSignedIn: true))
            } else if let current = try read(), current.isSignedIn {
                try write(Record(profile: current.profile, isSignedIn: false))
            }
            continuation.resume()
        } catch {
            continuation.resume(throwing: error)
        }
    }

    private func write(_ record: Record) throws {
        try keychain.set(JSONEncoder().encode(record), .user)
    }

    private func read() throws -> Record? {
        do {
            let data = try keychain.get(.user)
            guard !data.isEmpty else { return nil }
            let decoder = JSONDecoder()
            // Previous versions stored a signed-in User directly under the same service and key.
            if let record = try? decoder.decode(Record.self, from: data) { return record }
            return try Record(profile: decoder.decode(User.self, from: data), isSignedIn: true)
        } catch KeychainManager.Error.itemNotFound {
            return nil
        }
    }
}
