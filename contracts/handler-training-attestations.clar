;; Handler Training Attestations Contract
;; Attestations for handler coursework, background checks, and renewals

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-HANDLER-NOT-FOUND (err u301))
(define-constant ERR-TRAINING-EXISTS (err u302))
(define-constant ERR-INVALID-TRAINER (err u303))
(define-constant ERR-INVALID-DATE (err u304))
(define-constant ERR-ATTESTATION-NOT-FOUND (err u305))
(define-constant ERR-BACKGROUND-CHECK-FAILED (err u306))

;; Training status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-EXPIRED u3)
(define-constant STATUS-REVOKED u4)

;; Background check status constants
(define-constant BG-PENDING u1)
(define-constant BG-APPROVED u2)
(define-constant BG-DENIED u3)
(define-constant BG-EXPIRED u4)

;; Training level constants
(define-constant BASIC-LEVEL u1)
(define-constant INTERMEDIATE-LEVEL u2)
(define-constant ADVANCED-LEVEL u3)
(define-constant SPECIALIZED-LEVEL u4)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var attestation-id-nonce uint u0)
(define-data-var handler-id-nonce uint u0)

;; Handler registration
(define-map handlers
  { handler-id: uint }
  {
    wallet-address: principal,
    first-name: (string-ascii 50),
    last-name: (string-ascii 50),
    email: (string-ascii 100),
    phone: (string-ascii 20),
    registration-date: uint,
    active: bool,
    emergency-contact: (string-ascii 200)
  }
)

;; Training programs and courses
(define-map training-programs
  { program-id: (string-ascii 50) }
  {
    name: (string-ascii 150),
    description: (string-ascii 500),
    duration-hours: uint,
    level: uint,
    prerequisites: (string-ascii 300),
    trainer-id: (string-ascii 50),
    active: bool,
    certification-valid-months: uint
  }
)

;; Certified trainers
(define-map trainers
  { trainer-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    credentials: (string-ascii 300),
    specializations: (string-ascii 400),
    contact-info: (string-ascii 200),
    certification-authority: (string-ascii 150),
    active: bool,
    approved-date: uint
  }
)

;; Training attestations
(define-map training-attestations
  { attestation-id: uint }
  {
    handler-id: uint,
    program-id: (string-ascii 50),
    trainer-id: (string-ascii 50),
    start-date: uint,
    completion-date: uint,
    status: uint,
    grade: uint,
    hours-completed: uint,
    certificate-hash: (string-ascii 64),
    expiry-date: uint,
    notes: (string-ascii 400)
  }
)

;; Background check records
(define-map background-checks
  { handler-id: uint, check-id: uint }
  {
    check-type: (string-ascii 100),
    conducted-by: (string-ascii 150),
    check-date: uint,
    status: uint,
    expiry-date: uint,
    reference-number: (string-ascii 100),
    notes: (string-ascii 300)
  }
)

;; Handler competency tracking
(define-map handler-competencies
  { handler-id: uint }
  {
    basic-handling: bool,
    crisis-management: bool,
    medical-awareness: bool,
    behavior-reading: bool,
    facility-protocols: bool,
    documentation-skills: bool,
    communication-skills: bool,
    last-updated: uint
  }
)

;; Renewal tracking
(define-map renewal-requirements
  { handler-id: uint, requirement-type: (string-ascii 50) }
  {
    last-completed: uint,
    next-due: uint,
    status: uint,
    reminder-sent: bool
  }
)

;; Register a new handler
(define-public (register-handler
  (first-name (string-ascii 50))
  (last-name (string-ascii 50))
  (email (string-ascii 100))
  (phone (string-ascii 20))
  (emergency-contact (string-ascii 200))
)
  (let
    (
      (new-handler-id (+ (var-get handler-id-nonce) u1))
      (current-time u1)
    )
    (asserts! (> (len first-name) u0) (err u307))
    (asserts! (> (len last-name) u0) (err u308))
    (asserts! (> (len email) u0) (err u309))
    
    ;; Update handler ID nonce
    (var-set handler-id-nonce new-handler-id)
    
    ;; Create handler record
    (map-set handlers
      { handler-id: new-handler-id }
      {
        wallet-address: tx-sender,
        first-name: first-name,
        last-name: last-name,
        email: email,
        phone: phone,
        registration-date: current-time,
        active: true,
        emergency-contact: emergency-contact
      }
    )
    
    ;; Initialize competencies
    (map-set handler-competencies
      { handler-id: new-handler-id }
      {
        basic-handling: false,
        crisis-management: false,
        medical-awareness: false,
        behavior-reading: false,
        facility-protocols: false,
        documentation-skills: false,
        communication-skills: false,
        last-updated: current-time
      }
    )
    
    (print {
      event: "handler-registered",
      handler-id: new-handler-id,
      wallet: tx-sender,
      name: (concat first-name (concat " " last-name))
    })
    
    (ok new-handler-id)
  )
)

;; Add training program
(define-public (add-training-program
  (program-id (string-ascii 50))
  (name (string-ascii 150))
  (description (string-ascii 500))
  (duration-hours uint)
  (level uint)
  (prerequisites (string-ascii 300))
  (trainer-id (string-ascii 50))
  (certification-valid-months uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? training-programs { program-id: program-id })) ERR-TRAINING-EXISTS)
    (asserts! (and (>= level u1) (<= level u4)) (err u310))
    
    ;; Verify trainer exists and is active
    (asserts! (is-some (map-get? trainers { trainer-id: trainer-id })) ERR-INVALID-TRAINER)
    
    (map-set training-programs
      { program-id: program-id }
      {
        name: name,
        description: description,
        duration-hours: duration-hours,
        level: level,
        prerequisites: prerequisites,
        trainer-id: trainer-id,
        active: true,
        certification-valid-months: certification-valid-months
      }
    )
    
    (print {
      event: "training-program-added",
      program-id: program-id,
      name: name,
      trainer: trainer-id
    })
    
    (ok true)
  )
)

;; Add certified trainer
(define-public (add-trainer
  (trainer-id (string-ascii 50))
  (name (string-ascii 100))
  (credentials (string-ascii 300))
  (specializations (string-ascii 400))
  (contact-info (string-ascii 200))
  (certification-authority (string-ascii 150))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set trainers
      { trainer-id: trainer-id }
      {
        name: name,
        credentials: credentials,
        specializations: specializations,
        contact-info: contact-info,
        certification-authority: certification-authority,
        active: true,
        approved-date: u1
      }
    )
    
    (print {
      event: "trainer-added",
      trainer-id: trainer-id,
      name: name
    })
    
    (ok true)
  )
)

;; Attest training completion
(define-public (attest-training
  (handler-id uint)
  (program-id (string-ascii 50))
  (trainer-id (string-ascii 50))
  (completion-date uint)
  (grade uint)
  (hours-completed uint)
  (certificate-hash (string-ascii 64))
  (notes (string-ascii 400))
)
  (let
    (
      (handler-data (unwrap! (map-get? handlers { handler-id: handler-id }) ERR-HANDLER-NOT-FOUND))
      (program-data (unwrap! (map-get? training-programs { program-id: program-id }) ERR-TRAINING-EXISTS))
      (trainer-data (unwrap! (map-get? trainers { trainer-id: trainer-id }) ERR-INVALID-TRAINER))
      (new-attestation-id (+ (var-get attestation-id-nonce) u1))
      (current-time u1)
      (expiry-date (+ completion-date (* (get certification-valid-months program-data) u4380)))
    )
    ;; Validate trainer is active and matches program
    (asserts! (get active trainer-data) ERR-INVALID-TRAINER)
    (asserts! (is-eq (get trainer-id program-data) trainer-id) ERR-INVALID-TRAINER)
    
    ;; Validate dates and grade
    (asserts! (<= completion-date current-time) ERR-INVALID-DATE)
    (asserts! (and (>= grade u0) (<= grade u100)) (err u311))
    (asserts! (<= hours-completed (get duration-hours program-data)) (err u312))
    
    ;; Update attestation ID nonce
    (var-set attestation-id-nonce new-attestation-id)
    
    ;; Create training attestation
    (map-set training-attestations
      { attestation-id: new-attestation-id }
      {
        handler-id: handler-id,
        program-id: program-id,
        trainer-id: trainer-id,
        start-date: (- completion-date u1000), ;; Approximate start date
        completion-date: completion-date,
        status: STATUS-COMPLETED,
        grade: grade,
        hours-completed: hours-completed,
        certificate-hash: certificate-hash,
        expiry-date: expiry-date,
        notes: notes
      }
    )
    
    ;; Update handler competencies based on program level
    (if (>= (get level program-data) BASIC-LEVEL)
      (map-set handler-competencies
        { handler-id: handler-id }
        (merge 
          (default-to 
            {
              basic-handling: false,
              crisis-management: false,
              medical-awareness: false,
              behavior-reading: false,
              facility-protocols: false,
              documentation-skills: false,
              communication-skills: false,
              last-updated: current-time
            }
            (map-get? handler-competencies { handler-id: handler-id })
          )
          { 
            basic-handling: true, 
            last-updated: current-time 
          }
        )
      )
      true
    )
    
    (print {
      event: "training-attested",
      attestation-id: new-attestation-id,
      handler-id: handler-id,
      program-id: program-id,
      grade: grade
    })
    
    (ok new-attestation-id)
  )
)

;; Record background check
(define-public (record-background-check
  (handler-id uint)
  (check-id uint)
  (check-type (string-ascii 100))
  (conducted-by (string-ascii 150))
  (status uint)
  (expiry-date uint)
  (reference-number (string-ascii 100))
  (notes (string-ascii 300))
)
  (let
    (
      (handler-data (unwrap! (map-get? handlers { handler-id: handler-id }) ERR-HANDLER-NOT-FOUND))
      (current-time u1)
    )
    ;; Only contract owner or handler can record background check
    (asserts! (or 
      (is-eq tx-sender (var-get contract-owner))
      (is-eq tx-sender (get wallet-address handler-data))
    ) ERR-NOT-AUTHORIZED)
    
    ;; Validate status and expiry
    (asserts! (and (>= status u1) (<= status u4)) (err u313))
    (asserts! (> expiry-date current-time) ERR-INVALID-DATE)
    
    (map-set background-checks
      { handler-id: handler-id, check-id: check-id }
      {
        check-type: check-type,
        conducted-by: conducted-by,
        check-date: current-time,
        status: status,
        expiry-date: expiry-date,
        reference-number: reference-number,
        notes: notes
      }
    )
    
    (print {
      event: "background-check-recorded",
      handler-id: handler-id,
      check-type: check-type,
      status: status
    })
    
    (ok true)
  )
)

;; Update renewal requirement
(define-public (update-renewal-requirement
  (handler-id uint)
  (requirement-type (string-ascii 50))
  (completion-date uint)
  (next-due-date uint)
)
  (let
    (
      (handler-data (unwrap! (map-get? handlers { handler-id: handler-id }) ERR-HANDLER-NOT-FOUND))
    )
    ;; Only contract owner can update renewals
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (< completion-date next-due-date) ERR-INVALID-DATE)
    
    (map-set renewal-requirements
      { handler-id: handler-id, requirement-type: requirement-type }
      {
        last-completed: completion-date,
        next-due: next-due-date,
        status: STATUS-COMPLETED,
        reminder-sent: false
      }
    )
    
    (print {
      event: "renewal-updated",
      handler-id: handler-id,
      requirement-type: requirement-type,
      next-due: next-due-date
    })
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-handler (handler-id uint))
  (map-get? handlers { handler-id: handler-id })
)

(define-read-only (get-training-program (program-id (string-ascii 50)))
  (map-get? training-programs { program-id: program-id })
)

(define-read-only (get-trainer (trainer-id (string-ascii 50)))
  (map-get? trainers { trainer-id: trainer-id })
)

(define-read-only (get-training-attestation (attestation-id uint))
  (map-get? training-attestations { attestation-id: attestation-id })
)

(define-read-only (get-background-check (handler-id uint) (check-id uint))
  (map-get? background-checks { handler-id: handler-id, check-id: check-id })
)

(define-read-only (get-handler-competencies (handler-id uint))
  (map-get? handler-competencies { handler-id: handler-id })
)

(define-read-only (is-handler-certified (handler-id uint) (program-id (string-ascii 50)))
  (let
    (
      (current-time u1)
      (current-attestation-id (var-get attestation-id-nonce))
    )
    ;; This is simplified - in practice you'd need to search through attestations
    (match (map-get? training-attestations { attestation-id: current-attestation-id })
      attestation-data (and
        (is-eq (get handler-id attestation-data) handler-id)
        (is-eq (get program-id attestation-data) program-id)
        (is-eq (get status attestation-data) STATUS-COMPLETED)
        (> (get expiry-date attestation-data) current-time)
      )
      false
    )
  )
)

(define-read-only (is-background-check-valid (handler-id uint) (check-type (string-ascii 100)))
  ;; This is simplified - would need to search by type
  (match (map-get? background-checks { handler-id: handler-id, check-id: u1 })
    check-data (and
      (is-eq (get status check-data) BG-APPROVED)
      (> (get expiry-date check-data) u1)
    )
    false
  )
)

(define-read-only (get-current-handler-id)
  (var-get handler-id-nonce)
)

(define-read-only (get-current-attestation-id)
  (var-get attestation-id-nonce)
)

