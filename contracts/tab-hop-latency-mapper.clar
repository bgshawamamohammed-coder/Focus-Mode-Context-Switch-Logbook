;; tab-hop-latency-mapper
;; Visualizes average time between 'just checking' and 'where was I?'
;; Monitors browser tab switching patterns and calculates the latency cost of context switching

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-SWITCH (err u201))
(define-constant ERR-SWITCH-NOT-FOUND (err u202))
(define-constant ERR-INVALID-DURATION (err u203))
(define-constant ERR-SESSION-NOT-FOUND (err u204))
(define-constant ERR-USER-NOT-FOUND (err u205))
(define-constant ERR-INVALID-TIMESTAMP (err u206))
(define-constant ERR-ALREADY-COMPLETED (err u207))

;; Tab category constants
(define-constant TAB-CATEGORY-WORK u1)
(define-constant TAB-CATEGORY-SOCIAL u2)
(define-constant TAB-CATEGORY-NEWS u3)
(define-constant TAB-CATEGORY-VIDEO u4)
(define-constant TAB-CATEGORY-SHOPPING u5)
(define-constant TAB-CATEGORY-OTHER u6)

;; Data Variables
(define-data-var total-switches uint u0)
(define-data-var total-latency uint u0)
(define-data-var active-sessions uint u0)

;; Data Maps
(define-map tab-switches
    uint
    {
        user: principal,
        session-id: uint,
        from-category: uint,
        to-category: uint,
        switch-timestamp: uint,
        return-timestamp: uint,
        latency: uint,
        tab-description: (string-ascii 100),
        completed: bool
    }
)

(define-map session-data
    {user: principal, session-id: uint}
    {
        start-time: uint,
        end-time: uint,
        total-switches: uint,
        total-latency: uint,
        focus-score: uint,
        active: bool
    }
)

(define-map user-metrics
    principal
    {
        total-sessions: uint,
        total-tab-switches: uint,
        cumulative-latency: uint,
        average-latency: uint,
        best-focus-score: uint,
        worst-focus-score: uint
    }
)

(define-map category-patterns
    {user: principal, from-category: uint, to-category: uint}
    {
        switch-count: uint,
        average-latency: uint,
        total-latency: uint
    }
)

(define-map hourly-patterns
    {user: principal, hour: uint}
    {
        switch-count: uint,
        average-latency: uint
    }
)

;; Private Functions
(define-private (calculate-latency (return-timestamp uint) (switch-timestamp uint))
    (if (> return-timestamp switch-timestamp)
        (- return-timestamp switch-timestamp)
        u0
    )
)

(define-private (calculate-focus-score (switches uint) (latency uint))
    (let
        (
            (switch-penalty (min-uint u50 (* switches u2)))
            (latency-penalty (min-uint u40 (/ latency u100)))
            (total-penalty (+ switch-penalty latency-penalty))
        )
        (if (> u100 total-penalty)
            (- u100 total-penalty)
            u0
        )
    )
)

(define-private (update-category-patterns (user principal) (from-category uint) (to-category uint) (latency uint))
    (let
        (
            (current-pattern (default-to
                {switch-count: u0, average-latency: u0, total-latency: u0}
                (map-get? category-patterns {user: user, from-category: from-category, to-category: to-category})
            ))
            (new-count (+ (get switch-count current-pattern) u1))
            (new-total-latency (+ (get total-latency current-pattern) latency))
            (new-average-latency (/ new-total-latency new-count))
        )
        (map-set category-patterns {user: user, from-category: from-category, to-category: to-category} {
            switch-count: new-count,
            average-latency: new-average-latency,
            total-latency: new-total-latency
        })
        true
    )
)

(define-private (get-hour-from-timestamp (timestamp uint))
    (/ (mod timestamp u86400) u3600)
)

(define-private (update-hourly-patterns (user principal) (timestamp uint) (latency uint))
    (let
        (
            (hour (get-hour-from-timestamp timestamp))
            (current-hourly (default-to
                {switch-count: u0, average-latency: u0}
                (map-get? hourly-patterns {user: user, hour: hour})
            ))
            (new-count (+ (get switch-count current-hourly) u1))
            (latency-sum (+ (* (get average-latency current-hourly) (get switch-count current-hourly)) latency))
            (new-average (/ latency-sum new-count))
        )
        (map-set hourly-patterns {user: user, hour: hour} {
            switch-count: new-count,
            average-latency: new-average
        })
        true
    )
)

(define-private (min-uint (a uint) (b uint))
    (if (< a b) a b)
)

(define-private (max-uint (a uint) (b uint))
    (if (> a b) a b)
)

;; Public Functions

;; Start a new tracking session
(define-public (start-session (start-time uint))
    (let
        (
            (user-stats (default-to
                {
                    total-sessions: u0,
                    total-tab-switches: u0,
                    cumulative-latency: u0,
                    average-latency: u0,
                    best-focus-score: u0,
                    worst-focus-score: u100
                }
                (map-get? user-metrics tx-sender)
            ))
            (session-id (get total-sessions user-stats))
        )
        (asserts! (> start-time u0) ERR-INVALID-TIMESTAMP)
        
        (map-set session-data {user: tx-sender, session-id: session-id} {
            start-time: start-time,
            end-time: u0,
            total-switches: u0,
            total-latency: u0,
            focus-score: u100,
            active: true
        })
        
        (map-set user-metrics tx-sender
            (merge user-stats {total-sessions: (+ session-id u1)})
        )
        
        (var-set active-sessions (+ (var-get active-sessions) u1))
        (ok session-id)
    )
)

;; Log a tab switch event
(define-public (log-tab-switch
    (session-id uint)
    (from-category uint)
    (to-category uint)
    (switch-timestamp uint)
    (tab-description (string-ascii 100)))
    (let
        (
            (switch-id (var-get total-switches))
            (session (unwrap! (map-get? session-data {user: tx-sender, session-id: session-id}) ERR-SESSION-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (get active session) ERR-ALREADY-COMPLETED)
        (asserts! (and (>= from-category u1) (<= from-category u6)) ERR-INVALID-SWITCH)
        (asserts! (and (>= to-category u1) (<= to-category u6)) ERR-INVALID-SWITCH)
        (asserts! (> switch-timestamp u0) ERR-INVALID-TIMESTAMP)
        
        ;; Store switch record
        (map-set tab-switches switch-id {
            user: tx-sender,
            session-id: session-id,
            from-category: from-category,
            to-category: to-category,
            switch-timestamp: switch-timestamp,
            return-timestamp: u0,
            latency: u0,
            tab-description: tab-description,
            completed: false
        })
        
        ;; Update session
        (map-set session-data {user: tx-sender, session-id: session-id}
            (merge session {total-switches: (+ (get total-switches session) u1)})
        )
        
        ;; Update global counter
        (var-set total-switches (+ switch-id u1))
        
        (ok switch-id)
    )
)

;; Complete a tab switch by recording return time
(define-public (complete-tab-switch (switch-id uint) (return-timestamp uint))
    (let
        (
            (switch-record (unwrap! (map-get? tab-switches switch-id) ERR-SWITCH-NOT-FOUND))
            (latency (calculate-latency return-timestamp (get switch-timestamp switch-record)))
            (session (unwrap! (map-get? session-data {user: tx-sender, session-id: (get session-id switch-record)}) ERR-SESSION-NOT-FOUND))
        )
        (asserts! (is-eq (get user switch-record) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get completed switch-record)) ERR-ALREADY-COMPLETED)
        (asserts! (> return-timestamp (get switch-timestamp switch-record)) ERR-INVALID-TIMESTAMP)
        
        ;; Update switch record
        (map-set tab-switches switch-id
            (merge switch-record {
                return-timestamp: return-timestamp,
                latency: latency,
                completed: true
            })
        )
        
        ;; Update session latency
        (map-set session-data {user: tx-sender, session-id: (get session-id switch-record)}
            (merge session {total-latency: (+ (get total-latency session) latency)})
        )
        
        ;; Update patterns
        (update-category-patterns tx-sender (get from-category switch-record) (get to-category switch-record) latency)
        (update-hourly-patterns tx-sender (get switch-timestamp switch-record) latency)
        
        ;; Update global latency
        (var-set total-latency (+ (var-get total-latency) latency))
        
        (ok latency)
    )
)

;; End a tracking session
(define-public (end-session (session-id uint) (end-time uint))
    (let
        (
            (session (unwrap! (map-get? session-data {user: tx-sender, session-id: session-id}) ERR-SESSION-NOT-FOUND))
            (focus-score (calculate-focus-score (get total-switches session) (get total-latency session)))
            (user-stats (unwrap! (map-get? user-metrics tx-sender) ERR-USER-NOT-FOUND))
        )
        (asserts! (get active session) ERR-ALREADY-COMPLETED)
        (asserts! (> end-time (get start-time session)) ERR-INVALID-TIMESTAMP)
        
        ;; Update session
        (map-set session-data {user: tx-sender, session-id: session-id}
            (merge session {
                end-time: end-time,
                focus-score: focus-score,
                active: false
            })
        )
        
        ;; Update user metrics
        (let
            (
                (new-total-switches (+ (get total-tab-switches user-stats) (get total-switches session)))
                (new-cumulative-latency (+ (get cumulative-latency user-stats) (get total-latency session)))
                (new-average-latency (if (> new-total-switches u0)
                    (/ new-cumulative-latency new-total-switches)
                    u0
                ))
                (new-best (max-uint (get best-focus-score user-stats) focus-score))
                (new-worst (min-uint (get worst-focus-score user-stats) focus-score))
            )
            (map-set user-metrics tx-sender
                (merge user-stats {
                    total-tab-switches: new-total-switches,
                    cumulative-latency: new-cumulative-latency,
                    average-latency: new-average-latency,
                    best-focus-score: new-best,
                    worst-focus-score: new-worst
                })
            )
        )
        
        (var-set active-sessions (- (var-get active-sessions) u1))
        (ok focus-score)
    )
)

;; Read-only Functions

;; Get switch details
(define-read-only (get-switch (switch-id uint))
    (ok (map-get? tab-switches switch-id))
)

;; Get session details
(define-read-only (get-session (user principal) (session-id uint))
    (ok (map-get? session-data {user: user, session-id: session-id}))
)

;; Get user metrics
(define-read-only (get-user-metrics (user principal))
    (ok (map-get? user-metrics user))
)

;; Get category pattern
(define-read-only (get-category-pattern (user principal) (from-category uint) (to-category uint))
    (ok (map-get? category-patterns {user: user, from-category: from-category, to-category: to-category}))
)

;; Get hourly pattern
(define-read-only (get-hourly-pattern (user principal) (hour uint))
    (ok (map-get? hourly-patterns {user: user, hour: hour}))
)

;; Get global statistics
(define-read-only (get-global-stats)
    (ok {
        total-switches: (var-get total-switches),
        total-latency: (var-get total-latency),
        active-sessions: (var-get active-sessions),
        average-latency: (if (> (var-get total-switches) u0)
            (/ (var-get total-latency) (var-get total-switches))
            u0
        )
    })
)

;; Calculate distraction index (higher = more distracted)
(define-read-only (calculate-distraction-index (user principal))
    (let
        (
            (user-stats (unwrap! (map-get? user-metrics user) ERR-USER-NOT-FOUND))
            (avg-latency (get average-latency user-stats))
            (switch-rate (if (> (get total-sessions user-stats) u0)
                (/ (get total-tab-switches user-stats) (get total-sessions user-stats))
                u0
            ))
        )
        (ok (+ (min-uint u50 (/ avg-latency u10)) (min-uint u50 switch-rate)))
    )
)

