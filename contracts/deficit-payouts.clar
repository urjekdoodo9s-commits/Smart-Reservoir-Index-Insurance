;; deficit-payouts.clar
;; Trigger payouts when allocation shortfalls occur for Smart Reservoir Index Insurance
;; Manages policy registrations, premium pooling, and automated payout calculations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-policy-exists (err u202))
(define-constant err-policy-not-found (err u203))
(define-constant err-policy-inactive (err u204))
(define-constant err-insufficient-pool (err u205))
(define-constant err-invalid-amount (err u206))
(define-constant err-invalid-claim (err u207))
(define-constant err-limit-exceeded (err u208))
(define-constant err-transfer-failed (err u209))
(define-constant err-contract-paused (err u210))

;; Basis points constant (10000 = 100%)
(define-constant basis-points u10000)
(define-constant default-payout-multiplier u10000)
(define-constant min-premium u1000000)

;; Data Variables
(define-data-var insurer-pool uint u0)
(define-data-var total-policies uint u0)
(define-data-var total-claims uint u0)
(define-data-var total-payouts uint u0)
(define-data-var payout-multiplier uint default-payout-multiplier)
(define-data-var contract-paused bool false)
(define-data-var minimum-premium uint min-premium)

;; Policy structure
(define-map policies
  { holder: principal }
  {
    coverage-limit: uint,
    remaining-limit: uint,
    per-claim-cap: uint,
    premium-paid: uint,
    active: bool,
    registration-height: uint,
    last-claim-height: uint
  }
)

;; Claims history
(define-map claims
  { claim-id: uint }
  {
    holder: principal,
    demand: uint,
    allocation: uint,
    deficit: uint,
    payout: uint,
    claim-height: uint,
    processed: bool
  }
)

;; Pool contribution tracking
(define-map pool-contributions
  { contributor: principal }
  { total-contributed: uint }
)

;; Administrative Functions

(define-read-only (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-public (set-payout-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-multiplier basis-points) err-invalid-amount)
    (ok (var-set payout-multiplier new-multiplier))
  )
)

(define-public (set-minimum-premium (new-minimum uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set minimum-premium new-minimum))
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set contract-paused true))
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set contract-paused false))
  )
)

;; Pool Management Functions

(define-public (fund-insurer-pool (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (let
      (
        (current-pool (var-get insurer-pool))
        (current-contribution (default-to { total-contributed: u0 } 
                                (map-get? pool-contributions { contributor: tx-sender })))
      )
      (var-set insurer-pool (+ current-pool amount))
      (map-set pool-contributions
        { contributor: tx-sender }
        { total-contributed: (+ (get total-contributed current-contribution) amount) }
      )
      (ok (var-get insurer-pool))
    )
  )
)

(define-public (withdraw-from-pool (amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= amount (var-get insurer-pool)) err-insufficient-pool)
    
    (let
      (
        (current-pool (var-get insurer-pool))
      )
      (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
      (var-set insurer-pool (- current-pool amount))
      (ok (var-get insurer-pool))
    )
  )
)

;; Policy Management Functions

(define-public (register-policy (coverage-limit uint) (per-claim-cap uint) (premium uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? policies { holder: tx-sender })) err-policy-exists)
    (asserts! (> coverage-limit u0) err-invalid-amount)
    (asserts! (> per-claim-cap u0) err-invalid-amount)
    (asserts! (<= per-claim-cap coverage-limit) err-invalid-amount)
    (asserts! (>= premium (var-get minimum-premium)) err-invalid-amount)
    
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    (let
      (
        (current-pool (var-get insurer-pool))
      )
      (map-set policies
        { holder: tx-sender }
        {
          coverage-limit: coverage-limit,
          remaining-limit: coverage-limit,
          per-claim-cap: per-claim-cap,
          premium-paid: premium,
          active: true,
          registration-height: stacks-block-height,
          last-claim-height: u0
        }
      )
      (var-set insurer-pool (+ current-pool premium))
      (var-set total-policies (+ (var-get total-policies) u1))
      (ok true)
    )
  )
)

(define-public (deactivate-policy)
  (let
    (
      (policy (unwrap! (map-get? policies { holder: tx-sender }) err-policy-not-found))
    )
    (asserts! (get active policy) err-policy-inactive)
    
    (map-set policies
      { holder: tx-sender }
      (merge policy { active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-policy)
  (let
    (
      (policy (unwrap! (map-get? policies { holder: tx-sender }) err-policy-not-found))
    )
    (asserts! (not (get active policy)) err-policy-inactive)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (map-set policies
      { holder: tx-sender }
      (merge policy { active: true })
    )
    (ok true)
  )
)

;; Payout Calculation Functions

(define-private (calculate-payout (demand uint) (allocation uint) (per-claim-cap uint) (remaining-limit uint))
  (let
    (
      (deficit (if (> demand allocation) (- demand allocation) u0))
      (multiplier (var-get payout-multiplier))
      (base-payout (/ (* deficit multiplier) basis-points))
      (capped-payout (if (< base-payout per-claim-cap) base-payout per-claim-cap))
      (final-payout (if (< capped-payout remaining-limit) capped-payout remaining-limit))
    )
    final-payout
  )
)

(define-public (file-claim (demand uint) (allocation uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (let
      (
        (policy (unwrap! (map-get? policies { holder: tx-sender }) err-policy-not-found))
        (claim-id (var-get total-claims))
      )
      (asserts! (get active policy) err-policy-inactive)
      (asserts! (> demand allocation) err-invalid-claim)
      (asserts! (> (get remaining-limit policy) u0) err-limit-exceeded)
      
      (let
        (
          (deficit (- demand allocation))
          (payout-amount (calculate-payout demand allocation 
                                          (get per-claim-cap policy) 
                                          (get remaining-limit policy)))
          (current-pool (var-get insurer-pool))
        )
        (asserts! (>= current-pool payout-amount) err-insufficient-pool)
        
        ;; Record claim
        (map-set claims
          { claim-id: claim-id }
          {
            holder: tx-sender,
            demand: demand,
            allocation: allocation,
            deficit: deficit,
            payout: payout-amount,
            claim-height: stacks-block-height,
            processed: true
          }
        )
        
        ;; Update policy
        (map-set policies
          { holder: tx-sender }
          (merge policy {
            remaining-limit: (- (get remaining-limit policy) payout-amount),
            last-claim-height: stacks-block-height
          })
        )
        
        ;; Transfer payout
        (try! (as-contract (stx-transfer? payout-amount tx-sender tx-sender)))
        
        ;; Update totals
        (var-set insurer-pool (- current-pool payout-amount))
        (var-set total-claims (+ claim-id u1))
        (var-set total-payouts (+ (var-get total-payouts) payout-amount))
        
        (ok { claim-id: claim-id, payout: payout-amount })
      )
    )
  )
)

;; Read-Only Functions

(define-read-only (get-insurer-pool)
  (ok (var-get insurer-pool))
)

(define-read-only (get-total-policies)
  (ok (var-get total-policies))
)

(define-read-only (get-total-claims)
  (ok (var-get total-claims))
)

(define-read-only (get-total-payouts)
  (ok (var-get total-payouts))
)

(define-read-only (get-payout-multiplier)
  (ok (var-get payout-multiplier))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-policy (holder principal))
  (ok (map-get? policies { holder: holder }))
)

(define-read-only (get-claim (claim-id uint))
  (ok (map-get? claims { claim-id: claim-id }))
)

(define-read-only (get-pool-contribution (contributor principal))
  (ok (map-get? pool-contributions { contributor: contributor }))
)

(define-read-only (get-contract-stats)
  (ok {
    pool-balance: (var-get insurer-pool),
    total-policies: (var-get total-policies),
    total-claims: (var-get total-claims),
    total-payouts: (var-get total-payouts),
    payout-multiplier: (var-get payout-multiplier),
    paused: (var-get contract-paused)
  })
)

(define-read-only (estimate-payout (holder principal) (demand uint) (allocation uint))
  (match (map-get? policies { holder: holder })
    policy
    (if (and (get active policy) (> demand allocation))
      (ok (calculate-payout demand allocation (get per-claim-cap policy) (get remaining-limit policy)))
      (ok u0)
    )
    (ok u0)
  )
)

(define-read-only (get-policy-status (holder principal))
  (match (map-get? policies { holder: holder })
    policy
    (ok {
      exists: true,
      active: (get active policy),
      coverage-limit: (get coverage-limit policy),
      remaining-limit: (get remaining-limit policy),
      utilization-percent: (if (> (get coverage-limit policy) u0)
                             (/ (* (- (get coverage-limit policy) (get remaining-limit policy)) u100) 
                                (get coverage-limit policy))
                             u0)
    })
    (ok {
      exists: false,
      active: false,
      coverage-limit: u0,
      remaining-limit: u0,
      utilization-percent: u0
    })
  )
)
