;; NGO Coordination Layer Smart Contract
;; Prevents duplication of aid efforts through live on-chain status sharing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-zone-occupied (err u105))
(define-constant err-invalid-dates (err u106))
(define-constant err-not-verified (err u107))
(define-constant err-operation-active (err u108))
(define-constant err-invalid-amount (err u109))

;; Data Variables
(define-data-var next-ngo-id uint u1)
(define-data-var next-operation-id uint u1)
(define-data-var next-zone-id uint u1)
(define-data-var total-beneficiaries-served uint u0)

;; Data Maps

;; NGO Registration
(define-map ngos
  { ngo-id: uint }
  {
    name: (string-ascii 100),
    admin: principal,
    verified: bool,
    registration-block: uint,
    operations-count: uint,
    total-beneficiaries: uint,
    active: bool
  }
)

(define-map ngo-by-principal
  { admin: principal }
  { ngo-id: uint }
)

;; Operations Registry
(define-map operations
  { operation-id: uint }
  {
    ngo-id: uint,
    zone-id: uint,
    resource-type: (string-ascii 50),
    quantity: uint,
    beneficiary-count: uint,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    impact-hash: (buff 32)
  }
)

;; Coordination Zones
(define-map zones
  { zone-id: uint }
  {
    name: (string-ascii 100),
    region: (string-ascii 50),
    population: uint,
    active-operations: uint,
    total-operations: uint,
    created-at: uint
  }
)

;; Zone Occupation Tracking
(define-map zone-occupation
  { zone-id: uint, time-slot: uint }
  { operation-id: uint, ngo-id: uint }
)

;; Resource Type Tracking
(define-map resource-deployments
  { resource-type: (string-ascii 50), zone-id: uint }
  { total-quantity: uint, operation-count: uint }
)

;; NGO Operations List
(define-map ngo-operation-list
  { ngo-id: uint, index: uint }
  { operation-id: uint }
)

;; Zone Operations List
(define-map zone-operation-list
  { zone-id: uint, index: uint }
  { operation-id: uint }
)

;; Read-Only Functions

(define-read-only (get-ngo (ngo-id uint))
  (map-get? ngos { ngo-id: ngo-id })
)

(define-read-only (get-ngo-by-principal (admin principal))
  (match (map-get? ngo-by-principal { admin: admin })
    ngo-data (map-get? ngos { ngo-id: (get ngo-id ngo-data) })
    none
  )
)

(define-read-only (get-operation (operation-id uint))
  (map-get? operations { operation-id: operation-id })
)

(define-read-only (get-zone (zone-id uint))
  (map-get? zones { zone-id: zone-id })
)

(define-read-only (get-zone-occupation (zone-id uint) (time-slot uint))
  (map-get? zone-occupation { zone-id: zone-id, time-slot: time-slot })
)

(define-read-only (get-resource-deployments (resource-type (string-ascii 50)) (zone-id uint))
  (map-get? resource-deployments { resource-type: resource-type, zone-id: zone-id })
)

(define-read-only (get-ngo-operation (ngo-id uint) (index uint))
  (map-get? ngo-operation-list { ngo-id: ngo-id, index: index })
)

(define-read-only (get-zone-operation (zone-id uint) (index uint))
  (map-get? zone-operation-list { zone-id: zone-id, index: index })
)

(define-read-only (get-total-beneficiaries)
  (ok (var-get total-beneficiaries-served))
)

(define-read-only (get-next-ngo-id)
  (ok (var-get next-ngo-id))
)

(define-read-only (get-next-operation-id)
  (ok (var-get next-operation-id))
)

(define-read-only (get-next-zone-id)
  (ok (var-get next-zone-id))
)

(define-read-only (is-zone-available (zone-id uint) (start-slot uint) (end-slot uint))
  (ok (is-zone-free zone-id start-slot end-slot))
)

;; Private Functions

(define-private (is-zone-free (zone-id uint) (start-slot uint) (end-slot uint))
  (let
    (
      (mid-slot (/ (+ start-slot end-slot) u2))
    )
    (and
      (is-none (map-get? zone-occupation { zone-id: zone-id, time-slot: start-slot }))
      (is-none (map-get? zone-occupation { zone-id: zone-id, time-slot: mid-slot }))
      (is-none (map-get? zone-occupation { zone-id: zone-id, time-slot: end-slot }))
    )
  )
)

(define-private (occupy-zone-slots (zone-id uint) (operation-id uint) (ngo-id uint) (start-slot uint) (end-slot uint))
  (begin
    (map-set zone-occupation
      { zone-id: zone-id, time-slot: start-slot }
      { operation-id: operation-id, ngo-id: ngo-id }
    )
    (map-set zone-occupation
      { zone-id: zone-id, time-slot: (/ (+ start-slot end-slot) u2) }
      { operation-id: operation-id, ngo-id: ngo-id }
    )
    (map-set zone-occupation
      { zone-id: zone-id, time-slot: end-slot }
      { operation-id: operation-id, ngo-id: ngo-id }
    )
    true
  )
)

;; Public Functions

;; Register a new NGO
(define-public (register-ngo (name (string-ascii 100)))
  (let
    (
      (ngo-id (var-get next-ngo-id))
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (is-none (map-get? ngo-by-principal { admin: caller })) err-already-exists)
    
    (map-set ngos
      { ngo-id: ngo-id }
      {
        name: name,
        admin: caller,
        verified: false,
        registration-block: current-block,
        operations-count: u0,
        total-beneficiaries: u0,
        active: true
      }
    )
    
    (map-set ngo-by-principal
      { admin: caller }
      { ngo-id: ngo-id }
    )
    
    (var-set next-ngo-id (+ ngo-id u1))
    (ok ngo-id)
  )
)

;; Verify an NGO (owner only)
(define-public (verify-ngo (ngo-id uint))
  (let
    (
      (ngo-data (unwrap! (map-get? ngos { ngo-id: ngo-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set ngos
      { ngo-id: ngo-id }
      (merge ngo-data { verified: true })
    )
    (ok true)
  )
)

;; Create a coordination zone
(define-public (create-zone (name (string-ascii 100)) (region (string-ascii 50)) (population uint))
  (let
    (
      (zone-id (var-get next-zone-id))
      (current-block stacks-block-height)
    )
    (asserts! (> population u0) err-invalid-amount)
    
    (map-set zones
      { zone-id: zone-id }
      {
        name: name,
        region: region,
        population: population,
        active-operations: u0,
        total-operations: u0,
        created-at: current-block
      }
    )
    
    (var-set next-zone-id (+ zone-id u1))
    (ok zone-id)
  )
)

;; Register a new aid operation
(define-public (register-operation
    (zone-id uint)
    (resource-type (string-ascii 50))
    (quantity uint)
    (beneficiary-count uint)
    (start-block uint)
    (end-block uint)
    (impact-hash (buff 32))
  )
  (let
    (
      (operation-id (var-get next-operation-id))
      (caller tx-sender)
      (current-block stacks-block-height)
      (ngo-lookup (unwrap! (map-get? ngo-by-principal { admin: caller }) err-unauthorized))
      (ngo-id (get ngo-id ngo-lookup))
      (ngo-data (unwrap! (map-get? ngos { ngo-id: ngo-id }) err-not-found))
      (zone-data (unwrap! (map-get? zones { zone-id: zone-id }) err-not-found))
      (resource-stats (default-to
        { total-quantity: u0, operation-count: u0 }
        (map-get? resource-deployments { resource-type: resource-type, zone-id: zone-id })
      ))
    )
    ;; Validations
    (asserts! (get verified ngo-data) err-not-verified)
    (asserts! (get active ngo-data) err-unauthorized)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> beneficiary-count u0) err-invalid-amount)
    (asserts! (< start-block end-block) err-invalid-dates)
    (asserts! (>= start-block current-block) err-invalid-dates)
    (asserts! (is-zone-free zone-id start-block end-block) err-zone-occupied)
    
    ;; Create operation
    (map-set operations
      { operation-id: operation-id }
      {
        ngo-id: ngo-id,
        zone-id: zone-id,
        resource-type: resource-type,
        quantity: quantity,
        beneficiary-count: beneficiary-count,
        start-block: start-block,
        end-block: end-block,
        status: "planned",
        created-at: current-block,
        completed-at: none,
        impact-hash: impact-hash
      }
    )
    
    ;; Update zone occupation
    (occupy-zone-slots zone-id operation-id ngo-id start-block end-block)
    
    ;; Update NGO stats
    (map-set ngos
      { ngo-id: ngo-id }
      (merge ngo-data {
        operations-count: (+ (get operations-count ngo-data) u1),
        total-beneficiaries: (+ (get total-beneficiaries ngo-data) beneficiary-count)
      })
    )
    
    ;; Update zone stats
    (map-set zones
      { zone-id: zone-id }
      (merge zone-data {
        active-operations: (+ (get active-operations zone-data) u1),
        total-operations: (+ (get total-operations zone-data) u1)
      })
    )
    
    ;; Update resource tracking
    (map-set resource-deployments
      { resource-type: resource-type, zone-id: zone-id }
      {
        total-quantity: (+ (get total-quantity resource-stats) quantity),
        operation-count: (+ (get operation-count resource-stats) u1)
      }
    )
    
    ;; Add to NGO operations list
    (map-set ngo-operation-list
      { ngo-id: ngo-id, index: (get operations-count ngo-data) }
      { operation-id: operation-id }
    )
    
    ;; Add to zone operations list
    (map-set zone-operation-list
      { zone-id: zone-id, index: (get total-operations zone-data) }
      { operation-id: operation-id }
    )
    
    ;; Update global beneficiary count
    (var-set total-beneficiaries-served (+ (var-get total-beneficiaries-served) beneficiary-count))
    
    (var-set next-operation-id (+ operation-id u1))
    (ok operation-id)
  )
)

;; Update operation status
(define-public (update-operation-status (operation-id uint) (new-status (string-ascii 20)))
  (let
    (
      (operation-data (unwrap! (map-get? operations { operation-id: operation-id }) err-not-found))
      (ngo-lookup (unwrap! (map-get? ngo-by-principal { admin: tx-sender }) err-unauthorized))
      (ngo-id (get ngo-id ngo-lookup))
    )
    (asserts! (is-eq (get ngo-id operation-data) ngo-id) err-unauthorized)
    
    (map-set operations
      { operation-id: operation-id }
      (merge operation-data { status: new-status })
    )
    (ok true)
  )
)

;; Complete an operation
(define-public (complete-operation (operation-id uint))
  (let
    (
      (operation-data (unwrap! (map-get? operations { operation-id: operation-id }) err-not-found))
      (ngo-lookup (unwrap! (map-get? ngo-by-principal { admin: tx-sender }) err-unauthorized))
      (ngo-id (get ngo-id ngo-lookup))
      (zone-id (get zone-id operation-data))
      (zone-data (unwrap! (map-get? zones { zone-id: zone-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get ngo-id operation-data) ngo-id) err-unauthorized)
    (asserts! (not (is-eq (get status operation-data) "completed")) err-invalid-status)
    
    ;; Update operation
    (map-set operations
      { operation-id: operation-id }
      (merge operation-data {
        status: "completed",
        completed-at: (some current-block)
      })
    )
    
    ;; Update zone active operations count
    (map-set zones
      { zone-id: zone-id }
      (merge zone-data {
        active-operations: (- (get active-operations zone-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Cancel an operation
(define-public (cancel-operation (operation-id uint))
  (let
    (
      (operation-data (unwrap! (map-get? operations { operation-id: operation-id }) err-not-found))
      (ngo-lookup (unwrap! (map-get? ngo-by-principal { admin: tx-sender }) err-unauthorized))
      (ngo-id (get ngo-id ngo-lookup))
      (zone-id (get zone-id operation-data))
      (zone-data (unwrap! (map-get? zones { zone-id: zone-id }) err-not-found))
    )
    (asserts! (is-eq (get ngo-id operation-data) ngo-id) err-unauthorized)
    (asserts! (is-eq (get status operation-data) "planned") err-operation-active)
    
    ;; Update operation status
    (map-set operations
      { operation-id: operation-id }
      (merge operation-data { status: "cancelled" })
    )
    
    ;; Update zone active operations count
    (map-set zones
      { zone-id: zone-id }
      (merge zone-data {
        active-operations: (- (get active-operations zone-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Deactivate NGO (admin only)
(define-public (deactivate-ngo (ngo-id uint))
  (let
    (
      (ngo-data (unwrap! (map-get? ngos { ngo-id: ngo-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get admin ngo-data)) err-unauthorized)
    
    (map-set ngos
      { ngo-id: ngo-id }
      (merge ngo-data { active: false })
    )
    (ok true)
  )
)

;; Reactivate NGO (admin only)
(define-public (reactivate-ngo (ngo-id uint))
  (let
    (
      (ngo-data (unwrap! (map-get? ngos { ngo-id: ngo-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get admin ngo-data)) err-unauthorized)
    (asserts! (get verified ngo-data) err-not-verified)
    
    (map-set ngos
      { ngo-id: ngo-id }
      (merge ngo-data { active: true })
    )
    (ok true)
  )
)

;; title: ngo-coordination
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

