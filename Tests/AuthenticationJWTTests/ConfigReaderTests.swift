// Copyright (c) 2026 Zaid Rahhawi
// SPDX-License-Identifier: MIT
// See LICENSE for license information.

#if Configuration

import AuthenticationJWT
import Configuration
import JWTKit
import Testing

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

@Suite
struct ConfigReaderTests {
    let privateKey = try! EdDSA.PrivateKey(curve: .ed25519)

    /// Writes `pem` to a new file in the temporary directory and returns its path.
    func temporaryPEMFile(_ pem: String) throws -> String {
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).pem")
        try Data(pem.utf8).write(to: url)
        return url.path(percentEncoded: false)
    }

    func config(_ values: [AbsoluteConfigKey: ConfigValue]) -> ConfigReader {
        ConfigReader(provider: InMemoryProvider(values: values))
    }

    func token() -> TestToken {
        TestToken(
            subject: "alice",
            issuer: "https://auth.example.com",
            audience: "posts",
            expirationDate: Date(timeIntervalSince1970: (Date().timeIntervalSince1970 + 3600).rounded(.down)),
            role: "user"
        )
    }

    /// Returns the `kid` the token's header names, or `nil` when it names none.
    func headerKeyIdentifier(of token: String) throws -> String? {
        let header = try #require(token.split(separator: ".").first)
        let base64 = String(header).replacing("-", with: "+").replacing("_", with: "/")
        let padding = String(repeating: "=", count: (4 - base64.count % 4) % 4)
        let headerJSON = try #require(Data(base64Encoded: base64 + padding))
        return try JSONDecoder().decode([String: String].self, from: headerJSON)["kid"]
    }

    @Test("An issuer and an authenticator built from key files in the configuration round-trip a token")
    func configuredKeysRoundTrip() async throws {
        let privateKeyPath = try temporaryPEMFile(privateKey.pemRepresentation)
        let publicKeyPath = try temporaryPEMFile(privateKey.publicKey.pemRepresentation)
        defer {
            try? FileManager.default.removeItem(atPath: privateKeyPath)
            try? FileManager.default.removeItem(atPath: publicKeyPath)
        }
        let issuer = try await JWTIssuer<TestToken>(config: config(["privateKeyPath": .init(.string(privateKeyPath), isSecret: false)]))
        let authenticator = try await JWTAuthenticator<TestToken>(
            config: config(["publicKeyPath": .init(.string(publicKeyPath), isSecret: false)])
        )
        let payload = token()

        let credential = try await issuer.issue(for: payload)

        #expect(try headerKeyIdentifier(of: credential) == nil)
        #expect(try await authenticator.authenticate(credential) == payload)
    }

    @Test("A configured kid is named in each token's header and holds the authenticator's key")
    func configuredKeyIdentifierIsNamed() async throws {
        let privateKeyPath = try temporaryPEMFile(privateKey.pemRepresentation)
        let publicKeyPath = try temporaryPEMFile(privateKey.publicKey.pemRepresentation)
        defer {
            try? FileManager.default.removeItem(atPath: privateKeyPath)
            try? FileManager.default.removeItem(atPath: publicKeyPath)
        }
        let issuer = try await JWTIssuer<TestToken>(
            config: config([
                "privateKeyPath": .init(.string(privateKeyPath), isSecret: false),
                "kid": "2026-11",
            ])
        )
        let authenticator = try await JWTAuthenticator<TestToken>(
            config: config([
                "publicKeyPath": .init(.string(publicKeyPath), isSecret: false),
                "kid": "2026-11",
            ])
        )
        let payload = token()

        let credential = try await issuer.issue(for: payload)

        #expect(try headerKeyIdentifier(of: credential) == "2026-11")
        #expect(try await authenticator.authenticate(credential) == payload)
    }

    @Test("An authenticator built from a configuration with no public key path fails with a configuration error")
    func missingPublicKeyPathFails() async throws {
        let error = await #expect(throws: (any Error).self) {
            try await JWTAuthenticator<TestToken>(config: config([:]))
        }
        #expect(String(describing: try #require(error)).contains("publicKeyPath"))
    }

    @Test("An issuer built from a configuration with no private key path fails with a configuration error")
    func missingPrivateKeyPathFails() async throws {
        let error = await #expect(throws: (any Error).self) {
            try await JWTIssuer<TestToken>(config: config([:]))
        }
        #expect(String(describing: try #require(error)).contains("privateKeyPath"))
    }

    @Test("An authenticator configured with a key file that does not exist fails")
    func missingKeyFileFails() async throws {
        let path = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).pem").path(percentEncoded: false)

        await #expect(throws: (any Error).self) {
            try await JWTAuthenticator<TestToken>(config: config(["publicKeyPath": .init(.string(path), isSecret: false)]))
        }
    }
}

#endif
