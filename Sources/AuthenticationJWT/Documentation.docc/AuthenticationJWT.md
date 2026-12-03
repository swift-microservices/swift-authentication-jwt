# ``AuthenticationJWT``

A bearer token as a JSON Web Token: issued with a private key, proved with the public one.

## Overview

``JWTIssuer`` is a `CredentialIssuer<Payload, String>` and ``JWTAuthenticator`` is an
`Authenticator<String, Payload>`, both from swift-authentication, over jwt-kit. The credential is
the token string a transport reads from an `Authorization` header or metadata; the identity is
the payload the token carries.

The payload is the application's type. This package asks only that it be a `JWTPayload`, and
leaves which claims to enforce to the payload's own `verify(using:)`: the issuer, the audience,
and the expiry at least.

Each key carries a `kid`, its key identifier. Give the issuer the `kid` of the key it signs with,
and every token names that key in its header, so an authenticator that holds several keys while
one rotates verifies against the right one first.

Authentication returns the verified payload or throws when verification fails. Whether a call
requires an identity, and what an authenticated identity may do, are the application's
decisions.

### User authentication

mTLS secures service connections. Each receiving service authenticates users by verifying the
original JWT's signature and required claims. Apply bearer authentication to user routes
and RPC descriptors, and check user permissions in the owning use case.

### Example

```swift
struct AppToken: JWTPayload {
    enum CodingKeys: String, CodingKey {
        case subject = "sub"
        case issuer = "iss"
        case audience = "aud"
        case expirationDate = "exp"
        case role
    }

    let subject: String
    let issuer: String
    let audience: String
    let expirationDate: Date
    let role: String

    func verify(using algorithm: some JWTAlgorithm) throws {
        try ExpirationClaim(value: expirationDate).verifyNotExpired()
        try AudienceClaim(value: [audience]).verifyIntendedAudience(includes: "posts")
        guard issuer == "https://auth.example.com" else {
            throw JWTError.claimVerificationFailure(failedClaim: IssuerClaim(value: issuer), reason: "unexpected issuer")
        }
    }
}

let signingKeys = JWTKeyCollection()
await signingKeys.add(eddsa: privateKey, kid: "2026-11")
let issuer = JWTIssuer<AppToken>(keys: signingKeys, kid: "2026-11")

let verificationKeys = JWTKeyCollection()
await verificationKeys.add(eddsa: publicKey, kid: "2026-11")
let authenticator = JWTAuthenticator<AppToken>(keys: verificationKeys)

let token = try await issuer.issue(
    for: AppToken(
        subject: "alice",
        issuer: "https://auth.example.com",
        audience: "posts",
        expirationDate: .now + 3600,
        role: "user"
    )
)
let claims = try await authenticator.authenticate(token)
```

## Topics

### Issuing and proving

- ``JWTIssuer``
- ``JWTAuthenticator``

### Design

- <doc:TokensAsCredentials>
