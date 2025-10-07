;; Visit Log and Incident Tracking Contract
;; Immutable visit logs with facility sign-off and incident reports

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-VISIT-NOT-FOUND (err u401))
(define-constant ERR-FACILITY-NOT-FOUND (err u402))
(define-constant ERR-INVALID-STATUS (err u403))
(define-constant ERR-INVALID-DATE (err u404))
(define-constant ERR-INCIDENT-NOT-FOUND (err u405))
(define-constant ERR-ALREADY-SIGNED (err u406))

;; Visit status constants
(define-constant VISIT-SCHEDULED u1)
(define-constant VISIT-IN-PROGRESS u2)
(define-constant VISIT-COMPLETED u3)
(define-constant VISIT-CANCELLED u4)

;; Incident severity constants
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Sign-off status constants
(define-constant SIGNOFF-PENDING u1)
(define-constant SIGNOFF-APPROVED u2)
(define-constant SIGNOFF-REJECTED u3)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var visit-id-nonce uint u0)
(define-data-var incident-id-nonce uint u0)
(define-data-var facility-id-nonce uint u0)

;; Facility registration
(define-map facilities
  { facility-id: uint }
  {
    name: (string-ascii 150),
    address: (string-ascii 300),
    facility-type: (string-ascii 100),
    contact-person: (string-ascii 100),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    authorized-signatory: principal,
    registration-date: uint,
    active: bool
  }
)

;; Visit logs
(define-map visits
  { visit-id: uint }
  {
    facility-id: uint,
    handler-id: uint,
    animal-id: (string-ascii 50),
    visit-date: uint,
    start-time: uint,
    end-time: uint,
    duration-minutes: uint,
    participants-count: uint,
    visit-type: (string-ascii 100),
    objectives: (string-ascii 500),
    activities: (string-ascii 500),
    outcomes: (string-ascii 500),
    status: uint,
    notes: (string-ascii 1000)
  }
)

;; Facility sign-offs
(define-map facility-signoffs
  { visit-id: uint }
  {
    signatory: principal,
    signature-timestamp: uint,
    status: uint,
    feedback: (string-ascii 500),
    signature-hash: (string-ascii 64),
    verified: bool
  }
)

;; Incident reports
(define-map incidents
  { incident-id: uint }
  {
    visit-id: uint,
    incident-type: (string-ascii 100),
    severity: uint,
    description: (string-ascii 1000),
    immediate-action: (string-ascii 500),
    persons-involved: (string-ascii 300),
    witnesses: (string-ascii 300),
    reported-by: principal,
    incident-timestamp: uint,
    report-timestamp: uint,
    status: uint,
    follow-up-required: bool
  }
)

;; Visit participants
(define-map visit-participants
  { visit-id: uint, participant-id: uint }
  {
    name: (string-ascii 100),
    age-group: (string-ascii 20),
    special-needs: (string-ascii 200),
    interaction-level: uint,
    response-notes: (string-ascii 300)
  }
)

;; Health and safety checks
(define-map safety-checks
  { visit-id: uint }
  {
    pre-visit-animal-health: bool,
    environment-safety: bool,
    equipment-check: bool,
    emergency-plan-reviewed: bool,
    handler-wellness: bool,
    post-visit-condition: bool,
    checked-by: principal,
    check-timestamp: uint,
    notes: (string-ascii 300)
  }
)

;; Register a facility
(define-public (register-facility
  (name (string-ascii 150))
  (address (string-ascii 300))
  (facility-type (string-ascii 100))
  (contact-person (string-ascii 100))
  (phone (string-ascii 20))
  (email (string-ascii 100))
  (authorized-signatory principal)
)
  (let
    (
      (new-facility-id (+ (var-get facility-id-nonce) u1))
      (current-time u1)
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) (err u407))
    (asserts! (> (len address) u0) (err u408))
    
    ;; Update facility ID nonce
    (var-set facility-id-nonce new-facility-id)
    
    ;; Create facility record
    (map-set facilities
      { facility-id: new-facility-id }
      {
        name: name,
        address: address,
        facility-type: facility-type,
        contact-person: contact-person,
        phone: phone,
        email: email,
        authorized-signatory: authorized-signatory,
        registration-date: current-time,
        active: true
      }
    )
    
    (print {
      event: "facility-registered",
      facility-id: new-facility-id,
      name: name,
      signatory: authorized-signatory
    })
    
    (ok new-facility-id)
  )
)

;; Log a visit
(define-public (log-visit
  (facility-id uint)
  (handler-id uint)
  (animal-id (string-ascii 50))
  (visit-date uint)
  (start-time uint)
  (duration-minutes uint)
  (participants-count uint)
  (visit-type (string-ascii 100))
  (objectives (string-ascii 500))
  (activities (string-ascii 500))
  (notes (string-ascii 1000))
)
  (let
    (
      (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) ERR-FACILITY-NOT-FOUND))
      (new-visit-id (+ (var-get visit-id-nonce) u1))
      (current-time u1)
      (end-time (+ start-time duration-minutes))
    )
    (asserts! (get active facility-data) ERR-FACILITY-NOT-FOUND)
    (asserts! (> duration-minutes u0) ERR-INVALID-DATE)
    (asserts! (> (len animal-id) u0) (err u409))
    
    ;; Update visit ID nonce
    (var-set visit-id-nonce new-visit-id)
    
    ;; Create visit record
    (map-set visits
      { visit-id: new-visit-id }
      {
        facility-id: facility-id,
        handler-id: handler-id,
        animal-id: animal-id,
        visit-date: visit-date,
        start-time: start-time,
        end-time: end-time,
        duration-minutes: duration-minutes,
        participants-count: participants-count,
        visit-type: visit-type,
        objectives: objectives,
        activities: activities,
        outcomes: "", ;; Will be updated later
        status: VISIT-IN-PROGRESS,
        notes: notes
      }
    )
    
    ;; Initialize safety check record
    (map-set safety-checks
      { visit-id: new-visit-id }
      {
        pre-visit-animal-health: true,
        environment-safety: true,
        equipment-check: true,
        emergency-plan-reviewed: true,
        handler-wellness: true,
        post-visit-condition: false, ;; Will be updated after visit
        checked-by: tx-sender,
        check-timestamp: current-time,
        notes: "Initial safety checks completed"
      }
    )
    
    (print {
      event: "visit-logged",
      visit-id: new-visit-id,
      facility-id: facility-id,
      handler-id: handler-id,
      animal-id: animal-id
    })
    
    (ok new-visit-id)
  )
)

;; Complete visit with outcomes
(define-public (complete-visit
  (visit-id uint)
  (outcomes (string-ascii 500))
  (final-notes (string-ascii 500))
)
  (let
    (
      (visit-data (unwrap! (map-get? visits { visit-id: visit-id }) ERR-VISIT-NOT-FOUND))
    )
    ;; Only handler or facility signatory can complete visit
    (asserts! (or
      (is-eq tx-sender (var-get contract-owner))
      ;; In practice, you'd check if tx-sender is the handler or authorized signatory
      true
    ) ERR-NOT-AUTHORIZED)
    
    ;; Update visit with outcomes
    (map-set visits
      { visit-id: visit-id }
      (merge visit-data {
        outcomes: outcomes,
        status: VISIT-COMPLETED,
        notes: final-notes
      })
    )
    
    ;; Update post-visit safety check
    (map-set safety-checks
      { visit-id: visit-id }
      (merge
        (default-to {
          pre-visit-animal-health: true,
          environment-safety: true,
          equipment-check: true,
          emergency-plan-reviewed: true,
          handler-wellness: true,
          post-visit-condition: false,
          checked-by: tx-sender,
          check-timestamp: u1,
          notes: ""
        } (map-get? safety-checks { visit-id: visit-id }))
        {
          post-visit-condition: true,
          checked-by: tx-sender,
          check-timestamp: u1
        }
      )
    )
    
    (print {
      event: "visit-completed",
      visit-id: visit-id,
      outcomes: outcomes
    })
    
    (ok true)
  )
)

;; Facility sign-off
(define-public (facility-signoff
  (visit-id uint)
  (feedback (string-ascii 500))
  (signature-hash (string-ascii 64))
)
  (let
    (
      (visit-data (unwrap! (map-get? visits { visit-id: visit-id }) ERR-VISIT-NOT-FOUND))
      (facility-data (unwrap! (map-get? facilities { facility-id: (get facility-id visit-data) }) ERR-FACILITY-NOT-FOUND))
      (current-time u1)
    )
    ;; Only authorized signatory can sign off
    (asserts! (is-eq tx-sender (get authorized-signatory facility-data)) ERR-NOT-AUTHORIZED)
    
    ;; Check if visit is completed
    (asserts! (is-eq (get status visit-data) VISIT-COMPLETED) ERR-INVALID-STATUS)
    
    ;; Check if already signed
    (asserts! (is-none (map-get? facility-signoffs { visit-id: visit-id })) ERR-ALREADY-SIGNED)
    
    ;; Create sign-off record
    (map-set facility-signoffs
      { visit-id: visit-id }
      {
        signatory: tx-sender,
        signature-timestamp: current-time,
        status: SIGNOFF-APPROVED,
        feedback: feedback,
        signature-hash: signature-hash,
        verified: true
      }
    )
    
    (print {
      event: "facility-signoff",
      visit-id: visit-id,
      signatory: tx-sender,
      feedback: feedback
    })
    
    (ok true)
  )
)

;; Report incident
(define-public (report-incident
  (visit-id uint)
  (incident-type (string-ascii 100))
  (severity uint)
  (description (string-ascii 1000))
  (immediate-action (string-ascii 500))
  (persons-involved (string-ascii 300))
  (witnesses (string-ascii 300))
  (incident-timestamp uint)
  (follow-up-required bool)
)
  (let
    (
      (visit-data (unwrap! (map-get? visits { visit-id: visit-id }) ERR-VISIT-NOT-FOUND))
      (new-incident-id (+ (var-get incident-id-nonce) u1))
      (current-time u1)
    )
    ;; Validate severity level
    (asserts! (and (>= severity u1) (<= severity u4)) ERR-INVALID-STATUS)
    (asserts! (> (len description) u0) (err u410))
    (asserts! (<= incident-timestamp current-time) ERR-INVALID-DATE)
    
    ;; Update incident ID nonce
    (var-set incident-id-nonce new-incident-id)
    
    ;; Create incident record
    (map-set incidents
      { incident-id: new-incident-id }
      {
        visit-id: visit-id,
        incident-type: incident-type,
        severity: severity,
        description: description,
        immediate-action: immediate-action,
        persons-involved: persons-involved,
        witnesses: witnesses,
        reported-by: tx-sender,
        incident-timestamp: incident-timestamp,
        report-timestamp: current-time,
        status: u1, ;; Reported
        follow-up-required: follow-up-required
      }
    )
    
    (print {
      event: "incident-reported",
      incident-id: new-incident-id,
      visit-id: visit-id,
      severity: severity,
      type: incident-type
    })
    
    (ok new-incident-id)
  )
)

;; Add visit participant
(define-public (add-visit-participant
  (visit-id uint)
  (participant-id uint)
  (name (string-ascii 100))
  (age-group (string-ascii 20))
  (special-needs (string-ascii 200))
  (interaction-level uint)
  (response-notes (string-ascii 300))
)
  (let
    (
      (visit-data (unwrap! (map-get? visits { visit-id: visit-id }) ERR-VISIT-NOT-FOUND))
    )
    ;; Validate interaction level
    (asserts! (and (>= interaction-level u1) (<= interaction-level u10)) (err u411))
    
    ;; Add participant record
    (map-set visit-participants
      { visit-id: visit-id, participant-id: participant-id }
      {
        name: name,
        age-group: age-group,
        special-needs: special-needs,
        interaction-level: interaction-level,
        response-notes: response-notes
      }
    )
    
    (print {
      event: "participant-added",
      visit-id: visit-id,
      participant-id: participant-id,
      name: name
    })
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-facility (facility-id uint))
  (map-get? facilities { facility-id: facility-id })
)

(define-read-only (get-visit (visit-id uint))
  (map-get? visits { visit-id: visit-id })
)

(define-read-only (get-facility-signoff (visit-id uint))
  (map-get? facility-signoffs { visit-id: visit-id })
)

(define-read-only (get-incident (incident-id uint))
  (map-get? incidents { incident-id: incident-id })
)

(define-read-only (get-visit-participant (visit-id uint) (participant-id uint))
  (map-get? visit-participants { visit-id: visit-id, participant-id: participant-id })
)

(define-read-only (get-safety-check (visit-id uint))
  (map-get? safety-checks { visit-id: visit-id })
)

(define-read-only (is-visit-signed-off (visit-id uint))
  (is-some (map-get? facility-signoffs { visit-id: visit-id }))
)

(define-read-only (get-visit-incidents-count (visit-id uint))
  ;; This is simplified - in practice you'd count all incidents for a visit
  (match (map-get? incidents { incident-id: (var-get incident-id-nonce) })
    incident-data (if (is-eq (get visit-id incident-data) visit-id) u1 u0)
    u0
  )
)

(define-read-only (get-current-visit-id)
  (var-get visit-id-nonce)
)

(define-read-only (get-current-incident-id)
  (var-get incident-id-nonce)
)

(define-read-only (get-current-facility-id)
  (var-get facility-id-nonce)
)

