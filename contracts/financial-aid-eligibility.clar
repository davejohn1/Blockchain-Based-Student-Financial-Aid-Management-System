;; Financial Aid Eligibility Verification Contract
;; Determines qualification for federal and state financial assistance programs

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-INPUT (err u300))
(define-constant ERR-STUDENT-NOT-FOUND (err u400))
(define-constant ERR-APPLICATION-EXISTS (err u401))
(define-constant ERR-INVALID-STATUS (err u402))
(define-constant ERR-ELIGIBILITY-EXPIRED (err u403))

;; Data Variables
(define-data-var next-application-id uint u1)
(define-data-var federal-aid-budget uint u1000000)
(define-data-var state-aid-budget uint u500000)

;; Data Maps
(define-map student-profiles
  { student: principal }
  {
    full-name: (string-ascii 50),
    ssn-hash: (buff 32), ;; Hashed SSN for privacy
    date-of-birth: uint,
    enrollment-status: (string-ascii 15),
    gpa: uint,
    credit-hours: uint,
    family-income: uint,
    dependency-status: (string-ascii 15),
    citizenship-status: (string-ascii 20),
    verified: bool,
    created-at: uint
  }
)

(define-map aid-applications
  { application-id: uint }
  {
    student: principal,
    aid-type: (string-ascii 20),
    requested-amount: uint,
    approved-amount: uint,
    academic-year: uint,
    status: (string-ascii 15),
    eligibility-score: uint,
    verification-docs: (list 5 (string-ascii 50)),
    submitted-at: uint,
    processed-at: uint
  }
)

(define-map eligibility-criteria
  { aid-type: (string-ascii 20) }
  {
    min-gpa: uint,
    max-family-income: uint,
    min-credit-hours: uint,
    citizenship-required: bool,
    dependency-factor: uint,
    max-award-amount: uint
  }
)

(define-map aid-disbursements
  { student: principal, academic-year: uint }
  {
    federal-aid-received: uint,
    state-aid-received: uint,
    institutional-aid-received: uint,
    total-aid-received: uint,
    remaining-eligibility: uint
  }
)

;; Initialize eligibility criteria
(map-set eligibility-criteria
  { aid-type: "federal-pell" }
  {
    min-gpa: u200, ;; 2.0 GPA
    max-family-income: u60000,
    min-credit-hours: u12,
    citizenship-required: true,
    dependency-factor: u150, ;; 1.5x multiplier for dependents
    max-award-amount: u7000
  }
)

(map-set eligibility-criteria
  { aid-type: "state-grant" }
  {
    min-gpa: u250, ;; 2.5 GPA
    max-family-income: u80000,
    min-credit-hours: u15,
    citizenship-required: true,
    dependency-factor: u125,
    max-award-amount: u5000
  }
)

(map-set eligibility-criteria
  { aid-type: "need-based" }
  {
    min-gpa: u200,
    max-family-income: u50000,
    min-credit-hours: u9,
    citizenship-required: false,
    dependency-factor: u175,
    max-award-amount: u8000
  }
)

;; Public Functions

;; Register student profile
(define-public (register-student
  (full-name (string-ascii 50))
  (ssn-hash (buff 32))
  (date-of-birth uint)
  (enrollment-status (string-ascii 15))
  (gpa uint)
  (credit-hours uint)
  (family-income uint)
  (dependency-status (string-ascii 15))
  (citizenship-status (string-ascii 20))
)
  (begin
    ;; Validate inputs
    (asserts! (> (len full-name) u0) ERR-INVALID-INPUT)
    (asserts! (> gpa u0) ERR-INVALID-INPUT)
    (asserts! (<= gpa u400) ERR-INVALID-INPUT) ;; Max 4.0 GPA
    (asserts! (> credit-hours u0) ERR-INVALID-INPUT)
    (asserts! (<= credit-hours u30) ERR-INVALID-INPUT)

    ;; Create student profile
    (map-set student-profiles
      { student: tx-sender }
      {
        full-name: full-name,
        ssn-hash: ssn-hash,
        date-of-birth: date-of-birth,
        enrollment-status: enrollment-status,
        gpa: gpa,
        credit-hours: credit-hours,
        family-income: family-income,
        dependency-status: dependency-status,
        citizenship-status: citizenship-status,
        verified: false,
        created-at: block-height
      }
    )

    (ok true)
  )
)

;; Verify student profile (admin only)
(define-public (verify-student (student principal))
  (let (
    (profile (unwrap! (map-get? student-profiles { student: student }) ERR-STUDENT-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set student-profiles
      { student: student }
      (merge profile { verified: true })
    )

    (ok true)
  )
)

;; Apply for financial aid
(define-public (apply-for-aid
  (aid-type (string-ascii 20))
  (requested-amount uint)
  (academic-year uint)
  (verification-docs (list 5 (string-ascii 50)))
)
  (let (
    (application-id (var-get next-application-id))
    (profile (unwrap! (map-get? student-profiles { student: tx-sender }) ERR-STUDENT-NOT-FOUND))
    (criteria (unwrap! (map-get? eligibility-criteria { aid-type: aid-type }) ERR-INVALID-INPUT))
    (eligibility-score (calculate-eligibility-score profile criteria))
  )
    ;; Validate student is verified
    (asserts! (get verified profile) ERR-NOT-AUTHORIZED)

    ;; Validate inputs
    (asserts! (> requested-amount u0) ERR-INVALID-INPUT)
    (asserts! (<= requested-amount (get max-award-amount criteria)) ERR-INVALID-INPUT)
    (asserts! (>= academic-year u2024) ERR-INVALID-INPUT)

    ;; Create application
    (map-set aid-applications
      { application-id: application-id }
      {
        student: tx-sender,
        aid-type: aid-type,
        requested-amount: requested-amount,
        approved-amount: u0,
        academic-year: academic-year,
        status: "submitted",
        eligibility-score: eligibility-score,
        verification-docs: verification-docs,
        submitted-at: block-height,
        processed-at: u0
      }
    )

    ;; Increment application ID
    (var-set next-application-id (+ application-id u1))

    (ok application-id)
  )
)

;; Process aid application (admin only)
(define-public (process-application (application-id uint))
  (let (
    (application (unwrap! (map-get? aid-applications { application-id: application-id }) ERR-STUDENT-NOT-FOUND))
    (profile (unwrap! (map-get? student-profiles { student: (get student application) }) ERR-STUDENT-NOT-FOUND))
    (criteria (unwrap! (map-get? eligibility-criteria { aid-type: (get aid-type application) }) ERR-INVALID-INPUT))
    (is-eligible (check-eligibility-requirements profile criteria))
    (approved-amount (if is-eligible (get requested-amount application) u0))
    (new-status (if is-eligible "approved" "denied"))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status application) "submitted") ERR-INVALID-STATUS)

    ;; Update application
    (map-set aid-applications
      { application-id: application-id }
      (merge application {
        approved-amount: approved-amount,
        status: new-status,
        processed-at: block-height
      })
    )

    ;; If approved, update disbursement record
    (if is-eligible
      (update-disbursement-record (get student application) (get academic-year application) (get aid-type application) approved-amount)
      true
    )

    (ok { approved: is-eligible, amount: approved-amount })
  )
)

;; Update student information
(define-public (update-student-info
  (gpa uint)
  (credit-hours uint)
  (family-income uint)
  (enrollment-status (string-ascii 15))
)
  (let (
    (profile (unwrap! (map-get? student-profiles { student: tx-sender }) ERR-STUDENT-NOT-FOUND))
  )
    ;; Validate inputs
    (asserts! (> gpa u0) ERR-INVALID-INPUT)
    (asserts! (<= gpa u400) ERR-INVALID-INPUT)
    (asserts! (> credit-hours u0) ERR-INVALID-INPUT)
    (asserts! (<= credit-hours u30) ERR-INVALID-INPUT)

    (map-set student-profiles
      { student: tx-sender }
      (merge profile {
        gpa: gpa,
        credit-hours: credit-hours,
        family-income: family-income,
        enrollment-status: enrollment-status,
        verified: false ;; Requires re-verification after updates
      })
    )

    (ok true)
  )
)

;; Helper Functions

;; Calculate eligibility score
(define-private (calculate-eligibility-score (profile (tuple (full-name (string-ascii 50)) (ssn-hash (buff 32)) (date-of-birth uint) (enrollment-status (string-ascii 15)) (gpa uint) (credit-hours uint) (family-income uint) (dependency-status (string-ascii 15)) (citizenship-status (string-ascii 20)) (verified bool) (created-at uint))) (criteria (tuple (min-gpa uint) (max-family-income uint) (min-credit-hours uint) (citizenship-required bool) (dependency-factor uint) (max-award-amount uint))))
  (let (
    (gpa-score (if (>= (get gpa profile) (get min-gpa criteria)) u25 u0))
    (income-score (if (<= (get family-income profile) (get max-family-income criteria)) u25 u0))
    (credit-score (if (>= (get credit-hours profile) (get min-credit-hours criteria)) u25 u0))
    (citizenship-score (if (or (not (get citizenship-required criteria)) (is-eq (get citizenship-status profile) "citizen")) u25 u0))
  )
    (+ gpa-score income-score credit-score citizenship-score)
  )
)

;; Check if student meets eligibility requirements
(define-private (check-eligibility-requirements (profile (tuple (full-name (string-ascii 50)) (ssn-hash (buff 32)) (date-of-birth uint) (enrollment-status (string-ascii 15)) (gpa uint) (credit-hours uint) (family-income uint) (dependency-status (string-ascii 15)) (citizenship-status (string-ascii 20)) (verified bool) (created-at uint))) (criteria (tuple (min-gpa uint) (max-family-income uint) (min-credit-hours uint) (citizenship-required bool) (dependency-factor uint) (max-award-amount uint))))
  (and
    (>= (get gpa profile) (get min-gpa criteria))
    (<= (get family-income profile) (get max-family-income criteria))
    (>= (get credit-hours profile) (get min-credit-hours criteria))
    (or (not (get citizenship-required criteria)) (is-eq (get citizenship-status profile) "citizen"))
    (is-eq (get enrollment-status profile) "full-time")
  )
)

;; Update disbursement record
(define-private (update-disbursement-record (student principal) (academic-year uint) (aid-type (string-ascii 20)) (amount uint))
  (let (
    (current-record (default-to
      { federal-aid-received: u0, state-aid-received: u0, institutional-aid-received: u0, total-aid-received: u0, remaining-eligibility: u20000 }
      (map-get? aid-disbursements { student: student, academic-year: academic-year })
    ))
    (updated-record (if (is-eq aid-type "federal-pell")
      (merge current-record {
        federal-aid-received: (+ (get federal-aid-received current-record) amount),
        total-aid-received: (+ (get total-aid-received current-record) amount)
      })
      (if (is-eq aid-type "state-grant")
        (merge current-record {
          state-aid-received: (+ (get state-aid-received current-record) amount),
          total-aid-received: (+ (get total-aid-received current-record) amount)
        })
        (merge current-record {
          institutional-aid-received: (+ (get institutional-aid-received current-record) amount),
          total-aid-received: (+ (get total-aid-received current-record) amount)
        })
      )
    ))
  )
    (map-set aid-disbursements
      { student: student, academic-year: academic-year }
      (merge updated-record {
        remaining-eligibility: (if (> (get remaining-eligibility updated-record) amount)
          (- (get remaining-eligibility updated-record) amount)
          u0
        )
      })
    )
  )
)

;; Read-only Functions

;; Get student profile
(define-read-only (get-student-profile (student principal))
  (map-get? student-profiles { student: student })
)

;; Get aid application
(define-read-only (get-application (application-id uint))
  (map-get? aid-applications { application-id: application-id })
)

;; Get eligibility criteria
(define-read-only (get-eligibility-criteria (aid-type (string-ascii 20)))
  (map-get? eligibility-criteria { aid-type: aid-type })
)

;; Get disbursement record
(define-read-only (get-disbursement-record (student principal) (academic-year uint))
  (map-get? aid-disbursements { student: student, academic-year: academic-year })
)

;; Check eligibility for aid type
(define-read-only (check-aid-eligibility (student principal) (aid-type (string-ascii 20)))
  (let (
    (profile (unwrap! (map-get? student-profiles { student: student }) (err u404)))
    (criteria (unwrap! (map-get? eligibility-criteria { aid-type: aid-type }) (err u404)))
  )
    (ok {
      eligible: (check-eligibility-requirements profile criteria),
      score: (calculate-eligibility-score profile criteria)
    })
  )
)

;; Get application statistics
(define-read-only (get-application-stats)
  {
    total-applications: (var-get next-application-id),
    federal-budget: (var-get federal-aid-budget),
    state-budget: (var-get state-aid-budget)
  }
)
