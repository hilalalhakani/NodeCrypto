import ComposableArchitecture
import Foundation

public extension KeychainManager {
    static func test() -> Self {
        let items = LockIsolated<[KeychainKey: Data]>([:])
        return Self { value, key in
            items.withValue { $0[key] = value }
        } delete: { key in
            items.withValue { $0[key] = nil }
        } deleteAll: {
            items.withValue { $0.removeAll() }
        } get: { key in
            guard let data = items.value[key] else { throw Error.itemNotFound }
            return data
        } contains: { key in
            items.value[key] != nil
        }
    }
}
