;; title: proper-debugging-tool-avoidance-score
;; version: 1.0.0
;; summary: Tracks developer usage of console.log statements instead of proper debugging tools
;; description: This contract maintains a scoring system that tracks how often developers
;;              use console.log statements for debugging instead of proper debugging tools.
;;              Higher scores indicate more avoidance of proper debugging practices.

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-principal (err u101))
(define-constant err-not-found (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-already-exists (err u104))

;; Score calculation constants
(define-constant base-penalty u10)
(define-constant severe-penalty u25)
(define-constant repeated-offense-multiplier u2)

;; data vars
;;
(define-data-var total-incidents-recorded uint u0)
(define-data-var total-developers-tracked uint u0)
(define-data-var contract-paused bool false)

;; data maps
;;
;; Map to track console.log incidents per developer
(define-map developer-incidents
  { developer: principal }
  {
    total-count: uint,
    last-incident-block: uint,
    avoidance-score: uint,
    warning-level: uint
  }
)

;; Map to store individual incident details
(define-map incident-details
  { developer: principal, incident-id: uint }
  {
    console-log-text: (string-ascii 256),
    file-name: (string-ascii 128),
    stacks-block-height: uint,
    timestamp: uint,
    severity: uint
  }
)

;; Map to track incident count per developer
(define-map developer-incident-count
  { developer: principal }
  { count: uint }
)

;; Map to track monthly statistics
(define-map monthly-stats
  { year: uint, month: uint }
  {
    total-incidents: uint,
    unique-developers: uint,
    average-score: uint
  }
)

;; Map for developer reputation
(define-map developer-reputation
  { developer: principal }
  {
    reputation-score: uint,
    improvement-streak: uint,
    last-updated: uint
  }
)

;; private functions
;;

;; Calculate severity based on console.log pattern
(define-private (calculate-severity (log-text (string-ascii 256)))
  (let
    (
      (text-lower log-text)
    )
    ;; Simple severity: longer or more complex logs = higher severity
    (if (> (len log-text) u50)
      u3  ;; High severity
      (if (> (len log-text) u20)
        u2  ;; Medium severity
        u1  ;; Low severity
      )
    )
  )
)

;; Calculate new avoidance score
(define-private (calculate-avoidance-score (current-score uint) (incident-count uint) (severity uint))
  (let
    (
      (base-addition (if (is-eq severity u3)
                        severe-penalty
                        base-penalty))
      (multiplier (if (> incident-count u10)
                    repeated-offense-multiplier
                    u1))
    )
    (+ current-score (* base-addition multiplier))
  )
)

;; Update monthly statistics
(define-private (update-monthly-stats (year uint) (month uint))
  (let
    (
      (current-stats (default-to
        { total-incidents: u0, unique-developers: u0, average-score: u0 }
        (map-get? monthly-stats { year: year, month: month })))
    )
    (map-set monthly-stats
      { year: year, month: month }
      {
        total-incidents: (+ (get total-incidents current-stats) u1),
        unique-developers: (get unique-developers current-stats),
        average-score: (get average-score current-stats)
      }
    )
    (ok true)
  )
)

;; public functions
;;

;; Record a console.log incident
(define-public (record-console-log (developer principal) (log-text (string-ascii 256)) (file-name (string-ascii 128)))
  (let
    (
      (current-data (default-to
        { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
        (map-get? developer-incidents { developer: developer })))
      (incident-count (default-to
        { count: u0 }
        (map-get? developer-incident-count { developer: developer })))
      (severity (calculate-severity log-text))
      (new-count (+ (get total-count current-data) u1))
      (new-score (calculate-avoidance-score (get avoidance-score current-data) new-count severity))
      (new-warning-level (if (> new-score u100) u3
                           (if (> new-score u50) u2 u1)))
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) (err u105))
    
    ;; Update developer incidents
    (map-set developer-incidents
      { developer: developer }
      {
        total-count: new-count,
        last-incident-block: stacks-block-height,
        avoidance-score: new-score,
        warning-level: new-warning-level
      }
    )
    
    ;; Store incident details
    (map-set incident-details
      { developer: developer, incident-id: (get count incident-count) }
      {
        console-log-text: log-text,
        file-name: file-name,
        stacks-block-height: stacks-block-height,
        timestamp: stacks-block-height,
        severity: severity
      }
    )
    
    ;; Update incident count
    (map-set developer-incident-count
      { developer: developer }
      { count: (+ (get count incident-count) u1) }
    )
    
    ;; Update global counters
    (var-set total-incidents-recorded (+ (var-get total-incidents-recorded) u1))
    
    ;; If this is first incident for developer, increment developer count
    (if (is-eq (get total-count current-data) u0)
      (var-set total-developers-tracked (+ (var-get total-developers-tracked) u1))
      true
    )
    
    (ok { new-score: new-score, warning-level: new-warning-level, incident-id: (get count incident-count) })
  )
)

;; Update developer reputation (can be called to reward improvement)
(define-public (update-reputation (developer principal) (improvement-points uint))
  (let
    (
      (current-rep (default-to
        { reputation-score: u0, improvement-streak: u0, last-updated: u0 }
        (map-get? developer-reputation { developer: developer })))
    )
    (map-set developer-reputation
      { developer: developer }
      {
        reputation-score: (+ (get reputation-score current-rep) improvement-points),
        improvement-streak: (+ (get improvement-streak current-rep) u1),
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Reset a developer's score (admin function)
(define-public (reset-developer-score (developer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set developer-incidents
      { developer: developer }
      { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
    )
    (ok true)
  )
)

;; Pause/unpause contract (admin function)
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; read only functions
;;

;; Get developer's avoidance score
(define-read-only (get-avoidance-score (developer principal))
  (ok (get avoidance-score (default-to
    { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
    (map-get? developer-incidents { developer: developer }))))
)

;; Get total incidents for a developer
(define-read-only (get-total-incidents (developer principal))
  (ok (get total-count (default-to
    { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
    (map-get? developer-incidents { developer: developer }))))
)

;; Get developer's warning level
(define-read-only (get-warning-level (developer principal))
  (ok (get warning-level (default-to
    { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
    (map-get? developer-incidents { developer: developer }))))
)

;; Get incident details
(define-read-only (get-incident-details (developer principal) (incident-id uint))
  (ok (map-get? incident-details { developer: developer, incident-id: incident-id }))
)

;; Get developer full profile
(define-read-only (get-developer-profile (developer principal))
  (ok {
    incidents: (default-to
      { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
      (map-get? developer-incidents { developer: developer })),
    reputation: (default-to
      { reputation-score: u0, improvement-streak: u0, last-updated: u0 }
      (map-get? developer-reputation { developer: developer }))
  })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-incidents: (var-get total-incidents-recorded),
    total-developers: (var-get total-developers-tracked),
    contract-paused: (var-get contract-paused)
  })
)

;; Get monthly statistics
(define-read-only (get-monthly-stats (year uint) (month uint))
  (ok (map-get? monthly-stats { year: year, month: month }))
)

;; Check if developer is high risk
(define-read-only (is-high-risk (developer principal))
  (let
    (
      (score (get avoidance-score (default-to
        { total-count: u0, last-incident-block: u0, avoidance-score: u0, warning-level: u0 }
        (map-get? developer-incidents { developer: developer }))))
    )
    (ok (> score u100))
  )
)


