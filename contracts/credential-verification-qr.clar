;; Credential Verification QR Contract
;; QR verification for facilities to confirm active credentials and insurance

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u501))
(define-constant ERR-INVALID-QR-CODE (err u502))
(define-constant ERR-CREDENTIAL-EXPIRED (err u503))
(define-constant ERR-INVALID-INSURANCE (err u504))
(define-constant ERR-VERIFICATION-FAILED (err u505))
(define-constant ERR-INVALID-FACILITY (err u506))

;; Credential status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-EXPIRED u2)
(define-constant STATUS-REVOKED u3)
(define-constant STATUS-SUSPENDED u4)

;; Insurance status constants
(define-constant INSURANCE-ACTIVE u1)
(define-constant INSURANCE-EXPIRED u2)
(define-constant INSURANCE-CANCELLED u3)
(define-constant INSURANCE-PENDING u4)

;; Verification result constants
(define-constant VERIFICATION-SUCCESS u1)
(define-constant VERIFICATION-FAILED u2)
(define-constant VERIFICATION-EXPIRED u3)
(define-constant VERIFICATION-REVOKED u4)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var qr-id-nonce uint u0)
(define-data-var verification-id-nonce uint u0)

;; QR code credentials
(define-map qr-credentials
  { qr-code-hash: (string-ascii 64) }
  {
    handler-id: uint,
    animal-id: (string-ascii 50),
    program-id: uint,
    issue-date: uint,
    expiry-date: uint,
    status: uint,
    issuer: principal,
    credential-type: (string-ascii 100),
    verification-count: uint,
    last-verified: uint
  }
)

;; Insurance records
(define-map insurance-records
  { handler-id: uint, policy-id: (string-ascii 50) }
  {
    insurance-company: (string-ascii 150),
    policy-number: (string-ascii 100),
    coverage-type: (string-ascii 100),
    coverage-amount: uint,
    effective-date: uint,
    expiry-date: uint,
    status: uint,
    premium-status: (string-ascii 50),
    contact-info: (string-ascii 200)
  }
)

;; Verification logs
(define-map verification-logs
  { verification-id: uint }
  {
    qr-code-hash: (string-ascii 64),
    verifying-facility: uint,
    verifier: principal,
    verification-timestamp: uint,
    verification-result: uint,
    ip-address: (string-ascii 50),
    device-info: (string-ascii 200),
    location: (string-ascii 100)
  }
)

;; Facility verification permissions
(define-map facility-permissions
  { facility-id: uint }
  {
    facility-name: (string-ascii 150),
    authorized-verifiers: (list 10 principal),
    verification-level: uint,
    active: bool,
    registration-date: uint,
    last-activity: uint
  }
)

;; Real-time credential status
(define-map credential-status
  { handler-id: uint, animal-id: (string-ascii 50) }
  {
    current-status: uint,
    last-assessment-date: uint,
    next-renewal-date: uint,
    training-current: bool,
    insurance-current: bool,
    background-check-current: bool,
    overall-score: uint,
    warnings: (list 5 (string-ascii 100))
  }
)

;; QR code generation and usage tracking
(define-map qr-usage-stats
  { qr-code-hash: (string-ascii 64) }
  {
    total-scans: uint,
    successful-verifications: uint,
    failed-attempts: uint,
    unique-facilities: uint,
    last-scan-date: uint,
    suspicious-activity: bool
  }
)

;; Generate QR code credential
(define-public (generate-qr-credential
  (handler-id uint)
  (animal-id (string-ascii 50))
  (program-id uint)
  (expiry-date uint)
  (credential-type (string-ascii 100))
  (qr-code-hash (string-ascii 64))
)
  (let
    (
      (current-time u1)
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> expiry-date current-time) (err u507))
    (asserts! (> (len qr-code-hash) u0) ERR-INVALID-QR-CODE)
    
    ;; Check if QR code already exists
    (asserts! (is-none (map-get? qr-credentials { qr-code-hash: qr-code-hash })) (err u508))
    
    ;; Create QR credential
    (map-set qr-credentials
      { qr-code-hash: qr-code-hash }
      {
        handler-id: handler-id,
        animal-id: animal-id,
        program-id: program-id,
        issue-date: current-time,
        expiry-date: expiry-date,
        status: STATUS-ACTIVE,
        issuer: tx-sender,
        credential-type: credential-type,
        verification-count: u0,
        last-verified: u0
      }
    )
    
    ;; Initialize usage stats
    (map-set qr-usage-stats
      { qr-code-hash: qr-code-hash }
      {
        total-scans: u0,
        successful-verifications: u0,
        failed-attempts: u0,
        unique-facilities: u0,
        last-scan-date: u0,
        suspicious-activity: false
      }
    )
    
    (print {
      event: "qr-credential-generated",
      qr-code-hash: qr-code-hash,
      handler-id: handler-id,
      animal-id: animal-id,
      expiry-date: expiry-date
    })
    
    (ok qr-code-hash)
  )
)

;; Add insurance record
(define-public (add-insurance-record
  (handler-id uint)
  (policy-id (string-ascii 50))
  (insurance-company (string-ascii 150))
  (policy-number (string-ascii 100))
  (coverage-type (string-ascii 100))
  (coverage-amount uint)
  (effective-date uint)
  (expiry-date uint)
  (premium-status (string-ascii 50))
  (contact-info (string-ascii 200))
)
  (let
    (
      (current-time u1)
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (< effective-date expiry-date) (err u509))
    (asserts! (> coverage-amount u0) ERR-INVALID-INSURANCE)
    
    (map-set insurance-records
      { handler-id: handler-id, policy-id: policy-id }
      {
        insurance-company: insurance-company,
        policy-number: policy-number,
        coverage-type: coverage-type,
        coverage-amount: coverage-amount,
        effective-date: effective-date,
        expiry-date: expiry-date,
        status: INSURANCE-ACTIVE,
        premium-status: premium-status,
        contact-info: contact-info
      }
    )
    
    (print {
      event: "insurance-record-added",
      handler-id: handler-id,
      policy-id: policy-id,
      coverage-amount: coverage-amount
    })
    
    (ok true)
  )
)

;; Register facility for verification
(define-public (register-facility-verification
  (facility-id uint)
  (facility-name (string-ascii 150))
  (authorized-verifiers (list 10 principal))
  (verification-level uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= verification-level u1) (<= verification-level u5)) (err u510))
    
    (map-set facility-permissions
      { facility-id: facility-id }
      {
        facility-name: facility-name,
        authorized-verifiers: authorized-verifiers,
        verification-level: verification-level,
        active: true,
        registration-date: u1,
        last-activity: u1
      }
    )
    
    (print {
      event: "facility-registered-for-verification",
      facility-id: facility-id,
      facility-name: facility-name,
      verification-level: verification-level
    })
    
    (ok true)
  )
)

;; Verify QR code credential
(define-public (verify-qr-credential
  (qr-code-hash (string-ascii 64))
  (facility-id uint)
  (verifier-location (string-ascii 100))
  (device-info (string-ascii 200))
)
  (let
    (
      (credential-data (unwrap! (map-get? qr-credentials { qr-code-hash: qr-code-hash }) ERR-CREDENTIAL-NOT-FOUND))
      (facility-data (unwrap! (map-get? facility-permissions { facility-id: facility-id }) ERR-INVALID-FACILITY))
      (current-time u1)
      (new-verification-id (+ (var-get verification-id-nonce) u1))
    )
    ;; Check if facility is authorized
    (asserts! (get active facility-data) ERR-NOT-AUTHORIZED)
    
    ;; Check if verifier is authorized for this facility
    (asserts! (is-some (index-of (get authorized-verifiers facility-data) tx-sender)) ERR-NOT-AUTHORIZED)
    
    ;; Update verification ID nonce
    (var-set verification-id-nonce new-verification-id)
    
    ;; Determine verification result
    (let
      (
        (verification-result 
          (if (> (get expiry-date credential-data) current-time)
            (if (is-eq (get status credential-data) STATUS-ACTIVE)
              VERIFICATION-SUCCESS
              VERIFICATION-REVOKED)
            VERIFICATION-EXPIRED))
      )
      
      ;; Update credential verification count
      (map-set qr-credentials
        { qr-code-hash: qr-code-hash }
        (merge credential-data {
          verification-count: (+ (get verification-count credential-data) u1),
          last-verified: current-time
        })
      )
      
      ;; Update usage statistics
      (map-set qr-usage-stats
        { qr-code-hash: qr-code-hash }
        (merge 
          (default-to {
            total-scans: u0,
            successful-verifications: u0,
            failed-attempts: u0,
            unique-facilities: u0,
            last-scan-date: u0,
            suspicious-activity: false
          } (map-get? qr-usage-stats { qr-code-hash: qr-code-hash }))
          {
            total-scans: (+ (get total-scans 
              (default-to {
                total-scans: u0,
                successful-verifications: u0,
                failed-attempts: u0,
                unique-facilities: u0,
                last-scan-date: u0,
                suspicious-activity: false
              } (map-get? qr-usage-stats { qr-code-hash: qr-code-hash }))) u1),
            successful-verifications: (if (is-eq verification-result VERIFICATION-SUCCESS) 
              (+ (get successful-verifications 
                (default-to {
                  total-scans: u0,
                  successful-verifications: u0,
                  failed-attempts: u0,
                  unique-facilities: u0,
                  last-scan-date: u0,
                  suspicious-activity: false
                } (map-get? qr-usage-stats { qr-code-hash: qr-code-hash }))) u1)
              (get successful-verifications 
                (default-to {
                  total-scans: u0,
                  successful-verifications: u0,
                  failed-attempts: u0,
                  unique-facilities: u0,
                  last-scan-date: u0,
                  suspicious-activity: false
                } (map-get? qr-usage-stats { qr-code-hash: qr-code-hash })))),
            last-scan-date: current-time
          }
        )
      )
      
      ;; Log verification attempt
      (map-set verification-logs
        { verification-id: new-verification-id }
        {
          qr-code-hash: qr-code-hash,
          verifying-facility: facility-id,
          verifier: tx-sender,
          verification-timestamp: current-time,
          verification-result: verification-result,
          ip-address: "0.0.0.0", ;; Placeholder - would be populated by external system
          device-info: device-info,
          location: verifier-location
        }
      )
      
      ;; Update facility last activity
      (map-set facility-permissions
        { facility-id: facility-id }
        (merge facility-data { last-activity: current-time })
      )
      
      (print {
        event: "credential-verified",
        verification-id: new-verification-id,
        qr-code-hash: qr-code-hash,
        facility-id: facility-id,
        result: verification-result,
        handler-id: (get handler-id credential-data),
        animal-id: (get animal-id credential-data)
      })
      
      (ok {
        verification-id: new-verification-id,
        result: verification-result,
        handler-id: (get handler-id credential-data),
        animal-id: (get animal-id credential-data),
        credential-type: (get credential-type credential-data),
        expiry-date: (get expiry-date credential-data),
        status: (get status credential-data)
      })
    )
  )
)

;; Update credential status (comprehensive check)
(define-public (update-credential-status
  (handler-id uint)
  (animal-id (string-ascii 50))
  (training-current bool)
  (insurance-current bool)
  (background-check-current bool)
  (last-assessment-date uint)
  (next-renewal-date uint)
  (warnings (list 5 (string-ascii 100)))
)
  (let
    (
      (current-time u1)
      (overall-score (+ 
        (if training-current u25 u0)
        (if insurance-current u25 u0)
        (if background-check-current u25 u0)
        (if (> next-renewal-date current-time) u25 u0)
      ))
      (current-status (if (is-eq overall-score u100) STATUS-ACTIVE STATUS-SUSPENDED))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set credential-status
      { handler-id: handler-id, animal-id: animal-id }
      {
        current-status: current-status,
        last-assessment-date: last-assessment-date,
        next-renewal-date: next-renewal-date,
        training-current: training-current,
        insurance-current: insurance-current,
        background-check-current: background-check-current,
        overall-score: overall-score,
        warnings: warnings
      }
    )
    
    (print {
      event: "credential-status-updated",
      handler-id: handler-id,
      animal-id: animal-id,
      overall-score: overall-score,
      status: current-status
    })
    
    (ok current-status)
  )
)

;; Revoke QR credential
(define-public (revoke-qr-credential
  (qr-code-hash (string-ascii 64))
  (reason (string-ascii 200))
)
  (let
    (
      (credential-data (unwrap! (map-get? qr-credentials { qr-code-hash: qr-code-hash }) ERR-CREDENTIAL-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Update credential status to revoked
    (map-set qr-credentials
      { qr-code-hash: qr-code-hash }
      (merge credential-data { status: STATUS-REVOKED })
    )
    
    (print {
      event: "credential-revoked",
      qr-code-hash: qr-code-hash,
      reason: reason,
      handler-id: (get handler-id credential-data)
    })
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-qr-credential (qr-code-hash (string-ascii 64)))
  (map-get? qr-credentials { qr-code-hash: qr-code-hash })
)

(define-read-only (get-insurance-record (handler-id uint) (policy-id (string-ascii 50)))
  (map-get? insurance-records { handler-id: handler-id, policy-id: policy-id })
)

(define-read-only (get-verification-log (verification-id uint))
  (map-get? verification-logs { verification-id: verification-id })
)

(define-read-only (get-facility-permissions (facility-id uint))
  (map-get? facility-permissions { facility-id: facility-id })
)

(define-read-only (get-credential-status (handler-id uint) (animal-id (string-ascii 50)))
  (map-get? credential-status { handler-id: handler-id, animal-id: animal-id })
)

(define-read-only (get-qr-usage-stats (qr-code-hash (string-ascii 64)))
  (map-get? qr-usage-stats { qr-code-hash: qr-code-hash })
)

(define-read-only (is-credential-valid (qr-code-hash (string-ascii 64)))
  (match (map-get? qr-credentials { qr-code-hash: qr-code-hash })
    credential-data (and
      (is-eq (get status credential-data) STATUS-ACTIVE)
      (> (get expiry-date credential-data) u1)
    )
    false
  )
)

(define-read-only (is-insurance-active (handler-id uint) (policy-id (string-ascii 50)))
  (match (map-get? insurance-records { handler-id: handler-id, policy-id: policy-id })
    insurance-data (and
      (is-eq (get status insurance-data) INSURANCE-ACTIVE)
      (> (get expiry-date insurance-data) u1)
    )
    false
  )
)

(define-read-only (is-facility-authorized (facility-id uint) (verifier principal))
  (match (map-get? facility-permissions { facility-id: facility-id })
    facility-data (and
      (get active facility-data)
      (is-some (index-of (get authorized-verifiers facility-data) verifier))
    )
    false
  )
)

(define-read-only (get-comprehensive-status (handler-id uint) (animal-id (string-ascii 50)))
  (match (map-get? credential-status { handler-id: handler-id, animal-id: animal-id })
    status-data (ok {
      status: (get current-status status-data),
      score: (get overall-score status-data),
      training: (get training-current status-data),
      insurance: (get insurance-current status-data),
      background: (get background-check-current status-data),
      renewal: (get next-renewal-date status-data),
      warnings: (get warnings status-data)
    })
    (err u511)
  )
)

(define-read-only (get-current-verification-id)
  (var-get verification-id-nonce)
)

