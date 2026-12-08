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

One EdDSA key builds each side directly: ``JWTIssuer/init(privateKey:)`` and
``JWTAuthenticator/init(publicKey:)``. For other algorithms or several keys, both take a
`JWTKeyCollection`. There each key carries a `kid`, its key identifier. Give the issuer the
`kid` of the key it signs with, and every token names that key in its header, so an
authenticator that holds several keys while one rotates verifies against the right one first.

With swift-configuration, ``JWTIssuer/init(config:)`` and ``JWTAuthenticator/init(config:)``
read the path of a PEM key file, and optionally its `kid`, from a `ConfigReader`. They come with
the `Configuration` package trait, which is on by default; depending on the package with
`traits: []` leaves swift-configuration out.

Authentication returns the verified payload or throws when verification fails. Whether a call
requires an identity, and what an authenticated identity may do, are the application's
decisions.

### Configuration

Each initializer reads its keys from the reader it is given, so the application scopes the
reader to choose a namespace:

```swift
let config = ConfigReader(provider: EnvironmentVariablesProvider())

// JWT_PRIVATE_KEY_PATH, and optionally JWT_KID, on the issuer.
let issuer = try await JWTIssuer<AppToken>(config: config.scoped(to: "jwt"))

// JWT_PUBLIC_KEY_PATH, and optionally JWT_KID, on every authenticating service.
let authenticator = try await JWTAuthenticator<AppToken>(config: config.scoped(to: "jwt"))
```

- `privateKeyPath` (string, required by ``JWTIssuer/init(config:)``): the PEM file of the
  Ed25519 private key that signs tokens.
- `publicKeyPath` (string, required by ``JWTAuthenticator/init(config:)``): the PEM file of the
  Ed25519 public key that verifies tokens.
- `kid` (string, optional, default none): the key's identifier. The issuer names it in each
  token's header, and the authenticator holds the key under it.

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

let issuer = await JWTIssuer<AppToken>(privateKey: privateKey)
let authenticator = await JWTAuthenticator<AppToken>(publicKey: publicKey)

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

### Building from configuration

- ``JWTIssuer/init(config:)``
- ``JWTAuthenticator/init(config:)``

### Design

- <doc:TokensAsCredentials>
