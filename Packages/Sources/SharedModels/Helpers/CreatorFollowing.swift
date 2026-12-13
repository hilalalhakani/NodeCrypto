import ComposableArchitecture
import SQLiteData

public extension SharedKey where Self == DatabaseKey<[String: Bool]>.Default {
    static var creatorFollowOverrides: Self {
        Self[DatabaseKey { db in
            try Dictionary(uniqueKeysWithValues: CreatorFollow.fetchAll(db).map { ($0.id, $0.isFollowing) })
        } persist: { db, overrides in
            let existing = try CreatorFollow.fetchAll(db)
            for row in existing where overrides[row.id] == nil {
                try CreatorFollow.find(row.id).delete().execute(db)
            }
            let rows = overrides.map { CreatorFollow(id: $0.key, isFollowing: $0.value) }
            if !rows.isEmpty {
                try CreatorFollow.upsert { rows }.execute(db)
            }
        }, default: [:]]
    }
}

public extension Creator {
    static func followingCount(in creators: [Self]) -> Int {
        @SharedReader(.creatorFollowOverrides) var overrides
        return creators.filter { overrides[$0.id] ?? $0.isFollowing }.count
    }
}
