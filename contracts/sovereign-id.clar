;; Title: SovereignID - Self-Sovereign Identity Infrastructure
;; Summary: A comprehensive blockchain-based identity management system that puts users 
;;          in complete control of their digital identity, credentials, and reputation
;; Description: SovereignID revolutionizes digital identity by providing a trustless,
;;              decentralized platform where individuals can create verifiable digital
;;              identities, manage credentials from multiple issuers, maintain reputation
;;              scores, and leverage zero-knowledge proofs for privacy-preserving
;;              verification. Built with recovery mechanisms and administrative controls,
;;              this system enables true self-sovereignty over personal data while
;;              maintaining security and interoperability across digital ecosystems.

;; ERROR CODES & CONSTANTS

;; System Error Definitions
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-ALREADY-REGISTERED (err u1001))
(define-constant ERR-NOT-REGISTERED (err u1002))
(define-constant ERR-INVALID-PROOF (err u1003))
(define-constant ERR-INVALID-CREDENTIAL (err u1004))
(define-constant ERR-EXPIRED-CREDENTIAL (err u1005))
(define-constant ERR-REVOKED-CREDENTIAL (err u1006))
(define-constant ERR-INVALID-SCORE (err u1007))
(define-constant ERR-INVALID-INPUT (err u1008))
(define-constant ERR-INVALID-EXPIRATION (err u1009))
(define-constant ERR-INVALID-RECOVERY-ADDRESS (err u1010))
(define-constant ERR-INVALID-PROOF-DATA (err u1011))

;; System Configuration Constants
(define-constant MIN-REPUTATION-SCORE u0)
(define-constant MAX-REPUTATION-SCORE u1000)
(define-constant MIN-EXPIRATION-BLOCKS u1)
(define-constant MAX-METADATA-LENGTH u256)
(define-constant MINIMUM-PROOF-SIZE u64)

;; DATA STRUCTURES

;; Core Identity Registry
(define-map identities
  principal
  {
    hash: (buff 32),
    credentials: (list 10 principal),
    reputation-score: uint,
    recovery-address: (optional principal),
    last-updated: uint,
    status: (string-ascii 20),
  }
)

;; Verifiable Credentials Store
(define-map credentials
  {
    issuer: principal,
    nonce: uint,
  }
  {
    subject: principal,
    claim-hash: (buff 32),
    expiration: uint,
    revoked: bool,
    metadata: (string-utf8 256),
  }
)

;; Zero-Knowledge Proof Repository
(define-map zero-knowledge-proofs
  (buff 32)
  {
    prover: principal,
    verified: bool,
    timestamp: uint,
    proof-data: (buff 1024),
  }
)

;; System State Variables
(define-data-var admin principal tx-sender)
(define-data-var credential-nonce uint u0)

;; INPUT VALIDATION FUNCTIONS

;; Validates recovery address assignment rules
(define-private (is-valid-recovery-address (recovery-addr (optional principal)))
  (match recovery-addr
    recovery-principal (and
      (not (is-eq recovery-principal tx-sender))
      (not (is-eq recovery-principal (var-get admin)))
    )
    true
  )
)

;; Validates zero-knowledge proof data integrity
(define-private (is-valid-proof-data (proof-data (buff 1024)))
  (let ((proof-len (len proof-data)))
    (and
      (>= proof-len MINIMUM-PROOF-SIZE)
      (not (is-eq proof-data 0x))
    )
  )
)

;; Validates credential expiration timeframe
(define-private (is-valid-expiration (expiration uint))
  (> expiration (+ stacks-block-height MIN-EXPIRATION-BLOCKS))
)

;; Validates metadata length constraints
(define-private (is-valid-metadata-length (metadata (string-utf8 256)))
  (<= (len metadata) MAX-METADATA-LENGTH)
)

;; Validates hash non-zero requirement
(define-private (is-valid-hash (hash (buff 32)))
  (not (is-eq hash 0x0000000000000000000000000000000000000000000000000000000000000000))
)

;; ADMINISTRATIVE FUNCTIONS

;; Transfers administrative privileges to new principal
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq new-admin tx-sender)) ERR-INVALID-INPUT)
    (ok (var-set admin new-admin))
  )
)

;; IDENTITY MANAGEMENT CORE

;; Creates new self-sovereign identity with optional recovery mechanism
(define-public (register-identity
    (identity-hash (buff 32))
    (recovery-addr (optional principal))
  )
  (let (
      (sender tx-sender)
      (existing-identity (map-get? identities sender))
    )
    ;; Comprehensive input validation
    (asserts! (is-none existing-identity) ERR-ALREADY-REGISTERED)
    (asserts! (is-valid-hash identity-hash) ERR-INVALID-INPUT)
    (asserts! (is-valid-recovery-address recovery-addr)
      ERR-INVALID-RECOVERY-ADDRESS
    )
    ;; Initialize identity with default reputation
    (ok (map-set identities sender {
      hash: identity-hash,
      credentials: (list),
      reputation-score: u100,
      recovery-address: recovery-addr,
      last-updated: stacks-block-height,
      status: "ACTIVE",
    }))
  )
)

;; ZERO-KNOWLEDGE PROOF SYSTEM

;; Submits cryptographic proof for privacy-preserving verification
(define-public (submit-proof
    (proof-hash (buff 32))
    (proof-data (buff 1024))
  )
  (let (
      (sender tx-sender)
      (existing-identity (map-get? identities sender))
      (existing-proof (map-get? zero-knowledge-proofs proof-hash))
    )
    ;; Validate proof submission requirements
    (asserts! (is-some existing-identity) ERR-NOT-REGISTERED)
    (asserts! (is-valid-hash proof-hash) ERR-INVALID-INPUT)
    (asserts! (is-valid-proof-data proof-data) ERR-INVALID-PROOF-DATA)
    (asserts! (is-none existing-proof) ERR-INVALID-PROOF)
    ;; Store proof for administrative verification
    (ok (map-set zero-knowledge-proofs proof-hash {
      prover: sender,
      verified: false,
      timestamp: stacks-block-height,
      proof-data: proof-data,
    }))
  )
)

;; Administrative verification of submitted zero-knowledge proofs
(define-public (verify-proof (proof-hash (buff 32)))
  (let (
      (proof (map-get? zero-knowledge-proofs proof-hash))
      (sender tx-sender)
    )
    (asserts! (is-some proof) ERR-INVALID-PROOF)
    (asserts! (is-eq sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (ok (map-set zero-knowledge-proofs proof-hash
      (merge (unwrap-panic proof) { verified: true })
    ))
  )
)

;; VERIFIABLE CREDENTIALS MANAGEMENT

;; Issues tamper-proof digital credential to identity holder
(define-public (issue-credential
    (subject principal)
    (claim-hash (buff 32))
    (expiration uint)
    (metadata (string-utf8 256))
  )
  (let (
      (sender tx-sender)
      (current-nonce (var-get credential-nonce))
      (credential-id {
        issuer: sender,
        nonce: current-nonce,
      })
      (issuer-identity (map-get? identities sender))
      (subject-identity (map-get? identities subject))
    )
    ;; Validate all parties and credential parameters
    (asserts! (is-some issuer-identity) ERR-NOT-REGISTERED)
    (asserts! (is-some subject-identity) ERR-NOT-REGISTERED)
    (asserts! (is-valid-hash claim-hash) ERR-INVALID-INPUT)
    (asserts! (is-valid-expiration expiration) ERR-INVALID-EXPIRATION)
    (asserts! (is-valid-metadata-length metadata) ERR-INVALID-INPUT)
    ;; Issue credential with unique identifier
    (var-set credential-nonce (+ current-nonce u1))
    (ok (map-set credentials credential-id {
      subject: subject,
      claim-hash: claim-hash,
      expiration: expiration,
      revoked: false,
      metadata: metadata,
    }))
  )
)

;; Revokes previously issued credential (issuer only)
(define-public (revoke-credential
    (issuer principal)
    (nonce uint)
  )
  (let (
      (sender tx-sender)
      (credential-id {
        issuer: issuer,
        nonce: nonce,
      })
      (credential (map-get? credentials credential-id))
    )
    (asserts! (is-some credential) ERR-INVALID-CREDENTIAL)
    (asserts! (is-eq sender issuer) ERR-NOT-AUTHORIZED)
    (ok (map-set credentials credential-id
      (merge (unwrap-panic credential) { revoked: true })
    ))
  )
)

;; REPUTATION SCORING SYSTEM

;; Updates identity reputation score (administrative function)
(define-public (update-reputation
    (subject principal)
    (score-change int)
  )
  (let (
      (sender tx-sender)
      (identity (map-get? identities subject))
      (current-score (get reputation-score (unwrap-panic identity)))
      (score-change-abs (if (< score-change 0)
        (* score-change -1)
        score-change
      ))
    )
    ;; Validate administrative authority and score bounds
    (asserts! (is-eq sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some identity) ERR-NOT-REGISTERED)
    (asserts!
      (or
        (> score-change 0)
        (>= (to-int current-score) score-change-abs)
      )
      ERR-INVALID-SCORE
    )
    ;; Apply reputation score adjustment
    (ok (map-set identities subject
      (merge (unwrap-panic identity) { reputation-score: (if (> score-change 0)
        (+ current-score (to-uint score-change))
        (to-uint (- (to-int current-score) score-change-abs))
      ) }
      )))
  )
)

;; IDENTITY RECOVERY MECHANISMS

;; Initiates identity recovery process via designated recovery address
(define-public (initiate-recovery
    (identity principal)
    (new-hash (buff 32))
  )
  (let (
      (sender tx-sender)
      (identity-data (map-get? identities identity))
    )
    ;; Validate recovery authorization
    (asserts! (is-some identity-data) ERR-NOT-REGISTERED)
    (asserts! (is-some (get recovery-address (unwrap-panic identity-data)))
      ERR-NOT-AUTHORIZED
    )
    (asserts!
      (is-eq sender
        (unwrap-panic (get recovery-address (unwrap-panic identity-data)))
      )
      ERR-NOT-AUTHORIZED
    )
    ;; Execute identity recovery with new hash
    (ok (map-set identities identity
      (merge (unwrap-panic identity-data) {
        hash: new-hash,
        last-updated: stacks-block-height,
        status: "RECOVERED",
      })
    ))
  )
)

;; READ-ONLY QUERY FUNCTIONS

;; Retrieves complete identity profile
(define-read-only (get-identity (identity principal))
  (map-get? identities identity)
)

;; Retrieves specific credential by issuer and nonce
(define-read-only (get-credential
    (issuer principal)
    (nonce uint)
  )
  (map-get? credentials {
    issuer: issuer,
    nonce: nonce,
  })
)

;; Verifies credential validity (not revoked and not expired)
(define-read-only (verify-credential
    (issuer principal)
    (nonce uint)
  )
  (let ((credential (map-get? credentials {
      issuer: issuer,
      nonce: nonce,
    })))
    (asserts! (is-some credential) ERR-INVALID-CREDENTIAL)
    (ok (and
      (not (get revoked (unwrap-panic credential)))
      (< stacks-block-height (get expiration (unwrap-panic credential)))
    ))
  )
)

;; Retrieves zero-knowledge proof by hash
(define-read-only (get-proof (proof-hash (buff 32)))
  (map-get? zero-knowledge-proofs proof-hash)
)
