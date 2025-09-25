
;; title: neural-dream-interpreter
;; version: 1.0.0
;; summary: Brain imaging technology that decodes musical patterns from dream states
;; description: Smart contract for capturing, analyzing, and translating dream melodies into clarinet compositions

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-DREAM-SESSION (err u101))
(define-constant ERR-DREAM-NOT-FOUND (err u102))
(define-constant ERR-INVALID-PATTERN (err u103))
(define-constant ERR-COMPOSITION-EXISTS (err u104))
(define-constant ERR-INSUFFICIENT-QUALITY (err u105))
(define-constant MIN-PATTERN-QUALITY u50)
(define-constant MAX-DREAM-DURATION u480) ;; 8 hours in minutes
(define-constant NOTATION-SCALE-COUNT u12) ;; 12-tone chromatic scale

;; data vars
(define-data-var next-dream-id uint u1)
(define-data-var next-composition-id uint u1)
(define-data-var total-dreams-processed uint u0)
(define-data-var total-successful-translations uint u0)
(define-data-var system-active bool true)

;; data maps
(define-map dream-sessions
  uint ;; dream-id
  {
    user: principal,
    start-time: uint,
    duration: uint,
    rem-phases: uint,
    brain-wave-intensity: uint,
    musical-pattern-detected: bool,
    processing-complete: bool,
    timestamp: uint
  }
)

(define-map musical-patterns
  uint ;; dream-id
  {
    frequency-data: (list 100 uint),
    rhythm-patterns: (list 50 uint),
    tonal-structure: (list 12 uint),
    pattern-quality: uint,
    coherence-score: uint,
    dream-intensity: uint
  }
)

(define-map dream-compositions
  uint ;; composition-id
  {
    dream-id: uint,
    user: principal,
    title: (string-ascii 50),
    notation-data: (list 200 uint),
    key-signature: uint,
    time-signature: (tuple (numerator uint) (denominator uint)),
    tempo: uint,
    quality-score: uint,
    creation-timestamp: uint,
    clarinet-optimized: bool
  }
)

(define-map user-dream-stats
  principal
  {
    total-dreams: uint,
    successful-compositions: uint,
    average-quality: uint,
    best-quality-score: uint,
    last-session-time: uint,
    creativity-enhancement-level: uint
  }
)

;; public functions

;; Initialize a new dream recording session
(define-public (start-dream-session (duration uint) (expected-rem-phases uint))
  (let (
    (dream-id (var-get next-dream-id))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (asserts! (var-get system-active) ERR-NOT-AUTHORIZED)
    (asserts! (<= duration MAX-DREAM-DURATION) ERR-INVALID-DREAM-SESSION)
    (asserts! (> expected-rem-phases u0) ERR-INVALID-DREAM-SESSION)
    
    (map-set dream-sessions dream-id {
      user: tx-sender,
      start-time: current-time,
      duration: duration,
      rem-phases: expected-rem-phases,
      brain-wave-intensity: u0,
      musical-pattern-detected: false,
      processing-complete: false,
      timestamp: current-time
    })
    
    (var-set next-dream-id (+ dream-id u1))
    (var-set total-dreams-processed (+ (var-get total-dreams-processed) u1))
    
    (ok dream-id)
  )
)

;; Process and analyze dream patterns
(define-public (analyze-dream-patterns 
  (dream-id uint) 
  (frequency-data (list 100 uint))
  (rhythm-patterns (list 50 uint))
  (tonal-structure (list 12 uint))
  (brain-wave-intensity uint)
)
  (let (
    (dream-session (unwrap! (map-get? dream-sessions dream-id) ERR-DREAM-NOT-FOUND))
    (pattern-quality (calculate-pattern-quality frequency-data rhythm-patterns tonal-structure))
    (coherence-score (calculate-coherence-score tonal-structure brain-wave-intensity))
  )
    (asserts! (is-eq (get user dream-session) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get processing-complete dream-session)) ERR-INVALID-DREAM-SESSION)
    (asserts! (>= pattern-quality MIN-PATTERN-QUALITY) ERR-INSUFFICIENT-QUALITY)
    
    ;; Update dream session with brain wave intensity
    (map-set dream-sessions dream-id
      (merge dream-session {
        brain-wave-intensity: brain-wave-intensity,
        musical-pattern-detected: true
      })
    )
    
    ;; Store musical pattern data
    (map-set musical-patterns dream-id {
      frequency-data: frequency-data,
      rhythm-patterns: rhythm-patterns,
      tonal-structure: tonal-structure,
      pattern-quality: pattern-quality,
      coherence-score: coherence-score,
      dream-intensity: brain-wave-intensity
    })
    
    (ok pattern-quality)
  )
)

;; Generate musical composition from dream patterns
(define-public (generate-composition 
  (dream-id uint)
  (title (string-ascii 50))
  (key-signature uint)
  (tempo uint)
)
  (let (
    (dream-session (unwrap! (map-get? dream-sessions dream-id) ERR-DREAM-NOT-FOUND))
    (pattern-data (unwrap! (map-get? musical-patterns dream-id) ERR-INVALID-PATTERN))
    (composition-id (var-get next-composition-id))
    (notation-data (generate-notation-from-patterns 
      (get frequency-data pattern-data)
      (get rhythm-patterns pattern-data)
      (get tonal-structure pattern-data)
    ))
    (quality-score (get pattern-quality pattern-data))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (asserts! (is-eq (get user dream-session) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get musical-pattern-detected dream-session) ERR-INVALID-PATTERN)
    (asserts! (< key-signature NOTATION-SCALE-COUNT) ERR-INVALID-PATTERN)
    (asserts! (> tempo u0) ERR-INVALID-PATTERN)
    
    ;; Create composition record
    (map-set dream-compositions composition-id {
      dream-id: dream-id,
      user: tx-sender,
      title: title,
      notation-data: notation-data,
      key-signature: key-signature,
      time-signature: {numerator: u4, denominator: u4}, ;; Default 4/4 time
      tempo: tempo,
      quality-score: quality-score,
      creation-timestamp: current-time,
      clarinet-optimized: true
    })
    
    ;; Mark dream session as complete
    (map-set dream-sessions dream-id
      (merge dream-session {processing-complete: true})
    )
    
    ;; Update user statistics
    (update-user-stats tx-sender quality-score)
    
    (var-set next-composition-id (+ composition-id u1))
    (var-set total-successful-translations (+ (var-get total-successful-translations) u1))
    
    (ok composition-id)
  )
)

;; Update user creativity statistics
(define-private (update-user-stats (user principal) (quality-score uint))
  (let (
    (current-stats (default-to 
      {total-dreams: u0, successful-compositions: u0, average-quality: u0, 
       best-quality-score: u0, last-session-time: u0, creativity-enhancement-level: u1}
      (map-get? user-dream-stats user)
    ))
    (new-total (+ (get successful-compositions current-stats) u1))
    (new-average (/ (+ (* (get average-quality current-stats) (get successful-compositions current-stats)) quality-score) new-total))
    (new-best (if (> quality-score (get best-quality-score current-stats)) quality-score (get best-quality-score current-stats)))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (map-set user-dream-stats user
      (merge current-stats {
        successful-compositions: new-total,
        average-quality: new-average,
        best-quality-score: new-best,
        last-session-time: current-time
      })
    )
    true
  )
)

;; read only functions

;; Get dream session details
(define-read-only (get-dream-session (dream-id uint))
  (map-get? dream-sessions dream-id)
)

;; Get musical patterns from dream
(define-read-only (get-musical-patterns (dream-id uint))
  (map-get? musical-patterns dream-id)
)

;; Get composition details
(define-read-only (get-composition (composition-id uint))
  (map-get? dream-compositions composition-id)
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-dream-stats user)
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-dreams-processed: (var-get total-dreams-processed),
    total-successful-translations: (var-get total-successful-translations),
    success-rate: (if (> (var-get total-dreams-processed) u0)
      (/ (* (var-get total-successful-translations) u100) (var-get total-dreams-processed))
      u0
    ),
    system-active: (var-get system-active)
  }
)

;; private functions

;; Calculate pattern quality based on musical characteristics
(define-private (calculate-pattern-quality 
  (frequency-data (list 100 uint))
  (rhythm-patterns (list 50 uint))
  (tonal-structure (list 12 uint))
)
  (let (
    (freq-complexity (fold + frequency-data u0))
    (rhythm-consistency (calculate-rhythm-consistency rhythm-patterns))
    (tonal-harmony (calculate-tonal-harmony tonal-structure))
  )
    ;; Normalize to 0-100 scale
    (/ (+ (/ freq-complexity u100) rhythm-consistency tonal-harmony) u3)
  )
)

;; Calculate coherence score based on tonal structure and brain activity
(define-private (calculate-coherence-score (tonal-structure (list 12 uint)) (brain-intensity uint))
  (let (
    (tonal-sum (fold + tonal-structure u0))
    (coherence-factor (if (> brain-intensity u50) u2 u1))
  )
    (* (/ tonal-sum u12) coherence-factor)
  )
)

;; Calculate rhythm consistency
(define-private (calculate-rhythm-consistency (rhythm-patterns (list 50 uint)))
  (let (
    (pattern-sum (fold + rhythm-patterns u0))
    (pattern-length (len rhythm-patterns))
  )
    (if (> pattern-length u0)
      (/ (* pattern-sum u100) (* pattern-length u255)) ;; Normalize by max uint8 value
      u0
    )
  )
)

;; Calculate tonal harmony score
(define-private (calculate-tonal-harmony (tonal-structure (list 12 uint)))
  (let (
    (major-chord-presence (+ (unwrap-panic (element-at tonal-structure u0)) ;; C
                            (unwrap-panic (element-at tonal-structure u4)) ;; E
                            (unwrap-panic (element-at tonal-structure u7)))) ;; G
    (total-presence (fold + tonal-structure u0))
  )
    (if (> total-presence u0)
      (/ (* major-chord-presence u100) total-presence)
      u0
    )
  )
)

;; Generate musical notation from patterns
(define-private (generate-notation-from-patterns 
  (frequency-data (list 100 uint))
  (rhythm-patterns (list 50 uint))
  (tonal-structure (list 12 uint))
)
  ;; Simplified notation generation - converts patterns to MIDI-like values
  (let (
    (base-notes (map scale-to-clarinet-range (default-to (list) (slice? frequency-data u0 u50))))
    (rhythmic-notes (map apply-rhythm-to-notes (default-to (list) (slice? rhythm-patterns u0 u25))))
  )
    (default-to (list) (as-max-len? (concat base-notes rhythmic-notes) u200))
  )
)

;; Scale frequency to clarinet range (MIDI 50-94)
(define-private (scale-to-clarinet-range (freq uint))
  (+ u50 (mod freq u44))
)

;; Apply rhythmic patterns to note values
(define-private (apply-rhythm-to-notes (rhythm uint))
  (+ u60 (mod rhythm u34)) ;; Base note C4 + variation
)

