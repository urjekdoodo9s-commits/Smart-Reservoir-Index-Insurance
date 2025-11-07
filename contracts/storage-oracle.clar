;; storage-oracle.clar
;; Integrates storage levels and inflow forecasts for Smart Reservoir Index Insurance
;; Records reservoir measurements, computes storage indices, maintains historical data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-storage (err u102))
(define-constant err-invalid-capacity (err u103))
(define-constant err-invalid-index (err u104))
(define-constant err-observation-not-found (err u105))
(define-constant err-buffer-full (err u106))

;; Basis points constant (10000 = 100%)
(define-constant basis-points u10000)

;; Maximum observations to store (rolling window)
(define-constant max-observations u365)

;; Data Variables
(define-data-var oracle-address principal contract-owner)
(define-data-var current-storage uint u0)
(define-data-var reservoir-capacity uint u0)
(define-data-var storage-index uint u0)
(define-data-var inflow-forecast uint u0)
(define-data-var inflow-index uint u0)
(define-data-var last-update-height uint u0)
(define-data-var observation-count uint u0)

;; Observation structure for historical data
(define-map observations
  { id: uint }
  {
    storage: uint,
    capacity: uint,
    storage-bp: uint,
    inflow: uint,
    block-height: uint,
    timestamp: uint
  }
)

;; Data provider registry
(define-map authorized-providers principal bool)

;; Authorization Functions

(define-read-only (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-read-only (is-authorized-provider (provider principal))
  (default-to false (map-get? authorized-providers provider))
)

(define-public (set-oracle-address (new-oracle principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set oracle-address new-oracle))
  )
)

(define-public (add-authorized-provider (provider principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-providers provider true))
  )
)

(define-public (remove-authorized-provider (provider principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-delete authorized-providers provider))
  )
)

;; Core Storage Functions

(define-private (calculate-storage-index (storage uint) (capacity uint))
  (if (is-eq capacity u0)
    u0
    (/ (* storage basis-points) capacity)
  )
)

(define-private (calculate-inflow-index (current-inflow uint) (normal-inflow uint))
  (if (is-eq normal-inflow u0)
    basis-points
    (/ (* current-inflow basis-points) normal-inflow)
  )
)

(define-private (add-observation (storage uint) (capacity uint) (storage-bp uint) (inflow uint))
  (let
    (
      (current-count (var-get observation-count))
      (next-id (if (< current-count max-observations)
                   current-count
                   (mod current-count max-observations)))
    )
    (map-set observations
      { id: next-id }
      {
        storage: storage,
        capacity: capacity,
        storage-bp: storage-bp,
        inflow: inflow,
        block-height: stacks-block-height,
        timestamp: burn-block-height
      }
    )
    (var-set observation-count (+ current-count u1))
    (ok next-id)
  )
)

(define-public (update-storage-data (storage uint) (capacity uint))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-provider tx-sender)) err-unauthorized)
    (asserts! (> capacity u0) err-invalid-capacity)
    (asserts! (<= storage capacity) err-invalid-storage)
    
    (let
      (
        (new-storage-index (calculate-storage-index storage capacity))
      )
      (var-set current-storage storage)
      (var-set reservoir-capacity capacity)
      (var-set storage-index new-storage-index)
      (var-set last-update-height stacks-block-height)
      
      (unwrap-panic (add-observation storage capacity new-storage-index (var-get inflow-forecast)))
      (ok new-storage-index)
    )
  )
)

(define-public (update-inflow-forecast (forecast uint) (normal-inflow uint))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-provider tx-sender)) err-unauthorized)
    
    (let
      (
        (new-inflow-index (calculate-inflow-index forecast normal-inflow))
      )
      (var-set inflow-forecast forecast)
      (var-set inflow-index new-inflow-index)
      (var-set last-update-height stacks-block-height)
      (ok new-inflow-index)
    )
  )
)

(define-public (update-full-data (storage uint) (capacity uint) (forecast uint) (normal-inflow uint))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-provider tx-sender)) err-unauthorized)
    (asserts! (> capacity u0) err-invalid-capacity)
    (asserts! (<= storage capacity) err-invalid-storage)
    
    (let
      (
        (new-storage-index (calculate-storage-index storage capacity))
        (new-inflow-index (calculate-inflow-index forecast normal-inflow))
      )
      (var-set current-storage storage)
      (var-set reservoir-capacity capacity)
      (var-set storage-index new-storage-index)
      (var-set inflow-forecast forecast)
      (var-set inflow-index new-inflow-index)
      (var-set last-update-height stacks-block-height)
      
      (unwrap-panic (add-observation storage capacity new-storage-index forecast))
      (ok { storage-bp: new-storage-index, inflow-bp: new-inflow-index })
    )
  )
)

;; Read-Only Functions

(define-read-only (get-current-storage)
  (ok (var-get current-storage))
)

(define-read-only (get-reservoir-capacity)
  (ok (var-get reservoir-capacity))
)

(define-read-only (get-storage-index)
  (ok (var-get storage-index))
)

(define-read-only (get-inflow-forecast)
  (ok (var-get inflow-forecast))
)

(define-read-only (get-inflow-index)
  (ok (var-get inflow-index))
)

(define-read-only (get-last-update-height)
  (ok (var-get last-update-height))
)

(define-read-only (get-observation-count)
  (ok (var-get observation-count))
)

(define-read-only (get-observation (id uint))
  (ok (map-get? observations { id: id }))
)

(define-read-only (get-all-data)
  (ok {
    storage: (var-get current-storage),
    capacity: (var-get reservoir-capacity),
    storage-index: (var-get storage-index),
    inflow-forecast: (var-get inflow-forecast),
    inflow-index: (var-get inflow-index),
    last-update: (var-get last-update-height),
    observation-count: (var-get observation-count)
  })
)

(define-read-only (get-storage-percentage)
  (let
    (
      (capacity (var-get reservoir-capacity))
      (storage (var-get current-storage))
    )
    (if (is-eq capacity u0)
      (ok u0)
      (ok (/ (* storage u100) capacity))
    )
  )
)

(define-read-only (get-recent-observations (count uint))
  (let
    (
      (total-count (var-get observation-count))
      (observations-to-fetch (if (< total-count count) total-count count))
    )
    (ok observations-to-fetch)
  )
)
