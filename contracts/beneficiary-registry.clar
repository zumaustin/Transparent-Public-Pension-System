(define-constant bn-err-invalid-pct (err u1))
(define-constant bn-err-not-found (err u2))

(define-map bn-registry principal
    {
        beneficiary: principal,
        pct: uint,
        updated-at: uint,
    }
)

(define-public (bn-set (beneficiary principal) (pct uint))
    (let 
        (
            (caller tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (<= pct u10000) bn-err-invalid-pct)
        (map-set bn-registry caller
            {
                beneficiary: beneficiary,
                pct: pct,
                updated-at: current-block,
            }
        )
        (ok true)
    )
)

(define-public (bn-clear)
    (let 
        (
            (caller tx-sender)
        )
        (asserts! (is-some (map-get? bn-registry caller)) bn-err-not-found)
        (map-delete bn-registry caller)
        (ok true)
    )
)

(define-read-only (bn-get (owner principal))
    (map-get? bn-registry owner)
)

(define-read-only (bn-has (owner principal))
    (is-some (map-get? bn-registry owner))
)