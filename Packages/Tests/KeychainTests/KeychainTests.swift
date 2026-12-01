import Foundation
import Keychain
import Testing

struct KeychainTests {
    @Test func writeReadReplaceAndDelete() throws {
        let keychain = KeychainManager.test()
        #expect(try !keychain.contains(.user))
        #expect(throws: KeychainManager.Error.itemNotFound) { try keychain.get(.user) }
        try keychain.set(Data([1]), .user)
        #expect(try keychain.contains(.user))
        #expect(try keychain.get(.user) == Data([1]))
        try keychain.set(Data([2]), .user)
        #expect(try keychain.get(.user) == Data([2]))
        try keychain.delete(.user)
        try keychain.delete(.user)
        #expect(try !keychain.contains(.user))
    }

    @Test func clearingOneStorePreservesOtherStores() throws {
        let first = KeychainManager.test()
        let second = KeychainManager.test()
        try first.set(Data([1]), .user)
        try second.set(Data([2]), .user)
        try first.deleteAll()
        #expect(try !first.contains(.user))
        #expect(try second.get(.user) == Data([2]))
    }
}
