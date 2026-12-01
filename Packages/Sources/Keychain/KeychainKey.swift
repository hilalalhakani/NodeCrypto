import ComposableArchitecture
import Foundation

public extension SharedReaderKey {
    static func keychain<Value: Codable & Sendable & Equatable>(_ key: KeychainKey) -> Self
    where Self == SharedKeychainKey<Value> {
        SharedKeychainKey(key: key)
    }
}

public struct SharedKeychainKey<Item: Codable & Sendable & Equatable>: SharedKey, Hashable {
    public typealias Value = Item?
    private let key: KeychainKey
    @Dependency(\.keychainManager) private var keychainManager

    public init(key: KeychainKey) { self.key = key }

    public func subscribe(context: LoadContext<Value>, subscriber: SharedSubscriber<Value>) -> SharedSubscription {
        SharedSubscription {}
    }

    public func load(context: LoadContext<Value>, continuation: LoadContinuation<Value>) {
        do {
            let data = try keychainManager.get(key)
            guard !data.isEmpty else { return continuation.resumeReturningInitialValue() }
            continuation.resume(returning: try JSONDecoder().decode(Value.self, from: data))
        } catch KeychainManager.Error.itemNotFound {
            continuation.resumeReturningInitialValue()
        } catch {
            continuation.resume(throwing: error)
        }
    }

    public func save(_ value: Value, context: SaveContext, continuation: SaveContinuation) {
        do {
            if let value {
                try keychainManager.set(JSONEncoder().encode(value), key)
            } else {
                try keychainManager.delete(key)
            }
            continuation.resume()
        } catch {
            continuation.resume(throwing: error)
        }
    }

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }

    public func hash(into hasher: inout Hasher) { hasher.combine(key) }
}
