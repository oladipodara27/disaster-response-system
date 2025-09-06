;; Multi-Agency Communication Contract
;; Facilitates secure communication and coordination between emergency response agencies
;; Manages emergency alerts, inter-agency messaging, and response coordination

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u201))
(define-constant ERR-AGENCY-NOT-FOUND (err u202))
(define-constant ERR-INVALID-PRIORITY (err u203))
(define-constant ERR-MESSAGE-NOT-FOUND (err u204))
(define-constant ERR-ALERT-NOT-FOUND (err u205))
(define-constant ERR-INVALID-STATUS (err u206))
(define-constant ERR-RECIPIENT-NOT-FOUND (err u207))
(define-constant ERR-MESSAGE-LIMIT-EXCEEDED (err u208))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-data-var message-counter uint u0)
(define-data-var alert-counter uint u0)
(define-data-var coordination-counter uint u0)

;; Message priority levels
(define-constant PRIORITY-ROUTINE u1)
(define-constant PRIORITY-URGENT u2)
(define-constant PRIORITY-CRITICAL u3)
(define-constant PRIORITY-EMERGENCY u4)
(define-constant PRIORITY-CATASTROPHIC u5)

;; Response status types
(define-constant STATUS-PENDING "pending")
(define-constant STATUS-ACKNOWLEDGED "acknowledged")
(define-constant STATUS-RESPONDING "responding")
(define-constant STATUS-ON-SCENE "on-scene")
(define-constant STATUS-COMPLETED "completed")
(define-constant STATUS-UNAVAILABLE "unavailable")

;; Agency types
(define-constant AGENCY-FIRE "fire-department")
(define-constant AGENCY-POLICE "police")
(define-constant AGENCY-EMS "emergency-medical")
(define-constant AGENCY-EMERGENCY-MGMT "emergency-management")
(define-constant AGENCY-NATIONAL-GUARD "national-guard")
(define-constant AGENCY-RED-CROSS "red-cross")
(define-constant AGENCY-FEMA "fema")

;; Agency registration and information
(define-map agencies
  { agency-id: principal }
  {
    agency-name: (string-ascii 64),
    agency-type: (string-ascii 32),
    jurisdiction: (string-ascii 64),
    contact-person: (string-ascii 64),
    contact-info: (string-ascii 128),
    capabilities: (list 10 (string-ascii 32)),
    current-status: (string-ascii 16),
    last-active: uint,
    registered-at: uint,
    active: bool
  }
)

;; Emergency alert system
(define-map emergency-alerts
  { alert-id: uint }
  {
    alert-message: (string-ascii 256),
    alert-type: (string-ascii 32),
    priority: uint,
    issuing-agency: principal,
    target-agencies: (list 10 principal),
    location: (string-ascii 64),
    created-at: uint,
    expires-at: uint,
    status: (string-ascii 16),
    acknowledgments: (list 10 principal)
  }
)

;; Inter-agency communication messages
(define-map agency-messages
  { message-id: uint }
  {
    sender: principal,
    recipient: principal,
    message-content: (string-ascii 512),
    message-type: (string-ascii 32),
    priority: uint,
    thread-id: (optional uint),
    created-at: uint,
    read-at: (optional uint),
    replied-at: (optional uint),
    encrypted: bool
  }
)

;; Response coordination records
(define-map response-coordination
  { coordination-id: uint }
  {
    incident-id: (string-ascii 64),
    lead-agency: principal,
    participating-agencies: (list 10 principal),
    coordination-status: (string-ascii 16),
    objectives: (string-ascii 256),
    resource-assignments: (list 10 (string-ascii 64)),
    communication-plan: (string-ascii 256),
    created-at: uint,
    last-updated: uint,
    completed-at: (optional uint)
  }
)

;; Communication logs for audit trail
(define-map communication-logs
  { log-id: uint }
  {
    event-type: (string-ascii 32),
    agency: principal,
    target: (optional principal),
    event-data: (string-ascii 256),
    timestamp: uint,
    block-height: uint
  }
)

;; Private function to validate priority level
(define-private (is-valid-priority (priority uint))
  (and (>= priority PRIORITY-ROUTINE) (<= priority PRIORITY-CATASTROPHIC))
)

;; Private function to validate response status
(define-private (is-valid-response-status (status (string-ascii 16)))
  (or (is-eq status STATUS-PENDING)
      (is-eq status STATUS-ACKNOWLEDGED)
      (is-eq status STATUS-RESPONDING)
      (is-eq status STATUS-ON-SCENE)
      (is-eq status STATUS-COMPLETED)
      (is-eq status STATUS-UNAVAILABLE))
)

;; Private function to check if agency is registered
(define-private (is-registered-agency (agency principal))
  (match (map-get? agencies { agency-id: agency })
    agency-data (get active agency-data)
    false
  )
)

;; Private function to log communication events
(define-private (log-communication-event 
    (event-type (string-ascii 32))
    (agency principal)
    (target (optional principal))
    (event-data (string-ascii 256))
  )
  (let (
    (log-id (+ (var-get message-counter) (var-get alert-counter) (var-get coordination-counter)))
  )
    (map-set communication-logs
      { log-id: log-id }
      {
        event-type: event-type,
        agency: agency,
        target: target,
        event-data: event-data,
        timestamp: stacks-block-height,
        block-height: stacks-block-height
      }
    )
    (ok log-id)
  )
)

;; Public function to register an agency
(define-public (register-agency
    (agency-name (string-ascii 64))
    (agency-type (string-ascii 32))
    (jurisdiction (string-ascii 64))
    (contact-person (string-ascii 64))
    (contact-info (string-ascii 128))
    (capabilities (list 10 (string-ascii 32)))
  )
  (begin
    ;; Check if agency is not already registered
    (asserts! (is-none (map-get? agencies { agency-id: tx-sender })) ERR-AGENCY-NOT-FOUND)
    ;; Register the agency
    (map-set agencies
      { agency-id: tx-sender }
      {
        agency-name: agency-name,
        agency-type: agency-type,
        jurisdiction: jurisdiction,
        contact-person: contact-person,
        contact-info: contact-info,
        capabilities: capabilities,
        current-status: STATUS-PENDING,
        last-active: stacks-block-height,
        registered-at: stacks-block-height,
        active: true
      }
    )
    ;; Log registration event
    (let ((log-result (log-communication-event "AGENCY_REGISTERED" tx-sender none "Agency registration completed"))) 
      true)
    (ok tx-sender)
  )
)

;; Public function to send emergency alert
(define-public (send-emergency-alert
    (alert-message (string-ascii 256))
    (alert-type (string-ascii 32))
    (priority uint)
    (target-agencies (list 10 principal))
    (location (string-ascii 64))
    (expires-in-blocks uint)
  )
  (let (
    (alert-id (+ (var-get alert-counter) u1))
    (expires-at (+ stacks-block-height expires-in-blocks))
  )
    ;; Validate inputs
    (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
    (asserts! (is-registered-agency tx-sender) ERR-AGENCY-NOT-FOUND)
    ;; Create emergency alert
    (map-set emergency-alerts
      { alert-id: alert-id }
      {
        alert-message: alert-message,
        alert-type: alert-type,
        priority: priority,
        issuing-agency: tx-sender,
        target-agencies: target-agencies,
        location: location,
        created-at: stacks-block-height,
        expires-at: expires-at,
        status: "active",
        acknowledgments: (list)
      }
    )
    ;; Update alert counter
    (var-set alert-counter alert-id)
    ;; Log alert event
    (let ((log-result (log-communication-event "EMERGENCY_ALERT" tx-sender none alert-message))) 
      true)
    (ok alert-id)
  )
)

;; Public function to acknowledge emergency alert
(define-public (acknowledge-emergency-alert (alert-id uint))
  (let (
    (alert-data (unwrap! (map-get? emergency-alerts { alert-id: alert-id }) ERR-ALERT-NOT-FOUND))
  )
    ;; Check if agency is registered
    (asserts! (is-registered-agency tx-sender) ERR-AGENCY-NOT-FOUND)
    ;; Update alert with acknowledgment
    (let (
      (updated-acknowledgments
        (unwrap! (as-max-len? 
          (append (get acknowledgments alert-data) tx-sender) u10)
          ERR-MESSAGE-LIMIT-EXCEEDED))
    )
      (map-set emergency-alerts
        { alert-id: alert-id }
        (merge alert-data { acknowledgments: updated-acknowledgments })
      )
    )
    ;; Log acknowledgment
    (let ((log-result (log-communication-event "ALERT_ACKNOWLEDGED" tx-sender (some (get issuing-agency alert-data)) "Alert acknowledged"))) 
      true)
    (ok true)
  )
)

;; Public function to send agency message
(define-public (send-agency-message
    (recipient principal)
    (message-content (string-ascii 512))
    (message-type (string-ascii 32))
    (priority uint)
    (thread-id (optional uint))
    (encrypted bool)
  )
  (let (
    (message-id (+ (var-get message-counter) u1))
  )
    ;; Validate inputs
    (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
    (asserts! (is-registered-agency tx-sender) ERR-AGENCY-NOT-FOUND)
    (asserts! (is-registered-agency recipient) ERR-RECIPIENT-NOT-FOUND)
    ;; Create message
    (map-set agency-messages
      { message-id: message-id }
      {
        sender: tx-sender,
        recipient: recipient,
        message-content: message-content,
        message-type: message-type,
        priority: priority,
        thread-id: thread-id,
        created-at: stacks-block-height,
        read-at: none,
        replied-at: none,
        encrypted: encrypted
      }
    )
    ;; Update message counter
    (var-set message-counter message-id)
    ;; Log message event
    (let ((log-result (log-communication-event "MESSAGE_SENT" tx-sender (some recipient) message-type))) 
      true)
    (ok message-id)
  )
)

;; Public function to mark message as read
(define-public (mark-message-read (message-id uint))
  (let (
    (message-data (unwrap! (map-get? agency-messages { message-id: message-id }) ERR-MESSAGE-NOT-FOUND))
  )
    ;; Check if sender is the recipient
    (asserts! (is-eq tx-sender (get recipient message-data)) ERR-UNAUTHORIZED)
    ;; Update message as read
    (map-set agency-messages
      { message-id: message-id }
      (merge message-data { read-at: (some stacks-block-height) })
    )
    (ok true)
  )
)

;; Public function to coordinate joint response
(define-public (coordinate-joint-response
    (incident-id (string-ascii 64))
    (participating-agencies (list 10 principal))
    (objectives (string-ascii 256))
    (communication-plan (string-ascii 256))
  )
  (let (
    (coordination-id (+ (var-get coordination-counter) u1))
  )
    ;; Check if sender is registered
    (asserts! (is-registered-agency tx-sender) ERR-AGENCY-NOT-FOUND)
    ;; Create coordination record
    (map-set response-coordination
      { coordination-id: coordination-id }
      {
        incident-id: incident-id,
        lead-agency: tx-sender,
        participating-agencies: participating-agencies,
        coordination-status: "active",
        objectives: objectives,
        resource-assignments: (list),
        communication-plan: communication-plan,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        completed-at: none
      }
    )
    ;; Update coordination counter
    (var-set coordination-counter coordination-id)
    ;; Log coordination event
    (let ((log-result (log-communication-event "COORDINATION_STARTED" tx-sender none incident-id))) 
      true)
    (ok coordination-id)
  )
)

;; Public function to update response status
(define-public (update-response-status (status (string-ascii 16)))
  (let (
    (agency-data (unwrap! (map-get? agencies { agency-id: tx-sender }) ERR-AGENCY-NOT-FOUND))
  )
    ;; Validate status
    (asserts! (is-valid-response-status status) ERR-INVALID-STATUS)
    ;; Update agency status
    (map-set agencies
      { agency-id: tx-sender }
      (merge agency-data { 
        current-status: status,
        last-active: stacks-block-height
      })
    )
    ;; Log status update
    (let ((log-result (log-communication-event "STATUS_UPDATED" tx-sender none status))) 
      true)
    (ok true)
  )
)

;; Public function to update coordination status
(define-public (update-coordination-status
    (coordination-id uint)
    (new-status (string-ascii 16))
    (resource-assignments (list 10 (string-ascii 64)))
  )
  (let (
    (coordination-data (unwrap! (map-get? response-coordination { coordination-id: coordination-id }) ERR-MESSAGE-NOT-FOUND))
  )
    ;; Check if sender is lead agency
    (asserts! (is-eq tx-sender (get lead-agency coordination-data)) ERR-UNAUTHORIZED)
    ;; Update coordination
    (map-set response-coordination
      { coordination-id: coordination-id }
      (merge coordination-data {
        coordination-status: new-status,
        resource-assignments: resource-assignments,
        last-updated: stacks-block-height,
        completed-at: (if (is-eq new-status "completed") (some stacks-block-height) none)
      })
    )
    (ok true)
  )
)

;; Read-only function to get agency information
(define-read-only (get-agency-info (agency-id principal))
  (map-get? agencies { agency-id: agency-id })
)

;; Read-only function to get emergency alert
(define-read-only (get-emergency-alert (alert-id uint))
  (map-get? emergency-alerts { alert-id: alert-id })
)

;; Read-only function to get agency message
(define-read-only (get-agency-message (message-id uint))
  (map-get? agency-messages { message-id: message-id })
)

;; Read-only function to get coordination info
(define-read-only (get-coordination-info (coordination-id uint))
  (map-get? response-coordination { coordination-id: coordination-id })
)

;; Read-only function to get communication log
(define-read-only (get-communication-log (log-id uint))
  (map-get? communication-logs { log-id: log-id })
)

;; Read-only function to get current counters
(define-read-only (get-system-stats)
  {
    message-count: (var-get message-counter),
    alert-count: (var-get alert-counter),
    coordination-count: (var-get coordination-counter)
  }
)

;; Read-only function to check if agency is active
(define-read-only (is-agency-active (agency principal))
  (is-registered-agency agency)
)

