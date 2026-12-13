import ComposableArchitecture
import SharedModels
import SQLiteData

public extension SharedKey where Self == DatabaseKey<User?> {
    static var user: Self {
        Self { db in
            try UserSession.where(\.isSignedIn).fetchOne(db)?.profile
        } persist: { db, user in
            if let user {
                try UserSession.upsert {
                    UserSession(profile: user, isSignedIn: true)
                }.execute(db)
            } else {
                try UserSession.update { $0.isSignedIn = false }.execute(db)
            }
        }
    }
}
