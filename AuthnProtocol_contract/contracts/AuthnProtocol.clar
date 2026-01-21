;; title: AuthnProtocol
;; version: 1.0.0
;; summary: Self-sovereign credential protocol for decentralized attestation
;; description: A permissionless verification infrastructure enabling privacy-preserving
;;              identity technology with synthetic exposure to decentralized attestation systems.

;; =====================================
;; TRAITS
;; =====================================

;; =====================================
;; CONSTANTS
;; =====================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u101))
(define-constant ERR-CREDENTIAL-EXPIRED (err u102))
(define-constant ERR-CREDENTIAL-REVOKED (err u103))
(define-constant ERR-ISSUER-NOT-REGISTERED (err u104))
(define-constant ERR-ISSUER-ALREADY-REGISTERED (err u105))
(define-constant ERR-INVALID-CREDENTIAL-TYPE (err u106))
(define-constant ERR-HOLDER-MISMATCH (err u107))
(define-constant ERR-ALREADY-VERIFIED (err u108))
(define-constant ERR-SCHEMA-NOT-FOUND (err u109))
(define-constant ERR-INVALID-EXPIRY (err u110))

;; Credential status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-REVOKED u2)
(define-constant STATUS-EXPIRED u3)

;; Protocol constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-CREDENTIAL-TYPES u100)

;; =====================================
;; DATA VARIABLES
;; =====================================

;; Credential counter for unique IDs
(define-data-var credential-nonce uint u0)

;; Schema counter for credential types
(define-data-var schema-nonce uint u0)

;; Protocol pause state
(define-data-var protocol-paused bool false)

;; =====================================
;; DATA MAPS
;; =====================================

;; Registered issuers (attestation authorities)
(define-map issuers
    principal
    {
        name: (string-ascii 64),
        registered-at: uint,
        credentials-issued: uint,
        is-active: bool,
        trust-score: uint
    }
)

;; Credential schemas (types of credentials)
(define-map credential-schemas
    uint
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        issuer: principal,
        created-at: uint,
        is-active: bool
    }
)

;; Main credential storage
(define-map credentials
    uint
    {
        holder: principal,
        issuer: principal,
        schema-id: uint,
        credential-hash: (buff 32),
        issued-at: uint,
        expires-at: uint,
        status: uint,
        metadata-uri: (optional (string-ascii 256))
    }
)

;; Holder's credential list (principal -> list of credential IDs)
(define-map holder-credentials
    principal
    (list 50 uint)
)

;; Verification records
(define-map verifications
    { credential-id: uint, verifier: principal }
    {
        verified-at: uint,
        is-valid: bool
    }
)

;; Delegated verification rights
(define-map verification-delegates
    { issuer: principal, delegate: principal }
    {
        granted-at: uint,
        is-active: bool
    }
)

;; =====================================
;; PRIVATE FUNCTIONS
;; =====================================

;; Check if caller is the contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if issuer is registered and active
(define-private (is-valid-issuer (issuer principal))
    (match (map-get? issuers issuer)
        issuer-data (get is-active issuer-data)
        false
    )
)

;; Generate next credential ID
(define-private (get-next-credential-id)
    (let ((current-id (var-get credential-nonce)))
        (var-set credential-nonce (+ current-id u1))
        current-id
    )
)

;; Generate next schema ID
(define-private (get-next-schema-id)
    (let ((current-id (var-get schema-nonce)))
        (var-set schema-nonce (+ current-id u1))
        current-id
    )
)

;; Check if credential is valid (not expired, not revoked)
(define-private (is-credential-valid (credential-id uint))
    (match (map-get? credentials credential-id)
        cred (and
            (is-eq (get status cred) STATUS-ACTIVE)
            (> (get expires-at cred) stacks-block-height)
        )
        false
    )
)

;; =====================================
;; PUBLIC FUNCTIONS
;; =====================================

;; Register a new issuer (attestation authority)
(define-public (register-issuer (name (string-ascii 64)))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? issuers caller)) ERR-ISSUER-ALREADY-REGISTERED)
        (ok (map-set issuers caller {
            name: name,
            registered-at: stacks-block-height,
            credentials-issued: u0,
            is-active: true,
            trust-score: u100
        }))
    )
)

;; Create a new credential schema
(define-public (create-schema
    (name (string-ascii 64))
    (description (string-ascii 256)))
    (let (
        (caller tx-sender)
        (schema-id (get-next-schema-id))
    )
        (asserts! (is-valid-issuer caller) ERR-ISSUER-NOT-REGISTERED)
        (ok (map-set credential-schemas schema-id {
            name: name,
            description: description,
            issuer: caller,
            created-at: stacks-block-height,
            is-active: true
        }))
    )
)

;; Issue a new credential to a holder
(define-public (issue-credential
    (holder principal)
    (schema-id uint)
    (credential-hash (buff 32))
    (validity-blocks uint)
    (metadata-uri (optional (string-ascii 256))))
    (let (
        (caller tx-sender)
        (credential-id (get-next-credential-id))
        (expires-at (+ stacks-block-height validity-blocks))
    )
        ;; Verify issuer is registered
        (asserts! (is-valid-issuer caller) ERR-ISSUER-NOT-REGISTERED)

        ;; Verify schema exists
        (asserts! (is-some (map-get? credential-schemas schema-id)) ERR-SCHEMA-NOT-FOUND)

        ;; Verify validity period is reasonable
        (asserts! (> validity-blocks u0) ERR-INVALID-EXPIRY)

        ;; Store the credential
        (map-set credentials credential-id {
            holder: holder,
            issuer: caller,
            schema-id: schema-id,
            credential-hash: credential-hash,
            issued-at: stacks-block-height,
            expires-at: expires-at,
            status: STATUS-ACTIVE,
            metadata-uri: metadata-uri
        })

        ;; Update holder's credential list
        (let ((current-creds (default-to (list) (map-get? holder-credentials holder))))
            (map-set holder-credentials holder
                (unwrap! (as-max-len? (append current-creds credential-id) u50) ERR-INVALID-CREDENTIAL-TYPE))
        )

        ;; Update issuer stats
        (match (map-get? issuers caller)
            issuer-data (map-set issuers caller (merge issuer-data {
                credentials-issued: (+ (get credentials-issued issuer-data) u1)
            }))
            false
        )

        (ok credential-id)
    )
)

;; Verify a credential
(define-public (verify-credential (credential-id uint))
    (let (
        (caller tx-sender)
        (cred (unwrap! (map-get? credentials credential-id) ERR-CREDENTIAL-NOT-FOUND))
    )
        ;; Check if already verified by this verifier
        (asserts! (is-none (map-get? verifications { credential-id: credential-id, verifier: caller })) ERR-ALREADY-VERIFIED)

        ;; Check credential status
        (asserts! (is-eq (get status cred) STATUS-ACTIVE) ERR-CREDENTIAL-REVOKED)

        ;; Check expiry
        (asserts! (> (get expires-at cred) stacks-block-height) ERR-CREDENTIAL-EXPIRED)

        ;; Record verification
        (ok (map-set verifications
            { credential-id: credential-id, verifier: caller }
            {
                verified-at: stacks-block-height,
                is-valid: true
            }
        ))
    )
)

;; Revoke a credential (only issuer or holder can revoke)
(define-public (revoke-credential (credential-id uint))
    (let (
        (caller tx-sender)
        (cred (unwrap! (map-get? credentials credential-id) ERR-CREDENTIAL-NOT-FOUND))
    )
        ;; Only issuer or holder can revoke
        (asserts! (or
            (is-eq caller (get issuer cred))
            (is-eq caller (get holder cred))
        ) ERR-NOT-AUTHORIZED)

        (ok (map-set credentials credential-id (merge cred {
            status: STATUS-REVOKED
        })))
    )
)

;; Grant verification delegate rights
(define-public (grant-delegate (delegate principal))
    (let ((caller tx-sender))
        (asserts! (is-valid-issuer caller) ERR-ISSUER-NOT-REGISTERED)
        (ok (map-set verification-delegates
            { issuer: caller, delegate: delegate }
            {
                granted-at: stacks-block-height,
                is-active: true
            }
        ))
    )
)

;; Revoke verification delegate rights
(define-public (revoke-delegate (delegate principal))
    (let ((caller tx-sender))
        (asserts! (is-valid-issuer caller) ERR-ISSUER-NOT-REGISTERED)
        (ok (map-set verification-delegates
            { issuer: caller, delegate: delegate }
            {
                granted-at: stacks-block-height,
                is-active: false
            }
        ))
    )
)

;; Deactivate issuer (only contract owner)
(define-public (deactivate-issuer (issuer principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? issuers issuer)
            issuer-data (ok (map-set issuers issuer (merge issuer-data {
                is-active: false
            })))
            ERR-ISSUER-NOT-REGISTERED
        )
    )
)

;; Reactivate issuer (only contract owner)
(define-public (reactivate-issuer (issuer principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? issuers issuer)
            issuer-data (ok (map-set issuers issuer (merge issuer-data {
                is-active: true
            })))
            ERR-ISSUER-NOT-REGISTERED
        )
    )
)

;; =====================================
;; READ-ONLY FUNCTIONS
;; =====================================

;; Get credential details
(define-read-only (get-credential (credential-id uint))
    (map-get? credentials credential-id)
)

;; Get issuer details
(define-read-only (get-issuer (issuer principal))
    (map-get? issuers issuer)
)

;; Get schema details
(define-read-only (get-schema (schema-id uint))
    (map-get? credential-schemas schema-id)
)

;; Get holder's credentials
(define-read-only (get-holder-credentials (holder principal))
    (default-to (list) (map-get? holder-credentials holder))
)

;; Check if credential is valid
(define-read-only (check-credential-validity (credential-id uint))
    (is-credential-valid credential-id)
)

;; Get verification record
(define-read-only (get-verification (credential-id uint) (verifier principal))
    (map-get? verifications { credential-id: credential-id, verifier: verifier })
)

;; Check if principal is a registered issuer
(define-read-only (is-registered-issuer (issuer principal))
    (is-valid-issuer issuer)
)

;; Check delegate status
(define-read-only (is-active-delegate (issuer principal) (delegate principal))
    (match (map-get? verification-delegates { issuer: issuer, delegate: delegate })
        del-data (get is-active del-data)
        false
    )
)

;; Get current credential nonce
(define-read-only (get-credential-count)
    (var-get credential-nonce)
)

;; Get current schema nonce
(define-read-only (get-schema-count)
    (var-get schema-nonce)
)

;; Get credential status as string equivalent
(define-read-only (get-credential-status (credential-id uint))
    (match (map-get? credentials credential-id)
        cred (if (is-eq (get status cred) STATUS-ACTIVE)
            (if (> (get expires-at cred) stacks-block-height)
                (some "active")
                (some "expired")
            )
            (if (is-eq (get status cred) STATUS-REVOKED)
                (some "revoked")
                (some "expired")
            )
        )
        none
    )
)
