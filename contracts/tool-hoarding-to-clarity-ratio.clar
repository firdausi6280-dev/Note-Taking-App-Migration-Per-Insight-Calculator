;; tool-hoarding-to-clarity-ratio
;; Tracks the relationship between note vault proliferation and actual knowledge clarity
;; Measures productivity theater vs. real insight generation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-vaults uint u0)
(define-data-var total-insights uint u0)

;; Data Maps
(define-map user-profiles
  principal
  {
    vault-count: uint,
    insight-count: uint,
    app-switches: uint,
    clarity-score: uint,
    last-updated: uint,
    active: bool
  }
)

(define-map vault-registry
  { user: principal, vault-id: uint }
  {
    vault-name: (string-ascii 64),
    creation-time: uint,
    note-count: uint,
    last-access: uint,
    vault-type: (string-ascii 32)
  }
)

(define-map insight-records
  { user: principal, insight-id: uint }
  {
    insight-description: (string-ascii 256),
    apps-switched: uint,
    time-to-capture: uint,
    timestamp: uint,
    value-score: uint
  }
)

(define-map daily-metrics
  { user: principal, day: uint }
  {
    switches-today: uint,
    insights-today: uint,
    efficiency-ratio: uint
  }
)

;; Public Functions

;; Register a new user profile
(define-public (register-user)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? user-profiles caller)) err-already-exists)
    (map-set user-profiles caller {
      vault-count: u0,
      insight-count: u0,
      app-switches: u0,
      clarity-score: u100,
      last-updated: stacks-block-height,
      active: true
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

;; Add a new vault to user's collection
(define-public (add-vault (vault-name (string-ascii 64)) (vault-type (string-ascii 32)))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? user-profiles caller) err-not-found))
      (new-vault-id (get vault-count user-data))
    )
    (asserts! (> (len vault-name) u0) err-invalid-input)
    (map-set vault-registry
      { user: caller, vault-id: new-vault-id }
      {
        vault-name: vault-name,
        creation-time: stacks-block-height,
        note-count: u0,
        last-access: stacks-block-height,
        vault-type: vault-type
      }
    )
    (map-set user-profiles caller (merge user-data {
      vault-count: (+ new-vault-id u1),
      last-updated: stacks-block-height
    }))
    (var-set total-vaults (+ (var-get total-vaults) u1))
    (ok new-vault-id)
  )
)

;; Record a captured insight
(define-public (record-insight
  (description (string-ascii 256))
  (apps-switched uint)
  (time-to-capture uint)
  (value-score uint))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? user-profiles caller) err-not-found))
      (new-insight-id (get insight-count user-data))
      (new-switch-count (+ (get app-switches user-data) apps-switched))
    )
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (<= value-score u100) err-invalid-input)
    (map-set insight-records
      { user: caller, insight-id: new-insight-id }
      {
        insight-description: description,
        apps-switched: apps-switched,
        time-to-capture: time-to-capture,
        timestamp: stacks-block-height,
        value-score: value-score
      }
    )
    (map-set user-profiles caller (merge user-data {
      insight-count: (+ new-insight-id u1),
      app-switches: new-switch-count,
      last-updated: stacks-block-height
    }))
    (var-set total-insights (+ (var-get total-insights) u1))
    (ok new-insight-id)
  )
)

;; Update vault activity
(define-public (update-vault-activity (vault-id uint) (note-count uint))
  (let
    (
      (caller tx-sender)
      (vault-data (unwrap! (map-get? vault-registry { user: caller, vault-id: vault-id }) err-not-found))
    )
    (map-set vault-registry
      { user: caller, vault-id: vault-id }
      (merge vault-data {
        note-count: note-count,
        last-access: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Calculate and update clarity score
(define-public (update-clarity-score)
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? user-profiles caller) err-not-found))
      (vault-count (get vault-count user-data))
      (insight-count (get insight-count user-data))
      (app-switches (get app-switches user-data))
      (new-score (calculate-clarity-ratio vault-count insight-count app-switches))
    )
    (map-set user-profiles caller (merge user-data {
      clarity-score: new-score,
      last-updated: stacks-block-height
    }))
    (ok new-score)
  )
)

;; Record daily metrics
(define-public (record-daily-metrics (day uint) (switches uint) (insights uint))
  (let
    (
      (caller tx-sender)
      (efficiency (if (> switches u0) (/ (* insights u100) switches) u0))
    )
    (map-set daily-metrics
      { user: caller, day: day }
      {
        switches-today: switches,
        insights-today: insights,
        efficiency-ratio: efficiency
      }
    )
    (ok efficiency)
  )
)

;; Deactivate user account
(define-public (deactivate-account)
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? user-profiles caller) err-not-found))
    )
    (map-set user-profiles caller (merge user-data { active: false }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

;; Get vault details
(define-read-only (get-vault-info (user principal) (vault-id uint))
  (map-get? vault-registry { user: user, vault-id: vault-id })
)

;; Get insight record
(define-read-only (get-insight-record (user principal) (insight-id uint))
  (map-get? insight-records { user: user, insight-id: insight-id })
)

;; Get daily metrics
(define-read-only (get-daily-metrics (user principal) (day uint))
  (map-get? daily-metrics { user: user, day: day })
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-users: (var-get total-users),
    total-vaults: (var-get total-vaults),
    total-insights: (var-get total-insights),
    avg-vaults-per-user: (if (> (var-get total-users) u0)
      (/ (var-get total-vaults) (var-get total-users))
      u0
    ),
    avg-insights-per-user: (if (> (var-get total-users) u0)
      (/ (var-get total-insights) (var-get total-users))
      u0
    )
  }
)

;; Private Functions

;; Calculate clarity ratio based on vaults, insights, and switches
(define-private (calculate-clarity-ratio (vaults uint) (insights uint) (switches uint))
  (let
    (
      (base-score u100)
      (vault-penalty (if (> vaults u5) (* (- vaults u5) u2) u0))
      (insight-bonus (if (> insights u0) (* insights u5) u0))
      (switch-penalty (if (> switches u50) (/ (- switches u50) u10) u0))
      (raw-score (+ (- base-score vault-penalty switch-penalty) insight-bonus))
    )
    (if (> raw-score u200) u200
      (if (< raw-score u0) u0 raw-score)
    )
  )
)

;; Get efficiency rating
(define-read-only (get-efficiency-rating (user principal))
  (let
    (
      (user-data (unwrap! (map-get? user-profiles user) err-not-found))
      (vault-count (get vault-count user-data))
      (insight-count (get insight-count user-data))
    )
    (ok
      (if (is-eq vault-count u0)
        "unrated"
        (if (> insight-count (* vault-count u3))
          "excellent"
          (if (> insight-count vault-count)
            "good"
            (if (> insight-count (/ vault-count u2))
              "moderate"
              "poor"
            )
          )
        )
      )
    )
  )
)

;; Check if user is productive
(define-read-only (is-productive-user (user principal))
  (let
    (
      (user-data (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (ok (>= (get clarity-score user-data) u75))
  )
)

;; title: tool-hoarding-to-clarity-ratio
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


