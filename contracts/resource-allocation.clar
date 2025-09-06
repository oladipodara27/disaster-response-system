;; Resource Allocation Contract
;; Manages emergency resources including personnel, equipment, and supplies
;; Handles resource deployment, tracking, and allocation for disaster response

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u101))
(define-constant ERR-RESOURCE-NOT-FOUND (err u102))
(define-constant ERR-RESOURCE-UNAVAILABLE (err u103))
(define-constant ERR-INVALID-PRIORITY (err u104))
(define-constant ERR-EMERGENCY-NOT-FOUND (err u105))
(define-constant ERR-RESOURCE-ALREADY-DEPLOYED (err u106))
(define-constant ERR-INSUFFICIENT-CAPACITY (err u107))
(define-constant ERR-INVALID-STATUS (err u108))

;; Contract owner and authorized agencies
(define-constant CONTRACT-OWNER tx-sender)
(define-data-var emergency-counter uint u0)

;; Resource status types
(define-constant STATUS-AVAILABLE "available")
(define-constant STATUS-DEPLOYED "deployed")
(define-constant STATUS-MAINTENANCE "maintenance")
(define-constant STATUS-RETIRED "retired")

;; Emergency priority levels (1-5, where 5 is highest priority)
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-CRITICAL u4)
(define-constant PRIORITY-CATASTROPHIC u5)

;; Resource type definitions
(define-map resources
  { resource-id: (string-ascii 64) }
  {
    resource-type: (string-ascii 32),
    location: (string-ascii 64),
    capacity: uint,
    current-load: uint,
    status: (string-ascii 16),
    owner-agency: principal,
    deployment-history: (list 10 (string-ascii 64)),
    last-maintenance: uint,
    created-at: uint
  }
)

;; Emergency incidents tracking
(define-map emergencies
  { emergency-id: (string-ascii 64) }
  {
    incident-type: (string-ascii 32),
    location: (string-ascii 64),
    priority: uint,
    status: (string-ascii 16),
    requested-resources: (list 10 (string-ascii 32)),
    allocated-resources: (list 10 (string-ascii 64)),
    reporting-agency: principal,
    created-at: uint,
    resolved-at: (optional uint)
  }
)

;; Resource allocation records
(define-map resource-allocations
  { allocation-id: (string-ascii 64) }
  {
    resource-id: (string-ascii 64),
    emergency-id: (string-ascii 64),
    allocated-at: uint,
    estimated-duration: uint,
    actual-duration: (optional uint),
    allocation-status: (string-ascii 16)
  }
)

;; Authorized agencies for resource management
(define-map authorized-agencies
  { agency: principal }
  {
    agency-name: (string-ascii 64),
    agency-type: (string-ascii 32),
    jurisdiction: (string-ascii 64),
    contact-info: (string-ascii 128),
    authorized: bool,
    registered-at: uint
  }
)

;; Private function to validate resource status
(define-private (is-valid-status (status (string-ascii 16)))
  (or (is-eq status STATUS-AVAILABLE)
      (is-eq status STATUS-DEPLOYED)
      (is-eq status STATUS-MAINTENANCE)
      (is-eq status STATUS-RETIRED))
)

;; Private function to validate priority level
(define-private (is-valid-priority (priority uint))
  (and (>= priority PRIORITY-LOW) (<= priority PRIORITY-CATASTROPHIC))
)

;; Private function to check agency authorization
(define-private (is-authorized-agency (agency principal))
  (match (map-get? authorized-agencies { agency: agency })
    agency-data (get authorized agency-data)
    false
  )
)

;; Private function to calculate resource priority score
(define-private (calculate-priority-score (emergency-priority uint) (resource-capacity uint) (distance-factor uint))
  (let (
    (priority-weight (* emergency-priority u100))
    (capacity-weight (* resource-capacity u10))
    (distance-penalty (* distance-factor u5))
  )
    (- (+ priority-weight capacity-weight) distance-penalty)
  )
)

;; Public function to register a new resource
(define-public (register-resource 
    (resource-id (string-ascii 64))
    (resource-type (string-ascii 32))
    (location (string-ascii 64))
    (capacity uint)
    (owner-agency principal)
  )
  (begin
    ;; Check if caller is authorized
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-agency tx-sender)) ERR-UNAUTHORIZED)
    ;; Check if resource doesn't already exist
    (asserts! (is-none (map-get? resources { resource-id: resource-id })) ERR-RESOURCE-NOT-FOUND)
    ;; Register the resource
    (map-set resources 
      { resource-id: resource-id }
      {
        resource-type: resource-type,
        location: location,
        capacity: capacity,
        current-load: u0,
        status: STATUS-AVAILABLE,
        owner-agency: owner-agency,
        deployment-history: (list),
        last-maintenance: stacks-block-height,
        created-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Public function to request resource allocation for emergency
(define-public (request-resource-allocation
    (emergency-id (string-ascii 64))
    (incident-type (string-ascii 32))
    (location (string-ascii 64))
    (priority uint)
    (requested-resources (list 10 (string-ascii 32)))
  )
  (begin
    ;; Validate priority level
    (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
    ;; Check if emergency doesn't already exist
    (asserts! (is-none (map-get? emergencies { emergency-id: emergency-id })) ERR-EMERGENCY-NOT-FOUND)
    ;; Create emergency record
    (map-set emergencies
      { emergency-id: emergency-id }
      {
        incident-type: incident-type,
        location: location,
        priority: priority,
        status: "active",
        requested-resources: requested-resources,
        allocated-resources: (list),
        reporting-agency: tx-sender,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    ;; Increment emergency counter
    (var-set emergency-counter (+ (var-get emergency-counter) u1))
    (ok emergency-id)
  )
)

;; Public function to deploy a resource to an emergency
(define-public (deploy-resource
    (resource-id (string-ascii 64))
    (emergency-id (string-ascii 64))
    (estimated-duration uint)
  )
  (let (
    (resource-data (unwrap! (map-get? resources { resource-id: resource-id }) ERR-RESOURCE-NOT-FOUND))
    (emergency-data (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR-EMERGENCY-NOT-FOUND))
    (allocation-id (unwrap-panic (as-max-len? (concat resource-id emergency-id) u64)))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) 
                  (is-eq tx-sender (get owner-agency resource-data))
                  (is-authorized-agency tx-sender)) ERR-UNAUTHORIZED)
    ;; Check if resource is available
    (asserts! (is-eq (get status resource-data) STATUS-AVAILABLE) ERR-RESOURCE-UNAVAILABLE)
    ;; Update resource status to deployed
    (map-set resources
      { resource-id: resource-id }
      (merge resource-data { 
        status: STATUS-DEPLOYED,
        current-load: (+ (get current-load resource-data) u1)
      })
    )
    ;; Create allocation record
    (map-set resource-allocations
      { allocation-id: allocation-id }
      {
        resource-id: resource-id,
        emergency-id: emergency-id,
        allocated-at: stacks-block-height,
        estimated-duration: estimated-duration,
        actual-duration: none,
        allocation-status: "active"
      }
    )
    ;; Update emergency with allocated resource
    (let (
      (updated-allocated-resources 
        (unwrap! (as-max-len? 
          (append (get allocated-resources emergency-data) resource-id) u10) 
          ERR-INSUFFICIENT-CAPACITY))
    )
      (map-set emergencies
        { emergency-id: emergency-id }
        (merge emergency-data { allocated-resources: updated-allocated-resources })
      )
    )
    (ok allocation-id)
  )
)

;; Public function to update resource status
(define-public (update-resource-status
    (resource-id (string-ascii 64))
    (new-status (string-ascii 16))
  )
  (let (
    (resource-data (unwrap! (map-get? resources { resource-id: resource-id }) ERR-RESOURCE-NOT-FOUND))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                  (is-eq tx-sender (get owner-agency resource-data))
                  (is-authorized-agency tx-sender)) ERR-UNAUTHORIZED)
    ;; Validate status
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    ;; Update resource status
    (map-set resources
      { resource-id: resource-id }
      (merge resource-data { status: new-status })
    )
    (ok true)
  )
)

;; Public function to release a resource back to available pool
(define-public (release-resource
    (resource-id (string-ascii 64))
    (emergency-id (string-ascii 64))
  )
  (let (
    (resource-data (unwrap! (map-get? resources { resource-id: resource-id }) ERR-RESOURCE-NOT-FOUND))
    (allocation-id (unwrap-panic (as-max-len? (concat resource-id emergency-id) u64)))
    (allocation-data (unwrap! (map-get? resource-allocations { allocation-id: allocation-id }) ERR-RESOURCE-NOT-FOUND))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                  (is-eq tx-sender (get owner-agency resource-data))
                  (is-authorized-agency tx-sender)) ERR-UNAUTHORIZED)
    ;; Update resource to available
    (map-set resources
      { resource-id: resource-id }
      (merge resource-data { 
        status: STATUS-AVAILABLE,
        current-load: (if (> (get current-load resource-data) u0)
                         (- (get current-load resource-data) u1)
                         u0)
      })
    )
    ;; Update allocation record
    (map-set resource-allocations
      { allocation-id: allocation-id }
      (merge allocation-data {
        actual-duration: (some (- stacks-block-height (get allocated-at allocation-data))),
        allocation-status: "completed"
      })
    )
    (ok true)
  )
)

;; Public function to authorize an agency
(define-public (authorize-agency
    (agency principal)
    (agency-name (string-ascii 64))
    (agency-type (string-ascii 32))
    (jurisdiction (string-ascii 64))
    (contact-info (string-ascii 128))
  )
  (begin
    ;; Only contract owner can authorize agencies
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    ;; Add agency to authorized list
    (map-set authorized-agencies
      { agency: agency }
      {
        agency-name: agency-name,
        agency-type: agency-type,
        jurisdiction: jurisdiction,
        contact-info: contact-info,
        authorized: true,
        registered-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Read-only function to get resource information
(define-read-only (get-resource-info (resource-id (string-ascii 64)))
  (map-get? resources { resource-id: resource-id })
)

;; Read-only function to get emergency information
(define-read-only (get-emergency-info (emergency-id (string-ascii 64)))
  (map-get? emergencies { emergency-id: emergency-id })
)

;; Read-only function to get allocation information
(define-read-only (get-allocation-info (allocation-id (string-ascii 64)))
  (map-get? resource-allocations { allocation-id: allocation-id })
)

;; Read-only function to get agency information
(define-read-only (get-agency-info (agency principal))
  (map-get? authorized-agencies { agency: agency })
)

;; Read-only function to get available resources by type
(define-read-only (get-available-resources (resource-type (string-ascii 32)))
  ;; This is a simplified implementation - in practice would need iteration
  (ok "Available resources query - implementation requires off-chain indexing")
)

;; Read-only function to calculate resource priority for allocation
(define-read-only (calculate-resource-priority 
    (emergency-priority uint) 
    (resource-capacity uint) 
    (distance-factor uint)
  )
  (calculate-priority-score emergency-priority resource-capacity distance-factor)
)

;; Read-only function to get emergency counter
(define-read-only (get-emergency-counter)
  (var-get emergency-counter)
)

