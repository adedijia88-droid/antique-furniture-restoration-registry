;; title: antique_furniture_restoration_registry
;; version: 1.0.0
;; summary: Smart contract for Antique Furniture Restoration Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-NOT-COMPLETED u410)

(define-map furniture
  { furniture-id: uint }
  {
    owner: principal,
    item-name: (string-ascii 100),
    description: (string-ascii 500),
    status: (string-ascii 20),
    restorer: (optional principal),
    created-at: uint,
    updated-at: uint,
    estimated-cost: uint,
    completion-date: (optional uint)
  }
)

(define-map restoration-history
  { furniture-id: uint, entry-id: uint }
  {
    restorer: principal,
    work-description: (string-ascii 300),
    timestamp: uint,
    cost-incurred: uint
  }
)

(define-data-var next-furniture-id uint u1)
(define-data-var next-entry-id uint u1)

(define-public (register-furniture (name (string-ascii 100)) (description (string-ascii 500)) (estimated-cost uint))
  (let ((fid (var-get next-furniture-id)))
    (map-set furniture
      { furniture-id: fid }
      {
        owner: tx-sender,
        item-name: name,
        description: description,
        status: "registered",
        restorer: none,
        created-at: burn-block-height,
        updated-at: burn-block-height,
        estimated-cost: estimated-cost,
        completion-date: none
      }
    )
    (var-set next-furniture-id (+ fid u1))
    (ok fid)
  )
)

(define-public (assign-restorer (furniture-id uint) (restorer principal))
  (let ((furniture-data (map-get? furniture { furniture-id: furniture-id })))
    (if (is-none furniture-data)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic furniture-data))))
        (err ERR-UNAUTHORIZED)
        (let ((updated-furniture (merge (unwrap-panic furniture-data) { restorer: (some restorer), status: "in-progress", updated-at: burn-block-height })))
          (map-set furniture { furniture-id: furniture-id } updated-furniture)
          (ok true)
        )
      )
    )
  )
)

(define-public (log-restoration-work (furniture-id uint) (work-desc (string-ascii 300)) (cost uint))
  (let (
    (furniture-data (map-get? furniture { furniture-id: furniture-id }))
    (entry-id (var-get next-entry-id))
  )
    (if (is-none furniture-data)
      (err ERR-NOT-FOUND)
      (let ((current-restorer (get restorer (unwrap-panic furniture-data))))
        (if (or (is-none current-restorer) (not (is-eq tx-sender (unwrap-panic current-restorer))))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set restoration-history
              { furniture-id: furniture-id, entry-id: entry-id }
              {
                restorer: tx-sender,
                work-description: work-desc,
                timestamp: burn-block-height,
                cost-incurred: cost
              }
            )
            (var-set next-entry-id (+ entry-id u1))
            (ok entry-id)
          )
        )
      )
    )
  )
)

(define-public (mark-completed (furniture-id uint) (completion-date uint))
  (let ((furniture-data (map-get? furniture { furniture-id: furniture-id })))
    (if (is-none furniture-data)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic furniture-data))))
        (err ERR-UNAUTHORIZED)
        (let ((updated-furniture (merge (unwrap-panic furniture-data) { status: "completed", completion-date: (some completion-date), updated-at: burn-block-height })))
          (map-set furniture { furniture-id: furniture-id } updated-furniture)
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-furniture-details (furniture-id uint))
  (map-get? furniture { furniture-id: furniture-id })
)

(define-read-only (get-restoration-entry (furniture-id uint) (entry-id uint))
  (map-get? restoration-history { furniture-id: furniture-id, entry-id: entry-id })
)

(define-read-only (get-furniture-by-owner (owner principal))
  (ok owner)
)
