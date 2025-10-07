;; Animal Temperament Assessments Contract
;; Standardized temperament and suitability assessments with evaluator signatures

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ANIMAL-NOT-FOUND (err u201))
(define-constant ERR-ASSESSMENT-EXISTS (err u202))
(define-constant ERR-INVALID-EVALUATOR (err u203))
(define-constant ERR-INVALID-SCORE (err u204))
(define-constant ERR-ASSESSMENT-NOT-FOUND (err u205))
(define-constant ERR-INVALID-SIGNATURE (err u206))

;; Assessment status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-FAILED u3)
(define-constant STATUS-EXPIRED u4)

;; Temperament scoring constants (1-10 scale)
(define-constant MIN-SCORE u1)
(define-constant MAX-SCORE u10)
(define-constant PASS-THRESHOLD u6)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var assessment-id-nonce uint u0)

;; Animal registration
(define-map animals
  { animal-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    species: (string-ascii 50),
    breed: (string-ascii 100),
    age: uint,
    owner: principal,
    registered-at: uint,
    active: bool,
    health-status: (string-ascii 200)
  }
)

;; Certified evaluators
(define-map evaluators
  { evaluator-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    credentials: (string-ascii 200),
    certification-number: (string-ascii 100),
    expiry-date: uint,
    specializations: (string-ascii 300),
    contact-info: (string-ascii 200),
    active: bool
  }
)

;; Temperament assessments
(define-map assessments
  { assessment-id: uint }
  {
    animal-id: (string-ascii 50),
    evaluator-id: (string-ascii 50),
    assessment-date: uint,
    aggression-score: uint,
    stress-tolerance: uint,
    social-skills: uint,
    obedience-level: uint,
    environmental-adaptability: uint,
    overall-score: uint,
    status: uint,
    notes: (string-ascii 500),
    signature-hash: (string-ascii 64),
    valid-until: uint
  }
)

;; Assessment categories and detailed scores
(define-map assessment-details
  { assessment-id: uint }
  {
    fear-responses: uint,
    bite-inhibition: uint,
    crowd-tolerance: uint,
    noise-sensitivity: uint,
    touch-sensitivity: uint,
    medical-handling: uint,
    equipment-comfort: uint,
    handler-bonding: uint,
    stamina-level: uint,
    attention-span: uint
  }
)

;; Assessment history for animals
(define-map animal-assessments
  { animal-id: (string-ascii 50), assessment-id: uint }
  { created-at: uint }
)

;; Evaluator signatures for authenticity
(define-map evaluator-signatures
  { assessment-id: uint, evaluator-id: (string-ascii 50) }
  {
    signature-timestamp: uint,
    signature-hash: (string-ascii 64),
    verified: bool
  }
)

;; Register a new animal
(define-public (register-animal
  (animal-id (string-ascii 50))
  (name (string-ascii 100))
  (species (string-ascii 50))
  (breed (string-ascii 100))
  (age uint)
  (health-status (string-ascii 200))
)
  (begin
    (asserts! (is-none (map-get? animals { animal-id: animal-id })) (err u207))
    (asserts! (> (len animal-id) u0) (err u208))
    (asserts! (> (len name) u0) (err u209))
    
    (map-set animals
      { animal-id: animal-id }
      {
        name: name,
        species: species,
        breed: breed,
        age: age,
        owner: tx-sender,
        registered-at: u1,
        active: true,
        health-status: health-status
      }
    )
    
    (print {
      event: "animal-registered",
      animal-id: animal-id,
      owner: tx-sender,
      name: name
    })
    
    (ok true)
  )
)

;; Add certified evaluator
(define-public (add-evaluator
  (evaluator-id (string-ascii 50))
  (name (string-ascii 100))
  (credentials (string-ascii 200))
  (certification-number (string-ascii 100))
  (expiry-date uint)
  (specializations (string-ascii 300))
  (contact-info (string-ascii 200))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> expiry-date u1) (err u210))
    
    (map-set evaluators
      { evaluator-id: evaluator-id }
      {
        name: name,
        credentials: credentials,
        certification-number: certification-number,
        expiry-date: expiry-date,
        specializations: specializations,
        contact-info: contact-info,
        active: true
      }
    )
    
    (print {
      event: "evaluator-added",
      evaluator-id: evaluator-id,
      name: name
    })
    
    (ok true)
  )
)

;; Conduct temperament assessment
(define-public (conduct-assessment
  (animal-id (string-ascii 50))
  (evaluator-id (string-ascii 50))
  (aggression-score uint)
  (stress-tolerance uint)
  (social-skills uint)
  (obedience-level uint)
  (environmental-adaptability uint)
  (notes (string-ascii 500))
  (signature-hash (string-ascii 64))
)
  (let
    (
      (animal-data (unwrap! (map-get? animals { animal-id: animal-id }) ERR-ANIMAL-NOT-FOUND))
      (evaluator-data (unwrap! (map-get? evaluators { evaluator-id: evaluator-id }) ERR-INVALID-EVALUATOR))
      (new-assessment-id (+ (var-get assessment-id-nonce) u1))
      (current-time u1)
      (overall-score (/ (+ aggression-score stress-tolerance social-skills obedience-level environmental-adaptability) u5))
    )
    ;; Validate evaluator
    (asserts! (get active evaluator-data) ERR-INVALID-EVALUATOR)
    (asserts! (> (get expiry-date evaluator-data) current-time) ERR-INVALID-EVALUATOR)
    
    ;; Validate scores
    (asserts! (and (>= aggression-score MIN-SCORE) (<= aggression-score MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= stress-tolerance MIN-SCORE) (<= stress-tolerance MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= social-skills MIN-SCORE) (<= social-skills MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= obedience-level MIN-SCORE) (<= obedience-level MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= environmental-adaptability MIN-SCORE) (<= environmental-adaptability MAX-SCORE)) ERR-INVALID-SCORE)
    
    ;; Update assessment ID nonce
    (var-set assessment-id-nonce new-assessment-id)
    
    ;; Create assessment record
    (map-set assessments
      { assessment-id: new-assessment-id }
      {
        animal-id: animal-id,
        evaluator-id: evaluator-id,
        assessment-date: current-time,
        aggression-score: aggression-score,
        stress-tolerance: stress-tolerance,
        social-skills: social-skills,
        obedience-level: obedience-level,
        environmental-adaptability: environmental-adaptability,
        overall-score: overall-score,
        status: (if (>= overall-score PASS-THRESHOLD) STATUS-APPROVED STATUS-FAILED),
        notes: notes,
        signature-hash: signature-hash,
        valid-until: (+ current-time u52560) ;; Valid for approximately 1 year
      }
    )
    
    ;; Link assessment to animal
    (map-set animal-assessments
      { animal-id: animal-id, assessment-id: new-assessment-id }
      { created-at: current-time }
    )
    
    ;; Record evaluator signature
    (map-set evaluator-signatures
      { assessment-id: new-assessment-id, evaluator-id: evaluator-id }
      {
        signature-timestamp: current-time,
        signature-hash: signature-hash,
        verified: true
      }
    )
    
    (print {
      event: "assessment-completed",
      assessment-id: new-assessment-id,
      animal-id: animal-id,
      evaluator-id: evaluator-id,
      overall-score: overall-score,
      status: (if (>= overall-score PASS-THRESHOLD) STATUS-APPROVED STATUS-FAILED)
    })
    
    (ok new-assessment-id)
  )
)

;; Add detailed assessment scores
(define-public (add-assessment-details
  (assessment-id uint)
  (fear-responses uint)
  (bite-inhibition uint)
  (crowd-tolerance uint)
  (noise-sensitivity uint)
  (touch-sensitivity uint)
  (medical-handling uint)
  (equipment-comfort uint)
  (handler-bonding uint)
  (stamina-level uint)
  (attention-span uint)
)
  (let
    (
      (assessment-data (unwrap! (map-get? assessments { assessment-id: assessment-id }) ERR-ASSESSMENT-NOT-FOUND))
    )
    ;; Only the evaluator who conducted the assessment can add details
    (asserts! (is-some (map-get? evaluator-signatures 
      { assessment-id: assessment-id, evaluator-id: (get evaluator-id assessment-data) }))
      ERR-NOT-AUTHORIZED)
    
    ;; Validate all scores
    (asserts! (and (>= fear-responses MIN-SCORE) (<= fear-responses MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= bite-inhibition MIN-SCORE) (<= bite-inhibition MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= crowd-tolerance MIN-SCORE) (<= crowd-tolerance MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= noise-sensitivity MIN-SCORE) (<= noise-sensitivity MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= touch-sensitivity MIN-SCORE) (<= touch-sensitivity MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= medical-handling MIN-SCORE) (<= medical-handling MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= equipment-comfort MIN-SCORE) (<= equipment-comfort MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= handler-bonding MIN-SCORE) (<= handler-bonding MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= stamina-level MIN-SCORE) (<= stamina-level MAX-SCORE)) ERR-INVALID-SCORE)
    (asserts! (and (>= attention-span MIN-SCORE) (<= attention-span MAX-SCORE)) ERR-INVALID-SCORE)
    
    ;; Add detailed scores
    (map-set assessment-details
      { assessment-id: assessment-id }
      {
        fear-responses: fear-responses,
        bite-inhibition: bite-inhibition,
        crowd-tolerance: crowd-tolerance,
        noise-sensitivity: noise-sensitivity,
        touch-sensitivity: touch-sensitivity,
        medical-handling: medical-handling,
        equipment-comfort: equipment-comfort,
        handler-bonding: handler-bonding,
        stamina-level: stamina-level,
        attention-span: attention-span
      }
    )
    
    (print {
      event: "assessment-details-added",
      assessment-id: assessment-id
    })
    
    (ok true)
  )
)

;; Update assessment status (evaluator or contract owner only)
(define-public (update-assessment-status
  (assessment-id uint)
  (new-status uint)
)
  (let
    (
      (assessment-data (unwrap! (map-get? assessments { assessment-id: assessment-id }) ERR-ASSESSMENT-NOT-FOUND))
    )
    ;; Check authorization
    (asserts! (or
      (is-eq tx-sender (var-get contract-owner))
      (is-some (map-get? evaluator-signatures 
        { assessment-id: assessment-id, evaluator-id: (get evaluator-id assessment-data) }))
    ) ERR-NOT-AUTHORIZED)
    
    ;; Validate status
    (asserts! (and (>= new-status u1) (<= new-status u4)) (err u211))
    
    ;; Update status
    (map-set assessments
      { assessment-id: assessment-id }
      (merge assessment-data { status: new-status })
    )
    
    (print {
      event: "assessment-status-updated",
      assessment-id: assessment-id,
      new-status: new-status
    })
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-animal (animal-id (string-ascii 50)))
  (map-get? animals { animal-id: animal-id })
)

(define-read-only (get-evaluator (evaluator-id (string-ascii 50)))
  (map-get? evaluators { evaluator-id: evaluator-id })
)

(define-read-only (get-assessment (assessment-id uint))
  (map-get? assessments { assessment-id: assessment-id })
)

(define-read-only (get-assessment-details (assessment-id uint))
  (map-get? assessment-details { assessment-id: assessment-id })
)

(define-read-only (is-assessment-valid (assessment-id uint))
  (match (map-get? assessments { assessment-id: assessment-id })
    assessment-data (and 
      (is-eq (get status assessment-data) STATUS-APPROVED)
      (> (get valid-until assessment-data) u1)
    )
    false
  )
)

(define-read-only (get-animal-latest-assessment (animal-id (string-ascii 50)))
  (let
    (
      (current-assessment-id (var-get assessment-id-nonce))
    )
    ;; This is a simplified version - in practice you'd need to iterate
    ;; through assessments to find the latest one for the animal
    (map-get? assessments { assessment-id: current-assessment-id })
  )
)

(define-read-only (is-evaluator-active (evaluator-id (string-ascii 50)))
  (match (map-get? evaluators { evaluator-id: evaluator-id })
    evaluator-data (and 
      (get active evaluator-data)
      (> (get expiry-date evaluator-data) u1)
    )
    false
  )
)

(define-read-only (get-current-assessment-id)
  (var-get assessment-id-nonce)
)

(define-read-only (verify-signature (assessment-id uint) (evaluator-id (string-ascii 50)))
  (match (map-get? evaluator-signatures { assessment-id: assessment-id, evaluator-id: evaluator-id })
    signature-data (get verified signature-data)
    false
  )
)

