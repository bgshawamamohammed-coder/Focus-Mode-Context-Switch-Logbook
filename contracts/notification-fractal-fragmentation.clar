;; notification-fractal-fragmentation
;; Measures the attention cost of every ping, ding, and zing
;; Tracks notification-induced interruptions and quantifies their cumulative impact on productivity

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-INTERRUPTION (err u101))
(define-constant ERR-INTERRUPTION-NOT-FOUND (err u102))
(define-constant ERR-INVALID-RECOVERY-TIME (err u103))
(define-constant ERR-INVALID-COST (err u104))
(define-constant ERR-USER-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-TIMESTAMP (err u107))

;; Interruption types
(define-constant INTERRUPTION-TYPE-EMAIL u1)
(define-constant INTERRUPTION-TYPE-CHAT u2)
(define-constant INTERRUPTION-TYPE-PHONE u3)
(define-constant INTERRUPTION-TYPE-SOCIAL u4)
(define-constant INTERRUPTION-TYPE-CALENDAR u5)
(define-constant INTERRUPTION-TYPE-OTHER u6)

;; Data Variables
(define-data-var total-interruptions uint u0)
(define-data-var total-attention-cost uint u0)
(define-data-var global-recovery-sum uint u0)

;; Data Maps
(define-map interruption-records
    uint
    {
        user: principal,
        timestamp: uint,
        interruption-type: uint,
        recovery-time: uint,
        attention-cost: uint,
        source-description: (string-ascii 100),
        resolved: bool
    }
)

(define-map user-statistics
    principal
    {
        total-interruptions: uint,
        cumulative-cost: uint,
        average-recovery: uint,
        last-interruption: uint,
        most-frequent-type: uint
    }
)

(define-map type-statistics
    uint
    {
        count: uint,
        total-cost: uint,
        average-recovery: uint
    }
)

(define-map daily-aggregates
    {user: principal, day: uint}
    {
        interruption-count: uint,
        total-cost: uint,
        peak-hour: uint
    }
)

;; Private Functions
(define-private (calculate-attention-cost (recovery-time uint) (interruption-type uint))
    (let
        (
            (base-cost (* recovery-time u10))
            (type-multiplier (if (is-eq interruption-type INTERRUPTION-TYPE-PHONE)
                u15
                (if (is-eq interruption-type INTERRUPTION-TYPE-CHAT)
                    u12
                    (if (is-eq interruption-type INTERRUPTION-TYPE-EMAIL)
                        u10
                        (if (is-eq interruption-type INTERRUPTION-TYPE-SOCIAL)
                            u14
                            (if (is-eq interruption-type INTERRUPTION-TYPE-CALENDAR)
                                u8
                                u11
                            )
                        )
                    )
                )
            ))
        )
        (/ (* base-cost type-multiplier) u10)
    )
)

(define-private (update-type-statistics (interruption-type uint) (attention-cost uint) (recovery-time uint))
    (let
        (
            (current-stats (default-to 
                {count: u0, total-cost: u0, average-recovery: u0}
                (map-get? type-statistics interruption-type)
            ))
            (new-count (+ (get count current-stats) u1))
            (new-total-cost (+ (get total-cost current-stats) attention-cost))
            (new-recovery-sum (+ (* (get average-recovery current-stats) (get count current-stats)) recovery-time))
            (new-average-recovery (/ new-recovery-sum new-count))
        )
        (map-set type-statistics interruption-type {
            count: new-count,
            total-cost: new-total-cost,
            average-recovery: new-average-recovery
        })
        true
    )
)

(define-private (update-user-statistics (user principal) (attention-cost uint) (recovery-time uint) (interruption-type uint) (timestamp uint))
    (let
        (
            (current-stats (default-to
                {
                    total-interruptions: u0,
                    cumulative-cost: u0,
                    average-recovery: u0,
                    last-interruption: u0,
                    most-frequent-type: INTERRUPTION-TYPE-OTHER
                }
                (map-get? user-statistics user)
            ))
            (new-total (+ (get total-interruptions current-stats) u1))
            (new-cumulative-cost (+ (get cumulative-cost current-stats) attention-cost))
            (recovery-sum (+ (* (get average-recovery current-stats) (get total-interruptions current-stats)) recovery-time))
            (new-average-recovery (/ recovery-sum new-total))
        )
        (map-set user-statistics user {
            total-interruptions: new-total,
            cumulative-cost: new-cumulative-cost,
            average-recovery: new-average-recovery,
            last-interruption: timestamp,
            most-frequent-type: interruption-type
        })
        true
    )
)

(define-private (get-day-from-timestamp (timestamp uint))
    (/ timestamp u86400)
)

(define-private (min-uint (a uint) (b uint))
    (if (< a b) a b)
)

;; Public Functions

;; Log a new interruption event
(define-public (log-interruption 
    (interruption-type uint) 
    (recovery-time uint) 
    (timestamp uint)
    (source-description (string-ascii 100)))
    (let
        (
            (interruption-id (var-get total-interruptions))
            (attention-cost (calculate-attention-cost recovery-time interruption-type))
            (day (get-day-from-timestamp timestamp))
        )
        ;; Validate inputs
        (asserts! (and (>= interruption-type u1) (<= interruption-type u6)) ERR-INVALID-INTERRUPTION)
        (asserts! (> recovery-time u0) ERR-INVALID-RECOVERY-TIME)
        (asserts! (> timestamp u0) ERR-INVALID-TIMESTAMP)
        
        ;; Store interruption record
        (map-set interruption-records interruption-id {
            user: tx-sender,
            timestamp: timestamp,
            interruption-type: interruption-type,
            recovery-time: recovery-time,
            attention-cost: attention-cost,
            source-description: source-description,
            resolved: false
        })
        
        ;; Update statistics
        (update-type-statistics interruption-type attention-cost recovery-time)
        (update-user-statistics tx-sender attention-cost recovery-time interruption-type timestamp)
        
        ;; Update daily aggregates
        (let
            (
                (daily-data (default-to
                    {interruption-count: u0, total-cost: u0, peak-hour: u0}
                    (map-get? daily-aggregates {user: tx-sender, day: day})
                ))
            )
            (map-set daily-aggregates {user: tx-sender, day: day} {
                interruption-count: (+ (get interruption-count daily-data) u1),
                total-cost: (+ (get total-cost daily-data) attention-cost),
                peak-hour: (/ (mod timestamp u86400) u3600)
            })
        )
        
        ;; Update global counters
        (var-set total-interruptions (+ interruption-id u1))
        (var-set total-attention-cost (+ (var-get total-attention-cost) attention-cost))
        (var-set global-recovery-sum (+ (var-get global-recovery-sum) recovery-time))
        
        (ok interruption-id)
    )
)

;; Mark an interruption as resolved
(define-public (resolve-interruption (interruption-id uint))
    (let
        (
            (interruption (unwrap! (map-get? interruption-records interruption-id) ERR-INTERRUPTION-NOT-FOUND))
        )
        (asserts! (is-eq (get user interruption) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get resolved interruption)) ERR-ALREADY-EXISTS)
        
        (map-set interruption-records interruption-id
            (merge interruption {resolved: true})
        )
        (ok true)
    )
)

;; Read-only Functions

;; Get interruption details
(define-read-only (get-interruption (interruption-id uint))
    (ok (map-get? interruption-records interruption-id))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (ok (map-get? user-statistics user))
)

;; Get type statistics
(define-read-only (get-type-stats (interruption-type uint))
    (ok (map-get? type-statistics interruption-type))
)

;; Get daily aggregate data
(define-read-only (get-daily-stats (user principal) (day uint))
    (ok (map-get? daily-aggregates {user: user, day: day}))
)

;; Get global statistics
(define-read-only (get-global-stats)
    (ok {
        total-interruptions: (var-get total-interruptions),
        total-attention-cost: (var-get total-attention-cost),
        average-global-recovery: (if (> (var-get total-interruptions) u0)
            (/ (var-get global-recovery-sum) (var-get total-interruptions))
            u0
        )
    })
)

;; Calculate productivity score (0-100) based on interruption patterns
(define-read-only (calculate-productivity-score (user principal))
    (let
        (
            (user-stats (unwrap! (map-get? user-statistics user) ERR-USER-NOT-FOUND))
            (interruption-count (get total-interruptions user-stats))
            (cumulative-cost (get cumulative-cost user-stats))
            (base-score u100)
        )
        (if (is-eq interruption-count u0)
            (ok base-score)
            (let
                (
                    (penalty (min-uint u90 (/ cumulative-cost u100)))
                )
                (ok (if (> base-score penalty) (- base-score penalty) u0))
            )
        )
    )
)

;; Get interruption trend (increasing/decreasing/stable)
(define-read-only (get-user-trend (user principal) (days-back uint))
    (let
        (
            (user-stats (unwrap! (map-get? user-statistics user) ERR-USER-NOT-FOUND))
            (current-day (get-day-from-timestamp (get last-interruption user-stats)))
        )
        (ok {
            total-interruptions: (get total-interruptions user-stats),
            cumulative-cost: (get cumulative-cost user-stats),
            trend-period: days-back
        })
    )
)

