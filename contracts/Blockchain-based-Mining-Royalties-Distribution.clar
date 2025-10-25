(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_POOL_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_POOL_EXISTS (err u104))
(define-constant ERR_NO_STAKE (err u105))
(define-constant ERR_POOL_INACTIVE (err u106))
(define-constant ERR_INVALID_SHARE (err u107))
(define-constant ERR_DISTRIBUTION_FAILED (err u108))

(define-data-var contract-owner principal tx-sender)
(define-data-var pool-counter uint u0)
(define-data-var total-pools uint u0)

(define-map mining-pools
    uint
    {
        name: (string-ascii 50),
        owner: principal,
        total-revenue: uint,
        total-distributed: uint,
        active: bool,
        created-at: uint,
        royalty-rate: uint,
        min-stake: uint,
    }
)

(define-map pool-stakes
    {
        pool-id: uint,
        staker: principal,
    }
    {
        amount: uint,
        last-claim: uint,
        pending-rewards: uint,
    }
)

(define-map pool-total-stakes
    uint
    uint
)

(define-map user-pools
    principal
    (list 100 uint)
)

(define-map pool-revenue-history
    {
        pool-id: uint,
        block: uint,
    }
    uint
)

(define-map pool-participants
    uint
    (list 500 principal)
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-pool-counter)
    (var-get pool-counter)
)

(define-read-only (get-total-pools)
    (var-get total-pools)
)

(define-read-only (get-mining-pool (pool-id uint))
    (map-get? mining-pools pool-id)
)

(define-read-only (get-pool-stake
        (pool-id uint)
        (staker principal)
    )
    (map-get? pool-stakes {
        pool-id: pool-id,
        staker: staker,
    })
)

(define-read-only (get-pool-total-stakes (pool-id uint))
    (default-to u0 (map-get? pool-total-stakes pool-id))
)

(define-read-only (get-user-pools (user principal))
    (default-to (list) (map-get? user-pools user))
)

(define-read-only (get-pool-participants (pool-id uint))
    (default-to (list) (map-get? pool-participants pool-id))
)

(define-read-only (calculate-rewards
        (pool-id uint)
        (staker principal)
    )
    (let (
            (pool-data (unwrap! (map-get? mining-pools pool-id) (err u0)))
            (stake-data (unwrap!
                (map-get? pool-stakes {
                    pool-id: pool-id,
                    staker: staker,
                })
                (err u0)
            ))
            (total-stakes (get-pool-total-stakes pool-id))
            (pool-revenue (get total-revenue pool-data))
            (stake-amount (get amount stake-data))
            (last-claim (get last-claim stake-data))
            (pending (get pending-rewards stake-data))
        )
        (if (> total-stakes u0)
            (ok (+ pending (/ (* pool-revenue stake-amount) total-stakes)))
            (ok u0)
        )
    )
)

(define-read-only (get-pool-revenue-at-block
        (pool-id uint)
        (block uint)
    )
    (default-to u0
        (map-get? pool-revenue-history {
            pool-id: pool-id,
            block: block,
        })
    )
)

(define-public (create-mining-pool
        (name (string-ascii 50))
        (royalty-rate uint)
        (min-stake uint)
    )
    (let (
            (new-pool-id (+ (var-get pool-counter) u1))
            (current-block stacks-block-height)
        )
        (asserts! (< royalty-rate u10000) ERR_INVALID_SHARE)
        (asserts! (> min-stake u0) ERR_INVALID_AMOUNT)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)

        (map-set mining-pools new-pool-id {
            name: name,
            owner: tx-sender,
            total-revenue: u0,
            total-distributed: u0,
            active: true,
            created-at: current-block,
            royalty-rate: royalty-rate,
            min-stake: min-stake,
        })

        (map-set pool-total-stakes new-pool-id u0)
        (map-set pool-participants new-pool-id (list))

        (var-set pool-counter new-pool-id)
        (var-set total-pools (+ (var-get total-pools) u1))

        (ok new-pool-id)
    )
)

(define-public (stake-in-pool
        (pool-id uint)
        (amount uint)
    )
    (let (
            (pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND))
            (current-stake-data (map-get? pool-stakes {
                pool-id: pool-id,
                staker: tx-sender,
            }))
            (current-total-stakes (get-pool-total-stakes pool-id))
            (current-participants (get-pool-participants pool-id))
        )
        (asserts! (get active pool-data) ERR_POOL_INACTIVE)
        (asserts! (>= amount (get min-stake pool-data)) ERR_INVALID_AMOUNT)

        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (match current-stake-data
            existing-stake (let (
                    (new-amount (+ (get amount existing-stake) amount))
                    (pending (get pending-rewards existing-stake))
                )
                (map-set pool-stakes {
                    pool-id: pool-id,
                    staker: tx-sender,
                } {
                    amount: new-amount,
                    last-claim: stacks-block-height,
                    pending-rewards: pending,
                })
            )
            (begin
                (map-set pool-stakes {
                    pool-id: pool-id,
                    staker: tx-sender,
                } {
                    amount: amount,
                    last-claim: stacks-block-height,
                    pending-rewards: u0,
                })
                (map-set pool-participants pool-id
                    (unwrap!
                        (as-max-len? (append current-participants tx-sender) u500)
                        ERR_DISTRIBUTION_FAILED
                    ))
                (map-set user-pools tx-sender
                    (unwrap!
                        (as-max-len? (append (get-user-pools tx-sender) pool-id)
                            u100
                        )
                        ERR_DISTRIBUTION_FAILED
                    ))
            )
        )

        (map-set pool-total-stakes pool-id (+ current-total-stakes amount))
        (ok true)
    )
)

(define-public (add-revenue
        (pool-id uint)
        (revenue uint)
    )
    (let (
            (pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND))
            (current-block stacks-block-height)
        )
        (asserts! (is-eq tx-sender (get owner pool-data)) ERR_UNAUTHORIZED)
        (asserts! (> revenue u0) ERR_INVALID_AMOUNT)
        (asserts! (get active pool-data) ERR_POOL_INACTIVE)

        (try! (stx-transfer? revenue tx-sender (as-contract tx-sender)))

        (map-set mining-pools pool-id
            (merge pool-data { total-revenue: (+ (get total-revenue pool-data) revenue) })
        )

        (map-set pool-revenue-history {
            pool-id: pool-id,
            block: current-block,
        }
            revenue
        )

        (ok true)
    )
)

(define-public (claim-rewards (pool-id uint))
    (let (
            (pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND))
            (stake-data (unwrap!
                (map-get? pool-stakes {
                    pool-id: pool-id,
                    staker: tx-sender,
                })
                ERR_NO_STAKE
            ))
            (rewards (unwrap! (calculate-rewards pool-id tx-sender)
                ERR_DISTRIBUTION_FAILED
            ))
        )
        (asserts! (> rewards u0) ERR_INSUFFICIENT_BALANCE)

        (try! (as-contract (stx-transfer? rewards tx-sender tx-sender)))

        (map-set pool-stakes {
            pool-id: pool-id,
            staker: tx-sender,
        }
            (merge stake-data {
                last-claim: stacks-block-height,
                pending-rewards: u0,
            })
        )

        (map-set mining-pools pool-id
            (merge pool-data { total-distributed: (+ (get total-distributed pool-data) rewards) })
        )

        (ok rewards)
    )
)

(define-public (withdraw-stake
        (pool-id uint)
        (amount uint)
    )
    (let (
            (pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND))
            (stake-data (unwrap!
                (map-get? pool-stakes {
                    pool-id: pool-id,
                    staker: tx-sender,
                })
                ERR_NO_STAKE
            ))
            (current-amount (get amount stake-data))
            (current-total-stakes (get-pool-total-stakes pool-id))
        )
        (asserts! (<= amount current-amount) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

        (let ((new-amount (- current-amount amount)))
            (if (is-eq new-amount u0)
                (map-delete pool-stakes {
                    pool-id: pool-id,
                    staker: tx-sender,
                })
                (map-set pool-stakes {
                    pool-id: pool-id,
                    staker: tx-sender,
                }
                    (merge stake-data { amount: new-amount })
                )
            )
        )

        (map-set pool-total-stakes pool-id (- current-total-stakes amount))
        (ok true)
    )
)

(define-public (toggle-pool-status (pool-id uint))
    (let ((pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get owner pool-data)) ERR_UNAUTHORIZED)

        (map-set mining-pools pool-id
            (merge pool-data { active: (not (get active pool-data)) })
        )

        (ok true)
    )
)

(define-public (update-pool-settings
        (pool-id uint)
        (new-royalty-rate uint)
        (new-min-stake uint)
    )
    (let ((pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get owner pool-data)) ERR_UNAUTHORIZED)
        (asserts! (< new-royalty-rate u10000) ERR_INVALID_SHARE)
        (asserts! (> new-min-stake u0) ERR_INVALID_AMOUNT)

        (map-set mining-pools pool-id
            (merge pool-data {
                royalty-rate: new-royalty-rate,
                min-stake: new-min-stake,
            })
        )

        (ok true)
    )
)

(define-public (emergency-withdraw (pool-id uint))
    (let ((pool-data (unwrap! (map-get? mining-pools pool-id) ERR_POOL_NOT_FOUND)))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)

        (try! (as-contract (stx-transfer? (stx-get-balance (as-contract tx-sender)) tx-sender
            (var-get contract-owner)
        )))

        (ok true)
    )
)

(define-data-var admin-owner principal (var-get contract-owner))
(define-data-var admin-pending-owner (optional principal) none)

(define-read-only (admin-get-owner)
    (var-get admin-owner)
)

(define-read-only (admin-get-pending-owner)
    (var-get admin-pending-owner)
)

(define-public (admin-propose-owner (p principal))
    (begin
        (if (is-eq tx-sender (var-get admin-owner))
            (begin
                (var-set admin-pending-owner (some p))
                (ok true)
            )
            (err u100)
        )
    )
)

(define-public (admin-cancel-ownership-proposal)
    (begin
        (if (is-eq tx-sender (var-get admin-owner))
            (begin
                (var-set admin-pending-owner none)
                (ok true)
            )
            (err u100)
        )
    )
)

(define-public (admin-accept-ownership)
    (match (var-get admin-pending-owner)
        new-owner (if (is-eq tx-sender new-owner)
            (begin
                (var-set admin-owner new-owner)
                (var-set admin-pending-owner none)
                (ok true)
            )
            (err u101)
        )
        (err u102)
    )
)
