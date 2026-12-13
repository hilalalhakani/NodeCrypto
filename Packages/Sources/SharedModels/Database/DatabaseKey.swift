import ComposableArchitecture
import SQLiteData

public struct DatabaseKey<Value: Sendable>: SharedKey {
    public struct ID: Hashable {
        fileprivate let database: ObjectIdentifier
    }

    private let database: any DatabaseWriter
    private let fetch: @Sendable (Database) throws -> Value
    private let persist: @Sendable (Database, Value) throws -> Void

    package init(
        fetch: @escaping @Sendable (Database) throws -> Value,
        persist: @escaping @Sendable (Database, Value) throws -> Void
    ) {
        @Dependency(\.defaultDatabase) var database
        self.database = database
        self.fetch = fetch
        self.persist = persist
    }

    public var id: ID { ID(database: ObjectIdentifier(database)) }

    public func load(context: LoadContext<Value>, continuation: LoadContinuation<Value>) {
        do {
            continuation.resume(returning: try database.read(fetch))
        } catch {
            continuation.resume(throwing: error)
        }
    }

    public func save(_ value: Value, context: SaveContext, continuation: SaveContinuation) {
        continuation.resume(with: Result {
            try database.write { db in try persist(db, value) }
        })
    }

    public func subscribe(context: LoadContext<Value>, subscriber: SharedSubscriber<Value>) -> SharedSubscription {
        SharedSubscription {}
    }
}
