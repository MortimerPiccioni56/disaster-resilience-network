;; title: emergency-resources
;; version: 1.0.0
;; summary: Emergency Resources Management Contract
;; description: Manages community emergency resource inventory including food, water, medical supplies, and temporary shelter capacity. Tracks resource expiration dates, coordinates restocking efforts, and enables rapid deployment during emergencies.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-resources (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-expired-resource (err u105))
(define-constant err-unauthorized (err u106))

;; Resource type constants
(define-constant resource-food u1)
(define-constant resource-water u2)
(define-constant resource-medical u3)
(define-constant resource-shelter u4)
(define-constant resource-blankets u5)
(define-constant resource-tools u6)

;; data vars
(define-data-var next-resource-id uint u1)
(define-data-var total-resources uint u0)
(define-data-var emergency-mode bool false)

;; data maps
(define-map resources
  { resource-id: uint }
  {
    name: (string-ascii 64),
    resource-type: uint,
    quantity: uint,
    unit: (string-ascii 16),
    expiration-block: uint,
    location: (string-ascii 128),
    contributor: principal,
    status: uint,
    created-at: uint
  }
)

(define-map resource-allocations
  { allocation-id: uint }
  {
    resource-id: uint,
    allocated-to: principal,
    quantity: uint,
    allocation-block: uint,
    purpose: (string-ascii 128),
    status: uint
  }
)

(define-map contributor-resources
  { contributor: principal, resource-type: uint }
  { total-contributed: uint, active-resources: uint }
)

(define-map authorized-distributors
  { distributor: principal }
  { authorized: bool, authorized-at: uint }
)

(define-data-var next-allocation-id uint u1)

;; public functions

;; Register a new emergency resource
(define-public (register-resource (name (string-ascii 64)) (resource-type uint) (quantity uint) (unit (string-ascii 16)) (expiration-block uint) (location (string-ascii 128)))
  (let
    (
      (resource-id (var-get next-resource-id))
      (current-block stacks-block-height)
    )
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (<= resource-type u6) err-not-found)
    (asserts! (> expiration-block current-block) err-expired-resource)
    
    (map-set resources
      { resource-id: resource-id }
      {
        name: name,
        resource-type: resource-type,
        quantity: quantity,
        unit: unit,
        expiration-block: expiration-block,
        location: location,
        contributor: tx-sender,
        status: u1,
        created-at: current-block
      }
    )
    
    ;; Update contributor stats
    (map-set contributor-resources
      { contributor: tx-sender, resource-type: resource-type }
      {
        total-contributed: (+ (get-contributor-total tx-sender resource-type) quantity),
        active-resources: (+ (get-contributor-active tx-sender resource-type) u1)
      }
    )
    
    (var-set next-resource-id (+ resource-id u1))
    (var-set total-resources (+ (var-get total-resources) u1))
    
    (ok resource-id)
  )
)

;; Allocate resources for emergency use
(define-public (allocate-resource (resource-id uint) (quantity uint) (purpose (string-ascii 128)))
  (let
    (
      (resource (unwrap! (map-get? resources { resource-id: resource-id }) err-not-found))
      (allocation-id (var-get next-allocation-id))
    )
    (asserts! (is-authorized-distributor tx-sender) err-unauthorized)
    (asserts! (>= (get quantity resource) quantity) err-insufficient-resources)
    (asserts! (> (get expiration-block resource) stacks-block-height) err-expired-resource)
    (asserts! (is-eq (get status resource) u1) err-not-found)
    
    ;; Create allocation record
    (map-set resource-allocations
      { allocation-id: allocation-id }
      {
        resource-id: resource-id,
        allocated-to: tx-sender,
        quantity: quantity,
        allocation-block: stacks-block-height,
        purpose: purpose,
        status: u1
      }
    )
    
    ;; Update resource quantity
    (map-set resources
      { resource-id: resource-id }
      (merge resource { quantity: (- (get quantity resource) quantity) })
    )
    
    (var-set next-allocation-id (+ allocation-id u1))
    
    (ok allocation-id)
  )
)

;; Authorize a distributor
(define-public (authorize-distributor (distributor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-distributors
      { distributor: distributor }
      { authorized: true, authorized-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Revoke distributor authorization
(define-public (revoke-distributor (distributor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-distributors
      { distributor: distributor }
      { authorized: false, authorized-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Update resource status
(define-public (update-resource-status (resource-id uint) (new-status uint))
  (let
    (
      (resource (unwrap! (map-get? resources { resource-id: resource-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get contributor resource)) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    (map-set resources
      { resource-id: resource-id }
      (merge resource { status: new-status })
    )
    
    (ok true)
  )
)

;; Toggle emergency mode
(define-public (toggle-emergency-mode)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set emergency-mode (not (var-get emergency-mode)))
    (ok (var-get emergency-mode))
  )
)

;; Bulk resource registration for efficiency
(define-public (register-multiple-resources (resources-data (list 10 { name: (string-ascii 64), resource-type: uint, quantity: uint, unit: (string-ascii 16), expiration-block: uint, location: (string-ascii 128) })))
  (ok (map register-resource-helper resources-data))
)

;; read only functions

;; Get resource details
(define-read-only (get-resource (resource-id uint))
  (map-get? resources { resource-id: resource-id })
)

;; Get allocation details
(define-read-only (get-allocation (allocation-id uint))
  (map-get? resource-allocations { allocation-id: allocation-id })
)

;; Check if distributor is authorized
(define-read-only (is-authorized-distributor (distributor principal))
  (default-to false (get authorized (map-get? authorized-distributors { distributor: distributor })))
)

;; Get contributor statistics
(define-read-only (get-contributor-stats (contributor principal) (resource-type uint))
  (map-get? contributor-resources { contributor: contributor, resource-type: resource-type })
)

;; Get total contributed amount for contributor and type
(define-read-only (get-contributor-total (contributor principal) (resource-type uint))
  (default-to u0 (get total-contributed (map-get? contributor-resources { contributor: contributor, resource-type: resource-type })))
)

;; Get active resources count for contributor and type
(define-read-only (get-contributor-active (contributor principal) (resource-type uint))
  (default-to u0 (get active-resources (map-get? contributor-resources { contributor: contributor, resource-type: resource-type })))
)

;; Check if resource is expired
(define-read-only (is-resource-expired (resource-id uint))
  (match (map-get? resources { resource-id: resource-id })
    resource (> stacks-block-height (get expiration-block resource))
    false
  )
)

;; Get emergency mode status
(define-read-only (get-emergency-mode)
  (var-get emergency-mode)
)

;; Get total resources count
(define-read-only (get-total-resources)
  (var-get total-resources)
)

;; Get next resource ID
(define-read-only (get-next-resource-id)
  (var-get next-resource-id)
)

;; Get resource availability by type
(define-read-only (get-available-by-type (resource-type uint))
  (let
    (
      (current-id (var-get next-resource-id))
    )
    (fold calculate-available-resources (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) { target-type: resource-type, total: u0 })
  )
)

;; private functions

;; Helper for registering resources in bulk
(define-private (register-resource-helper (resource-data { name: (string-ascii 64), resource-type: uint, quantity: uint, unit: (string-ascii 16), expiration-block: uint, location: (string-ascii 128) }))
  (register-resource 
    (get name resource-data)
    (get resource-type resource-data)
    (get quantity resource-data)
    (get unit resource-data)
    (get expiration-block resource-data)
    (get location resource-data)
  )
)

;; Helper for calculating available resources by type
(define-private (calculate-available-resources (id uint) (acc { target-type: uint, total: uint }))
  (match (map-get? resources { resource-id: id })
    resource
    (if (and 
          (is-eq (get resource-type resource) (get target-type acc))
          (is-eq (get status resource) u1)
          (> (get expiration-block resource) stacks-block-height)
        )
        { target-type: (get target-type acc), total: (+ (get total acc) (get quantity resource)) }
        acc
    )
    acc
  )
)

