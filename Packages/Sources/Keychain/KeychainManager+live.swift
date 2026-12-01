import Foundation
import Security

public extension KeychainManager {
    static func live(service: String) -> Self {
        @Sendable func query(_ key: KeychainKey? = nil) -> [String: Any] {
            var query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service
            ]
            if let key { query[kSecAttrAccount as String] = key.rawValue }
            return query
        }

        @Sendable func check(_ status: OSStatus) throws {
            guard status == errSecSuccess else { throw Error.securityError(status) }
        }

        @Sendable func delete(_ key: KeychainKey?) throws {
            let status = SecItemDelete(query(key) as CFDictionary)
            if status != errSecItemNotFound { try check(status) }
        }

        return Self { data, key in
            let attributes = [kSecValueData as String: data]
            let search = query(key)
            let status = SecItemUpdate(search as CFDictionary, attributes as CFDictionary)
            guard status == errSecItemNotFound else { return try check(status) }

            var record = search
            record[kSecValueData as String] = data
            record[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            let added = SecItemAdd(record as CFDictionary, nil)
            if added == errSecDuplicateItem {
                try check(SecItemUpdate(search as CFDictionary, attributes as CFDictionary))
            } else {
                try check(added)
            }
        } delete: { key in
            try delete(key)
        } deleteAll: {
            try delete(nil)
        } get: { key in
            var search = query(key)
            search[kSecReturnData as String] = true
            var result: CFTypeRef?
            let status = SecItemCopyMatching(search as CFDictionary, &result)
            if status == errSecItemNotFound { throw Error.itemNotFound }
            try check(status)
            guard let data = result as? Data else { throw Error.operationError }
            return data
        } contains: { key in
            let status = SecItemCopyMatching(query(key) as CFDictionary, nil)
            if status == errSecItemNotFound { return false }
            try check(status)
            return true
        }
    }
}
