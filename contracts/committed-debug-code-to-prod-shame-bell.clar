;; title: committed-debug-code-to-prod-shame-bell
;; version: 1.0.0
;; summary: Alerts and tracks when debug code makes it to production
;; description: This contract implements a "shame bell" system that rings whenever
;;              debug code (like console.log statements) is detected in production.
;;              It maintains records of production incidents and provides alerting.

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-principal (err u201))
(define-constant err-not-found (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-already-acknowledged (err u204))
(define-constant err-not-authorized (err u205))

;; Severity levels for production incidents
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

;; Bell ring constants
(define-constant max-bell-volume u10)
(define-constant critical-threshold u5)

;; data vars
;;
(define-data-var total-bell-rings uint u0)
(define-data-var total-production-incidents uint u0)
(define-data-var loudest-bell-ring uint u0)
(define-data-var contract-active bool true)
(define-data-var alert-threshold uint u3)

;; data maps
;;
;; Map to track bell rings per developer
(define-map developer-bell-rings
  { developer: principal }
  {
    total-rings: uint,
    last-ring-block: uint,
    shame-score: uint,
    acknowledgment-count: uint
  }
)

;; Map to store production incident details
(define-map production-incidents
  { incident-id: uint }
  {
    developer: principal,
    debug-code: (string-ascii 256),
    file-name: (string-ascii 128),
    environment: (string-ascii 64),
    severity: uint,
    stacks-block-height: uint,
    acknowledged: bool,
    acknowledgment-note: (optional (string-ascii 256))
  }
)

;; Map to track incidents per developer
(define-map developer-incidents
  { developer: principal, incident-index: uint }
  { incident-id: uint }
)

;; Map to track developer incident count
(define-map developer-incident-count
  { developer: principal }
  { count: uint }
)

;; Map for team-level tracking
(define-map team-incidents
  { team-name: (string-ascii 64) }
  {
    total-incidents: uint,
    total-rings: uint,
    team-shame-score: uint,
    last-incident-block: uint
  }
)

;; Map to associate developers with teams
(define-map developer-team
  { developer: principal }
  { team-name: (string-ascii 64) }
)

;; Map for bell ring history
(define-map bell-ring-history
  { ring-id: uint }
  {
    developer: principal,
    volume: uint,
    incident-id: uint,
    stacks-block-height: uint
  }
)

;; Map to track remediation actions
(define-map remediation-actions
  { incident-id: uint }
  {
    action-taken: (string-ascii 256),
    action-taker: principal,
    completion-block: uint,
    verified: bool
  }
)

;; private functions
;;

;; Calculate bell volume based on severity and history
(define-private (calculate-bell-volume (severity uint) (developer-rings uint))
  (let
    (
      (base-volume severity)
      (history-multiplier (if (> developer-rings u5) u2 u1))
      (calculated-volume (* base-volume history-multiplier))
    )
    (if (> calculated-volume max-bell-volume)
      max-bell-volume
      calculated-volume
    )
  )
)

;; Calculate shame score based on incidents
(define-private (calculate-shame-score (current-score uint) (severity uint) (is-repeat bool))
  (let
    (
      (severity-points (* severity u10))
      (repeat-penalty (if is-repeat u20 u0))
    )
    (+ current-score severity-points repeat-penalty)
  )
)

;; Determine if incident is critical
(define-private (is-critical-incident (severity uint) (developer-rings uint))
  (or
    (is-eq severity severity-critical)
    (>= developer-rings critical-threshold)
  )
)

;; Update team statistics
(define-private (update-team-stats (team-name (string-ascii 64)) (severity uint))
  (let
    (
      (team-data (default-to
        { total-incidents: u0, total-rings: u0, team-shame-score: u0, last-incident-block: u0 }
        (map-get? team-incidents { team-name: team-name })))
    )
    (map-set team-incidents
      { team-name: team-name }
      {
        total-incidents: (+ (get total-incidents team-data) u1),
        total-rings: (+ (get total-rings team-data) u1),
        team-shame-score: (+ (get team-shame-score team-data) (* severity u5)),
        last-incident-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; public functions
;;

;; Ring the shame bell for a production incident
(define-public (ring-shame-bell (developer principal) (debug-code (string-ascii 256)) (file-name (string-ascii 128)) (environment (string-ascii 64)) (severity uint))
  (let
    (
      (developer-data (default-to
        { total-rings: u0, last-ring-block: u0, shame-score: u0, acknowledgment-count: u0 }
        (map-get? developer-bell-rings { developer: developer })))
      (incident-count (default-to
        { count: u0 }
        (map-get? developer-incident-count { developer: developer })))
      (new-incident-id (var-get total-production-incidents))
      (new-rings (+ (get total-rings developer-data) u1))
      (is-repeat (> (get total-rings developer-data) u0))
      (new-shame-score (calculate-shame-score (get shame-score developer-data) severity is-repeat))
      (bell-volume (calculate-bell-volume severity new-rings))
    )
    ;; Check if contract is active
    (asserts! (var-get contract-active) (err u206))
    
    ;; Validate severity
    (asserts! (and (>= severity u1) (<= severity u4)) err-invalid-input)
    
    ;; Update developer bell rings
    (map-set developer-bell-rings
      { developer: developer }
      {
        total-rings: new-rings,
        last-ring-block: stacks-block-height,
        shame-score: new-shame-score,
        acknowledgment-count: (get acknowledgment-count developer-data)
      }
    )
    
    ;; Store production incident
    (map-set production-incidents
      { incident-id: new-incident-id }
      {
        developer: developer,
        debug-code: debug-code,
        file-name: file-name,
        environment: environment,
        severity: severity,
        stacks-block-height: stacks-block-height,
        acknowledged: false,
        acknowledgment-note: none
      }
    )
    
    ;; Link incident to developer
    (map-set developer-incidents
      { developer: developer, incident-index: (get count incident-count) }
      { incident-id: new-incident-id }
    )
    
    ;; Update incident count
    (map-set developer-incident-count
      { developer: developer }
      { count: (+ (get count incident-count) u1) }
    )
    
    ;; Record bell ring in history
    (map-set bell-ring-history
      { ring-id: (var-get total-bell-rings) }
      {
        developer: developer,
        volume: bell-volume,
        incident-id: new-incident-id,
        stacks-block-height: stacks-block-height
      }
    )
    
    ;; Update global counters
    (var-set total-bell-rings (+ (var-get total-bell-rings) u1))
    (var-set total-production-incidents (+ (var-get total-production-incidents) u1))
    
    ;; Update loudest bell ring if necessary
    (if (> bell-volume (var-get loudest-bell-ring))
      (var-set loudest-bell-ring bell-volume)
      true
    )
    
    ;; Update team stats if developer is assigned to a team
    (let
      (
        (team-opt (map-get? developer-team { developer: developer }))
      )
      (if (is-some team-opt)
        (begin
          (unwrap-panic (update-team-stats (get team-name (unwrap-panic team-opt)) severity))
          true
        )
        true
      )
    )
    
    (ok {
      incident-id: new-incident-id,
      bell-volume: bell-volume,
      shame-score: new-shame-score,
      is-critical: (is-critical-incident severity new-rings)
    })
  )
)

;; Acknowledge an incident
(define-public (acknowledge-incident (incident-id uint) (note (string-ascii 256)))
  (let
    (
      (incident (unwrap! (map-get? production-incidents { incident-id: incident-id }) err-not-found))
      (developer-data (default-to
        { total-rings: u0, last-ring-block: u0, shame-score: u0, acknowledgment-count: u0 }
        (map-get? developer-bell-rings { developer: (get developer incident) })))
    )
    ;; Check if caller is the developer involved
    (asserts! (is-eq tx-sender (get developer incident)) err-not-authorized)
    
    ;; Check if already acknowledged
    (asserts! (not (get acknowledged incident)) err-already-acknowledged)
    
    ;; Update incident
    (map-set production-incidents
      { incident-id: incident-id }
      (merge incident {
        acknowledged: true,
        acknowledgment-note: (some note)
      })
    )
    
    ;; Update developer acknowledgment count
    (map-set developer-bell-rings
      { developer: (get developer incident) }
      (merge developer-data {
        acknowledgment-count: (+ (get acknowledgment-count developer-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Record remediation action
(define-public (record-remediation (incident-id uint) (action (string-ascii 256)))
  (let
    (
      (incident (unwrap! (map-get? production-incidents { incident-id: incident-id }) err-not-found))
    )
    ;; Check if caller is the developer involved or contract owner
    (asserts! (or
      (is-eq tx-sender (get developer incident))
      (is-eq tx-sender contract-owner)
    ) err-not-authorized)
    
    (map-set remediation-actions
      { incident-id: incident-id }
      {
        action-taken: action,
        action-taker: tx-sender,
        completion-block: stacks-block-height,
        verified: false
      }
    )
    
    (ok true)
  )
)

;; Assign developer to team
(define-public (assign-to-team (developer principal) (team-name (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set developer-team
      { developer: developer }
      { team-name: team-name }
    )
    (ok true)
  )
)

;; Set alert threshold (admin function)
(define-public (set-alert-threshold (threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set alert-threshold threshold)
    (ok true)
  )
)

;; Toggle contract active status (admin function)
(define-public (set-contract-active (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active active)
    (ok true)
  )
)

;; read only functions
;;

;; Get bell rings for a developer
(define-read-only (get-bell-rings (developer principal))
  (ok (get total-rings (default-to
    { total-rings: u0, last-ring-block: u0, shame-score: u0, acknowledgment-count: u0 }
    (map-get? developer-bell-rings { developer: developer }))))
)

;; Get developer's shame score
(define-read-only (get-shame-score (developer principal))
  (ok (get shame-score (default-to
    { total-rings: u0, last-ring-block: u0, shame-score: u0, acknowledgment-count: u0 }
    (map-get? developer-bell-rings { developer: developer }))))
)

;; Get incident details
(define-read-only (get-incident-details (incident-id uint))
  (ok (map-get? production-incidents { incident-id: incident-id }))
)

;; Get developer's incident by index
(define-read-only (get-developer-incident (developer principal) (incident-index uint))
  (match (map-get? developer-incidents { developer: developer, incident-index: incident-index })
    incident-ref (ok (map-get? production-incidents { incident-id: (get incident-id incident-ref) }))
    (ok none)
  )
)

;; Get developer full profile
(define-read-only (get-developer-profile (developer principal))
  (ok {
    bell-data: (default-to
      { total-rings: u0, last-ring-block: u0, shame-score: u0, acknowledgment-count: u0 }
      (map-get? developer-bell-rings { developer: developer })),
    incident-count: (default-to
      { count: u0 }
      (map-get? developer-incident-count { developer: developer })),
    team: (map-get? developer-team { developer: developer })
  })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-rings: (var-get total-bell-rings),
    total-incidents: (var-get total-production-incidents),
    loudest-ring: (var-get loudest-bell-ring),
    alert-threshold: (var-get alert-threshold),
    contract-active: (var-get contract-active)
  })
)

;; Get team statistics
(define-read-only (get-team-stats (team-name (string-ascii 64)))
  (ok (map-get? team-incidents { team-name: team-name }))
)

;; Get bell ring from history
(define-read-only (get-bell-ring-history (ring-id uint))
  (ok (map-get? bell-ring-history { ring-id: ring-id }))
)

;; Get remediation action details
(define-read-only (get-remediation-action (incident-id uint))
  (ok (map-get? remediation-actions { incident-id: incident-id }))
)

;; Check if developer should be alerted
(define-read-only (should-alert (developer principal))
  (let
    (
      (rings (get total-rings (default-to
        { total-rings: u0, last-ring-block: u0, shame-score: u0, acknowledgment-count: u0 }
        (map-get? developer-bell-rings { developer: developer }))))
    )
    (ok (>= rings (var-get alert-threshold)))
  )
)


