;; title: nuclear_facility_safety_registry
;; version: 1.0.0
;; summary: Smart contract for Nuclear Facility Safety Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INSPECTION-FAILED u422)

(define-data-var total-facilities uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map facilities
  { facility-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    safety-level: uint,
    last-inspection: uint,
    operational: bool,
    created-at: uint
  }
)

(define-map inspections
  { facility-id: uint, inspection-id: uint }
  {
    inspector: principal,
    status: (string-ascii 20),
    violations: uint,
    timestamp: uint,
    approved: bool
  }
)

(define-map facility-owners
  { facility-id: uint }
  { owner: principal }
)

(define-read-only (get-facility (facility-id uint))
  (map-get? facilities { facility-id: facility-id })
)

(define-read-only (get-inspection (facility-id uint) (inspection-id uint))
  (map-get? inspections { facility-id: facility-id, inspection-id: inspection-id })
)

(define-read-only (get-total-facilities)
  (ok (var-get total-facilities))
)

(define-public (register-facility
  (facility-id uint)
  (name (string-ascii 100))
  (location (string-ascii 100))
  (safety-level uint)
)
  (let ((existing (map-get? facilities { facility-id: facility-id })))
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set facilities
          { facility-id: facility-id }
          {
            name: name,
            location: location,
            safety-level: safety-level,
            last-inspection: u0,
            operational: true,
            created-at: burn-block-height
          }
        )
        (map-set facility-owners
          { facility-id: facility-id }
          { owner: tx-sender }
        )
        (var-set total-facilities (+ (var-get total-facilities) u1))
        (ok true)
      )
    )
  )
)

(define-public (submit-inspection
  (facility-id uint)
  (inspection-id uint)
  (violations uint)
  (status (string-ascii 20))
)
  (let ((facility (map-get? facilities { facility-id: facility-id })))
    (if (is-none facility)
      (err ERR-NOT-FOUND)
      (begin
        (map-set inspections
          { facility-id: facility-id, inspection-id: inspection-id }
          {
            inspector: tx-sender,
            status: status,
            violations: violations,
            timestamp: burn-block-height,
            approved: false
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (approve-inspection
  (facility-id uint)
  (inspection-id uint)
)
  (let (
    (owner (map-get? facility-owners { facility-id: facility-id }))
    (inspection (map-get? inspections { facility-id: facility-id, inspection-id: inspection-id }))
  )
    (if (is-none inspection)
      (err ERR-NOT-FOUND)
      (if (and (is-some owner) (is-eq (get owner (unwrap-panic owner)) tx-sender))
        (begin
          (map-set inspections
            { facility-id: facility-id, inspection-id: inspection-id }
            (merge (unwrap-panic inspection) { approved: true })
          )
          (map-set facilities
            { facility-id: facility-id }
            (merge (unwrap-panic (map-get? facilities { facility-id: facility-id }))
              { last-inspection: burn-block-height }
            )
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (update-operational-status
  (facility-id uint)
  (operational bool)
)
  (let ((owner (map-get? facility-owners { facility-id: facility-id })))
    (if (and (is-some owner) (is-eq (get owner (unwrap-panic owner)) tx-sender))
      (begin
        (map-set facilities
          { facility-id: facility-id }
          (merge (unwrap-panic (map-get? facilities { facility-id: facility-id }))
            { operational: operational }
          )
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)
