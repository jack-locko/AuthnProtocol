# AuthnProtocol

Self-sovereign credential protocol creating synthetic exposure to decentralized attestation systems, permissionless verification infrastructure, and privacy-preserving identity technology.

## Overview

AuthnProtocol is a Clarity smart contract deployed on the Stacks blockchain that enables decentralized identity and credential management. The protocol allows trusted issuers to create verifiable credentials for holders, which can then be verified by any third party in a trustless manner.

## Features

- **Issuer Registration**: Entities can register as credential issuers with trust scoring
- **Credential Schemas**: Define custom credential types with metadata
- **Credential Issuance**: Issue cryptographic credentials to holders with configurable validity periods
- **Credential Verification**: Permissionless verification of credential validity
- **Credential Revocation**: Both issuers and holders can revoke credentials
- **Delegation System**: Issuers can delegate verification rights to other principals
- **Trust Scoring**: Built-in reputation system for issuers
- **Expiration Management**: Automatic credential expiration based on block height

## Technical Specifications

| Property | Value |
|----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Contract Version | 1.0.0 |
| Max Credentials per Holder | 50 |
| Max Credential Types | 100 |

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission for operation |
| u101 | ERR-CREDENTIAL-NOT-FOUND | Credential ID does not exist |
| u102 | ERR-CREDENTIAL-EXPIRED | Credential has passed expiration |
| u103 | ERR-CREDENTIAL-REVOKED | Credential has been revoked |
| u104 | ERR-ISSUER-NOT-REGISTERED | Issuer not found in registry |
| u105 | ERR-ISSUER-ALREADY-REGISTERED | Issuer already exists |
| u106 | ERR-INVALID-CREDENTIAL-TYPE | Invalid credential type specified |
| u107 | ERR-HOLDER-MISMATCH | Holder does not match credential |
| u108 | ERR-ALREADY-VERIFIED | Credential already verified by caller |
| u109 | ERR-SCHEMA-NOT-FOUND | Schema ID does not exist |
| u110 | ERR-INVALID-EXPIRY | Invalid expiration value |

### Credential Status Values

| Value | Status | Description |
|-------|--------|-------------|
| u1 | ACTIVE | Credential is valid and active |
| u2 | REVOKED | Credential has been revoked |
| u3 | EXPIRED | Credential has expired |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/AuthnProtocol.git
cd AuthnProtocol
```

2. Navigate to the contract directory:
```bash
cd AuthnProtocol_contract
```

3. Install dependencies and check the contract:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as an Issuer

```clarity
(contract-call? .AuthnProtocol register-issuer "Acme Verification Services")
```

### Create a Credential Schema

```clarity
(contract-call? .AuthnProtocol create-schema
    "employment-verification"
    "Verifies current employment status with an organization")
```

### Issue a Credential

```clarity
(contract-call? .AuthnProtocol issue-credential
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; holder
    u0                                            ;; schema-id
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; credential-hash
    u52560                                        ;; validity-blocks (~1 year)
    (some "ipfs://QmXxx..."))                     ;; metadata-uri
```

### Verify a Credential

```clarity
(contract-call? .AuthnProtocol verify-credential u0)
```

### Revoke a Credential

```clarity
(contract-call? .AuthnProtocol revoke-credential u0)
```

### Grant Delegate Rights

```clarity
(contract-call? .AuthnProtocol grant-delegate 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)
```

## Contract Functions Documentation

### Public Functions

#### register-issuer
```clarity
(define-public (register-issuer (name (string-ascii 64))))
```
Registers the caller as a credential issuer with the specified name. Each issuer starts with a trust score of 100.

**Parameters:**
- `name`: Display name for the issuer (max 64 ASCII characters)

**Returns:** `(response bool uint)` - Success or error

---

#### create-schema
```clarity
(define-public (create-schema (name (string-ascii 64)) (description (string-ascii 256))))
```
Creates a new credential schema that defines a type of credential.

**Parameters:**
- `name`: Schema name (max 64 ASCII characters)
- `description`: Schema description (max 256 ASCII characters)

**Returns:** `(response bool uint)` - Success or error

---

#### issue-credential
```clarity
(define-public (issue-credential
    (holder principal)
    (schema-id uint)
    (credential-hash (buff 32))
    (validity-blocks uint)
    (metadata-uri (optional (string-ascii 256)))))
```
Issues a new credential to a holder.

**Parameters:**
- `holder`: Principal receiving the credential
- `schema-id`: ID of the credential schema
- `credential-hash`: 32-byte hash of credential data
- `validity-blocks`: Number of blocks until expiration
- `metadata-uri`: Optional URI for off-chain metadata

**Returns:** `(response uint uint)` - Credential ID or error

---

#### verify-credential
```clarity
(define-public (verify-credential (credential-id uint)))
```
Verifies a credential and records the verification.

**Parameters:**
- `credential-id`: ID of the credential to verify

**Returns:** `(response bool uint)` - Success or error

---

#### revoke-credential
```clarity
(define-public (revoke-credential (credential-id uint)))
```
Revokes a credential. Only the issuer or holder can revoke.

**Parameters:**
- `credential-id`: ID of the credential to revoke

**Returns:** `(response bool uint)` - Success or error

---

#### grant-delegate
```clarity
(define-public (grant-delegate (delegate principal)))
```
Grants verification delegate rights to another principal.

**Parameters:**
- `delegate`: Principal to grant delegation rights

**Returns:** `(response bool uint)` - Success or error

---

#### revoke-delegate
```clarity
(define-public (revoke-delegate (delegate principal)))
```
Revokes verification delegate rights from a principal.

**Parameters:**
- `delegate`: Principal to revoke delegation rights from

**Returns:** `(response bool uint)` - Success or error

---

#### deactivate-issuer
```clarity
(define-public (deactivate-issuer (issuer principal)))
```
Deactivates an issuer. Only callable by contract owner.

**Parameters:**
- `issuer`: Principal of the issuer to deactivate

**Returns:** `(response bool uint)` - Success or error

---

#### reactivate-issuer
```clarity
(define-public (reactivate-issuer (issuer principal)))
```
Reactivates a deactivated issuer. Only callable by contract owner.

**Parameters:**
- `issuer`: Principal of the issuer to reactivate

**Returns:** `(response bool uint)` - Success or error

### Read-Only Functions

#### get-credential
```clarity
(define-read-only (get-credential (credential-id uint)))
```
Returns credential details by ID.

---

#### get-issuer
```clarity
(define-read-only (get-issuer (issuer principal)))
```
Returns issuer registration details.

---

#### get-schema
```clarity
(define-read-only (get-schema (schema-id uint)))
```
Returns schema details by ID.

---

#### get-holder-credentials
```clarity
(define-read-only (get-holder-credentials (holder principal)))
```
Returns list of credential IDs held by a principal.

---

#### check-credential-validity
```clarity
(define-read-only (check-credential-validity (credential-id uint)))
```
Returns boolean indicating if credential is currently valid.

---

#### get-verification
```clarity
(define-read-only (get-verification (credential-id uint) (verifier principal)))
```
Returns verification record for a credential-verifier pair.

---

#### is-registered-issuer
```clarity
(define-read-only (is-registered-issuer (issuer principal)))
```
Returns boolean indicating if principal is a registered active issuer.

---

#### is-active-delegate
```clarity
(define-read-only (is-active-delegate (issuer principal) (delegate principal)))
```
Returns boolean indicating if delegate is active for an issuer.

---

#### get-credential-count
```clarity
(define-read-only (get-credential-count))
```
Returns total number of credentials issued.

---

#### get-schema-count
```clarity
(define-read-only (get-schema-count))
```
Returns total number of schemas created.

---

#### get-credential-status
```clarity
(define-read-only (get-credential-status (credential-id uint)))
```
Returns human-readable status string: "active", "expired", or "revoked".

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd AuthnProtocol_contract
clarinet console
```

2. Deploy the contract (automatic in console):
```clarity
::advance_stacks_chain_tip 1
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Apply deployment with your mainnet wallet:
```bash
clarinet deployments apply --mainnet
```

## Project Structure

```
AuthnProtocol/
├── README.md
└── AuthnProtocol_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── AuthnProtocol.clar
    └── tests/
        └── (test files)
```

## Security Notes

1. **Contract Owner Privileges**: The contract owner (deployer) has administrative rights to deactivate/reactivate issuers. Ensure the deploying wallet is secured appropriately.

2. **Credential Hash Integrity**: The `credential-hash` should be a cryptographic hash (e.g., SHA-256) of the actual credential data stored off-chain. Verify hash algorithms match between on-chain and off-chain systems.

3. **Expiration by Block Height**: Credentials expire based on Stacks block height, not wall-clock time. Account for block time variations (~10 minutes per block on average).

4. **Holder Credential Limit**: Each holder can have a maximum of 50 credentials. Plan credential management accordingly.

5. **Revocation Finality**: Once a credential is revoked, it cannot be reactivated. Issue a new credential if needed.

6. **Trust Score**: The initial trust score of 100 is a placeholder. Implement additional logic for trust score modification based on your governance requirements.

7. **Metadata URI Security**: When using `metadata-uri`, ensure the referenced content is immutable (e.g., IPFS CID) to prevent credential data manipulation.

8. **No Upgradeability**: This contract has no upgrade mechanism. Deploy carefully and consider proxy patterns for future upgradeability needs.

## License

This project is licensed under the terms specified in the LICENSE file.

## Contributing

Contributions are welcome. Please ensure all changes pass `clarinet check` and include appropriate tests.
