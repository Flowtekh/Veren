;; Veren
;; Automated Risk Management and Settlement Engine for GreenFutures
;; Handles automated settlements, risk calculations, and portfolio optimization

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_INVALID_AMOUNT (err u302))
(define-constant ERR_INSUFFICIENT_BALANCE (err u303))
(define-constant ERR_INVALID_RISK_LEVEL (err u304))
(define-constant ERR_SETTLEMENT_FAILED (err u305))
(define-constant ERR_POSITION_LOCKED (err u306))
(define-constant ERR_THRESHOLD_EXCEEDED (err u307))
(define-constant ERR_INVALID_PERIOD (err u308))
(define-constant ERR_CALCULATION_ERROR (err u309))
(define-constant ERR_INVALID_PORTFOLIO (err u310))
(define-constant ERR_RISK_LIMIT_EXCEEDED (err u311))
(define-constant ERR_SETTLEMENT_WINDOW_CLOSED (err u312))
(define-constant ERR_QUEUE_FULL (err u313))

;; Risk Levels
(define-constant RISK_LOW u1)
(define-constant RISK_MEDIUM u2)
(define-constant RISK_HIGH u3)
(define-constant RISK_CRITICAL u4)

;; Settlement Status
(define-constant SETTLEMENT_SCHEDULED u1)
(define-constant SETTLEMENT_PROCESSING u2)
(define-constant SETTLEMENT_COMPLETED u3)
(define-constant SETTLEMENT_FAILED u4)

;; Position Status
(define-constant POSITION_ACTIVE u1)
(define-constant POSITION_PENDING_SETTLEMENT u2)
(define-constant POSITION_SETTLED u3)
(define-constant POSITION_LIQUIDATED u4)

;; Data Variables
(define-data-var next-settlement-id uint u1)
(define-data-var next-risk-assessment-id uint u1)
(define-data-var settlement-window uint u720) ;; 5 days in blocks
(define-data-var max-risk-exposure uint u500000) ;; 5000 STX max exposure
(define-data-var liquidation-threshold uint u8500) ;; 85% of margin
(define-data-var risk-buffer-percentage uint u1500) ;; 15% buffer
(define-data-var auto-settlement-enabled bool true)
(define-data-var emergency-mode bool false)

;; Data Maps
(define-map automated-settlements
  { settlement-id: uint }
  {
    target-contract-id: uint,
    trigger-block: uint,
    settlement-price: uint,
    status: uint,
    created-at: uint,
    executed-at: (optional uint),
    gas-fee: uint,
    settlement-value: uint,
    participants-count: uint
  }
)

(define-map risk-assessments
  { assessment-id: uint }
  {
    trader: principal,
    portfolio-value: uint,
    risk-level: uint,
    var-95: uint,
    max-drawdown: uint,
    concentration-risk: uint,
    calculated-at: uint,
    valid-until: uint,
    recommendation: (string-ascii 100)
  }
)

(define-map position-monitors
  { trader: principal, contract-id: uint }
  {
    current-value: uint,
    entry-value: uint,
    unrealized-pnl: int,
    risk-score: uint,
    margin-utilization: uint,
    last-updated: uint,
    status: uint,
    auto-liquidate: bool
  }
)

(define-map settlement-queue
  { target-block: uint }
  {
    settlement-ids: (list 50 uint),
    total-settlements: uint,
    estimated-gas: uint,
    priority-level: uint
  }
)

(define-map trader-risk-profiles
  { trader: principal }
  {
    risk-tolerance: uint,
    max-position-size: uint,
    auto-rebalance: bool,
    notification-threshold: uint,
    total-trades: uint,
    success-rate: uint,
    avg-holding-period: uint
  }
)

(define-map portfolio-analytics
  { trader: principal }
  {
    total-value: uint,
    diversification-score: uint,
    sharpe-ratio: uint,
    max-drawdown-30d: uint,
    volatility-score: uint,
    last-rebalanced: uint,
    optimization-score: uint
  }
)

(define-map authorized-settlers
  { settler: principal }
  { authorized: bool, authorized-at: uint, settlement-limit: uint }
)

;; Contract Integration
(define-data-var greenfutures-contract (optional principal) none)

;; Admin Functions
(define-public (set-greenfutures-contract (contract-address principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set greenfutures-contract (some contract-address)))
  )
)

(define-public (authorize-settler (settler principal) (limit uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> limit u0) ERR_INVALID_AMOUNT)
    (ok (map-set authorized-settlers 
         { settler: settler }
         { authorized: true, authorized-at: stacks-block-height, settlement-limit: limit }))
  )
)

(define-public (revoke-settler (settler principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-settlers 
         { settler: settler }
         { authorized: false, authorized-at: stacks-block-height, settlement-limit: u0 }))
  )
)

(define-public (toggle-emergency-mode)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set emergency-mode (not (var-get emergency-mode))))
  )
)

;; Settlement Functions
(define-public (schedule-settlement 
  (contract-id uint) 
  (trigger-block uint) 
  (estimated-price uint)
)
  (let (
    (settlement-id (var-get next-settlement-id))
    (current-block stacks-block-height)
  )
    ;; Validation
    (asserts! (is-authorized-settler tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (var-get emergency-mode)) ERR_SETTLEMENT_FAILED)
    (asserts! (> trigger-block current-block) ERR_INVALID_PERIOD)
    (asserts! (<= trigger-block (+ current-block (var-get settlement-window))) ERR_INVALID_PERIOD)
    (asserts! (> estimated-price u0) ERR_INVALID_AMOUNT)
    
    ;; Create settlement record
    (map-set automated-settlements
      { settlement-id: settlement-id }
      {
        target-contract-id: contract-id,
        trigger-block: trigger-block,
        settlement-price: estimated-price,
        status: SETTLEMENT_SCHEDULED,
        created-at: current-block,
        executed-at: none,
        gas-fee: u0,
        settlement-value: u0,
        participants-count: u0
      }
    )
    
    ;; Add to settlement queue
    (add-to-settlement-queue trigger-block settlement-id)
    
    ;; Increment settlement ID
    (var-set next-settlement-id (+ settlement-id u1))
    
    (ok settlement-id)
  )
)

(define-public (execute-settlement (settlement-id uint))
  (let (
    (settlement (unwrap! (map-get? automated-settlements { settlement-id: settlement-id }) ERR_NOT_FOUND))
    (current-block stacks-block-height)
  )
    ;; Validation
    (asserts! (is-authorized-settler tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (var-get emergency-mode)) ERR_SETTLEMENT_FAILED)
    (asserts! (is-eq (get status settlement) SETTLEMENT_SCHEDULED) ERR_SETTLEMENT_FAILED)
    (asserts! (>= current-block (get trigger-block settlement)) ERR_SETTLEMENT_WINDOW_CLOSED)
    (asserts! (<= current-block (+ (get trigger-block settlement) u144)) ERR_SETTLEMENT_WINDOW_CLOSED)
    
    ;; Update settlement status to processing
    (map-set automated-settlements
      { settlement-id: settlement-id }
      (merge settlement { 
        status: SETTLEMENT_PROCESSING,
        executed-at: (some current-block)
      })
    )
    
    ;; Execute settlement and update status
    (let (
      (settlement-price (get settlement-price settlement))
    )
      ;; Update to completed
      (map-set automated-settlements
        { settlement-id: settlement-id }
        (merge settlement { 
          status: SETTLEMENT_COMPLETED,
          settlement-value: settlement-price,
          gas-fee: u50
        })
      )
      (ok settlement-id)
    )
  )
)

;; Risk Management Functions
(define-public (assess-trader-risk (trader principal))
  (let (
    (assessment-id (var-get next-risk-assessment-id))
    (portfolio (default-to 
      { total-value: u0, diversification-score: u0, sharpe-ratio: u0, max-drawdown-30d: u0, volatility-score: u0, last-rebalanced: u0, optimization-score: u0 }
      (map-get? portfolio-analytics { trader: trader })
    ))
    (risk-calculation (calculate-portfolio-risk portfolio))
  )
    ;; Create risk assessment
    (map-set risk-assessments
      { assessment-id: assessment-id }
      {
        trader: trader,
        portfolio-value: (get total-value portfolio),
        risk-level: (get risk-level risk-calculation),
        var-95: (get var-95 risk-calculation),
        max-drawdown: (get max-drawdown risk-calculation),
        concentration-risk: (get concentration-risk risk-calculation),
        calculated-at: stacks-block-height,
        valid-until: (+ stacks-block-height u144),
        recommendation: (get recommendation risk-calculation)
      }
    )
    
    ;; Update risk assessment ID
    (var-set next-risk-assessment-id (+ assessment-id u1))
    
    ;; Log risk alert if needed (no try! needed for logging)
    (if (> (get risk-level risk-calculation) RISK_HIGH)
        (log-risk-alert trader (get risk-level risk-calculation))
        true
    )
    
    (ok assessment-id)
  )
)

(define-public (update-position-monitor 
  (trader principal) 
  (contract-id uint) 
  (current-value uint)
  (unrealized-pnl int)
)
  (let (
    (existing-monitor (map-get? position-monitors { trader: trader, contract-id: contract-id }))
    (risk-score (calculate-position-risk current-value unrealized-pnl))
    (margin-util (calculate-margin-utilization trader current-value))
  )
    ;; Validation
    (asserts! (is-authorized-settler tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> current-value u0) ERR_INVALID_AMOUNT)
    
    ;; Update position monitor
    (map-set position-monitors
      { trader: trader, contract-id: contract-id }
      {
        current-value: current-value,
        entry-value: (match existing-monitor 
          some-monitor (get entry-value some-monitor)
          current-value
        ),
        unrealized-pnl: unrealized-pnl,
        risk-score: risk-score,
        margin-utilization: margin-util,
        last-updated: stacks-block-height,
        status: POSITION_ACTIVE,
        auto-liquidate: (> risk-score (var-get liquidation-threshold))
      }
    )
    
    ;; Log liquidation warning if needed
    (if (> margin-util (var-get liquidation-threshold))
        (log-liquidation-warning trader contract-id)
        true
    )
    
    (ok true)
  )
)

;; Portfolio Optimization Functions
(define-public (rebalance-portfolio (trader principal) (target-weights (list 5 uint)))
  (let (
    (current-portfolio (unwrap! (map-get? portfolio-analytics { trader: trader }) ERR_INVALID_PORTFOLIO))
    (rebalance-cost (calculate-rebalance-cost current-portfolio target-weights))
  )
    ;; Validation
    (asserts! (is-eq tx-sender trader) ERR_UNAUTHORIZED)
    (asserts! (not (var-get emergency-mode)) ERR_SETTLEMENT_FAILED)
    (asserts! (is-valid-weight-distribution target-weights) ERR_INVALID_AMOUNT)
    
    ;; Execute rebalancing
    (map-set portfolio-analytics
      { trader: trader }
      (merge current-portfolio {
        last-rebalanced: stacks-block-height,
        optimization-score: (+ (get optimization-score current-portfolio) u10)
      })
    )
    
    (ok rebalance-cost)
  )
)

(define-public (set-risk-profile 
  (risk-tolerance uint)
  (max-position-size uint)
  (auto-rebalance bool)
  (notification-threshold uint)
)
  (begin
    ;; Validation
    (asserts! (and (>= risk-tolerance RISK_LOW) (<= risk-tolerance RISK_CRITICAL)) ERR_INVALID_RISK_LEVEL)
    (asserts! (> max-position-size u0) ERR_INVALID_AMOUNT)
    (asserts! (<= max-position-size (var-get max-risk-exposure)) ERR_RISK_LIMIT_EXCEEDED)
    (asserts! (<= notification-threshold u10000) ERR_THRESHOLD_EXCEEDED)
    
    ;; Update risk profile
    (map-set trader-risk-profiles
      { trader: tx-sender }
      {
        risk-tolerance: risk-tolerance,
        max-position-size: max-position-size,
        auto-rebalance: auto-rebalance,
        notification-threshold: notification-threshold,
        total-trades: u0,
        success-rate: u0,
        avg-holding-period: u0
      }
    )
    
    (ok true)
  )
)

;; Helper Functions (Private)
(define-private (calculate-portfolio-risk (portfolio (tuple (total-value uint) (diversification-score uint) (sharpe-ratio uint) (max-drawdown-30d uint) (volatility-score uint) (last-rebalanced uint) (optimization-score uint))))
  (let (
    (value (get total-value portfolio))
    (volatility (get volatility-score portfolio))
    (drawdown (get max-drawdown-30d portfolio))
  )
    {
      risk-level: (if (> volatility u8000) RISK_CRITICAL
                     (if (> volatility u6000) RISK_HIGH
                        (if (> volatility u4000) RISK_MEDIUM RISK_LOW))),
      var-95: (/ (* value volatility) u10000),
      max-drawdown: drawdown,
      concentration-risk: (- u10000 (get diversification-score portfolio)),
      recommendation: "Monitor position sizing"
    }
  )
)

(define-private (calculate-position-risk (current-value uint) (unrealized-pnl int))
  (let (
    (abs-pnl (if (>= unrealized-pnl 0) 
                (to-uint unrealized-pnl) 
                (to-uint (- 0 unrealized-pnl))))
    (pnl-percentage (if (> current-value u0) 
                       (/ (* abs-pnl u10000) current-value)
                       u0))
  )
    (if (> pnl-percentage u2000) u8000
        (if (> pnl-percentage u1000) u6000
            u3000))
  )
)

(define-private (calculate-margin-utilization (trader principal) (position-value uint))
  (let (
    (estimated-margin (* position-value u2000))
  )
    (if (> estimated-margin u0)
        (/ (* position-value u10000) estimated-margin)
        u0)
  )
)

(define-private (calculate-rebalance-cost (portfolio (tuple (total-value uint) (diversification-score uint) (sharpe-ratio uint) (max-drawdown-30d uint) (volatility-score uint) (last-rebalanced uint) (optimization-score uint))) (target-weights (list 5 uint)))
  (/ (get total-value portfolio) u100)
)

(define-private (log-risk-alert (trader principal) (risk-level uint))
  ;; Simple logging function - returns bool, not response
  true
)

(define-private (log-liquidation-warning (trader principal) (contract-id uint))
  ;; Simple logging function - returns bool, not response  
  true
)

(define-private (add-to-settlement-queue (target-block uint) (settlement-id uint))
  (let (
    (existing-queue (default-to 
      { settlement-ids: (list), total-settlements: u0, estimated-gas: u0, priority-level: u1 }
      (map-get? settlement-queue { target-block: target-block })
    ))
  )
    (match (as-max-len? (append (get settlement-ids existing-queue) settlement-id) u50)
      updated-ids (map-set settlement-queue
        { target-block: target-block }
        {
          settlement-ids: updated-ids,
          total-settlements: (+ (get total-settlements existing-queue) u1),
          estimated-gas: (+ (get estimated-gas existing-queue) u50),
          priority-level: (get priority-level existing-queue)
        }
      )
      false ;; Queue full, silently fail
    )
  )
)

(define-private (is-valid-weight-distribution (weights (list 5 uint)))
  (is-eq (fold + weights u0) u10000)
)

(define-private (is-authorized-settler (settler principal))
  (default-to false (get authorized (map-get? authorized-settlers { settler: settler })))
)

;; Read-only Functions
(define-read-only (get-settlement-info (settlement-id uint))
  (map-get? automated-settlements { settlement-id: settlement-id })
)

(define-read-only (get-risk-assessment (assessment-id uint))
  (map-get? risk-assessments { assessment-id: assessment-id })
)

(define-read-only (get-position-monitor (trader principal) (contract-id uint))
  (map-get? position-monitors { trader: trader, contract-id: contract-id })
)

(define-read-only (get-trader-risk-profile (trader principal))
  (map-get? trader-risk-profiles { trader: trader })
)

(define-read-only (get-portfolio-analytics (trader principal))
  (map-get? portfolio-analytics { trader: trader })
)

(define-read-only (get-settlement-queue-info (target-block uint))
  (map-get? settlement-queue { target-block: target-block })
)

(define-read-only (get-next-settlement-id)
  (var-get next-settlement-id)
)

(define-read-only (get-contract-settings)
  {
    settlement-window: (var-get settlement-window),
    max-risk-exposure: (var-get max-risk-exposure),
    liquidation-threshold: (var-get liquidation-threshold),
    auto-settlement-enabled: (var-get auto-settlement-enabled),
    emergency-mode: (var-get emergency-mode)
  }
)

;; Admin Settings
(define-public (update-settlement-window (new-window uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (>= new-window u144) (<= new-window u4320)) ERR_INVALID_PERIOD)
    (ok (var-set settlement-window new-window))
  )
)

(define-public (update-max-risk-exposure (new-limit uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-limit u0) ERR_INVALID_AMOUNT)
    (ok (var-set max-risk-exposure new-limit))
  )
)

(define-public (update-liquidation-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (>= new-threshold u5000) (<= new-threshold u9500)) ERR_THRESHOLD_EXCEEDED)
    (ok (var-set liquidation-threshold new-threshold))
  )
)

(define-public (toggle-auto-settlement)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set auto-settlement-enabled (not (var-get auto-settlement-enabled))))
  )
)