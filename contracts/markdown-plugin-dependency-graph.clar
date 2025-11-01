;; markdown-plugin-dependency-graph
;; Maps the plugin ecosystem complexity required for basic markdown writing tasks
;; Tracks plugin dependencies, setup overhead, and writing efficiency

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-dependency-limit (err u205))

;; Maximum plugins allowed per task
(define-constant max-plugins-per-task u50)

;; Data Variables
(define-data-var total-writers uint u0)
(define-data-var total-plugins-tracked uint u0)
(define-data-var total-writing-sessions uint u0)
(define-data-var global-complexity-score uint u0)

;; Data Maps

;; Writer profiles tracking their plugin usage
(define-map writer-profiles
  principal
  {
    total-plugins: uint,
    active-plugins: uint,
    writing-sessions: uint,
    setup-time-total: uint,
    writing-time-total: uint,
    complexity-score: uint,
    last-session: uint,
    registered: bool
  }
)

;; Plugin registry with metadata
(define-map plugin-registry
  { writer: principal, plugin-id: uint }
  {
    plugin-name: (string-ascii 64),
    plugin-category: (string-ascii 32),
    activation-time: uint,
    usage-count: uint,
    is-essential: bool,
    last-used: uint
  }
)

;; Writing task records
(define-map writing-tasks
  { writer: principal, task-id: uint }
  {
    task-description: (string-ascii 256),
    plugins-required: uint,
    setup-time: uint,
    actual-writing-time: uint,
    sentence-count: uint,
    timestamp: uint,
    efficiency-score: uint
  }
)

;; Plugin dependency chains
(define-map plugin-dependencies
  { writer: principal, plugin-id: uint, dependency-index: uint }
  {
    depends-on-plugin-id: uint,
    dependency-type: (string-ascii 32),
    is-critical: bool
  }
)

;; Session analytics
(define-map session-analytics
  { writer: principal, session-id: uint }
  {
    plugins-activated: uint,
    setup-duration: uint,
    writing-duration: uint,
    words-written: uint,
    interruptions: uint,
    session-date: uint
  }
)

;; Complexity benchmarks
(define-map complexity-benchmarks
  { writer: principal, benchmark-id: uint }
  {
    baseline-plugins: uint,
    current-plugins: uint,
    productivity-delta: int,
    recorded-at: uint
  }
)

;; Public Functions

;; Register as a writer
(define-public (register-writer)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? writer-profiles caller)) err-already-exists)
    (map-set writer-profiles caller {
      total-plugins: u0,
      active-plugins: u0,
      writing-sessions: u0,
      setup-time-total: u0,
      writing-time-total: u0,
      complexity-score: u0,
      last-session: u0,
      registered: true
    })
    (var-set total-writers (+ (var-get total-writers) u1))
    (ok true)
  )
)

;; Add a plugin to writer's arsenal
(define-public (add-plugin
  (plugin-name (string-ascii 64))
  (category (string-ascii 32))
  (is-essential bool))
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
      (new-plugin-id (get total-plugins writer-data))
    )
    (asserts! (> (len plugin-name) u0) err-invalid-input)
    (asserts! (< new-plugin-id max-plugins-per-task) err-dependency-limit)
    (map-set plugin-registry
      { writer: caller, plugin-id: new-plugin-id }
      {
        plugin-name: plugin-name,
        plugin-category: category,
        activation-time: stacks-block-height,
        usage-count: u0,
        is-essential: is-essential,
        last-used: stacks-block-height
      }
    )
    (map-set writer-profiles caller (merge writer-data {
      total-plugins: (+ new-plugin-id u1),
      active-plugins: (+ (get active-plugins writer-data) u1)
    }))
    (var-set total-plugins-tracked (+ (var-get total-plugins-tracked) u1))
    (ok new-plugin-id)
  )
)

;; Record a writing task
(define-public (record-writing-task
  (description (string-ascii 256))
  (plugins-required uint)
  (setup-time uint)
  (writing-time uint)
  (sentence-count uint))
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
      (new-task-id (get writing-sessions writer-data))
      (efficiency (calculate-task-efficiency setup-time writing-time sentence-count))
    )
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> sentence-count u0) err-invalid-input)
    (map-set writing-tasks
      { writer: caller, task-id: new-task-id }
      {
        task-description: description,
        plugins-required: plugins-required,
        setup-time: setup-time,
        actual-writing-time: writing-time,
        sentence-count: sentence-count,
        timestamp: stacks-block-height,
        efficiency-score: efficiency
      }
    )
    (map-set writer-profiles caller (merge writer-data {
      writing-sessions: (+ new-task-id u1),
      setup-time-total: (+ (get setup-time-total writer-data) setup-time),
      writing-time-total: (+ (get writing-time-total writer-data) writing-time),
      last-session: stacks-block-height
    }))
    (var-set total-writing-sessions (+ (var-get total-writing-sessions) u1))
    (ok new-task-id)
  )
)

;; Add plugin dependency
(define-public (add-plugin-dependency
  (plugin-id uint)
  (depends-on uint)
  (dependency-type (string-ascii 32))
  (is-critical bool))
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
      (plugin-data (unwrap! (map-get? plugin-registry { writer: caller, plugin-id: plugin-id }) err-not-found))
    )
    (asserts! (< depends-on (get total-plugins writer-data)) err-invalid-input)
    (map-set plugin-dependencies
      { writer: caller, plugin-id: plugin-id, dependency-index: u0 }
      {
        depends-on-plugin-id: depends-on,
        dependency-type: dependency-type,
        is-critical: is-critical
      }
    )
    (ok true)
  )
)

;; Record session analytics
(define-public (record-session
  (plugins-activated uint)
  (setup-duration uint)
  (writing-duration uint)
  (words-written uint)
  (interruptions uint))
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
      (session-id (get writing-sessions writer-data))
    )
    (map-set session-analytics
      { writer: caller, session-id: session-id }
      {
        plugins-activated: plugins-activated,
        setup-duration: setup-duration,
        writing-duration: writing-duration,
        words-written: words-written,
        interruptions: interruptions,
        session-date: stacks-block-height
      }
    )
    (ok session-id)
  )
)

;; Update plugin usage
(define-public (increment-plugin-usage (plugin-id uint))
  (let
    (
      (caller tx-sender)
      (plugin-data (unwrap! (map-get? plugin-registry { writer: caller, plugin-id: plugin-id }) err-not-found))
    )
    (map-set plugin-registry
      { writer: caller, plugin-id: plugin-id }
      (merge plugin-data {
        usage-count: (+ (get usage-count plugin-data) u1),
        last-used: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Calculate and update complexity score
(define-public (update-complexity-score)
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
      (total-plugins (get total-plugins writer-data))
      (setup-time (get setup-time-total writer-data))
      (writing-time (get writing-time-total writer-data))
      (new-score (calculate-complexity-score total-plugins setup-time writing-time))
    )
    (map-set writer-profiles caller (merge writer-data {
      complexity-score: new-score
    }))
    (ok new-score)
  )
)

;; Record complexity benchmark
(define-public (record-benchmark (baseline-plugins uint) (current-plugins uint) (productivity-delta int))
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
      (benchmark-id (get writing-sessions writer-data))
    )
    (map-set complexity-benchmarks
      { writer: caller, benchmark-id: benchmark-id }
      {
        baseline-plugins: baseline-plugins,
        current-plugins: current-plugins,
        productivity-delta: productivity-delta,
        recorded-at: stacks-block-height
      }
    )
    (ok benchmark-id)
  )
)

;; Deactivate plugin
(define-public (deactivate-plugin (plugin-id uint))
  (let
    (
      (caller tx-sender)
      (writer-data (unwrap! (map-get? writer-profiles caller) err-not-found))
    )
    (asserts! (> (get active-plugins writer-data) u0) err-invalid-input)
    (map-set writer-profiles caller (merge writer-data {
      active-plugins: (- (get active-plugins writer-data) u1)
    }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get writer profile
(define-read-only (get-writer-profile (writer principal))
  (map-get? writer-profiles writer)
)

;; Get plugin info
(define-read-only (get-plugin-info (writer principal) (plugin-id uint))
  (map-get? plugin-registry { writer: writer, plugin-id: plugin-id })
)

;; Get writing task
(define-read-only (get-writing-task (writer principal) (task-id uint))
  (map-get? writing-tasks { writer: writer, task-id: task-id })
)

;; Get session analytics
(define-read-only (get-session-analytics (writer principal) (session-id uint))
  (map-get? session-analytics { writer: writer, session-id: session-id })
)

;; Get plugin dependency
(define-read-only (get-plugin-dependency (writer principal) (plugin-id uint) (dependency-index uint))
  (map-get? plugin-dependencies { writer: writer, plugin-id: plugin-id, dependency-index: dependency-index })
)

;; Get complexity benchmark
(define-read-only (get-complexity-benchmark (writer principal) (benchmark-id uint))
  (map-get? complexity-benchmarks { writer: writer, benchmark-id: benchmark-id })
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-writers: (var-get total-writers),
    total-plugins-tracked: (var-get total-plugins-tracked),
    total-writing-sessions: (var-get total-writing-sessions),
    avg-plugins-per-writer: (if (> (var-get total-writers) u0)
      (/ (var-get total-plugins-tracked) (var-get total-writers))
      u0
    )
  }
)

;; Get setup overhead ratio
(define-read-only (get-setup-overhead-ratio (writer principal))
  (let
    (
      (writer-data (unwrap! (map-get? writer-profiles writer) err-not-found))
      (setup-time (get setup-time-total writer-data))
      (writing-time (get writing-time-total writer-data))
      (total-time (+ setup-time writing-time))
    )
    (ok
      (if (> total-time u0)
        (/ (* setup-time u100) total-time)
        u0
      )
    )
  )
)

;; Private Functions

;; Calculate task efficiency
(define-private (calculate-task-efficiency (setup-time uint) (writing-time uint) (sentences uint))
  (let
    (
      (total-time (+ setup-time writing-time))
      (time-per-sentence (if (> sentences u0) (/ total-time sentences) u0))
      (setup-ratio (if (> total-time u0) (/ (* setup-time u100) total-time) u0))
    )
    (if (< setup-ratio u20)
      u100
      (if (< setup-ratio u50)
        u75
        (if (< setup-ratio u80)
          u50
          u25
        )
      )
    )
  )
)

;; Calculate complexity score
(define-private (calculate-complexity-score (plugins uint) (setup-time uint) (writing-time uint))
  (let
    (
      (plugin-penalty (* plugins u2))
      (time-ratio (if (> writing-time u0)
        (/ (* setup-time u100) writing-time)
        u100
      ))
      (base-score u100)
    )
    (if (> (+ plugin-penalty time-ratio) base-score)
      u0
      (- base-score (+ plugin-penalty (/ time-ratio u10)))
    )
  )
)

;; Check if writer is efficient
(define-read-only (is-efficient-writer (writer principal))
  (let
    (
      (writer-data (unwrap! (map-get? writer-profiles writer) err-not-found))
      (complexity (get complexity-score writer-data))
    )
    (ok (>= complexity u70))
  )
)

;; Get plugin density (plugins per sentence)
(define-read-only (get-plugin-density (writer principal) (task-id uint))
  (let
    (
      (task-data (unwrap! (map-get? writing-tasks { writer: writer, task-id: task-id }) err-not-found))
      (plugins (get plugins-required task-data))
      (sentences (get sentence-count task-data))
    )
    (ok
      (if (> sentences u0)
        (/ (* plugins u100) sentences)
        u0
      )
    )
  )
)

;; title: markdown-plugin-dependency-graph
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


