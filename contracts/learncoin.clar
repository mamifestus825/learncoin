;; learncoin.clar - Learning Reward Token Contract
;; A decentralized token system for rewarding educational achievements

;; =============================================================================
;; CONSTANTS
;; =============================================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-ALREADY-INITIALIZED (err u103))
(define-constant ERR-NOT-INITIALIZED (err u104))
(define-constant ERR-INVALID-RECIPIENT (err u105))
(define-constant ERR-SELF-TRANSFER (err u106))
(define-constant ERR-ZERO-AMOUNT (err u107))

;; Token configuration constants
(define-constant TOKEN-NAME "Learncoin")
(define-constant TOKEN-SYMBOL "LEARN")
(define-constant TOKEN-DECIMALS u6)
(define-constant MAX-SUPPLY u1000000000000) ;; 1 million tokens with 6 decimals
(define-constant INITIAL-SUPPLY u100000000000) ;; 100k initial supply

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var token-total-supply uint u0)
(define-data-var contract-initialized bool false)
(define-data-var reward-pool-balance uint u0)

;; =============================================================================
;; DATA MAPS
;; =============================================================================

;; Token balances for each principal
(define-map token-balances principal uint)

;; Allowances for spending tokens on behalf of others
(define-map token-allowances
    { spender: principal, owner: principal }
    uint
)

;; Authorized instructors who can distribute rewards
(define-map authorized-instructors principal bool)

;; Reward distribution tracking
(define-map reward-distributions
    { recipient: principal, module-id: uint, block-height: uint }
    { amount: uint, instructor: principal, timestamp: uint }
)

;; Module reward pools managed by instructors
(define-map module-reward-pools
    uint ;; module-id
    { instructor: principal, pool-balance: uint, reward-per-completion: uint }
)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

(define-private (is-valid-principal (principal-to-check principal))
    (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78))
)

(define-private (get-balance-or-default (account principal))
    (default-to u0 (map-get? token-balances account))
)

(define-private (transfer-internal (sender principal) (recipient principal) (amount uint))
    (let (
        (sender-balance (get-balance-or-default sender))
        (recipient-balance (get-balance-or-default recipient))
    )
        (if (>= sender-balance amount)
            (begin
                (map-set token-balances sender (- sender-balance amount))
                (map-set token-balances recipient (+ recipient-balance amount))
                (print {
                    event: "token-transfer",
                    sender: sender,
                    recipient: recipient,
                    amount: amount
                })
                (ok true)
            )
            ERR-INSUFFICIENT-BALANCE
        )
    )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

(define-read-only (get-token-info)
    {
        name: TOKEN-NAME,
        symbol: TOKEN-SYMBOL,
        decimals: TOKEN-DECIMALS,
        total-supply: (var-get token-total-supply),
        max-supply: MAX-SUPPLY
    }
)

(define-read-only (get-balance (account principal))
    (get-balance-or-default account)
)

(define-read-only (get-total-supply)
    (var-get token-total-supply)
)

(define-read-only (get-allowance (owner principal) (spender principal))
    (default-to u0 (map-get? token-allowances { spender: spender, owner: owner }))
)

(define-read-only (is-instructor (account principal))
    (default-to false (map-get? authorized-instructors account))
)

(define-read-only (get-reward-pool-balance)
    (var-get reward-pool-balance)
)

(define-read-only (get-module-pool-info (module-id uint))
    (map-get? module-reward-pools module-id)
)

;; =============================================================================
;; PUBLIC FUNCTIONS - TOKEN OPERATIONS
;; =============================================================================

(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
        (map-set token-balances CONTRACT-OWNER INITIAL-SUPPLY)
        (var-set token-total-supply INITIAL-SUPPLY)
        (var-set contract-initialized true)
        (print {
            event: "contract-initialized",
            initial-supply: INITIAL-SUPPLY,
            owner: CONTRACT-OWNER
        })
        (ok true)
    )
)

(define-public (transfer (recipient principal) (amount uint) (memo (optional (buff 34))))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
        (asserts! (not (is-eq tx-sender recipient)) ERR-SELF-TRANSFER)
        (try! (transfer-internal tx-sender recipient amount))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

(define-public (approve (spender principal) (amount uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-valid-principal spender) ERR-INVALID-RECIPIENT)
        (map-set token-allowances { spender: spender, owner: tx-sender } amount)
        (print {
            event: "token-approval",
            owner: tx-sender,
            spender: spender,
            amount: amount
        })
        (ok true)
    )
)

(define-public (transfer-from (owner principal) (recipient principal) (amount uint))
    (let (
        (allowed-amount (get-allowance owner tx-sender))
    )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
        (asserts! (>= allowed-amount amount) ERR-UNAUTHORIZED)
        (try! (transfer-internal owner recipient amount))
        (map-set token-allowances 
            { spender: tx-sender, owner: owner } 
            (- allowed-amount amount)
        )
        (ok true)
    )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - REWARD SYSTEM
;; =============================================================================

(define-public (authorize-instructor (instructor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (map-set authorized-instructors instructor true)
        (print {
            event: "instructor-authorized",
            instructor: instructor
        })
        (ok true)
    )
)

(define-public (create-module-pool (module-id uint) (pool-amount uint) (reward-per-completion uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-instructor tx-sender) ERR-UNAUTHORIZED)
        (asserts! (> pool-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> reward-per-completion u0) ERR-INVALID-AMOUNT)
        (try! (transfer-internal tx-sender (as-contract tx-sender) pool-amount))
        (map-set module-reward-pools module-id {
            instructor: tx-sender,
            pool-balance: pool-amount,
            reward-per-completion: reward-per-completion
        })
        (var-set reward-pool-balance (+ (var-get reward-pool-balance) pool-amount))
        (print {
            event: "module-pool-created",
            module-id: module-id,
            instructor: tx-sender,
            pool-amount: pool-amount,
            reward-per-completion: reward-per-completion
        })
        (ok true)
    )
)

(define-public (distribute-reward (student principal) (module-id uint))
    (let (
        (pool-info (unwrap! (map-get? module-reward-pools module-id) ERR-INVALID-AMOUNT))
        (reward-amount (get reward-per-completion pool-info))
        (current-pool-balance (get pool-balance pool-info))
    )
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-instructor tx-sender) ERR-UNAUTHORIZED)
        (asserts! (is-eq tx-sender (get instructor pool-info)) ERR-UNAUTHORIZED)
        (asserts! (>= current-pool-balance reward-amount) ERR-INSUFFICIENT-BALANCE)
        (try! (as-contract (transfer-internal tx-sender student reward-amount)))
        (map-set module-reward-pools module-id
            (merge pool-info { pool-balance: (- current-pool-balance reward-amount) })
        )
        (map-set reward-distributions
            { recipient: student, module-id: module-id, block-height: burn-block-height }
            {
                amount: reward-amount,
                instructor: tx-sender,
                timestamp: burn-block-height
            }
        )
        (var-set reward-pool-balance (- (var-get reward-pool-balance) reward-amount))
        (print {
            event: "reward-distributed",
            student: student,
            module-id: module-id,
            amount: reward-amount,
            instructor: tx-sender
        })
        (ok true)
    )
)
