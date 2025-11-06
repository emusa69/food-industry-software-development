;; Recipe Management Smart Contract
;; Handles recipe storage, batch tracking, and inventory control for food industry applications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-batch (err u103))

;; Data Variables
(define-data-var recipe-counter uint u0)
(define-data-var batch-counter uint u0)

;; Data Maps
(define-map recipes
  { recipe-id: uint }
  {
    name: (string-ascii 100),
    creator: principal,
    ingredients: (string-ascii 500),
    instructions: (string-ascii 1000),
    yield-amount: uint,
    active: bool
  }
)

(define-map batches
  { batch-id: uint }
  {
    recipe-id: uint,
    produced-by: principal,
    quantity: uint,
    production-date: uint,
    expiry-date: uint,
    status: (string-ascii 20)
  }
)

(define-map inventory
  { batch-id: uint }
  { current-quantity: uint }
)

;; Public Functions

(define-public (create-recipe (name (string-ascii 100)) (ingredients (string-ascii 500)) (instructions (string-ascii 1000)) (yield-amount uint))
  (let
    (
      (recipe-id (+ (var-get recipe-counter) u1))
    )
    (map-set recipes
      { recipe-id: recipe-id }
      {
        name: name,
        creator: tx-sender,
        ingredients: ingredients,
        instructions: instructions,
        yield-amount: yield-amount,
        active: true
      }
    )
    (var-set recipe-counter recipe-id)
    (ok recipe-id)
  )
)

(define-public (create-batch (recipe-id uint) (quantity uint) (production-date uint) (expiry-date uint))
  (let
    (
      (batch-id (+ (var-get batch-counter) u1))
      (recipe (map-get? recipes { recipe-id: recipe-id }))
    )
    (asserts! (is-some recipe) err-not-found)
    (map-set batches
      { batch-id: batch-id }
      {
        recipe-id: recipe-id,
        produced-by: tx-sender,
        quantity: quantity,
        production-date: production-date,
        expiry-date: expiry-date,
        status: "active"
      }
    )
    (map-set inventory
      { batch-id: batch-id }
      { current-quantity: quantity }
    )
    (var-set batch-counter batch-id)
    (ok batch-id)
  )
)

(define-public (update-inventory (batch-id uint) (new-quantity uint))
  (let
    (
      (batch (map-get? batches { batch-id: batch-id }))
    )
    (asserts! (is-some batch) err-not-found)
    (asserts! (is-eq (get produced-by (unwrap-panic batch)) tx-sender) err-unauthorized)
    (map-set inventory
      { batch-id: batch-id }
      { current-quantity: new-quantity }
    )
    (ok true)
  )
)

(define-public (deactivate-recipe (recipe-id uint))
  (let
    (
      (recipe (map-get? recipes { recipe-id: recipe-id }))
    )
    (asserts! (is-some recipe) err-not-found)
    (asserts! (is-eq (get creator (unwrap-panic recipe)) tx-sender) err-unauthorized)
    (map-set recipes
      { recipe-id: recipe-id }
      (merge (unwrap-panic recipe) { active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-recipe (recipe-id uint))
  (ok (map-get? recipes { recipe-id: recipe-id }))
)

(define-read-only (get-batch (batch-id uint))
  (ok (map-get? batches { batch-id: batch-id }))
)

(define-read-only (get-inventory (batch-id uint))
  (ok (map-get? inventory { batch-id: batch-id }))
)

(define-read-only (get-recipe-count)
  (ok (var-get recipe-counter))
)

(define-read-only (get-batch-count)
  (ok (var-get batch-counter))
)
