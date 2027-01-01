import CryptoKit
import Foundation
import Security

/// Geçmişi diske yazarken şifreler (AES-GCM). Anahtar yalnızca bu Mac'in Anahtar Zinciri'nde durur.
struct Vault {
    let key: SymmetricKey

    func seal(_ data: Data) throws -> Data {
        guard let d = try AES.GCM.seal(data, using: key).combined else { throw CocoaError(.coderInvalidValue) }
        return d
    }

    func open(_ data: Data) throws -> Data { try AES.GCM.open(AES.GCM.SealedBox(combined: data), using: key) }

    /// Anahtarı okur, hiç yoksa oluşturur. Erişim reddedilirse nil döner; var olan anahtarın yerine yenisini koymaz.
    static func fromKeychain(service: String = "local.pegboard.clipboard") -> Vault? {
        let item: [CFString: Any] = [kSecClass: kSecClassGenericPassword,
                                     kSecAttrService: service, kSecAttrAccount: "history-key"]
        var found: CFTypeRef?
        var status = SecItemCopyMatching(item.merging([kSecReturnData: true]) { $1 } as CFDictionary, &found)
        if status == errSecSuccess, let d = found as? Data, d.count == 32 { return Vault(key: SymmetricKey(data: d)) }
        if status == errSecItemNotFound {
            let key = SymmetricKey(size: .bits256)
            status = SecItemAdd(item.merging([
                kSecAttrLabel: "Pegboard history", kSecValueData: key.withUnsafeBytes { Data($0) },
                kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            ]) { $1 } as CFDictionary, nil)
            if status == errSecSuccess { return Vault(key: key) }
        }
        NSLog("Pegboard: keychain unavailable (\(status))")
        return nil
    }
}
