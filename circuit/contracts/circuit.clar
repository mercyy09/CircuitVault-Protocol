;; CircuitVault - Decentralized Resource Distribution Protocol
;; Version: 1.0.0
;; Summary: A blockchain-based protocol for managing cyclical resource allocation
;; Description: CircuitVault enables trustless distribution and tracking of digital assets
;;             through a sophisticated circuit-based mechanism with validator controls
;; Traits: Implements resource distribution with multi-signature validation

;; ---------------------------------------------------------
;; Token Definitions
;; ---------------------------------------------------------

(define-fungible-token nexus-token)
(define-non-fungible-token circuit-credential uint)

;; ---------------------------------------------------------
;; Constants
;; ---------------------------------------------------------

(define-constant protocol-administrator tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-circuit (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-not-found (err u104))
(define-constant err-circuit-locked (err u105))
(define-constant err-invalid-amount (err u106))

(define-constant minimum-stake u1000000)
(define-constant circuit-duration u144) ;; ~24 hours in blocks
(define-constant validator-threshold u3)

;; ---------------------------------------------------------
;; Data Variables
;; ---------------------------------------------------------

(define-data-var total-circuits-initialized uint u0)
(define-data-var protocol-active bool true)
(define-data-var global-multiplier uint u100)
(define-data-var treasury-reserve uint u0)
(define-data-var last-distribution-height uint u0)
(define-data-var nexus-credential-nonce uint u0)

;; ---------------------------------------------------------
;; Data Maps
;; ---------------------------------------------------------

(define-map circuit-registry
  uint
  {
    initiator: principal,
    stake-amount: uint,
    activation-height: uint,
    status: (string-ascii 20),
    validator-count: uint,
    distribution-complete: bool
  }
)

(define-map participant-ledger
  principal
  {
    total-stake: uint,
    active-circuits: uint,
    reputation-score: uint,
    last-activity: uint,
    withdrawal-enabled: bool
  }
)

(define-map validator-registry
  { circuit-id: uint, validator: principal }
  {
    endorsed: bool,
    timestamp: uint,
    weight: uint
  }
)

(define-map distribution-schedule
  uint
  {
    circuit-id: uint,
    beneficiary: principal,
    allocation: uint,
    claimed: bool,
    expiry-height: uint
  }
)

(define-map nexus-metadata
  uint
  {
    circuit-reference: uint,
    minted-at: uint,
    tier: (string-ascii 10)
  }
)

;; ---------------------------------------------------------
;; Public Functions
;; ---------------------------------------------------------

(define-public (initialize-circuit (stake uint))
  (let
    (
      (circuit-id (+ (var-get total-circuits-initialized) u1))
      (participant-data (default-to 
        { total-stake: u0, active-circuits: u0, reputation-score: u0, 
          last-activity: u0, withdrawal-enabled: true }
        (map-get? participant-ledger tx-sender)))
    )
    (asserts! (var-get protocol-active) err-unauthorized)
    (asserts! (>= stake minimum-stake) err-invalid-amount)
    
    (try! (ft-transfer? nexus-token stake tx-sender (as-contract tx-sender)))
    
    (map-set circuit-registry circuit-id {
      initiator: tx-sender,
      stake-amount: stake,
      activation-height: block-height,
      status: "active",
      validator-count: u0,
      distribution-complete: false
    })
    
    (map-set participant-ledger tx-sender (merge participant-data {
      total-stake: (+ (get total-stake participant-data) stake),
      active-circuits: (+ (get active-circuits participant-data) u1),
      last-activity: block-height
    }))
    
    (var-set total-circuits-initialized circuit-id)
    (ok circuit-id)
  )
)

(define-public (endorse-circuit (circuit-id uint))
  (let
    (
      (circuit-data (unwrap! (map-get? circuit-registry circuit-id) err-not-found))
      (validator-key { circuit-id: circuit-id, validator: tx-sender })
    )
    (asserts! (var-get protocol-active) err-unauthorized)
    (asserts! (is-eq (get status circuit-data) "active") err-circuit-locked)
    (asserts! (is-none (map-get? validator-registry validator-key)) err-already-exists)
    
    (map-set validator-registry validator-key {
      endorsed: true,
      timestamp: block-height,
      weight: u1
    })
    
    (map-set circuit-registry circuit-id (merge circuit-data {
      validator-count: (+ (get validator-count circuit-data) u1)
    }))
    
    (ok true)
  )
)

(define-public (finalize-distribution (circuit-id uint) (beneficiary principal) (allocation uint))
  (let
    (
      (circuit-data (unwrap! (map-get? circuit-registry circuit-id) err-not-found))
      (distribution-id (+ (var-get total-circuits-initialized) circuit-id))
    )
    (asserts! (is-eq tx-sender (get initiator circuit-data)) err-unauthorized)
    (asserts! (>= (get validator-count circuit-data) validator-threshold) err-invalid-circuit)
    (asserts! (<= allocation (get stake-amount circuit-data)) err-invalid-amount)
    
    (map-set distribution-schedule distribution-id {
      circuit-id: circuit-id,
      beneficiary: beneficiary,
      allocation: allocation,
      claimed: false,
      expiry-height: (+ block-height circuit-duration)
    })
    
    (var-set last-distribution-height block-height)
    (ok distribution-id)
  )
)

(define-public (claim-distribution (distribution-id uint))
  (let
    (
      (distribution-data (unwrap! (map-get? distribution-schedule distribution-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get beneficiary distribution-data)) err-unauthorized)
    (asserts! (not (get claimed distribution-data)) err-already-exists)
    (asserts! (<= block-height (get expiry-height distribution-data)) err-circuit-locked)
    
    (try! (as-contract (ft-transfer? nexus-token 
      (get allocation distribution-data) 
      tx-sender 
      (get beneficiary distribution-data))))
    
    (map-set distribution-schedule distribution-id (merge distribution-data {
      claimed: true
    }))
    
    (ok true)
  )
)

(define-public (mint-nexus-credential (circuit-ref uint) (credential-tier (string-ascii 10)))
  (let
    (
      (credential-id (+ (var-get nexus-credential-nonce) u1))
      (circuit-data (unwrap! (map-get? circuit-registry circuit-ref) err-not-found))
    )
    (asserts! (is-eq tx-sender (get initiator circuit-data)) err-unauthorized)
    (asserts! (get distribution-complete circuit-data) err-invalid-circuit)
    
    (try! (nft-mint? circuit-credential credential-id tx-sender))
    
    (map-set nexus-metadata credential-id {
      circuit-reference: circuit-ref,
      minted-at: block-height,
      tier: credential-tier
    })
    
    (var-set nexus-credential-nonce credential-id)
    (ok credential-id)
  )
)

(define-public (update-protocol-status (active bool))
  (begin
    (asserts! (is-eq tx-sender protocol-administrator) err-unauthorized)
    (var-set protocol-active active)
    (ok true)
  )
)

(define-public (adjust-global-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender protocol-administrator) err-unauthorized)
    (asserts! (and (>= new-multiplier u50) (<= new-multiplier u200)) err-invalid-amount)
    (var-set global-multiplier new-multiplier)
    (ok true)
  )
)

;; ---------------------------------------------------------
;; Read-Only Functions
;; ---------------------------------------------------------

(define-read-only (get-circuit-details (circuit-id uint))
  (ok (map-get? circuit-registry circuit-id))
)

(define-read-only (get-participant-profile (participant principal))
  (ok (map-get? participant-ledger participant))
)

(define-read-only (get-validator-endorsement (circuit-id uint) (validator principal))
  (ok (map-get? validator-registry { circuit-id: circuit-id, validator: validator }))
)

(define-read-only (get-distribution-info (distribution-id uint))
  (ok (map-get? distribution-schedule distribution-id))
)

(define-read-only (get-credential-metadata (credential-id uint))
  (ok (map-get? nexus-metadata credential-id))
)

(define-read-only (get-protocol-metrics)
  (ok {
    total-circuits: (var-get total-circuits-initialized),
    protocol-active: (var-get protocol-active),
    global-multiplier: (var-get global-multiplier),
    treasury-reserve: (var-get treasury-reserve),
    last-distribution: (var-get last-distribution-height)
  })
)

(define-read-only (calculate-reputation-score (participant principal))
  (let
    (
      (profile (default-to 
        { total-stake: u0, active-circuits: u0, reputation-score: u0, 
          last-activity: u0, withdrawal-enabled: true }
        (map-get? participant-ledger participant)))
    )
    (ok (* (get active-circuits profile) (var-get global-multiplier)))
  )
)

(define-read-only (verify-circuit-eligibility (circuit-id uint))
  (let
    (
      (circuit-data (unwrap! (map-get? circuit-registry circuit-id) err-not-found))
    )
    (ok (and 
      (is-eq (get status circuit-data) "active")
      (>= (get validator-count circuit-data) validator-threshold)
      (< (- block-height (get activation-height circuit-data)) circuit-duration)
    ))
  )
)

;; ---------------------------------------------------------
;; Private Functions
;; ---------------------------------------------------------

(define-private (increment-treasury (amount uint))
  (begin
    (var-set treasury-reserve (+ (var-get treasury-reserve) amount))
    true
  )
)

(define-private (validate-stake-threshold (amount uint))
  (>= amount minimum-stake)
)

(define-private (calculate-weighted-distribution (base-amount uint) (multiplier uint))
  (/ (* base-amount multiplier) u100)
)

(define-private (is-circuit-expired (activation-height uint))
  (> (- block-height activation-height) circuit-duration)
)

(define-private (update-participant-reputation (participant principal) (score-delta uint))
  (let
    (
      (current-profile (default-to 
        { total-stake: u0, active-circuits: u0, reputation-score: u0, 
          last-activity: u0, withdrawal-enabled: true }
        (map-get? participant-ledger participant)))
    )
    (map-set participant-ledger participant (merge current-profile {
      reputation-score: (+ (get reputation-score current-profile) score-delta)
    }))
    true
  )
)