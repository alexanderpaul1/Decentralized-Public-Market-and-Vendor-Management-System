;; Food Safety Compliance Contract
;; Monitors vendor compliance with health department regulations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-VENDOR-NOT-FOUND (err u301))
(define-constant ERR-INSPECTION-NOT-FOUND (err u302))
(define-constant ERR-INVALID-INPUT (err u303))
(define-constant ERR-CERTIFICATION-EXPIRED (err u304))
(define-constant ERR-COMPLIANCE-VIOLATION (err u305))

;; Data Variables
(define-data-var inspection-counter uint u0)
(define-data-var certification-counter uint u0)
(define-data-var min-compliance-score uint u70)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map vendor-compliance
  { vendor: principal }
  {
    current-score: uint,
    last-inspection: uint,
    certification-expiry: uint,
    violation-count: uint,
    status: (string-ascii 20)
  }
)

(define-map inspections
  { inspection-id: uint }
  {
    vendor: principal,
    inspector: principal,
    inspection-date: uint,
    score: uint,
    violations: (string-ascii 500),
    corrective-actions: (string-ascii 500),
    status: (string-ascii 20)
  }
)

(define-map certifications
  { certification-id: uint }
  {
    vendor: principal,
    certification-type: (string-ascii 50),
    issue-date: uint,
    expiry-date: uint,
    issuing-authority: (string-ascii 100),
    status: (string-ascii 20)
  }
)

(define-map vendor-certifications
  { vendor: principal }
  { certification-ids: (list 10 uint) }
)

(define-map compliance-violations
  { vendor: principal, violation-date: uint }
  {
    violation-type: (string-ascii 100),
    severity: (string-ascii 20),
    description: (string-ascii 300),
    resolved: bool
  }
)

;; Read-only functions
(define-read-only (get-vendor-compliance (vendor principal))
  (map-get? vendor-compliance { vendor: vendor })
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (get-certification (certification-id uint))
  (map-get? certifications { certification-id: certification-id })
)

(define-read-only (is-vendor-compliant (vendor principal))
  (match (map-get? vendor-compliance { vendor: vendor })
    compliance-data
    (and
      (>= (get current-score compliance-data) (var-get min-compliance-score))
      (> (get certification-expiry compliance-data) block-height)
      (is-eq (get status compliance-data) "compliant")
    )
    false
  )
)

(define-read-only (get-vendor-certifications (vendor principal))
  (map-get? vendor-certifications { vendor: vendor })
)

(define-read-only (get-contract-info)
  {
    inspection-counter: (var-get inspection-counter),
    certification-counter: (var-get certification-counter),
    min-compliance-score: (var-get min-compliance-score),
    contract-paused: (var-get contract-paused)
  }
)

;; Public functions
(define-public (register-vendor (vendor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? vendor-compliance { vendor: vendor })) ERR-INVALID-INPUT)

    (map-set vendor-compliance
      { vendor: vendor }
      {
        current-score: u0,
        last-inspection: u0,
        certification-expiry: u0,
        violation-count: u0,
        status: "pending"
      }
    )

    (ok true)
  )
)

(define-public (conduct-inspection (vendor principal) (score uint) (violations (string-ascii 500)) (corrective-actions (string-ascii 500)))
  (let
    (
      (inspection-id (+ (var-get inspection-counter) u1))
      (compliance-data (unwrap! (map-get? vendor-compliance { vendor: vendor }) ERR-VENDOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= score u100) ERR-INVALID-INPUT)

    ;; Record inspection
    (map-set inspections
      { inspection-id: inspection-id }
      {
        vendor: vendor,
        inspector: tx-sender,
        inspection-date: block-height,
        score: score,
        violations: violations,
        corrective-actions: corrective-actions,
        status: "completed"
      }
    )

    ;; Update vendor compliance
    (map-set vendor-compliance
      { vendor: vendor }
      (merge compliance-data {
        current-score: score,
        last-inspection: block-height,
        status: (if (>= score (var-get min-compliance-score)) "compliant" "non-compliant")
      })
    )

    (var-set inspection-counter inspection-id)
    (ok inspection-id)
  )
)

(define-public (issue-certification (vendor principal) (cert-type (string-ascii 50)) (issuing-authority (string-ascii 100)))
  (let
    (
      (certification-id (+ (var-get certification-counter) u1))
      (compliance-data (unwrap! (map-get? vendor-compliance { vendor: vendor }) ERR-VENDOR-NOT-FOUND))
      (current-certs (default-to { certification-ids: (list) } (map-get? vendor-certifications { vendor: vendor })))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get current-score compliance-data) (var-get min-compliance-score)) ERR-COMPLIANCE-VIOLATION)

    ;; Issue certification
    (map-set certifications
      { certification-id: certification-id }
      {
        vendor: vendor,
        certification-type: cert-type,
        issue-date: block-height,
        expiry-date: (+ block-height u26280), ;; ~6 months
        issuing-authority: issuing-authority,
        status: "active"
      }
    )

    ;; Update vendor certifications
    (map-set vendor-certifications
      { vendor: vendor }
      { certification-ids: (unwrap! (as-max-len? (append (get certification-ids current-certs) certification-id) u10) ERR-INVALID-INPUT) }
    )

    ;; Update compliance data
    (map-set vendor-compliance
      { vendor: vendor }
      (merge compliance-data { certification-expiry: (+ block-height u26280) })
    )

    (var-set certification-counter certification-id)
    (ok certification-id)
  )
)

(define-public (report-violation (vendor principal) (violation-type (string-ascii 100)) (severity (string-ascii 20)) (description (string-ascii 300)))
  (let
    (
      (compliance-data (unwrap! (map-get? vendor-compliance { vendor: vendor }) ERR-VENDOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    ;; Record violation
    (map-set compliance-violations
      { vendor: vendor, violation-date: block-height }
      {
        violation-type: violation-type,
        severity: severity,
        description: description,
        resolved: false
      }
    )

    ;; Update violation count
    (map-set vendor-compliance
      { vendor: vendor }
      (merge compliance-data {
        violation-count: (+ (get violation-count compliance-data) u1),
        status: "violation-pending"
      })
    )

    (ok true)
  )
)

(define-public (resolve-violation (vendor principal) (violation-date uint))
  (let
    (
      (violation-data (unwrap! (map-get? compliance-violations { vendor: vendor, violation-date: violation-date }) ERR-INVALID-INPUT))
      (compliance-data (unwrap! (map-get? vendor-compliance { vendor: vendor }) ERR-VENDOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get resolved violation-data)) ERR-INVALID-INPUT)

    ;; Mark violation as resolved
    (map-set compliance-violations
      { vendor: vendor, violation-date: violation-date }
      (merge violation-data { resolved: true })
    )

    ;; Update compliance status if score is adequate
    (if (>= (get current-score compliance-data) (var-get min-compliance-score))
      (map-set vendor-compliance
        { vendor: vendor }
        (merge compliance-data { status: "compliant" })
      )
      true
    )

    (ok true)
  )
)

(define-public (renew-certification (certification-id uint))
  (let
    (
      (cert-data (unwrap! (map-get? certifications { certification-id: certification-id }) ERR-INVALID-INPUT))
      (vendor (get vendor cert-data))
      (compliance-data (unwrap! (map-get? vendor-compliance { vendor: vendor }) ERR-VENDOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get current-score compliance-data) (var-get min-compliance-score)) ERR-COMPLIANCE-VIOLATION)
    (asserts! (< (get expiry-date cert-data) (+ block-height u2628)) ERR-INVALID-INPUT) ;; Can renew within 2 weeks

    ;; Renew certification
    (map-set certifications
      { certification-id: certification-id }
      (merge cert-data { expiry-date: (+ block-height u26280) })
    )

    ;; Update vendor compliance
    (map-set vendor-compliance
      { vendor: vendor }
      (merge compliance-data { certification-expiry: (+ block-height u26280) })
    )

    (ok true)
  )
)

;; Admin functions
(define-public (set-min-compliance-score (new-score uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-score u100) ERR-INVALID-INPUT)
    (var-set min-compliance-score new-score)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)
