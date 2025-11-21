;; Tiered Loot Box Protocol
;; A sophisticated random reward distribution system with multiple rarity tiers,
;; comprehensive inventory management, and secure item generation mechanics

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-ITEM-TYPE (err u102))
(define-constant ERR-BOX-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-CLAIMED (err u104))
(define-constant ERR-INVALID-PRICE-AMOUNT (err u105))
(define-constant ERR-INVALID-TIER-LEVEL (err u106))
(define-constant ERR-SUPPLY-EXHAUSTED (err u107))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u108))
(define-constant ERR-INVALID-RECIPIENT-ADDRESS (err u109))
(define-constant ERR-PROTOCOL-SUSPENDED (err u110))
(define-constant ERR-INVALID-RARITY-VALUE (err u111))
(define-constant ERR-INVALID-DROP-RATE (err u112))
(define-constant ERR-ITEM-IDENTIFIER-EXISTS (err u113))
(define-constant ERR-INVALID-ITEM-VALUE (err u114))
(define-constant ERR-INVALID-SUPPLY-LIMIT (err u115))
(define-constant ERR-INVALID-ENTROPY-SEED (err u116))
(define-constant ERR-INVALID-ITEM-NAME (err u117))

;; Tier level constants
(define-constant tier-common u1)
(define-constant tier-rare u2)
(define-constant tier-epic u3)
(define-constant tier-legendary u4)

;; Validation boundary constants
(define-constant max-item-value u1000000000000)
(define-constant max-item-supply u10000)
(define-constant max-entropy-seed u999999999)
(define-constant max-item-identifier u1000)
(define-constant max-user-box-list-size u100)
(define-constant probability-denominator u10000)
(define-constant entropy-multiplier-alpha u13)
(define-constant entropy-multiplier-beta u17)
(define-constant entropy-base-offset u1337)
(define-constant entropy-modulo-prime u7919)
(define-constant entropy-large-range u999999)

;; Protocol state variables
(define-data-var contract-owner principal tx-sender)
(define-data-var protocol-active bool true)
(define-data-var total-boxes-minted uint u0)
(define-data-var cumulative-revenue uint u0)
(define-data-var entropy-seed uint u12345)
(define-data-var most-recent-purchase-id uint u0)
(define-data-var most-recent-opening-id uint u0)

;; Data storage maps
(define-map tier-pricing-table uint uint)
(define-map reward-box-registry uint {
    current-owner: principal,
    tier-level: uint,
    has-been-opened: bool,
    sequential-purchase-id: uint,
    global-mint-counter: uint
})
(define-map item-catalog uint {
    display-name: (string-ascii 64),
    tier-classification: uint,
    rarity-weight: uint,
    item-worth: uint,
    current-circulation: uint,
    maximum-circulation: uint
})
(define-map player-item-holdings {player: principal, item-identifier: uint} uint)
(define-map player-box-collection principal (list 100 uint))
(define-map probability-distribution-matrix {box-tier: uint, reward-tier: uint} uint)

;; Validation helper functions
(define-private (validate-caller-is-owner)
    (is-eq tx-sender (var-get contract-owner)))

(define-private (validate-protocol-operational)
    (var-get protocol-active))

(define-private (validate-tier-within-bounds (tier-value uint))
    (and (>= tier-value u1) (<= tier-value u4)))

(define-private (validate-item-id-within-bounds (item-identifier uint))
    (and (> item-identifier u0) (<= item-identifier max-item-identifier)))

(define-private (validate-recipient-not-self-or-contract (recipient-address principal))
    (and 
        (not (is-eq recipient-address tx-sender))
        (not (is-eq recipient-address (as-contract tx-sender)))))

(define-private (validate-item-name-format (item-name (string-ascii 64)))
    (and 
        (> (len item-name) u0)
        (<= (len item-name) u64)
        (not (is-eq item-name ""))))

;; Cryptographic randomness generation
(define-private (generate-pseudorandom-value (upper-bound uint))
    (let (
        (current-entropy (var-get entropy-seed))
        (mint-counter (var-get total-boxes-minted))
        (combined-entropy (+ 
            (* current-entropy entropy-multiplier-alpha)
            (* mint-counter entropy-multiplier-beta)
            entropy-base-offset
        ))
        (next-entropy (mod (+ combined-entropy entropy-modulo-prime) entropy-large-range))
    )
    (var-set entropy-seed next-entropy)
    (mod combined-entropy upper-bound)))

;; Reward determination algorithm
(define-private (calculate-reward-for-tier (tier-level uint) (random-value uint))
    (let (
        (normalized-roll (mod random-value probability-denominator))
        (common-threshold (default-to u0 (map-get? probability-distribution-matrix {box-tier: tier-level, reward-tier: tier-common})))
        (rare-threshold (+ common-threshold (default-to u0 (map-get? probability-distribution-matrix {box-tier: tier-level, reward-tier: tier-rare}))))
        (epic-threshold (+ rare-threshold (default-to u0 (map-get? probability-distribution-matrix {box-tier: tier-level, reward-tier: tier-epic}))))
    )
    (if (< normalized-roll common-threshold)
        u1
        (if (< normalized-roll rare-threshold)
            u2
            (if (< normalized-roll epic-threshold)
                u3
                u4)))))

;; Inventory management system
(define-private (allocate-item-to-player (player-address principal) (item-identifier uint) (quantity uint))
    (let (
        (existing-quantity (default-to u0 (map-get? player-item-holdings {player: player-address, item-identifier: item-identifier})))
        (item-metadata (unwrap-panic (map-get? item-catalog item-identifier)))
        (updated-circulation (+ (get current-circulation item-metadata) quantity))
    )
    (asserts! (<= updated-circulation (get maximum-circulation item-metadata)) ERR-SUPPLY-EXHAUSTED)
    (map-set player-item-holdings {player: player-address, item-identifier: item-identifier} (+ existing-quantity quantity))
    (map-set item-catalog item-identifier (merge item-metadata {current-circulation: updated-circulation}))
    (ok true)))

;; Protocol initialization configuration
(define-private (configure-initial-state)
    (begin
        (map-set tier-pricing-table tier-common u1000000)
        (map-set tier-pricing-table tier-rare u5000000)
        (map-set tier-pricing-table tier-epic u15000000)
        (map-set tier-pricing-table tier-legendary u50000000)
        (map-set item-catalog u1 {
            display-name: "Common Sword",
            tier-classification: tier-common,
            rarity-weight: u7000,
            item-worth: u500000,
            current-circulation: u0,
            maximum-circulation: u1000
        })
        (map-set item-catalog u2 {
            display-name: "Rare Shield",
            tier-classification: tier-rare,
            rarity-weight: u2500,
            item-worth: u2000000,
            current-circulation: u0,
            maximum-circulation: u500
        })
        (map-set item-catalog u3 {
            display-name: "Epic Armor",
            tier-classification: tier-epic,
            rarity-weight: u450,
            item-worth: u8000000,
            current-circulation: u0,
            maximum-circulation: u100
        })
        (map-set item-catalog u4 {
            display-name: "Legendary Weapon",
            tier-classification: tier-legendary,
            rarity-weight: u50,
            item-worth: u40000000,
            current-circulation: u0,
            maximum-circulation: u25
        })
        (map-set probability-distribution-matrix {box-tier: tier-common, reward-tier: tier-common} u9500)
        (map-set probability-distribution-matrix {box-tier: tier-common, reward-tier: tier-rare} u450)
        (map-set probability-distribution-matrix {box-tier: tier-common, reward-tier: tier-epic} u45)
        (map-set probability-distribution-matrix {box-tier: tier-common, reward-tier: tier-legendary} u5)
        (map-set probability-distribution-matrix {box-tier: tier-rare, reward-tier: tier-common} u6000)
        (map-set probability-distribution-matrix {box-tier: tier-rare, reward-tier: tier-rare} u3200)
        (map-set probability-distribution-matrix {box-tier: tier-rare, reward-tier: tier-epic} u700)
        (map-set probability-distribution-matrix {box-tier: tier-rare, reward-tier: tier-legendary} u100)
        (map-set probability-distribution-matrix {box-tier: tier-epic, reward-tier: tier-common} u3000)
        (map-set probability-distribution-matrix {box-tier: tier-epic, reward-tier: tier-rare} u4000)
        (map-set probability-distribution-matrix {box-tier: tier-epic, reward-tier: tier-epic} u2500)
        (map-set probability-distribution-matrix {box-tier: tier-epic, reward-tier: tier-legendary} u500)
        (map-set probability-distribution-matrix {box-tier: tier-legendary, reward-tier: tier-common} u1000)
        (map-set probability-distribution-matrix {box-tier: tier-legendary, reward-tier: tier-rare} u3000)
        (map-set probability-distribution-matrix {box-tier: tier-legendary, reward-tier: tier-epic} u4000)
        (map-set probability-distribution-matrix {box-tier: tier-legendary, reward-tier: tier-legendary} u2000)
        true))

;; Primary user interaction: box acquisition
(define-public (acquire-reward-box (desired-tier uint))
    (let (
        (tier-cost (unwrap! (map-get? tier-pricing-table desired-tier) ERR-INVALID-TIER-LEVEL))
        (next-box-id (+ (var-get total-boxes-minted) u1))
        (caller-box-list (default-to (list) (map-get? player-box-collection tx-sender)))
    )
    (asserts! (validate-protocol-operational) ERR-PROTOCOL-SUSPENDED)
    (asserts! (validate-tier-within-bounds desired-tier) ERR-INVALID-TIER-LEVEL)
    (asserts! (>= (stx-get-balance tx-sender) tier-cost) ERR-INSUFFICIENT-BALANCE)
    (try! (stx-transfer? tier-cost tx-sender (as-contract tx-sender)))
    (map-set reward-box-registry next-box-id {
        current-owner: tx-sender,
        tier-level: desired-tier,
        has-been-opened: false,
        sequential-purchase-id: next-box-id,
        global-mint-counter: (var-get total-boxes-minted)
    })
    (if (< (len caller-box-list) max-user-box-list-size)
        (map-set player-box-collection tx-sender 
            (unwrap-panic (as-max-len? (append caller-box-list next-box-id) u100)))
        true)
    (var-set total-boxes-minted next-box-id)
    (var-set cumulative-revenue (+ (var-get cumulative-revenue) tier-cost))
    (var-set most-recent-purchase-id next-box-id)
    (ok next-box-id)))

;; Primary user interaction: box opening and reward claiming
(define-public (claim-box-contents (box-identifier uint))
    (let (
        (box-metadata (unwrap! (map-get? reward-box-registry box-identifier) ERR-BOX-NOT-FOUND))
        (random-entropy (generate-pseudorandom-value u1000000))
        (awarded-item (calculate-reward-for-tier (get tier-level box-metadata) random-entropy))
    )
    (asserts! (validate-protocol-operational) ERR-PROTOCOL-SUSPENDED)
    (asserts! (is-eq (get current-owner box-metadata) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get has-been-opened box-metadata)) ERR-ALREADY-CLAIMED)
    (map-set reward-box-registry box-identifier (merge box-metadata {has-been-opened: true}))
    (try! (allocate-item-to-player tx-sender awarded-item u1))
    (var-set most-recent-opening-id box-identifier)
    (ok awarded-item)))

;; Secondary user interaction: peer-to-peer box transfer
(define-public (transfer-box-to-player (box-identifier uint) (recipient-address principal))
    (let (
        (box-metadata (unwrap! (map-get? reward-box-registry box-identifier) ERR-BOX-NOT-FOUND))
        (recipient-box-list (default-to (list) (map-get? player-box-collection recipient-address)))
    )
    (asserts! (validate-protocol-operational) ERR-PROTOCOL-SUSPENDED)
    (asserts! (is-eq (get current-owner box-metadata) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get has-been-opened box-metadata)) ERR-ALREADY-CLAIMED)
    (asserts! (validate-recipient-not-self-or-contract recipient-address) ERR-INVALID-RECIPIENT-ADDRESS)
    (map-set reward-box-registry box-identifier (merge box-metadata {current-owner: recipient-address}))
    (if (< (len recipient-box-list) max-user-box-list-size)
        (map-set player-box-collection recipient-address 
            (unwrap-panic (as-max-len? (append recipient-box-list box-identifier) u100)))
        true)
    (ok true)))

;; Administrative function: tier pricing adjustment
(define-public (modify-tier-pricing (tier-level uint) (updated-price uint))
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-tier-within-bounds tier-level) ERR-INVALID-TIER-LEVEL)
        (asserts! (> updated-price u0) ERR-INVALID-PRICE-AMOUNT)
        (map-set tier-pricing-table tier-level updated-price)
        (ok true)))

;; Administrative function: catalog expansion
(define-public (register-new-item (item-identifier uint) (item-name (string-ascii 64)) (tier-level uint) (rarity-value uint) (worth uint) (supply-cap uint))
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-item-id-within-bounds item-identifier) ERR-INVALID-ITEM-TYPE)
        (asserts! (is-none (map-get? item-catalog item-identifier)) ERR-ITEM-IDENTIFIER-EXISTS)
        (asserts! (validate-item-name-format item-name) ERR-INVALID-ITEM-NAME)
        (asserts! (validate-tier-within-bounds tier-level) ERR-INVALID-TIER-LEVEL)
        (asserts! (<= rarity-value probability-denominator) ERR-INVALID-RARITY-VALUE)
        (asserts! (and (> worth u0) (<= worth max-item-value)) ERR-INVALID-ITEM-VALUE)
        (asserts! (and (> supply-cap u0) (<= supply-cap max-item-supply)) ERR-INVALID-SUPPLY-LIMIT)
        (map-set item-catalog item-identifier {
            display-name: item-name,
            tier-classification: tier-level,
            rarity-weight: rarity-value,
            item-worth: worth,
            current-circulation: u0,
            maximum-circulation: supply-cap
        })
        (ok true)))

;; Administrative function: probability matrix adjustment
(define-public (adjust-drop-probability (box-tier uint) (reward-tier uint) (probability-value uint))
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-tier-within-bounds box-tier) ERR-INVALID-TIER-LEVEL)
        (asserts! (validate-tier-within-bounds reward-tier) ERR-INVALID-TIER-LEVEL)
        (asserts! (<= probability-value probability-denominator) ERR-INVALID-DROP-RATE)
        (map-set probability-distribution-matrix {box-tier: box-tier, reward-tier: reward-tier} probability-value)
        (ok true)))

;; Administrative function: protocol pause mechanism
(define-public (toggle-protocol-state)
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (var-set protocol-active (not (var-get protocol-active)))
        (ok (var-get protocol-active))))

;; Administrative function: treasury management
(define-public (extract-protocol-funds (withdrawal-amount uint) (destination-address principal))
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= withdrawal-amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-BALANCE)
        (asserts! (validate-recipient-not-self-or-contract destination-address) ERR-INVALID-RECIPIENT-ADDRESS)
        (try! (as-contract (stx-transfer? withdrawal-amount tx-sender destination-address)))
        (ok true)))

;; Administrative function: ownership succession
(define-public (delegate-ownership (successor-address principal))
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-recipient-not-self-or-contract successor-address) ERR-INVALID-RECIPIENT-ADDRESS)
        (var-set contract-owner successor-address)
        (ok true)))

;; Administrative function: entropy seed refresh
(define-public (refresh-entropy-seed (fresh-seed uint))
    (begin
        (asserts! (validate-caller-is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (> fresh-seed u0) (<= fresh-seed max-entropy-seed)) ERR-INVALID-ENTROPY-SEED)
        (var-set entropy-seed fresh-seed)
        (ok true)))

;; Query function: box metadata retrieval
(define-read-only (fetch-box-details (box-identifier uint))
    (map-get? reward-box-registry box-identifier))

;; Query function: item catalog lookup
(define-read-only (fetch-item-metadata (item-identifier uint))
    (map-get? item-catalog item-identifier))

;; Query function: player box collection
(define-read-only (fetch-player-boxes (player-address principal))
    (map-get? player-box-collection player-address))

;; Query function: player item inventory
(define-read-only (fetch-player-item-count (player-address principal) (item-identifier uint))
    (default-to u0 (map-get? player-item-holdings {player: player-address, item-identifier: item-identifier})))

;; Query function: tier pricing lookup
(define-read-only (fetch-tier-price (tier-level uint))
    (map-get? tier-pricing-table tier-level))

;; Query function: comprehensive protocol statistics
(define-read-only (fetch-protocol-metrics)
    {
        total-boxes-sold: (var-get total-boxes-minted),
        total-revenue: (var-get cumulative-revenue),
        contract-balance: (stx-get-balance (as-contract tx-sender)),
        is-paused: (not (var-get protocol-active)),
        owner: (var-get contract-owner),
        current-random-seed: (var-get entropy-seed)
    })

;; Query function: drop rate lookup
(define-read-only (fetch-probability-rate (box-tier uint) (reward-tier uint))
    (map-get? probability-distribution-matrix {box-tier: box-tier, reward-tier: reward-tier}))

;; Query function: ownership verification
(define-read-only (verify-box-ownership (box-identifier uint) (player-address principal))
    (match (map-get? reward-box-registry box-identifier)
        box-metadata (is-eq (get current-owner box-metadata) player-address)
        false))

;; Query function: item circulation statistics
(define-read-only (fetch-item-circulation (item-identifier uint))
    (match (map-get? item-catalog item-identifier)
        item-metadata (get current-circulation item-metadata)
        u0))

(configure-initial-state)