;; Tourism Analytics and Experience Management Platform Contract
;; A blockchain-based system for comprehensive tourism management including destination tracking,
;; visitor experience analytics, loyalty rewards, revenue monitoring, and performance insights.
;; Enables tourism operators to manage destinations, track real-time occupancy, analyze visitor
;; patterns, and generate detailed reports for data-driven decision making.

;; Error code definitions for access control and validation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-DESTINATION-DATA (err u101))
(define-constant ERR-INVALID-VISITOR-DATA (err u102))
(define-constant ERR-INVALID-RATING-VALUE (err u103))
(define-constant ERR-RECORD-ALREADY-EXISTS (err u104))
(define-constant ERR-RECORD-NOT-FOUND (err u105))
(define-constant ERR-INVALID-AMOUNT-VALUE (err u106))
(define-constant ERR-INSUFFICIENT-CAPACITY (err u107))

;; Platform configuration and operational limits
(define-constant contract-owner tx-sender)
(define-constant maximum-tracked-destinations u100)
(define-constant maximum-admission-price u1000000)
(define-constant maximum-visit-duration u86400)
(define-constant loyalty-reward-premium u10)
(define-constant loyalty-reward-standard u5)
(define-constant estimated-blocks-per-day u144)
(define-constant rating-threshold-premium u3)

;; Platform-wide metrics and counters
(define-data-var total-visitors-registered uint u0)
(define-data-var total-destinations-created uint u0)
(define-data-var total-platform-revenue uint u0)
(define-data-var active-destination-registry (list 100 uint) (list))
(define-data-var destination-id-counter uint u1)
(define-data-var visit-id-counter uint u1)

;; Core destination data with operational metrics and performance tracking
(define-map destination-records
  { destination-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    location: (string-ascii 100),
    entry-price: uint,
    capacity-limit: uint,
    current-visitors: uint,
    total-visits: uint,
    total-revenue: uint,
    average-rating: uint,
    rating-count: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Comprehensive visitor profiles with behavioral data and rewards
(define-map visitor-accounts
  { wallet-address: principal }
  {
    total-visits: uint,
    total-spent: uint,
    preferred-categories: (list 5 (string-ascii 50)),
    last-visit: uint,
    loyalty-points: uint,
    is-verified: bool
  }
)

;; Individual visit records for transaction history and analytics
(define-map visit-records
  { visit-id: uint }
  {
    visitor: principal,
    destination-id: uint,
    timestamp: uint,
    duration: uint,
    amount-paid: uint,
    rating: uint,
    review: (optional (string-ascii 500))
  }
)

;; Daily aggregated metrics per destination for trend analysis
(define-map daily-metrics
  { date: uint, destination-id: uint }
  {
    visitor-count: uint,
    revenue-total: uint,
    average-duration: uint,
    average-rating: uint
  }
)

;; Monthly summary analytics for long-term performance tracking
(define-map monthly-analytics
  { year: uint, month: uint, destination-id: uint }
  {
    total-visitors: uint,
    total-revenue: uint,
    average-rating: uint,
    peak-day: uint
  }
)

;; Validates string input is non-empty and within maximum length
(define-private (is-valid-name (input (string-ascii 100)))
  (and (> (len input) u0) (<= (len input) u100))
)

;; Validates category string format and length
(define-private (is-valid-category (input (string-ascii 50)))
  (and (> (len input) u0) (<= (len input) u50))
)

;; Validates review text format and length constraints
(define-private (is-valid-review (input (string-ascii 500)))
  (and (> (len input) u0) (<= (len input) u500))
)

;; Returns current blockchain height as timestamp proxy
(define-private (get-current-timestamp)
  burn-block-height
)

;; Safely calculates average avoiding division by zero
(define-private (calculate-average (total uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ total count)
  )
)

;; Converts block height to simplified day number
(define-private (block-to-day (height uint))
  (/ height estimated-blocks-per-day)
)

;; Adds destination ID to the global tracking registry
(define-private (add-to-registry (destination-id uint))
  (let ((current-list (var-get active-destination-registry)))
    (match (as-max-len? (append current-list destination-id) u100)
      new-list (begin (var-set active-destination-registry new-list) true)
      false
    )
  )
)

;; Helper function to deactivate a single destination in bulk operations
(define-private (deactivate-destination (destination-id uint) (status bool))
  (begin
    (match (map-get? destination-records { destination-id: destination-id })
      record
      (map-set destination-records
        { destination-id: destination-id }
        (merge record { is-active: false })
      )
      false
    )
    status
  )
)

;; Helper function to activate a single destination in bulk operations
(define-private (activate-destination (destination-id uint) (status bool))
  (begin
    (match (map-get? destination-records { destination-id: destination-id })
      record
      (map-set destination-records
        { destination-id: destination-id }
        (merge record { is-active: true })
      )
      false
    )
    status
  )
)

;; Creates a new tourism destination with validation and initialization
;; Only contract owner can create destinations
;; Returns new destination ID on success
(define-public (create-destination 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (location (string-ascii 100))
  (entry-price uint)
  (capacity-limit uint))
  (let ((new-id (var-get destination-id-counter)))
    ;; Verify caller authorization and validate all inputs
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-name name) ERR-INVALID-DESTINATION-DATA)
    (asserts! (is-valid-category category) ERR-INVALID-DESTINATION-DATA)
    (asserts! (is-valid-name location) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> capacity-limit u0) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= entry-price maximum-admission-price) ERR-INVALID-AMOUNT-VALUE)
    
    ;; Initialize destination with default values
    (map-set destination-records
      { destination-id: new-id }
      {
        name: name,
        category: category,
        location: location,
        entry-price: entry-price,
        capacity-limit: capacity-limit,
        current-visitors: u0,
        total-visits: u0,
        total-revenue: u0,
        average-rating: u0,
        rating-count: u0,
        is-active: true,
        created-at: (get-current-timestamp)
      }
    )
    
    ;; Update global counters and registry
    (var-set destination-id-counter (+ new-id u1))
    (var-set total-destinations-created (+ (var-get total-destinations-created) u1))
    (add-to-registry new-id)
    
    (ok new-id)
  )
)

;; Records a visitor experience including rating, review, and analytics updates
;; Handles admission fees, loyalty points, occupancy tracking, and metric aggregation
;; Returns visit ID on successful recording
(define-public (record-visit 
  (destination-id uint)
  (duration uint)
  (rating uint)
  (review (optional (string-ascii 500))))
  (let (
    (new-visit-id (var-get visit-id-counter))
    (current-time (get-current-timestamp))
    (day (block-to-day current-time))
    (destination (unwrap! (map-get? destination-records { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA))
    (visitor (default-to 
      { total-visits: u0, total-spent: u0, preferred-categories: (list), last-visit: u0, loyalty-points: u0, is-verified: false }
      (map-get? visitor-accounts { wallet-address: tx-sender })
    ))
    (admission-fee (get entry-price destination))
  )
    
    ;; Validate all inputs and business rules
    (asserts! (get is-active destination) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= rating u5) ERR-INVALID-RATING-VALUE)
    (asserts! (> rating u0) ERR-INVALID-RATING-VALUE)
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= duration maximum-visit-duration) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (< (get current-visitors destination) (get capacity-limit destination)) ERR-INSUFFICIENT-CAPACITY)
    
    ;; Validate optional review if provided
    (asserts! (match review
      content (is-valid-review content)
      true
    ) ERR-INVALID-DESTINATION-DATA)
    
    ;; Store complete visit record
    (map-set visit-records
      { visit-id: new-visit-id }
      {
        visitor: tx-sender,
        destination-id: destination-id,
        timestamp: current-time,
        duration: duration,
        amount-paid: admission-fee,
        rating: rating,
        review: review
      }
    )
    
    ;; Update destination metrics with new visit data
    (map-set destination-records
      { destination-id: destination-id }
      (merge destination {
        current-visitors: (+ (get current-visitors destination) u1),
        total-visits: (+ (get total-visits destination) u1),
        total-revenue: (+ (get total-revenue destination) admission-fee),
        average-rating: (calculate-average 
          (+ (* (get average-rating destination) (get rating-count destination)) rating)
          (+ (get rating-count destination) u1)
        ),
        rating-count: (+ (get rating-count destination) u1)
      })
    )
    
    ;; Update visitor profile with loyalty rewards
    (map-set visitor-accounts
      { wallet-address: tx-sender }
      (merge visitor {
        total-visits: (+ (get total-visits visitor) u1),
        total-spent: (+ (get total-spent visitor) admission-fee),
        last-visit: current-time,
        loyalty-points: (+ (get loyalty-points visitor) 
          (if (> rating rating-threshold-premium) loyalty-reward-premium loyalty-reward-standard))
      })
    )
    
    ;; Aggregate daily metrics for analytics
    (let ((daily (default-to 
      { visitor-count: u0, revenue-total: u0, average-duration: u0, average-rating: u0 }
      (map-get? daily-metrics { date: day, destination-id: destination-id })
    )))
      (map-set daily-metrics
        { date: day, destination-id: destination-id }
        {
          visitor-count: (+ (get visitor-count daily) u1),
          revenue-total: (+ (get revenue-total daily) admission-fee),
          average-duration: (calculate-average 
            (+ (* (get average-duration daily) (get visitor-count daily)) duration)
            (+ (get visitor-count daily) u1)
          ),
          average-rating: (calculate-average 
            (+ (* (get average-rating daily) (get visitor-count daily)) rating)
            (+ (get visitor-count daily) u1)
          )
        }
      )
    )
    
    ;; Update platform-wide statistics
    (var-set visit-id-counter (+ new-visit-id u1))
    (var-set total-visitors-registered (+ (var-get total-visitors-registered) u1))
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) admission-fee))
    
    (ok new-visit-id)
  )
)

;; Decrements current visitor count when visitor departs destination
;; Maintains accurate real-time occupancy tracking
(define-public (check-out (destination-id uint))
  (let ((destination (unwrap! (map-get? destination-records { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA)))
    ;; Validate destination and current occupancy
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> (get current-visitors destination) u0) ERR-RECORD-NOT-FOUND)
    
    ;; Decrement visitor count
    (map-set destination-records
      { destination-id: destination-id }
      (merge destination {
        current-visitors: (- (get current-visitors destination) u1)
      })
    )
    
    (ok true)
  )
)

;; Updates destination operational status (active/inactive)
;; Restricted to contract owner only
(define-public (update-destination-status (destination-id uint) (is-active bool))
  (let ((destination (unwrap! (map-get? destination-records { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA)))
    ;; Verify authorization and valid destination
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    
    ;; Update active status flag
    (map-set destination-records
      { destination-id: destination-id }
      (merge destination { is-active: is-active })
    )
    
    (ok true)
  )
)

;; Grants verified status to visitor account for enhanced privileges
;; Owner-only function for manual verification
(define-public (verify-visitor (wallet-address principal))
  (let ((visitor (unwrap! (map-get? visitor-accounts { wallet-address: wallet-address }) ERR-INVALID-VISITOR-DATA)))
    ;; Authorization check and prevent self-verification
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq wallet-address contract-owner)) ERR-INVALID-VISITOR-DATA)
    
    ;; Set verified flag to true
    (map-set visitor-accounts
      { wallet-address: wallet-address }
      (merge visitor { is-verified: true })
    )
    
    (ok true)
  )
)

;; Emergency function to deactivate all destinations simultaneously
;; Used for platform-wide maintenance or emergency situations
(define-public (deactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold deactivate-destination (var-get active-destination-registry) true)
    (ok true)
  )
)

;; Emergency function to reactivate all destinations simultaneously
;; Restores normal operations after maintenance
(define-public (reactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold activate-destination (var-get active-destination-registry) true)
    (ok true)
  )
)

;; Retrieves complete destination information by ID
(define-read-only (get-destination (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (ok (map-get? destination-records { destination-id: destination-id }))
  )
)

;; Retrieves visitor profile and statistics by wallet address
(define-read-only (get-visitor (wallet-address principal))
  (map-get? visitor-accounts { wallet-address: wallet-address })
)

;; Retrieves specific visit record by visit ID
(define-read-only (get-visit (visit-id uint))
  (begin
    (asserts! (> visit-id u0) ERR-RECORD-NOT-FOUND)
    (ok (map-get? visit-records { visit-id: visit-id }))
  )
)

;; Retrieves daily performance metrics for a destination
(define-read-only (get-daily-stats (date uint) (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> date u0) ERR-INVALID-AMOUNT-VALUE)
    (ok (map-get? daily-metrics { date: date, destination-id: destination-id }))
  )
)

;; Retrieves monthly aggregated analytics for a destination
(define-read-only (get-monthly-stats (year uint) (month uint) (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> year u2020) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (and (> month u0) (<= month u12)) ERR-INVALID-AMOUNT-VALUE)
    (ok (map-get? monthly-analytics { year: year, month: month, destination-id: destination-id }))
  )
)

;; Returns platform-wide statistics and counters
(define-read-only (get-platform-stats)
  {
    total-visitors: (var-get total-visitors-registered),
    total-destinations: (var-get total-destinations-created),
    total-revenue: (var-get total-platform-revenue),
    next-visit-id: (var-get visit-id-counter),
    next-destination-id: (var-get destination-id-counter)
  }
)

;; Calculates current occupancy as percentage of capacity
(define-read-only (get-occupancy-rate (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destination-records { destination-id: destination-id })
      destination (ok (/ (* (get current-visitors destination) u100) (get capacity-limit destination)))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Determines visitor loyalty tier based on accumulated points
(define-read-only (get-loyalty-tier (wallet-address principal))
  (match (map-get? visitor-accounts { wallet-address: wallet-address })
    visitor 
    (let ((points (get loyalty-points visitor)))
      (ok (if (>= points u100)
        "platinum"
        (if (>= points u50)
          "gold"
          (if (>= points u20)
            "silver"
            "bronze"
          )
        )
      ))
    )
    ERR-INVALID-VISITOR-DATA
  )
)

;; Calculates popularity index combining visits, ratings, and revenue
(define-read-only (get-popularity-score (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destination-records { destination-id: destination-id })
      destination 
      (let (
        (visit-score (* (get total-visits destination) u3))
        (rating-score (* (get average-rating destination) u2))
        (revenue-score (/ (get total-revenue destination) u1000))
      )
        (ok (+ visit-score rating-score revenue-score))
      )
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Returns total historical visits for ranking purposes
(define-read-only (get-visit-count (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destination-records { destination-id: destination-id })
      destination (ok (get total-visits destination))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Generates comprehensive performance report for a destination
(define-read-only (get-performance-report (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destination-records { destination-id: destination-id })
      destination
      (ok {
        details: destination,
        occupancy-rate: (unwrap-panic (get-occupancy-rate destination-id)),
        popularity-score: (unwrap-panic (get-popularity-score destination-id)),
        revenue-per-visit: (if (> (get total-visits destination) u0)
          (/ (get total-revenue destination) (get total-visits destination))
          u0
        )
      })
      ERR-INVALID-DESTINATION-DATA
    )
  )
)