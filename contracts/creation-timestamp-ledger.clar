;; creation-timestamp-ledger.clar
;; A contract for timestamping and registering intellectual property on the blockchain

;; ---------------------------------------------
;; Errors and constants
;; ---------------------------------------------
(define-constant err-not-found (err u100))
(define-constant err-already-exists (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))

;; ---------------------------------------------
;; Data structures
;; ---------------------------------------------
(define-map registrations
  { hash: (buff 32) }
  {
    creator: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    registered-at: uint,
    category: (string-utf8 50),
    is-public: bool
  }
)

(define-map work-metadata
  { hash: (buff 32) }
  {
    keywords: (list 10 (string-utf8 50)),
    collaborators: (list 10 principal),
    additional-info: (optional (string-utf8 1000))
  }
)

(define-map certificates
  { hash: (buff 32) }
  {
    cert-hash: (buff 32),
    issued-at: uint
  }
)

;; ---------------------------------------------
;; Helpers
;; ---------------------------------------------
(define-private (exists? (h (buff 32)))
  (is-some (map-get? registrations {hash: h}))
)

(define-private (mk-cert (h (buff 32)) (at uint))
  (let ((seed (sha256 h)))
    (map-set certificates {hash: h} {cert-hash: seed, issued-at: at})
  )
)

;; ---------------------------------------------
;; Public entrypoints
;; ---------------------------------------------
(define-public (register-work
  (h (buff 32))
  (title (string-utf8 100))
  (description (string-utf8 500))
  (category (string-utf8 50))
  (is-public bool)
)
  (begin
    (asserts! (not (exists? h)) err-already-exists)
    
    (map-set registrations {hash: h}
      {
        creator: tx-sender,
        title: title,
        description: description,
        registered-at: burn-block-height,
        category: category,
        is-public: is-public
      }
    )
    
    (mk-cert h burn-block-height)
    (ok h)
  )
)

(define-public (bulk-register-works
  (hashes (list 20 (buff 32)))
  (titles (list 20 (string-utf8 100)))
  (descs (list 20 (string-utf8 500)))
  (categories (list 20 (string-utf8 50)))
  (is-public bool)
)
  (let ((c (len hashes)))
    (asserts! (> c u0) err-invalid-input)
    
    ;; Simple single-item registration for demo purposes
    (let (
      (h (unwrap-panic (element-at hashes u0)))
      (title (unwrap-panic (element-at titles u0)))
      (desc (unwrap-panic (element-at descs u0)))
      (cat (unwrap-panic (element-at categories u0)))
    )
      (asserts! (not (exists? h)) err-already-exists)
      (map-set registrations {hash: h}
        {
          creator: tx-sender,
          title: title,
          description: desc,
          registered-at: burn-block-height,
          category: cat,
          is-public: is-public
        })
      (mk-cert h burn-block-height)
      (ok (list c))
    )
  )
)

(define-public (add-metadata
  (h (buff 32))
  (keywords (list 10 (string-utf8 50)))
  (collaborators (list 10 principal))
  (info (optional (string-utf8 1000)))
)
  (let ((reg (map-get? registrations {hash: h})))
    (asserts! (is-some reg) err-not-found)
    (asserts! (is-eq (get creator (unwrap! reg err-not-found)) tx-sender) err-unauthorized)
    
    (map-set work-metadata {hash: h}
      {
        keywords: keywords,
        collaborators: collaborators,
        additional-info: info
      }
    )
    (ok true)
  )
)

;; ---------------------------------------------
;; Read-only functions
;; ---------------------------------------------
(define-read-only (get-registration (h (buff 32)))
  (match (map-get? registrations {hash: h})
    reg (ok reg)
    err-not-found
  )
)

(define-read-only (get-metadata (h (buff 32)))
  (match (map-get? work-metadata {hash: h})
    meta (ok meta)
    err-not-found
  )
)

(define-read-only (get-certificate (h (buff 32)))
  (match (map-get? certificates {hash: h})
    cert (ok cert)
    err-not-found
  )
)

(define-read-only (get-work-details (h (buff 32)))
  (let (
    (reg (map-get? registrations {hash: h}))
    (meta (map-get? work-metadata {hash: h}))
    (cert (map-get? certificates {hash: h}))
  )
    (asserts! (is-some reg) err-not-found)
    (let ((r (unwrap! reg err-not-found)))
      (asserts! (or (get is-public r) (is-eq (get creator r) tx-sender)) err-unauthorized)
      (ok {registration: r, metadata: meta, certificate: cert})
    )
  )
)


