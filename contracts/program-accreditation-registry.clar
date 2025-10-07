;; Program Accreditation Registry Contract
;; Register therapy programs and record third-party accreditation and scope

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROGRAM-EXISTS (err u101))
(define-constant ERR-PROGRAM-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-INVALID-ACCREDITOR (err u104))
(define-constant ERR-INVALID-DATE (err u105))

;; Program status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-INACTIVE u2)
(define-constant STATUS-SUSPENDED u3)
(define-constant STATUS-PENDING u4)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var program-id-nonce uint u0)

;; Program data structure
(define-map programs
  { program-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    owner: principal,
    status: uint,
    created-at: uint,
    updated-at: uint,
    facility-type: (string-ascii 50),
    contact-info: (string-ascii 200)
  }
)

;; Accreditation records
(define-map accreditations
  { program-id: uint, accreditor: (string-ascii 100) }
  {
    accreditation-type: (string-ascii 100),
    issued-date: uint,
    expiry-date: uint,
    certificate-hash: (string-ascii 64),
    status: uint,
    scope: (string-ascii 300)
  }
)

;; Program scope definitions
(define-map program-scopes
  { program-id: uint }
  {
    target-population: (string-ascii 200),
    service-types: (string-ascii 300),
    geographical-scope: (string-ascii 100),
    capacity-limits: uint,
    specialized-services: (string-ascii 400)
  }
)

;; Authorized accreditors list
(define-map authorized-accreditors
  { accreditor: (string-ascii 100) }
  {
    name: (string-ascii 200),
    authority-level: uint,
    contact-info: (string-ascii 200),
    active: bool
  }
)

;; Program ownership and admin rights
(define-map program-admins
  { program-id: uint, admin: principal }
  { granted-at: uint, permissions: uint }
)

;; Register a new therapy program
(define-public (register-program 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (facility-type (string-ascii 50))
  (contact-info (string-ascii 200))
)
  (let 
    (
      (new-program-id (+ (var-get program-id-nonce) u1))
      (current-time u1)
    )
    (asserts! (> (len name) u0) (err u106))
    (asserts! (> (len description) u0) (err u107))
    
    ;; Update program ID nonce
    (var-set program-id-nonce new-program-id)
    
    ;; Create program record
    (map-set programs
      { program-id: new-program-id }
      {
        name: name,
        description: description,
        owner: tx-sender,
        status: STATUS-PENDING,
        created-at: current-time,
        updated-at: current-time,
        facility-type: facility-type,
        contact-info: contact-info
      }
    )
    
    ;; Grant admin rights to program owner
    (map-set program-admins
      { program-id: new-program-id, admin: tx-sender }
      { granted-at: current-time, permissions: u255 }
    )
    
    (print {
      event: "program-registered",
      program-id: new-program-id,
      owner: tx-sender,
      name: name
    })
    
    (ok new-program-id)
  )
)

;; Add accreditation to a program
(define-public (add-accreditation
  (program-id uint)
  (accreditor (string-ascii 100))
  (accreditation-type (string-ascii 100))
  (issued-date uint)
  (expiry-date uint)
  (certificate-hash (string-ascii 64))
  (scope (string-ascii 300))
)
  (let
    (
      (program-data (unwrap! (map-get? programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
      (accreditor-data (unwrap! (map-get? authorized-accreditors { accreditor: accreditor }) ERR-INVALID-ACCREDITOR))
    )
    ;; Check if caller is program owner or contract owner
    (asserts! (or 
      (is-eq tx-sender (get owner program-data))
      (is-eq tx-sender (var-get contract-owner))
    ) ERR-NOT-AUTHORIZED)
    
    ;; Validate dates
    (asserts! (< issued-date expiry-date) ERR-INVALID-DATE)
    (asserts! (get active accreditor-data) ERR-INVALID-ACCREDITOR)
    
    ;; Add accreditation record
    (map-set accreditations
      { program-id: program-id, accreditor: accreditor }
      {
        accreditation-type: accreditation-type,
        issued-date: issued-date,
        expiry-date: expiry-date,
        certificate-hash: certificate-hash,
        status: STATUS-ACTIVE,
        scope: scope
      }
    )
    
    ;; Update program status to active if it was pending
    (if (is-eq (get status program-data) STATUS-PENDING)
      (map-set programs
        { program-id: program-id }
        (merge program-data { status: STATUS-ACTIVE, updated-at: u1 })
      )
      true
    )
    
    (print {
      event: "accreditation-added",
      program-id: program-id,
      accreditor: accreditor,
      type: accreditation-type
    })
    
    (ok true)
  )
)

;; Update program scope
(define-public (update-program-scope
  (program-id uint)
  (target-population (string-ascii 200))
  (service-types (string-ascii 300))
  (geographical-scope (string-ascii 100))
  (capacity-limits uint)
  (specialized-services (string-ascii 400))
)
  (let
    (
      (program-data (unwrap! (map-get? programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
    )
    ;; Check authorization
    (asserts! (or 
      (is-eq tx-sender (get owner program-data))
      (is-some (map-get? program-admins { program-id: program-id, admin: tx-sender }))
    ) ERR-NOT-AUTHORIZED)
    
    ;; Update scope
    (map-set program-scopes
      { program-id: program-id }
      {
        target-population: target-population,
        service-types: service-types,
        geographical-scope: geographical-scope,
        capacity-limits: capacity-limits,
        specialized-services: specialized-services
      }
    )
    
    ;; Update program timestamp
    (map-set programs
      { program-id: program-id }
      (merge program-data { updated-at: u1 })
    )
    
    (print {
      event: "scope-updated",
      program-id: program-id,
      updated-by: tx-sender
    })
    
    (ok true)
  )
)

;; Update program status
(define-public (update-program-status
  (program-id uint)
  (new-status uint)
)
  (let
    (
      (program-data (unwrap! (map-get? programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
    )
    ;; Only contract owner can change status
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Validate status value
    (asserts! (and (>= new-status u1) (<= new-status u4)) ERR-INVALID-STATUS)
    
    ;; Update status
    (map-set programs
      { program-id: program-id }
      (merge program-data { 
        status: new-status, 
        updated-at: u1
      })
    )
    
    (print {
      event: "status-updated",
      program-id: program-id,
      new-status: new-status
    })
    
    (ok true)
  )
)

;; Add authorized accreditor (contract owner only)
(define-public (add-authorized-accreditor
  (accreditor (string-ascii 100))
  (name (string-ascii 200))
  (authority-level uint)
  (contact-info (string-ascii 200))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set authorized-accreditors
      { accreditor: accreditor }
      {
        name: name,
        authority-level: authority-level,
        contact-info: contact-info,
        active: true
      }
    )
    
    (print {
      event: "accreditor-added",
      accreditor: accreditor,
      name: name
    })
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-program (program-id uint))
  (map-get? programs { program-id: program-id })
)

(define-read-only (get-program-accreditation (program-id uint) (accreditor (string-ascii 100)))
  (map-get? accreditations { program-id: program-id, accreditor: accreditor })
)

(define-read-only (get-program-scope (program-id uint))
  (map-get? program-scopes { program-id: program-id })
)

(define-read-only (is-program-active (program-id uint))
  (match (map-get? programs { program-id: program-id })
    program-data (is-eq (get status program-data) STATUS-ACTIVE)
    false
  )
)

(define-read-only (is-accreditation-valid (program-id uint) (accreditor (string-ascii 100)))
  (match (map-get? accreditations { program-id: program-id, accreditor: accreditor })
    accred-data (and 
      (is-eq (get status accred-data) STATUS-ACTIVE)
      (> (get expiry-date accred-data) u1)
    )
    false
  )
)

(define-read-only (get-current-program-id)
  (var-get program-id-nonce)
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

(define-read-only (is-authorized-accreditor (accreditor (string-ascii 100)))
  (match (map-get? authorized-accreditors { accreditor: accreditor })
    accreditor-data (get active accreditor-data)
    false
  )
)

