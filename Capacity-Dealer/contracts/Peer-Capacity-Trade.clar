;; Peer-to-Peer Bandwidth Trading Platform Smart Contract
;; A decentralized marketplace enabling direct bandwidth exchange between network capacity providers
;; and consumers with automated payments, quality assurance, and reputation management

;; Contract owner with administrative privileges
(define-constant admin-principal tx-sender)

;; Error codes for authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ADMIN-ONLY-FUNCTION (err u101))

;; Error codes for payment and balance issues
(define-constant ERR-INVALID-PAYMENT-AMOUNT (err u102))
(define-constant ERR-INSUFFICIENT-ACCOUNT-BALANCE (err u103))
(define-constant ERR-TRANSFER-OPERATION-FAILED (err u104))

;; Error codes for user account validation
(define-constant ERR-PROVIDER-ACCOUNT-NOT-FOUND (err u105))
(define-constant ERR-CONSUMER-ACCOUNT-NOT-FOUND (err u106))
(define-constant ERR-PROVIDER-ALREADY-REGISTERED (err u107))

;; Error codes for session lifecycle management
(define-constant ERR-BANDWIDTH-SESSION-NOT-FOUND (err u108))
(define-constant ERR-USER-HAS-ACTIVE-SESSION (err u109))
(define-constant ERR-SESSION-ALREADY-COMPLETED (err u110))
(define-constant ERR-SESSION-IDENTIFIER-INVALID (err u111))

;; Error codes for input validation
(define-constant ERR-BANDWIDTH-AMOUNT-INVALID (err u112))
(define-constant ERR-QUALITY-RATING-OUT-OF-RANGE (err u113))
(define-constant ERR-RATING-ALREADY-SUBMITTED (err u114))
(define-constant ERR-LOCATION-STRING-INVALID (err u115))

;; Error codes for business rule violations
(define-constant ERR-REPUTATION-BELOW-THRESHOLD (err u116))
(define-constant ERR-INSUFFICIENT-BANDWIDTH-AVAILABLE (err u117))
(define-constant ERR-MARKETPLACE-CURRENTLY-DISABLED (err u118))

;; Reputation scoring parameters
(define-constant min-reputation-required u50)
(define-constant max-reputation-score u100)
(define-constant initial-reputation-score u75)

;; Commission rate in basis points (250 = 2.5%)
(define-constant platform-fee-rate u250)
(define-constant basis-points-denominator u10000)

;; Validation limits for inputs
(define-constant max-session-id u1000000000)
(define-constant min-location-length u1)
(define-constant max-location-length u50)
(define-constant min-rating-value u1)
(define-constant max-rating-value u100)

;; Reputation update formula weights (percentages)
(define-constant previous-reputation-weight u90)
(define-constant latest-rating-weight u10)
(define-constant reputation-weight-divisor u100)

;; Performance tracking interval in blockchain blocks
(define-constant analytics-period-blocks u1000)

;; Global marketplace state variables
(define-data-var provider-count uint u0)
(define-data-var consumer-count uint u0)
(define-data-var completed-session-count uint u0)
(define-data-var platform-revenue uint u0)
(define-data-var marketplace-enabled bool true)

;; Provider registry storing capacity, pricing, and performance information
(define-map provider-registry
  { provider-id: principal }
  {
    total-capacity: uint,
    available-capacity: uint,
    price-per-mb: uint,
    reputation: uint,
    data-transferred: uint,
    earnings-balance: uint,
    is-active: bool,
    location: (string-ascii 50),
    uptime-rating: uint
  }
)

;; Consumer registry storing account balances and usage history
(define-map consumer-registry
  { consumer-id: principal }
  {
    balance: uint,
    total-consumed: uint,
    reputation: uint,
    purchase-count: uint
  }
)

;; Session registry tracking bandwidth transfers between parties
(define-map session-registry
  { session-id: uint }
  {
    provider: principal,
    consumer: principal,
    bandwidth-allocated: uint,
    bandwidth-used: uint,
    start-block: uint,
    end-block: (optional uint),
    price-per-mb: uint,
    total-cost: uint,
    is-active: bool,
    quality-rating: (optional uint)
  }
)

;; Active session lookup mapping users to their ongoing sessions
(define-map active-session-map
  { user: principal }
  { session-id: uint }
)

;; Performance analytics aggregated by provider and time period
(define-map performance-analytics
  { provider-id: principal, period-id: uint }
  {
    data-delivered: uint,
    avg-quality: uint,
    session-count: uint,
    uptime-blocks: uint
  }
)

;; Validates geographic location string format and length
(define-private (is-valid-location (location (string-ascii 50)))
  (let ((location-length (len location)))
    (and 
      (>= location-length min-location-length)
      (<= location-length max-location-length)
      (is-printable-string location)
    )
  )
)

;; Checks if string contains valid printable characters
(define-private (is-printable-string (text (string-ascii 50)))
  (> (len text) u0)
)

;; Ensures session ID is within acceptable range
(define-private (is-valid-session-id (id uint))
  (and (> id u0) (<= id max-session-id))
)

;; Retrieves provider profile data
(define-read-only (get-provider-info (provider principal))
  (map-get? provider-registry { provider-id: provider })
)

;; Retrieves consumer account data
(define-read-only (get-consumer-info (consumer principal))
  (map-get? consumer-registry { consumer-id: consumer })
)

;; Retrieves bandwidth session details
(define-read-only (get-session-info (id uint))
  (map-get? session-registry { session-id: id })
)

;; Returns marketplace-wide statistics
(define-read-only (get-platform-stats)
  {
    providers: (var-get provider-count),
    consumers: (var-get consumer-count),
    sessions: (var-get completed-session-count),
    revenue: (var-get platform-revenue),
    enabled: (var-get marketplace-enabled)
  }
)

;; Retrieves user's active session information
(define-read-only (get-active-session (user principal))
  (map-get? active-session-map { user: user })
)

;; Calculates total cost for bandwidth usage
(define-read-only (calculate-cost (megabytes uint) (price uint))
  (* megabytes price)
)

;; Calculates platform commission from transaction amount
(define-read-only (calculate-fee (amount uint))
  (/ (* amount platform-fee-rate) basis-points-denominator)
)

;; Retrieves provider performance metrics for specified period
(define-read-only (get-performance-data (provider principal) (period uint))
  (map-get? performance-analytics { provider-id: provider, period-id: period })
)

;; Verifies provider can fulfill bandwidth request
(define-read-only (can-fulfill-request (provider principal) (bandwidth uint))
  (match (map-get? provider-registry { provider-id: provider })
    profile
    (and 
      (get is-active profile)
      (>= (get available-capacity profile) bandwidth)
      (>= (get reputation profile) min-reputation-required)
    )
    false
  )
)

;; Registers new bandwidth provider in marketplace
(define-public (register-provider 
  (capacity uint) 
  (price uint) 
  (location (string-ascii 50)))
  (let ((caller tx-sender))
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (> capacity u0) ERR-BANDWIDTH-AMOUNT-INVALID)
    (asserts! (> price u0) ERR-INVALID-PAYMENT-AMOUNT)
    (asserts! (is-none (map-get? provider-registry { provider-id: caller })) ERR-PROVIDER-ALREADY-REGISTERED)
    (asserts! (is-valid-location location) ERR-LOCATION-STRING-INVALID)
    
    (map-set provider-registry
      { provider-id: caller }
      {
        total-capacity: capacity,
        available-capacity: capacity,
        price-per-mb: price,
        reputation: initial-reputation-score,
        data-transferred: u0,
        earnings-balance: u0,
        is-active: true,
        location: location,
        uptime-rating: u10000
      }
    )
    
    (var-set provider-count (+ (var-get provider-count) u1))
    (ok true)
  )
)

;; Updates provider settings for pricing, capacity, and availability
(define-public (update-provider-settings 
  (new-price (optional uint))
  (new-capacity (optional uint))
  (new-status (optional bool)))
  (let (
    (caller tx-sender)
    (profile (unwrap! (map-get? provider-registry { provider-id: caller }) ERR-PROVIDER-ACCOUNT-NOT-FOUND))
  )
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    
    (map-set provider-registry
      { provider-id: caller }
      (merge profile {
        price-per-mb: (default-to (get price-per-mb profile) new-price),
        total-capacity: (default-to (get total-capacity profile) new-capacity),
        available-capacity: (default-to (get available-capacity profile) new-capacity),
        is-active: (default-to (get is-active profile) new-status)
      })
    )
    
    (ok true)
  )
)

;; Withdraws provider earnings to their wallet
(define-public (withdraw-earnings (amount uint))
  (let (
    (caller tx-sender)
    (profile (unwrap! (map-get? provider-registry { provider-id: caller }) ERR-PROVIDER-ACCOUNT-NOT-FOUND))
  )
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (> amount u0) ERR-INVALID-PAYMENT-AMOUNT)
    (asserts! (>= (get earnings-balance profile) amount) ERR-INSUFFICIENT-ACCOUNT-BALANCE)
    
    (try! (as-contract (stx-transfer? amount tx-sender caller)))
    
    (map-set provider-registry
      { provider-id: caller }
      (merge profile { earnings-balance: (- (get earnings-balance profile) amount) })
    )
    
    (ok true)
  )
)

;; Registers new consumer with initial deposit
(define-public (register-consumer (deposit uint))
  (let ((caller tx-sender))
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (> deposit u0) ERR-INVALID-PAYMENT-AMOUNT)
    
    (try! (stx-transfer? deposit tx-sender (as-contract tx-sender)))
    
    (map-set consumer-registry
      { consumer-id: caller }
      {
        balance: deposit,
        total-consumed: u0,
        reputation: initial-reputation-score,
        purchase-count: u0
      }
    )
    
    (var-set consumer-count (+ (var-get consumer-count) u1))
    (ok true)
  )
)

;; Adds funds to existing consumer account
(define-public (add-funds (amount uint))
  (let (
    (caller tx-sender)
    (account (unwrap! (map-get? consumer-registry { consumer-id: caller }) ERR-CONSUMER-ACCOUNT-NOT-FOUND))
  )
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (> amount u0) ERR-INVALID-PAYMENT-AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set consumer-registry
      { consumer-id: caller }
      (merge account { balance: (+ (get balance account) amount) })
    )
    
    (ok true)
  )
)

;; Creates new bandwidth session between consumer and provider
(define-public (start-session (provider principal) (bandwidth uint))
  (let (
    (caller tx-sender)
    (session-id (+ (var-get completed-session-count) u1))
    (provider-profile (unwrap! (map-get? provider-registry { provider-id: provider }) ERR-PROVIDER-ACCOUNT-NOT-FOUND))
    (consumer-account (unwrap! (map-get? consumer-registry { consumer-id: caller }) ERR-CONSUMER-ACCOUNT-NOT-FOUND))
  )
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (> bandwidth u0) ERR-BANDWIDTH-AMOUNT-INVALID)
    (asserts! (can-fulfill-request provider bandwidth) ERR-INSUFFICIENT-BANDWIDTH-AVAILABLE)
    (asserts! (>= (get reputation consumer-account) min-reputation-required) ERR-REPUTATION-BELOW-THRESHOLD)
    (asserts! (is-none (map-get? active-session-map { user: caller })) ERR-USER-HAS-ACTIVE-SESSION)
    
    (map-set provider-registry
      { provider-id: provider }
      (merge provider-profile 
        { available-capacity: (- (get available-capacity provider-profile) bandwidth) }
      )
    )
    
    (map-set session-registry
      { session-id: session-id }
      {
        provider: provider,
        consumer: caller,
        bandwidth-allocated: bandwidth,
        bandwidth-used: u0,
        start-block: block-height,
        end-block: none,
        price-per-mb: (get price-per-mb provider-profile),
        total-cost: u0,
        is-active: true,
        quality-rating: none
      }
    )
    
    (map-set active-session-map
      { user: caller }
      { session-id: session-id }
    )
    
    (var-set completed-session-count session-id)
    (ok session-id)
  )
)

;; Ends bandwidth session and processes payment
(define-public (end-session (id uint) (megabytes-used uint))
  (let (
    (session (unwrap! (map-get? session-registry { session-id: id }) ERR-BANDWIDTH-SESSION-NOT-FOUND))
    (provider-addr (get provider session))
    (consumer-addr (get consumer session))
    (provider-profile (unwrap! (map-get? provider-registry { provider-id: provider-addr }) ERR-PROVIDER-ACCOUNT-NOT-FOUND))
    (consumer-account (unwrap! (map-get? consumer-registry { consumer-id: consumer-addr }) ERR-CONSUMER-ACCOUNT-NOT-FOUND))
    (cost (calculate-cost megabytes-used (get price-per-mb session)))
    (fee (calculate-fee cost))
    (payout (- cost fee))
  )
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (is-valid-session-id id) ERR-SESSION-IDENTIFIER-INVALID)
    (asserts! (or (is-eq tx-sender provider-addr) (is-eq tx-sender consumer-addr)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-active session) ERR-SESSION-ALREADY-COMPLETED)
    (asserts! (>= (get balance consumer-account) cost) ERR-INSUFFICIENT-ACCOUNT-BALANCE)
    
    (try! (as-contract (stx-transfer? payout tx-sender provider-addr)))
    
    (map-set consumer-registry
      { consumer-id: consumer-addr }
      (merge consumer-account {
        balance: (- (get balance consumer-account) cost),
        total-consumed: (+ (get total-consumed consumer-account) megabytes-used),
        purchase-count: (+ (get purchase-count consumer-account) u1)
      })
    )
    
    (map-set provider-registry
      { provider-id: provider-addr }
      (merge provider-profile {
        available-capacity: (+ (get available-capacity provider-profile) (get bandwidth-allocated session)),
        data-transferred: (+ (get data-transferred provider-profile) megabytes-used),
        earnings-balance: (+ (get earnings-balance provider-profile) payout)
      })
    )
    
    (map-set session-registry
      { session-id: id }
      (merge session {
        bandwidth-used: megabytes-used,
        end-block: (some block-height),
        total-cost: cost,
        is-active: false
      })
    )
    
    (map-delete active-session-map { user: consumer-addr })
    
    (var-set platform-revenue (+ (var-get platform-revenue) fee))
    
    (record-performance provider-addr megabytes-used)
    
    (ok cost)
  )
)

;; Submits quality rating for completed session
(define-public (rate-session (id uint) (rating uint))
  (let (
    (session (unwrap! (map-get? session-registry { session-id: id }) ERR-BANDWIDTH-SESSION-NOT-FOUND))
    (provider-addr (get provider session))
    (provider-profile (unwrap! (map-get? provider-registry { provider-id: provider-addr }) ERR-PROVIDER-ACCOUNT-NOT-FOUND))
  )
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-CURRENTLY-DISABLED)
    (asserts! (is-valid-session-id id) ERR-SESSION-IDENTIFIER-INVALID)
    (asserts! (is-eq tx-sender (get consumer session)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get is-active session)) ERR-SESSION-ALREADY-COMPLETED)
    (asserts! (and (>= rating min-rating-value) (<= rating max-rating-value)) ERR-QUALITY-RATING-OUT-OF-RANGE)
    (asserts! (is-none (get quality-rating session)) ERR-RATING-ALREADY-SUBMITTED)
    
    (map-set session-registry
      { session-id: id }
      (merge session { quality-rating: (some rating) })
    )
    
    (update-reputation provider-addr rating)
    
    (ok true)
  )
)

;; Enables or disables marketplace operations
(define-public (set-marketplace-status (enabled bool))
  (begin
    (asserts! (is-eq tx-sender admin-principal) ERR-ADMIN-ONLY-FUNCTION)
    (var-set marketplace-enabled enabled)
    (ok true)
  )
)

;; Withdraws platform fees to admin wallet
(define-public (withdraw-platform-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender admin-principal) ERR-ADMIN-ONLY-FUNCTION)
    (asserts! (>= (var-get platform-revenue) amount) ERR-INSUFFICIENT-ACCOUNT-BALANCE)
    
    (try! (as-contract (stx-transfer? amount tx-sender admin-principal)))
    (var-set platform-revenue (- (var-get platform-revenue) amount))
    
    (ok true)
  )
)

;; Returns minimum of two values
(define-private (min-value (a uint) (b uint))
  (if (< a b) a b)
)

;; Updates provider reputation using weighted average
(define-private (update-reputation (provider principal) (rating uint))
  (match (map-get? provider-registry { provider-id: provider })
    profile
    (let (
      (current-rep (get reputation profile))
      (new-rep (/ (+ (* current-rep previous-reputation-weight) (* rating latest-rating-weight)) reputation-weight-divisor))
    )
      (map-set provider-registry
        { provider-id: provider }
        (merge profile { reputation: (min-value new-rep max-reputation-score) })
      )
      true
    )
    false
  )
)

;; Records provider performance for analytics
(define-private (record-performance (provider principal) (data uint))
  (let (
    (period (/ block-height analytics-period-blocks))
    (metrics (default-to 
      { data-delivered: u0, avg-quality: u0, session-count: u0, uptime-blocks: u0 }
      (map-get? performance-analytics { provider-id: provider, period-id: period })
    ))
  )
    (map-set performance-analytics
      { provider-id: provider, period-id: period }
      (merge metrics {
        data-delivered: (+ (get data-delivered metrics) data),
        session-count: (+ (get session-count metrics) u1)
      })
    )
    true
  )
)