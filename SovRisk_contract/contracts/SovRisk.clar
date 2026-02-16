;; title: SovRisk
;; version: 1.0.0
;; summary: On-chain sovereign risk instruments tracking political volatility and nation-state exposure
;; description: This contract enables tracking and trading of sovereign risk instruments,
;; allowing users to create risk exposures for nation-states, update volatility metrics,
;; and trade risk positions on-chain.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_PARAMS (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_INVALID_POSITION (err u105))

;; Volatility risk levels (basis points, 0-10000)
(define-constant MIN_VOLATILITY u0)
(define-constant MAX_VOLATILITY u10000)

;; data vars
;;
(define-data-var next-country-id uint u1)
(define-data-var next-instrument-id uint u1)
(define-data-var contract-paused bool false)

;; data maps
;;

;; Country/Nation-State registry
(define-map countries
    { country-id: uint }
    {
        name: (string-ascii 50),
        iso-code: (string-ascii 3),
        volatility-score: uint,
        last-updated: uint,
        active: bool
    }
)

;; Country lookup by ISO code
(define-map country-by-iso
    { iso-code: (string-ascii 3) }
    { country-id: uint }
)

;; Risk instruments for sovereign exposure
(define-map risk-instruments
    { instrument-id: uint }
    {
        country-id: uint,
        instrument-type: (string-ascii 20),
        exposure-amount: uint,
        strike-volatility: uint,
        expiry-height: uint,
        creator: principal,
        active: bool
    }
)

;; User positions in risk instruments
(define-map user-positions
    { user: principal, instrument-id: uint }
    {
        position-size: uint,
        entry-volatility: uint,
        entry-height: uint
    }
)

;; Volatility history tracking
(define-map volatility-history
    { country-id: uint, block-height: uint }
    { volatility-score: uint }
)

;; User balances for collateral
(define-map user-balances
    { user: principal }
    { balance: uint }
)

;; public functions
;;

;; Register a new country/nation-state
(define-public (register-country (name (string-ascii 50)) (iso-code (string-ascii 3)) (initial-volatility uint))
    (let
        (
            (country-id (var-get next-country-id))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? country-by-iso { iso-code: iso-code })) ERR_ALREADY_EXISTS)
        (asserts! (and (>= initial-volatility MIN_VOLATILITY) (<= initial-volatility MAX_VOLATILITY)) ERR_INVALID_PARAMS)

        (map-set countries
            { country-id: country-id }
            {
                name: name,
                iso-code: iso-code,
                volatility-score: initial-volatility,
                last-updated: stacks-block-height,
                active: true
            }
        )

        (map-set country-by-iso
            { iso-code: iso-code }
            { country-id: country-id }
        )

        (map-set volatility-history
            { country-id: country-id, block-height: stacks-block-height }
            { volatility-score: initial-volatility }
        )

        (var-set next-country-id (+ country-id u1))
        (ok country-id)
    )
)

;; Update volatility score for a country
(define-public (update-volatility (country-id uint) (new-volatility uint))
    (let
        (
            (country (unwrap! (map-get? countries { country-id: country-id }) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (and (>= new-volatility MIN_VOLATILITY) (<= new-volatility MAX_VOLATILITY)) ERR_INVALID_PARAMS)

        (map-set countries
            { country-id: country-id }
            (merge country {
                volatility-score: new-volatility,
                last-updated: stacks-block-height
            })
        )

        (map-set volatility-history
            { country-id: country-id, block-height: stacks-block-height }
            { volatility-score: new-volatility }
        )

        (ok true)
    )
)

;; Create a risk instrument for a country
(define-public (create-instrument
    (country-id uint)
    (instrument-type (string-ascii 20))
    (exposure-amount uint)
    (strike-volatility uint)
    (expiry-height uint))
    (let
        (
            (instrument-id (var-get next-instrument-id))
            (country (unwrap! (map-get? countries { country-id: country-id }) ERR_NOT_FOUND))
        )
        (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (> exposure-amount u0) ERR_INVALID_PARAMS)
        (asserts! (> expiry-height stacks-block-height) ERR_INVALID_PARAMS)
        (asserts! (and (>= strike-volatility MIN_VOLATILITY) (<= strike-volatility MAX_VOLATILITY)) ERR_INVALID_PARAMS)
        (asserts! (get active country) ERR_INVALID_PARAMS)

        (map-set risk-instruments
            { instrument-id: instrument-id }
            {
                country-id: country-id,
                instrument-type: instrument-type,
                exposure-amount: exposure-amount,
                strike-volatility: strike-volatility,
                expiry-height: expiry-height,
                creator: tx-sender,
                active: true
            }
        )

        (var-set next-instrument-id (+ instrument-id u1))
        (ok instrument-id)
    )
)

;; Deposit collateral
(define-public (deposit (amount uint))
    (let
        (
            (current-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
        )
        (asserts! (> amount u0) ERR_INVALID_PARAMS)

        (map-set user-balances
            { user: tx-sender }
            { balance: (+ (get balance current-balance) amount) }
        )

        (ok true)
    )
)

;; Withdraw collateral
(define-public (withdraw (amount uint))
    (let
        (
            (current-balance (unwrap! (map-get? user-balances { user: tx-sender }) ERR_NOT_FOUND))
        )
        (asserts! (> amount u0) ERR_INVALID_PARAMS)
        (asserts! (>= (get balance current-balance) amount) ERR_INSUFFICIENT_BALANCE)

        (map-set user-balances
            { user: tx-sender }
            { balance: (- (get balance current-balance) amount) }
        )

        (ok true)
    )
)

;; Open a position in a risk instrument
(define-public (open-position (instrument-id uint) (position-size uint))
    (let
        (
            (instrument (unwrap! (map-get? risk-instruments { instrument-id: instrument-id }) ERR_NOT_FOUND))
            (country-id (get country-id instrument))
            (country (unwrap! (map-get? countries { country-id: country-id }) ERR_NOT_FOUND))
            (user-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
        )
        (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (get active instrument) ERR_INVALID_POSITION)
        (asserts! (> (get expiry-height instrument) stacks-block-height) ERR_INVALID_POSITION)
        (asserts! (> position-size u0) ERR_INVALID_PARAMS)
        (asserts! (>= (get balance user-balance) position-size) ERR_INSUFFICIENT_BALANCE)

        (map-set user-positions
            { user: tx-sender, instrument-id: instrument-id }
            {
                position-size: position-size,
                entry-volatility: (get volatility-score country),
                entry-height: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Close a position in a risk instrument
(define-public (close-position (instrument-id uint))
    (let
        (
            (position (unwrap! (map-get? user-positions { user: tx-sender, instrument-id: instrument-id }) ERR_NOT_FOUND))
        )
        (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)

        (map-delete user-positions { user: tx-sender, instrument-id: instrument-id })

        (ok true)
    )
)

;; Admin: Pause contract
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-paused true)
        (ok true)
    )
)

;; Admin: Unpause contract
(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-paused false)
        (ok true)
    )
)

;; read only functions
;;

;; Get country information by ID
(define-read-only (get-country (country-id uint))
    (map-get? countries { country-id: country-id })
)

;; Get country ID by ISO code
(define-read-only (get-country-by-iso (iso-code (string-ascii 3)))
    (map-get? country-by-iso { iso-code: iso-code })
)

;; Get current volatility for a country
(define-read-only (get-volatility (country-id uint))
    (match (map-get? countries { country-id: country-id })
        country (ok (get volatility-score country))
        ERR_NOT_FOUND
    )
)

;; Get risk instrument details
(define-read-only (get-instrument (instrument-id uint))
    (map-get? risk-instruments { instrument-id: instrument-id })
)

;; Get user position
(define-read-only (get-position (user principal) (instrument-id uint))
    (map-get? user-positions { user: user, instrument-id: instrument-id })
)

;; Get user balance
(define-read-only (get-balance (user principal))
    (default-to { balance: u0 } (map-get? user-balances { user: user }))
)

;; Get historical volatility at a specific block
(define-read-only (get-historical-volatility (country-id uint) (at-block-height uint))
    (map-get? volatility-history { country-id: country-id, block-height: at-block-height })
)

;; Check if contract is paused
(define-read-only (is-paused)
    (ok (var-get contract-paused))
)

;; Calculate position value based on volatility change
(define-read-only (calculate-position-value (user principal) (instrument-id uint))
    (match (map-get? user-positions { user: user, instrument-id: instrument-id })
        position
            (match (map-get? risk-instruments { instrument-id: instrument-id })
                instrument
                    (match (map-get? countries { country-id: (get country-id instrument) })
                        country
                            (let
                                (
                                    (current-volatility (get volatility-score country))
                                    (entry-volatility (get entry-volatility position))
                                    (position-size (get position-size position))
                                    (volatility-diff (if (> current-volatility entry-volatility)
                                        (- current-volatility entry-volatility)
                                        (- entry-volatility current-volatility)))
                                )
                                (ok {
                                    position-size: position-size,
                                    volatility-change: volatility-diff,
                                    current-volatility: current-volatility,
                                    entry-volatility: entry-volatility
                                })
                            )
                        ERR_NOT_FOUND
                    )
                ERR_NOT_FOUND
            )
        ERR_NOT_FOUND
    )
)

;; private functions
;;
