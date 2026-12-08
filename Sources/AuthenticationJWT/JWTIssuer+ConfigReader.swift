// Copyright (c) 2026 Zaid Rahhawi
// SPDX-License-Identifier: MIT
// See LICENSE for license information.

#if Configuration

public import Configuration
import JWTKit

extension JWTIssuer {
    /// An issuer that signs tokens with the EdDSA private key in the PEM file the configuration
    /// names.
    ///
    /// The initializer reads its keys from `config` as given; to keep them under a namespace,
    /// scope the reader before passing it in:
    ///
    /// ```swift
    /// let issuer = try await JWTIssuer<AppToken>(config: config.scoped(to: "jwt"))
    /// ```
    ///
    /// ## Configuration keys
    ///
    /// - `privateKeyPath` (string, required): The path of a PEM file holding the Ed25519 private
    ///   key that signs the tokens.
    /// - `kid` (string, optional, default: none): The key's identifier. When set, the issuer
    ///   names it in each token's header, as with ``init(keys:kid:)``. When absent, tokens name
    ///   no key, as with ``init(privateKey:)``.
    ///
    /// - Parameter config: The reader to read the configuration keys from.
    /// - Throws: An error if `privateKeyPath` is missing, the file can't be read, or it doesn't
    ///   hold an EdDSA private key in PEM format.
    public init(config: ConfigReader) async throws {
        let pem = try readPEMFile(atPath: config.requiredString(forKey: "privateKeyPath"))
        let privateKey = try EdDSA.PrivateKey(pem: pem)

        if let kid = config.string(forKey: "kid") {
            let identifier = JWKIdentifier(string: kid)
            let keys = JWTKeyCollection()
            await keys.add(eddsa: privateKey, kid: identifier)
            self.init(keys: keys, kid: identifier)
        } else {
            await self.init(privateKey: privateKey)
        }
    }
}

#endif
