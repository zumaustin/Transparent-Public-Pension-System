(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-eligible (err u105))
(define-constant err-already-claimed (err u106))
(define-constant err-future-date (err u107))
(define-constant err-invalid-participant (err u108))
(define-constant err-withdrawal-limit (err u109))
(define-constant err-cooldown-period (err u110))

(define-data-var next-participant-id uint u1)
(define-data-var total-contributions uint u0)
(define-data-var total-benefits-paid uint u0)
(define-data-var minimum-contribution uint u1000000)
(define-data-var retirement-age uint u65)
(define-data-var contribution-multiplier uint u150)
(define-data-var early-withdrawal-penalty uint u2000)
(define-data-var withdrawal-cooldown-blocks uint u4380)

(define-map participants
    { participant-id: uint }
    {
        wallet: principal,
        birth-year: uint,
        registration-block: uint,
        total-contributed: uint,
        last-contribution-block: uint,
        is-active: bool,
        benefit-claimed: uint,
    }
)

(define-map participant-lookup
    { wallet: principal }
    { participant-id: uint }
)

(define-map contributions
    {
        participant-id: uint,
        contribution-id: uint,
    }
    {
        amount: uint,
        block-height: uint,
        timestamp: uint,
    }
)

(define-map participant-contribution-count
    { participant-id: uint }
    { count: uint }
)

(define-map withdrawal-history
    {
        participant-id: uint,
        withdrawal-id: uint,
    }
    {
        amount: uint,
        penalty: uint,
        block-height: uint,
    }
)

(define-map participant-withdrawal-count
    { participant-id: uint }
    { count: uint }
)

(define-map annual-fund-status
    { year: uint }
    {
        total-contributions: uint,
        total-benefits: uint,
        active-participants: uint,
    }
)

(define-read-only (get-participant (participant-id uint))
    (map-get? participants { participant-id: participant-id })
)

(define-read-only (get-participant-by-wallet (wallet principal))
    (match (map-get? participant-lookup { wallet: wallet })
        lookup-data (get-participant (get participant-id lookup-data))
        none
    )
)

(define-read-only (get-contribution
        (participant-id uint)
        (contribution-id uint)
    )
    (map-get? contributions {
        participant-id: participant-id,
        contribution-id: contribution-id,
    })
)

(define-read-only (get-total-contributions)
    (var-get total-contributions)
)

(define-read-only (get-total-benefits-paid)
    (var-get total-benefits-paid)
)

(define-read-only (get-fund-balance)
    (- (get-total-contributions) (get-total-benefits-paid))
)

(define-read-only (get-current-year)
    (/ (- stacks-block-height u0) u52560)
)

(define-read-only (calculate-age (birth-year uint))
    (- (get-current-year) birth-year)
)

(define-read-only (is-eligible-for-retirement (participant-id uint))
    (match (get-participant participant-id)
        participant-data (let ((age (calculate-age (get birth-year participant-data))))
            (>= age (var-get retirement-age))
        )
        false
    )
)

(define-read-only (calculate-monthly-benefit (participant-id uint))
    (match (get-participant participant-id)
        participant-data (let (
                (total-contrib (get total-contributed participant-data))
                (years-contrib (/
                    (- stacks-block-height
                        (get registration-block participant-data)
                    )
                    u525600
                ))
                (base-benefit (/ (* total-contrib (var-get contribution-multiplier)) u10000))
                (years-multiplier (if (> years-contrib u0)
                    years-contrib
                    u1
                ))
            )
            (/ (* base-benefit years-multiplier) u12)
        )
        u0
    )
)

(define-read-only (get-participant-contribution-count (participant-id uint))
    (default-to u0
        (get count
            (map-get? participant-contribution-count { participant-id: participant-id })
        ))
)

(define-read-only (get-annual-stats (year uint))
    (map-get? annual-fund-status { year: year })
)

(define-read-only (get-withdrawal
        (participant-id uint)
        (withdrawal-id uint)
    )
    (map-get? withdrawal-history {
        participant-id: participant-id,
        withdrawal-id: withdrawal-id,
    })
)

(define-read-only (get-participant-withdrawal-count (participant-id uint))
    (default-to u0
        (get count
            (map-get? participant-withdrawal-count { participant-id: participant-id })
        ))
)

(define-read-only (calculate-early-withdrawal-amount
        (participant-id uint)
        (requested-amount uint)
    )
    (let (
            (penalty-amount (/ (* requested-amount (var-get early-withdrawal-penalty)) u10000))
            (net-amount (- requested-amount penalty-amount))
        )
        {
            gross: requested-amount,
            penalty: penalty-amount,
            net: net-amount,
        }
    )
)

(define-public (register-participant (birth-year uint))
    (let (
            (caller tx-sender)
            (current-block stacks-block-height)
            (new-id (var-get next-participant-id))
        )
        (asserts! (is-none (map-get? participant-lookup { wallet: caller }))
            err-already-exists
        )
        (asserts! (< birth-year (- (get-current-year) u18))
            err-invalid-participant
        )

        (map-set participants { participant-id: new-id } {
            wallet: caller,
            birth-year: birth-year,
            registration-block: current-block,
            total-contributed: u0,
            last-contribution-block: u0,
            is-active: true,
            benefit-claimed: u0,
        })

        (map-set participant-lookup { wallet: caller } { participant-id: new-id })

        (map-set participant-contribution-count { participant-id: new-id } { count: u0 })

        (map-set participant-withdrawal-count { participant-id: new-id } { count: u0 })

        (var-set next-participant-id (+ new-id u1))
        (ok new-id)
    )
)

(define-public (make-contribution (amount uint))
    (let (
            (caller tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (>= amount (var-get minimum-contribution)) err-invalid-amount)

        (match (map-get? participant-lookup { wallet: caller })
            lookup-data (let (
                    (participant-id (get participant-id lookup-data))
                    (participant-data (unwrap! (get-participant participant-id) err-not-found))
                    (contribution-count (get-participant-contribution-count participant-id))
                    (new-contribution-count (+ contribution-count u1))
                )
                (asserts! (get is-active participant-data) err-not-eligible)

                (try! (stx-transfer? amount caller (as-contract tx-sender)))

                (map-set contributions {
                    participant-id: participant-id,
                    contribution-id: new-contribution-count,
                } {
                    amount: amount,
                    block-height: current-block,
                    timestamp: current-block,
                })

                (map-set participants { participant-id: participant-id }
                    (merge participant-data {
                        total-contributed: (+ (get total-contributed participant-data) amount),
                        last-contribution-block: current-block,
                    })
                )

                (map-set participant-contribution-count { participant-id: participant-id } { count: new-contribution-count })

                (var-set total-contributions
                    (+ (var-get total-contributions) amount)
                )
                (ok new-contribution-count)
            )
            err-not-found
        )
    )
)

(define-public (claim-monthly-benefit)
    (let (
            (caller tx-sender)
            (current-block stacks-block-height)
        )
        (match (map-get? participant-lookup { wallet: caller })
            lookup-data (let (
                    (participant-id (get participant-id lookup-data))
                    (participant-data (unwrap! (get-participant participant-id) err-not-found))
                    (monthly-benefit (calculate-monthly-benefit participant-id))
                )
                (asserts! (is-eligible-for-retirement participant-id)
                    err-not-eligible
                )
                (asserts! (> monthly-benefit u0) err-invalid-amount)
                (asserts! (>= (get-fund-balance) monthly-benefit)
                    err-insufficient-funds
                )

                (try! (as-contract (stx-transfer? monthly-benefit tx-sender caller)))

                (map-set participants { participant-id: participant-id }
                    (merge participant-data { benefit-claimed: (+ (get benefit-claimed participant-data) monthly-benefit) })
                )

                (var-set total-benefits-paid
                    (+ (var-get total-benefits-paid) monthly-benefit)
                )
                (ok monthly-benefit)
            )
            err-not-found
        )
    )
)

(define-public (update-minimum-contribution (new-amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-amount u0) err-invalid-amount)
        (var-set minimum-contribution new-amount)
        (ok true)
    )
)

(define-public (update-retirement-age (new-age uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-age u60) (<= new-age u70)) err-invalid-amount)
        (var-set retirement-age new-age)
        (ok true)
    )
)

(define-public (deactivate-participant (participant-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (match (get-participant participant-id)
            participant-data (begin
                (map-set participants { participant-id: participant-id }
                    (merge participant-data { is-active: false })
                )
                (ok true)
            )
            err-not-found
        )
    )
)

(define-public (record-annual-stats (year uint))
    (let (
            (current-contributions (var-get total-contributions))
            (current-benefits (var-get total-benefits-paid))
            (current-participants (var-get next-participant-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set annual-fund-status { year: year } {
            total-contributions: current-contributions,
            total-benefits: current-benefits,
            active-participants: current-participants,
        })
        (ok true)
    )
)

(define-public (early-withdrawal (amount uint))
    (let (
            (caller tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (> amount u0) err-invalid-amount)

        (match (map-get? participant-lookup { wallet: caller })
            lookup-data (let (
                    (participant-id (get participant-id lookup-data))
                    (participant-data (unwrap! (get-participant participant-id) err-not-found))
                    (total-contributed (get total-contributed participant-data))
                    (last-contribution-block (get last-contribution-block participant-data))
                    (withdrawal-count (get-participant-withdrawal-count participant-id))
                    (new-withdrawal-count (+ withdrawal-count u1))
                    (max-withdrawal (/ total-contributed u2))
                    (penalty-amount (/ (* amount (var-get early-withdrawal-penalty)) u10000))
                    (net-amount (- amount penalty-amount))
                )
                (asserts! (get is-active participant-data) err-not-eligible)
                (asserts! (not (is-eligible-for-retirement participant-id))
                    err-not-eligible
                )
                (asserts! (<= amount max-withdrawal) err-withdrawal-limit)
                (asserts!
                    (>= (- current-block last-contribution-block)
                        (var-get withdrawal-cooldown-blocks)
                    )
                    err-cooldown-period
                )
                (asserts! (>= (get-fund-balance) net-amount)
                    err-insufficient-funds
                )

                (try! (as-contract (stx-transfer? net-amount tx-sender caller)))

                (map-set withdrawal-history {
                    participant-id: participant-id,
                    withdrawal-id: new-withdrawal-count,
                } {
                    amount: amount,
                    penalty: penalty-amount,
                    block-height: current-block,
                })

                (map-set participants { participant-id: participant-id }
                    (merge participant-data { total-contributed: (- total-contributed amount) })
                )

                (map-set participant-withdrawal-count { participant-id: participant-id } { count: new-withdrawal-count })

                (var-set total-contributions
                    (- (var-get total-contributions) amount)
                )
                (ok net-amount)
            )
            err-not-found
        )
    )
)

(define-public (update-early-withdrawal-penalty (new-penalty uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-penalty u1000) (<= new-penalty u5000))
            err-invalid-amount
        )
        (var-set early-withdrawal-penalty new-penalty)
        (ok true)
    )
)

(define-public (update-withdrawal-cooldown (new-blocks uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= new-blocks u1440) err-invalid-amount)
        (var-set withdrawal-cooldown-blocks new-blocks)
        (ok true)
    )
)
