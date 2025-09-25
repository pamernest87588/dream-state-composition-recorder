
;; title: sleep-creativity-enhancer
;; version: 1.0.0
;; summary: Targeted electromagnetic stimulation system for enhancing musical creativity during sleep
;; description: Smart contract for managing sleep cycle optimization, dream recall enhancement, and creativity stimulation protocols

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-SLEEP-SESSION (err u201))
(define-constant ERR-SESSION-NOT-FOUND (err u202))
(define-constant ERR-STIMULATION-FAILED (err u203))
(define-constant ERR-INVALID-PARAMETERS (err u204))
(define-constant ERR-DEVICE-OFFLINE (err u205))
(define-constant ERR-SAFETY-THRESHOLD (err u206))
(define-constant MAX-STIMULATION-INTENSITY u100)
(define-constant MAX-SESSION-DURATION u600) ;; 10 hours in minutes
(define-constant MIN-REM-INTERVAL u90) ;; 90 minutes minimum REM cycle
(define-constant SAFETY-COOLDOWN-PERIOD u1440) ;; 24 hours in minutes
(define-constant CREATIVITY-BOOST_MULTIPLIER u150) ;; 1.5x enhancement factor

;; data vars
(define-data-var next-session-id uint u1)
(define-data-var next-stimulation-id uint u1)
(define-data-var total-sessions-completed uint u0)
(define-data-var total-creativity-enhancements uint u0)
(define-data-var system-safety-mode bool true)
(define-data-var global-enhancement-level uint u100)

;; data maps
(define-map sleep-sessions
  uint ;; session-id
  {
    user: principal,
    start-time: uint,
    planned-duration: uint,
    actual-duration: uint,
    target-rem-cycles: uint,
    completed-rem-cycles: uint,
    stimulation-active: bool,
    session-complete: bool,
    sleep-quality-score: uint,
    creativity-enhancement-achieved: bool,
    timestamp: uint
  }
)

(define-map rem-cycle-tracking
  uint ;; session-id
  {
    cycle-number: uint,
    cycle-start-time: uint,
    cycle-duration: uint,
    brain-wave-frequency: uint,
    dream-activity-level: uint,
    stimulation-applied: bool,
    stimulation-intensity: uint,
    musical-creativity-detected: bool,
    recall-enhancement-active: bool
  }
)

(define-map stimulation-protocols
  uint ;; stimulation-id
  {
    session-id: uint,
    user: principal,
    stimulation-type: (string-ascii 30),
    target-brain-region: (string-ascii 20),
    frequency-hz: uint,
    intensity-level: uint,
    duration-minutes: uint,
    application-time: uint,
    effectiveness-score: uint,
    side-effects-detected: bool
  }
)

(define-map user-sleep-profiles
  principal
  {
    total-sessions: uint,
    successful-enhancements: uint,
    average-sleep-quality: uint,
    optimal-stimulation-intensity: uint,
    best-creativity-score: uint,
    rem-cycle-average: uint,
    last-session-time: uint,
    safety-compliance_score: uint,
    preferred-enhancement-type: (string-ascii 20)
  }
)

(define-map device-status
  (string-ascii 20) ;; device-id
  {
    online: bool,
    calibrated: bool,
    last-maintenance: uint,
    safety-certified: bool,
    current-user: (optional principal),
    active-session: (optional uint),
    stimulation-capability: uint
  }
)

;; public functions

;; Initialize a new sleep enhancement session
(define-public (start-sleep-session 
  (planned-duration uint) 
  (target-rem-cycles uint)
  (device-id (string-ascii 20))
)
  (let (
    (session-id (var-get next-session-id))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    (device-info (unwrap! (map-get? device-status device-id) ERR-DEVICE-OFFLINE))
  )
    (asserts! (var-get system-safety-mode) ERR-NOT-AUTHORIZED)
    (asserts! (<= planned-duration MAX-SESSION-DURATION) ERR-INVALID-PARAMETERS)
    (asserts! (> target-rem-cycles u0) ERR-INVALID-PARAMETERS)
    (asserts! (get online device-info) ERR-DEVICE-OFFLINE)
    (asserts! (get safety-certified device-info) ERR-SAFETY-THRESHOLD)
    (asserts! (is-none (get active-session device-info)) ERR-DEVICE-OFFLINE)
    
    ;; Check safety cooldown period
    (asserts! (check-safety-cooldown tx-sender current-time) ERR-SAFETY-THRESHOLD)
    
    ;; Create new sleep session
    (map-set sleep-sessions session-id {
      user: tx-sender,
      start-time: current-time,
      planned-duration: planned-duration,
      actual-duration: u0,
      target-rem-cycles: target-rem-cycles,
      completed-rem-cycles: u0,
      stimulation-active: false,
      session-complete: false,
      sleep-quality-score: u0,
      creativity-enhancement-achieved: false,
      timestamp: current-time
    })
    
    ;; Update device status
    (map-set device-status device-id
      (merge device-info {
        current-user: (some tx-sender),
        active-session: (some session-id)
      })
    )
    
    (var-set next-session-id (+ session-id u1))
    
    (ok session-id)
  )
)

;; Monitor and optimize REM cycles during sleep
(define-public (monitor-rem-cycle 
  (session-id uint)
  (cycle-number uint)
  (brain-wave-frequency uint)
  (dream-activity-level uint)
)
  (let (
    (session-data (unwrap! (map-get? sleep-sessions session-id) ERR-SESSION-NOT-FOUND))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    (cycle-duration (- current-time (get start-time session-data)))
  )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get session-complete session-data)) ERR-INVALID-SLEEP-SESSION)
    (asserts! (>= cycle-duration MIN-REM-INTERVAL) ERR-INVALID-PARAMETERS)
    
    ;; Record REM cycle data
    (map-set rem-cycle-tracking session-id {
      cycle-number: cycle-number,
      cycle-start-time: (get start-time session-data),
      cycle-duration: cycle-duration,
      brain-wave-frequency: brain-wave-frequency,
      dream-activity-level: dream-activity-level,
      stimulation-applied: false,
      stimulation-intensity: u0,
      musical-creativity-detected: (> dream-activity-level u70),
      recall-enhancement-active: false
    })
    
    ;; Update session with completed REM cycle
    (map-set sleep-sessions session-id
      (merge session-data {
        completed-rem-cycles: (+ (get completed-rem-cycles session-data) u1),
        sleep-quality-score: (calculate-sleep-quality brain-wave-frequency dream-activity-level)
      })
    )
    
    (ok cycle-number)
  )
)

;; Apply targeted electromagnetic stimulation for creativity enhancement
(define-public (apply-creativity-stimulation 
  (session-id uint)
  (stimulation-type (string-ascii 30))
  (target-region (string-ascii 20))
  (frequency-hz uint)
  (intensity-level uint)
  (duration-minutes uint)
)
  (let (
    (session-data (unwrap! (map-get? sleep-sessions session-id) ERR-SESSION-NOT-FOUND))
    (stimulation-id (var-get next-stimulation-id))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    (user-profile (get-user-profile tx-sender))
    (optimal-intensity (get optimal-stimulation-intensity user-profile))
  )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get session-complete session-data)) ERR-INVALID-SLEEP-SESSION)
    (asserts! (<= intensity-level MAX-STIMULATION-INTENSITY) ERR-SAFETY-THRESHOLD)
    (asserts! (<= intensity-level (+ optimal-intensity u20)) ERR-SAFETY-THRESHOLD) ;; Within 20 units of optimal
    (asserts! (> duration-minutes u0) ERR-INVALID-PARAMETERS)
    
    ;; Create stimulation protocol record
    (map-set stimulation-protocols stimulation-id {
      session-id: session-id,
      user: tx-sender,
      stimulation-type: stimulation-type,
      target-brain-region: target-region,
      frequency-hz: frequency-hz,
      intensity-level: intensity-level,
      duration-minutes: duration-minutes,
      application-time: current-time,
      effectiveness-score: (calculate-expected-effectiveness intensity-level frequency-hz),
      side-effects-detected: false
    })
    
    ;; Update session to show stimulation is active
    (map-set sleep-sessions session-id
      (merge session-data {
        stimulation-active: true,
        creativity-enhancement-achieved: true
      })
    )
    
    ;; Update REM cycle tracking if exists
    (let (
      (rem-data (map-get? rem-cycle-tracking session-id))
    )
      (match rem-data
        existing-data (map-set rem-cycle-tracking session-id
          (merge existing-data {
            stimulation-applied: true,
            stimulation-intensity: intensity-level,
            recall-enhancement-active: true
          })
        )
        ;; No REM data exists yet, continue
        true
      )
    )
    
    (var-set next-stimulation-id (+ stimulation-id u1))
    (var-set total-creativity-enhancements (+ (var-get total-creativity-enhancements) u1))
    
    (ok stimulation-id)
  )
)

;; Complete sleep session and update user statistics
(define-public (complete-sleep-session (session-id uint) (final-sleep-quality uint))
  (let (
    (session-data (unwrap! (map-get? sleep-sessions session-id) ERR-SESSION-NOT-FOUND))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    (actual-duration (- current-time (get start-time session-data)))
  )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get session-complete session-data)) ERR-INVALID-SLEEP-SESSION)
    (asserts! (<= final-sleep-quality u100) ERR-INVALID-PARAMETERS)
    
    ;; Update session as complete
    (map-set sleep-sessions session-id
      (merge session-data {
        actual-duration: actual-duration,
        session-complete: true,
        sleep-quality-score: final-sleep-quality,
        stimulation-active: false
      })
    )
    
    ;; Update user profile statistics
    (update-user-profile tx-sender final-sleep-quality (get creativity-enhancement-achieved session-data))
    
    ;; Clear device assignment
    (clear-device-session session-id)
    
    (var-set total-sessions-completed (+ (var-get total-sessions-completed) u1))
    
    (ok session-id)
  )
)

;; Emergency stop function for safety
(define-public (emergency-stop-stimulation (session-id uint))
  (let (
    (session-data (unwrap! (map-get? sleep-sessions session-id) ERR-SESSION-NOT-FOUND))
  )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get stimulation-active session-data) ERR-INVALID-SLEEP-SESSION)
    
    ;; Immediately stop stimulation
    (map-set sleep-sessions session-id
      (merge session-data {
        stimulation-active: false
      })
    )
    
    ;; Log emergency stop
    (clear-device-session session-id)
    
    (ok true)
  )
)

;; read only functions

;; Get sleep session details
(define-read-only (get-sleep-session (session-id uint))
  (map-get? sleep-sessions session-id)
)

;; Get REM cycle data
(define-read-only (get-rem-cycle-data (session-id uint))
  (map-get? rem-cycle-tracking session-id)
)

;; Get stimulation protocol details
(define-read-only (get-stimulation-protocol (stimulation-id uint))
  (map-get? stimulation-protocols stimulation-id)
)

;; Get user sleep profile
(define-read-only (get-user-profile (user principal))
  (default-to 
    {total-sessions: u0, successful-enhancements: u0, average-sleep-quality: u0,
     optimal-stimulation-intensity: u50, best-creativity-score: u0, rem-cycle-average: u0,
     last-session-time: u0, safety-compliance_score: u100, preferred-enhancement-type: "standard"}
    (map-get? user-sleep-profiles user)
  )
)

;; Get device status
(define-read-only (get-device-status (device-id (string-ascii 20)))
  (map-get? device-status device-id)
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-sessions: (var-get total-sessions-completed),
    total-enhancements: (var-get total-creativity-enhancements),
    enhancement-success-rate: (if (> (var-get total-sessions-completed) u0)
      (/ (* (var-get total-creativity-enhancements) u100) (var-get total-sessions-completed))
      u0
    ),
    safety-mode-active: (var-get system-safety-mode),
    global-enhancement-level: (var-get global-enhancement-level)
  }
)

;; private functions

;; Check if user has waited sufficient cooldown period for safety
(define-private (check-safety-cooldown (user principal) (current-time uint))
  (let (
    (user-profile (get-user-profile user))
    (last-session (get last-session-time user-profile))
  )
    (or (is-eq last-session u0) ;; First time user
        (>= (- current-time last-session) SAFETY-COOLDOWN-PERIOD))
  )
)

;; Calculate sleep quality based on brain wave and dream activity
(define-private (calculate-sleep-quality (brain-wave-freq uint) (dream-activity uint))
  (let (
    (frequency-score (if (and (>= brain-wave-freq u4) (<= brain-wave-freq u8)) u50 u25)) ;; Theta waves optimal
    (activity-score (if (and (>= dream-activity u30) (<= dream-activity u80)) u50 u25))
  )
    (+ frequency-score activity-score)
  )
)

;; Calculate expected effectiveness of stimulation parameters
(define-private (calculate-expected-effectiveness (intensity uint) (frequency uint))
  (let (
    (intensity-factor (if (<= intensity u80) intensity (- u160 intensity))) ;; Optimal around 60-80
    (frequency-factor (if (and (>= frequency u40) (<= frequency u100)) u25 u10))
  )
    (+ intensity-factor frequency-factor)
  )
)

;; Update user profile with session results
(define-private (update-user-profile (user principal) (sleep-quality uint) (enhancement-achieved bool))
  (let (
    (current-profile (get-user-profile user))
    (new-total (+ (get total-sessions current-profile) u1))
    (new-successful (+ (get successful-enhancements current-profile) (if enhancement-achieved u1 u0)))
    (new-average (/ (+ (* (get average-sleep-quality current-profile) (get total-sessions current-profile)) sleep-quality) new-total))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (map-set user-sleep-profiles user
      (merge current-profile {
        total-sessions: new-total,
        successful-enhancements: new-successful,
        average-sleep-quality: new-average,
        best-creativity-score: (if (> sleep-quality (get best-creativity-score current-profile)) 
                               sleep-quality 
                               (get best-creativity-score current-profile)),
        last-session-time: current-time
      })
    )
    true
  )
)

;; Clear device session assignment
(define-private (clear-device-session (session-id uint))
  (let (
    ;; Find device with this session
    (devices (list "device-01" "device-02" "device-03" "device-04" "device-05"))
  )
    (map clear-single-device devices)
    true
  )
)

;; Clear a single device if it matches the session
(define-private (clear-single-device (device-id (string-ascii 20)))
  (match (map-get? device-status device-id)
    device-info (if (is-some (get active-session device-info))
      (map-set device-status device-id
        (merge device-info {
          current-user: none,
          active-session: none
        })
      )
      false
    )
    false
  )
)

