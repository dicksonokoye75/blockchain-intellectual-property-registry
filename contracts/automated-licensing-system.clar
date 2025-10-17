;; automated-licensing-system.clar
;; Facilitates licensing agreements between creators and users.

;; ---------------------------------------------
;; Errors and constants
;; ---------------------------------------------
(define-constant err-no-work (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-not-active (err u203))
(define-constant err-invalid (err u204))

;; ---------------------------------------------
;; Data structures
;; ---------------------------------------------
;; Minimal registry of owners for a hash to avoid cross-contract checks
(define-map work-owners
  { hash: (buff 32) }
  { owner: principal }
)

;; License terms and offers
(define-map license-offers
  { hash: (buff 32), licensee: principal }
  {
    kind: (string-utf8 20),            ;; e.g., "exclusive", "non-exclusive"
    commercial: bool,
    derivative: bool,
    royalty-percent: uint,             ;; e.g., 5 = 5%
    duration-days: uint,
    notes: (string-utf8 200),
    created-at: uint,
    active: bool
  }
)

;; Accepted licenses 
(define-map active-licenses
  { hash: (buff 32), licensee: principal }
  {
    kind: (string-utf8 20),
    commercial: bool,
    derivative: bool,
    royalty-percent: uint,
    duration-days: uint,
    accepted-at: uint,
    revoked: bool,
    total-payments: uint
  }
)

;; ---------------------------------------------
;; Ownership management
;; ---------------------------------------------
(define-public (register-owner (h (buff 32)))
  (begin
    (map-set work-owners {hash: h} {owner: tx-sender})
    (ok true)
  )
)

(define-read-only (get-owner (h (buff 32)))
  (match (map-get? work-owners {hash: h})
    row (ok (get owner row))
    err-no-work
  )
)

;; ---------------------------------------------
;; License management
;; ---------------------------------------------
(define-public (offer-license
  (h (buff 32))
  (licensee principal)
  (kind (string-utf8 20))
  (commercial bool)
  (derivative bool)
  (royalty-percent uint)
  (duration-days uint)
  (notes (string-utf8 200))
)
  (let ((own (map-get? work-owners {hash: h})))
    (asserts! (is-some own) err-no-work)
    (asserts! (is-eq (get owner (unwrap-panic own)) tx-sender) err-unauthorized)
    
    (map-set license-offers {hash: h, licensee: licensee}
      {
        kind: kind,
        commercial: commercial,
        derivative: derivative,
        royalty-percent: royalty-percent,
        duration-days: duration-days,
        notes: notes,
        created-at: burn-block-height,
        active: true
      })
    (ok true)
  )
)

(define-public (accept-license (h (buff 32)) (owner principal))
  (let ((offer (map-get? license-offers {hash: h, licensee: tx-sender})))
    (asserts! (is-some offer) err-invalid)
    (let ((o (unwrap-panic offer)))
      (asserts! (get active o) err-not-active)
      (let ((own (map-get? work-owners {hash: h})))
        (asserts! (is-some own) err-no-work)
        (asserts! (is-eq (get owner (unwrap-panic own)) owner) err-invalid)
        
        (map-set active-licenses {hash: h, licensee: tx-sender}
          {
            kind: (get kind o),
            commercial: (get commercial o),
            derivative: (get derivative o),
            royalty-percent: (get royalty-percent o),
            duration-days: (get duration-days o),
            accepted-at: burn-block-height,
            revoked: false,
            total-payments: u0
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (revoke-license (h (buff 32)) (licensee principal))
  (let ((own (map-get? work-owners {hash: h})))
    (asserts! (is-some own) err-no-work)
    (asserts! (is-eq (get owner (unwrap-panic own)) tx-sender) err-unauthorized)
    (let ((lic (map-get? active-licenses {hash: h, licensee: licensee})))
      (asserts! (is-some lic) err-invalid)
      (map-set active-licenses {hash: h, licensee: licensee}
        (merge (unwrap-panic lic) {revoked: true}))
      (ok true)
    )
  )
)

(define-public (report-payment (h (buff 32)) (amount uint))
  (let ((lic (map-get? active-licenses {hash: h, licensee: tx-sender})))
    (asserts! (is-some lic) err-invalid)
    (let ((l (unwrap-panic lic)))
      (asserts! (not (get revoked l)) err-not-active)
      (map-set active-licenses {hash: h, licensee: tx-sender}
        (merge l {total-payments: (+ (get total-payments l) amount)}))
      (ok (+ (get total-payments l) amount))
    )
  )
)

;; ---------------------------------------------
;; Read-only helpers
;; ---------------------------------------------
(define-read-only (get-offer (h (buff 32)) (licensee principal))
  (match (map-get? license-offers {hash: h, licensee: licensee})
    row (ok row)
    err-invalid
  )
)

(define-read-only (get-license (h (buff 32)) (licensee principal))
  (match (map-get? active-licenses {hash: h, licensee: licensee})
    row (ok row)
    err-invalid
  )
)



