;; title: business-model
;; version: 1.0.0
;; summary: IP Registry for Innovative Business Models and Process Patents
;; description: A decentralized registry for registering and protecting innovative business models and process patents

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-expired (err u105))

;; data vars
(define-data-var registry-counter uint u0)

;; data maps
;; Main registry for business model patents
(define-map business-model-registry
  { patent-id: uint }
  {
    owner: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    patent-hash: (buff 32),
    registration-date: uint,
    expiration-date: uint,
    status: (string-ascii 20)
  }
)

;; Map to track patents by owner
(define-map owner-patents
  { owner: principal, index: uint }
  { patent-id: uint }
)

;; Track number of patents per owner
(define-map owner-patent-count
  { owner: principal }
  { count: uint }
)

;; Map to prevent duplicate registrations (using patent hash)
(define-map patent-hash-registry
  { patent-hash: (buff 32) }
  { patent-id: uint }
)

;; Transfer history
(define-map transfer-history
  { patent-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transfer-date: uint
  }
)

;; Track number of transfers per patent
(define-map transfer-count
  { patent-id: uint }
  { count: uint }
)

;; public functions

;; Register a new business model patent
(define-public (register-patent
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (patent-hash (buff 32))
    (validity-years uint))
  (let
    (
      (new-patent-id (+ (var-get registry-counter) u1))
      (current-height block-height)
      (expiration-height (+ current-height (* validity-years u52560))) ;; Approximate blocks per year
      (owner-count (default-to { count: u0 } (map-get? owner-patent-count { owner: tx-sender })))
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> validity-years u0) err-invalid-input)
    (asserts! (<= validity-years u20) err-invalid-input)

    ;; Check if patent hash already exists
    (asserts! (is-none (map-get? patent-hash-registry { patent-hash: patent-hash })) err-already-registered)

    ;; Register the patent
    (map-set business-model-registry
      { patent-id: new-patent-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        patent-hash: patent-hash,
        registration-date: current-height,
        expiration-date: expiration-height,
        status: "active"
      }
    )

    ;; Link patent hash to patent ID
    (map-set patent-hash-registry
      { patent-hash: patent-hash }
      { patent-id: new-patent-id }
    )

    ;; Track patent for owner
    (map-set owner-patents
      { owner: tx-sender, index: (get count owner-count) }
      { patent-id: new-patent-id }
    )

    ;; Update owner patent count
    (map-set owner-patent-count
      { owner: tx-sender }
      { count: (+ (get count owner-count) u1) }
    )

    ;; Update global counter
    (var-set registry-counter new-patent-id)

    (ok new-patent-id)
  )
)

;; Transfer patent ownership
(define-public (transfer-patent (patent-id uint) (new-owner principal))
  (let
    (
      (patent-data (unwrap! (map-get? business-model-registry { patent-id: patent-id }) err-not-found))
      (current-owner (get owner patent-data))
      (transfer-idx (default-to { count: u0 } (map-get? transfer-count { patent-id: patent-id })))
      (new-owner-count (default-to { count: u0 } (map-get? owner-patent-count { owner: new-owner })))
    )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)

    ;; Verify patent is active
    (asserts! (is-eq (get status patent-data) "active") err-invalid-input)

    ;; Verify patent hasn't expired
    (asserts! (< block-height (get expiration-date patent-data)) err-expired)

    ;; Update patent owner
    (map-set business-model-registry
      { patent-id: patent-id }
      (merge patent-data { owner: new-owner })
    )

    ;; Record transfer history
    (map-set transfer-history
      { patent-id: patent-id, transfer-index: (get count transfer-idx) }
      {
        from: current-owner,
        to: new-owner,
        transfer-date: block-height
      }
    )

    ;; Update transfer count
    (map-set transfer-count
      { patent-id: patent-id }
      { count: (+ (get count transfer-idx) u1) }
    )

    ;; Track patent for new owner
    (map-set owner-patents
      { owner: new-owner, index: (get count new-owner-count) }
      { patent-id: patent-id }
    )

    ;; Update new owner patent count
    (map-set owner-patent-count
      { owner: new-owner }
      { count: (+ (get count new-owner-count) u1) }
    )

    (ok true)
  )
)

;; Revoke a patent (only by owner)
(define-public (revoke-patent (patent-id uint))
  (let
    (
      (patent-data (unwrap! (map-get? business-model-registry { patent-id: patent-id }) err-not-found))
    )
    ;; Verify caller is owner
    (asserts! (is-eq tx-sender (get owner patent-data)) err-unauthorized)

    ;; Update status to revoked
    (map-set business-model-registry
      { patent-id: patent-id }
      (merge patent-data { status: "revoked" })
    )

    (ok true)
  )
)

;; Renew a patent (extend expiration date)
(define-public (renew-patent (patent-id uint) (additional-years uint))
  (let
    (
      (patent-data (unwrap! (map-get? business-model-registry { patent-id: patent-id }) err-not-found))
      (current-expiration (get expiration-date patent-data))
      (new-expiration (+ current-expiration (* additional-years u52560)))
    )
    ;; Verify caller is owner
    (asserts! (is-eq tx-sender (get owner patent-data)) err-unauthorized)

    ;; Verify patent is active
    (asserts! (is-eq (get status patent-data) "active") err-invalid-input)

    ;; Validate renewal years
    (asserts! (> additional-years u0) err-invalid-input)
    (asserts! (<= additional-years u20) err-invalid-input)

    ;; Update expiration date
    (map-set business-model-registry
      { patent-id: patent-id }
      (merge patent-data { expiration-date: new-expiration })
    )

    (ok new-expiration)
  )
)

;; read only functions

;; Get patent details
(define-read-only (get-patent (patent-id uint))
  (ok (map-get? business-model-registry { patent-id: patent-id }))
)

;; Get total number of registered patents
(define-read-only (get-total-patents)
  (ok (var-get registry-counter))
)

;; Check if a patent hash is already registered
(define-read-only (is-patent-registered (patent-hash (buff 32)))
  (ok (is-some (map-get? patent-hash-registry { patent-hash: patent-hash })))
)

;; Get patent ID by hash
(define-read-only (get-patent-id-by-hash (patent-hash (buff 32)))
  (ok (map-get? patent-hash-registry { patent-hash: patent-hash }))
)

;; Get patents owned by an address
(define-read-only (get-owner-patent-count (owner principal))
  (ok (default-to { count: u0 } (map-get? owner-patent-count { owner: owner })))
)

;; Get specific patent for an owner by index
(define-read-only (get-owner-patent-by-index (owner principal) (index uint))
  (ok (map-get? owner-patents { owner: owner, index: index }))
)

;; Get transfer history for a patent
(define-read-only (get-transfer-history (patent-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { patent-id: patent-id, transfer-index: transfer-index }))
)

;; Get total transfers for a patent
(define-read-only (get-transfer-count (patent-id uint))
  (ok (default-to { count: u0 } (map-get? transfer-count { patent-id: patent-id })))
)

;; Check if patent is expired
(define-read-only (is-patent-expired (patent-id uint))
  (let
    (
      (patent-data (unwrap! (map-get? business-model-registry { patent-id: patent-id }) err-not-found))
    )
    (ok (>= block-height (get expiration-date patent-data)))
  )
)

;; Check if patent is active and valid
(define-read-only (is-patent-valid (patent-id uint))
  (let
    (
      (patent-data (unwrap! (map-get? business-model-registry { patent-id: patent-id }) err-not-found))
    )
    (ok (and
      (is-eq (get status patent-data) "active")
      (< block-height (get expiration-date patent-data))
    ))
  )
)
