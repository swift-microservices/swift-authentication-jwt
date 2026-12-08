// Copyright (c) 2026 Zaid Rahhawi
// SPDX-License-Identifier: MIT
// See LICENSE for license information.

#if Configuration

public import Configuration
import JWTKit

extension JWTAuthenticator {
    /// An authenticator that verifies tokens signed with one EdDSA key, whose public half is in
    /// the PEM file the configuration names.
    ///
    /// The initializer reads its keys from `config` as given; to keep them under a namespace,
    /// scope the reader before passing it in:
    ///
    /// ```swift
    /// let authenticator = try await JWTAuthenticator<AppToken>(config: config.scoped(to: "jwt"))
    /// ```
    ///
    /// ## Configuration keys
    ///
    /// - `publicKeyPath` (string, required): The path of a PEM file holding the Ed25519 public
    ///   key that verifies the tokens.
    /// - `kid` (string, optional, default: none): The key's identifier. When set, the key is held
    ///   under this `kid`, as ``JWTIssuer/init(config:)`` names it in each token's header. When
    ///   absent, the key is the collection's default key, as with ``init(publicKey:)``.
    ///
    /// - Parameter config: The reader to read the configuration keys from.
    /// - Throws: An error if `publicKeyPath` is missing, the file can't be read, or it doesn't
    ///   hold an EdDSA public key in PEM format.
    public init(config: ConfigReader) async throws {
        let pem = try readPEMFile(atPath: config.requiredString(forKey: "publicKeyPath"))
        let publicKey = try EdDSA.PublicKey(pem: pem)

        if let kid = config.string(forKey: "kid") {
            let keys = JWTKeyCollection()
            await keys.add(eddsa: publicKey, kid: JWKIdentifier(string: kid))
            self.init(keys: keys)
        } else {
            await self.init(publicKey: publicKey)
        }
    }
}

#endif
