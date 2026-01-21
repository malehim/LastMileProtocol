;; title: LastMileProtocol
;; version: 1.0.0
;; summary: Urban mobility protocol for tokenizing short-distance transport solutions
;; description: Protocol for electric personal vehicle adoption, shared transit infrastructure,
;;              and mobility indicators tracking on the Stacks blockchain

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; MILE token - Main utility token for the protocol
(define-fungible-token MILE)

;; Mobility NFTs for vehicle registration
(define-non-fungible-token mobility-pass uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-VEHICLE-NOT-FOUND (err u103))
(define-constant ERR-VEHICLE-ALREADY-REGISTERED (err u104))
(define-constant ERR-INVALID-VEHICLE-TYPE (err u105))
(define-constant ERR-STATION-NOT-FOUND (err u106))
(define-constant ERR-STATION-ALREADY-EXISTS (err u107))
(define-constant ERR-RIDE-NOT-ACTIVE (err u108))
(define-constant ERR-RIDE-ALREADY-ACTIVE (err u109))
(define-constant ERR-PASS-NOT-FOUND (err u110))
(define-constant ERR-PASS-EXPIRED (err u111))
(define-constant ERR-ZERO-ADDRESS (err u112))

;; Protocol constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant TOKENS-PER-KM u100) ;; 100 MILE tokens earned per km
(define-constant BASE-RIDE-COST u50) ;; Base cost in MILE tokens
(define-constant MAX-SUPPLY u1000000000000) ;; 1 trillion max supply
(define-constant PASS-VALIDITY-BLOCKS u4320) ;; ~30 days at 10 min blocks

;; Vehicle type constants
(define-constant VEHICLE-ESCOOTER u1)
(define-constant VEHICLE-EBIKE u2)
(define-constant VEHICLE-ESKATE u3)
(define-constant VEHICLE-SHARED-TRANSIT u4)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Protocol statistics
(define-data-var total-rides-completed uint u0)
(define-data-var total-distance-tracked uint u0) ;; in meters
(define-data-var total-vehicles-registered uint u0)
(define-data-var total-stations uint u0)
(define-data-var next-vehicle-id uint u1)
(define-data-var next-pass-id uint u1)
(define-data-var protocol-paused bool false)

;; Adoption indicators
(define-data-var ev-adoption-score uint u0)
(define-data-var infrastructure-score uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Vehicle registry
(define-map vehicles
    uint
    {
        owner: principal,
        vehicle-type: uint,
        total-distance: uint,
        total-rides: uint,
        is-active: bool,
        registered-at: uint
    }
)

;; User vehicle ownership
(define-map user-vehicles
    principal
    (list 10 uint)
)

;; Charging/Docking stations
(define-map stations
    uint
    {
        operator: principal,
        location-hash: (buff 32),
        station-type: uint,
        capacity: uint,
        available-slots: uint,
        is-operational: bool
    }
)

;; Active rides tracking
(define-map active-rides
    principal
    {
        vehicle-id: uint,
        start-block: uint,
        station-start: uint
    }
)

;; User statistics and rewards
(define-map user-stats
    principal
    {
        total-rides: uint,
        total-distance: uint,
        total-rewards-earned: uint,
        green-score: uint
    }
)

;; Mobility pass details
(define-map mobility-passes
    uint
    {
        owner: principal,
        pass-type: uint,
        issued-at: uint,
        expires-at: uint,
        rides-remaining: uint
    }
)

;; Infrastructure proliferation tracking
(define-map zone-infrastructure
    (buff 8)
    {
        station-count: uint,
        vehicle-count: uint,
        total-rides: uint,
        infrastructure-index: uint
    }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Validate vehicle type
(define-private (is-valid-vehicle-type (v-type uint))
    (or (is-eq v-type VEHICLE-ESCOOTER)
        (or (is-eq v-type VEHICLE-EBIKE)
            (or (is-eq v-type VEHICLE-ESKATE)
                (is-eq v-type VEHICLE-SHARED-TRANSIT))))
)

;; Calculate ride rewards based on distance
(define-private (calculate-rewards (distance uint))
    (/ (* distance TOKENS-PER-KM) u1000)
)

;; Update user statistics
(define-private (update-user-stats (user principal) (distance uint) (rewards uint))
    (let (
        (current-stats (default-to
            { total-rides: u0, total-distance: u0, total-rewards-earned: u0, green-score: u0 }
            (map-get? user-stats user)))
    )
        (map-set user-stats user {
            total-rides: (+ (get total-rides current-stats) u1),
            total-distance: (+ (get total-distance current-stats) distance),
            total-rewards-earned: (+ (get total-rewards-earned current-stats) rewards),
            green-score: (+ (get green-score current-stats) (/ distance u100))
        })
    )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Register a new electric vehicle
(define-public (register-vehicle (vehicle-type uint))
    (let (
        (vehicle-id (var-get next-vehicle-id))
        (caller tx-sender)
    )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-vehicle-type vehicle-type) ERR-INVALID-VEHICLE-TYPE)

        ;; Create vehicle record
        (map-set vehicles vehicle-id {
            owner: caller,
            vehicle-type: vehicle-type,
            total-distance: u0,
            total-rides: u0,
            is-active: true,
            registered-at: stacks-block-height
        })

        ;; Update user's vehicle list
        (let (
            (current-vehicles (default-to (list) (map-get? user-vehicles caller)))
        )
            (map-set user-vehicles caller
                (unwrap! (as-max-len? (append current-vehicles vehicle-id) u10) ERR-VEHICLE-ALREADY-REGISTERED))
        )

        ;; Update protocol stats
        (var-set next-vehicle-id (+ vehicle-id u1))
        (var-set total-vehicles-registered (+ (var-get total-vehicles-registered) u1))
        (var-set ev-adoption-score (+ (var-get ev-adoption-score) u10))

        (ok vehicle-id)
    )
)

;; Register a charging/docking station
(define-public (register-station (station-id uint) (location-hash (buff 32)) (station-type uint) (capacity uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? stations station-id)) ERR-STATION-ALREADY-EXISTS)

        (map-set stations station-id {
            operator: tx-sender,
            location-hash: location-hash,
            station-type: station-type,
            capacity: capacity,
            available-slots: capacity,
            is-operational: true
        })

        (var-set total-stations (+ (var-get total-stations) u1))
        (var-set infrastructure-score (+ (var-get infrastructure-score) u25))

        (ok station-id)
    )
)

;; Start a ride
(define-public (start-ride (vehicle-id uint) (station-id uint))
    (let (
        (caller tx-sender)
        (vehicle (unwrap! (map-get? vehicles vehicle-id) ERR-VEHICLE-NOT-FOUND))
        (station (unwrap! (map-get? stations station-id) ERR-STATION-NOT-FOUND))
    )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get owner vehicle) caller) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active vehicle) ERR-VEHICLE-NOT-FOUND)
        (asserts! (is-none (map-get? active-rides caller)) ERR-RIDE-ALREADY-ACTIVE)

        ;; Record active ride
        (map-set active-rides caller {
            vehicle-id: vehicle-id,
            start-block: stacks-block-height,
            station-start: station-id
        })

        ;; Update station availability
        (map-set stations station-id (merge station {
            available-slots: (- (get available-slots station) u1)
        }))

        (ok true)
    )
)

;; End a ride and earn rewards
(define-public (end-ride (station-end uint) (distance-meters uint))
    (let (
        (caller tx-sender)
        (ride (unwrap! (map-get? active-rides caller) ERR-RIDE-NOT-ACTIVE))
        (vehicle (unwrap! (map-get? vehicles (get vehicle-id ride)) ERR-VEHICLE-NOT-FOUND))
        (end-station (unwrap! (map-get? stations station-end) ERR-STATION-NOT-FOUND))
        (rewards (calculate-rewards distance-meters))
    )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Mint rewards
        (try! (ft-mint? MILE rewards caller))

        ;; Update vehicle stats
        (map-set vehicles (get vehicle-id ride) (merge vehicle {
            total-distance: (+ (get total-distance vehicle) distance-meters),
            total-rides: (+ (get total-rides vehicle) u1)
        }))

        ;; Update station
        (map-set stations station-end (merge end-station {
            available-slots: (+ (get available-slots end-station) u1)
        }))

        ;; Update user stats
        (update-user-stats caller distance-meters rewards)

        ;; Update protocol stats
        (var-set total-rides-completed (+ (var-get total-rides-completed) u1))
        (var-set total-distance-tracked (+ (var-get total-distance-tracked) distance-meters))

        ;; Clear active ride
        (map-delete active-rides caller)

        (ok { rewards: rewards, distance: distance-meters })
    )
)

;; Purchase a mobility pass
(define-public (purchase-mobility-pass (pass-type uint) (rides uint))
    (let (
        (caller tx-sender)
        (pass-id (var-get next-pass-id))
        (cost (* rides BASE-RIDE-COST))
    )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> rides u0) ERR-INVALID-AMOUNT)

        ;; Burn tokens for pass
        (try! (ft-burn? MILE cost caller))

        ;; Mint pass NFT
        (try! (nft-mint? mobility-pass pass-id caller))

        ;; Record pass details
        (map-set mobility-passes pass-id {
            owner: caller,
            pass-type: pass-type,
            issued-at: stacks-block-height,
            expires-at: (+ stacks-block-height PASS-VALIDITY-BLOCKS),
            rides-remaining: rides
        })

        (var-set next-pass-id (+ pass-id u1))

        (ok pass-id)
    )
)

;; Transfer MILE tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq recipient (as-contract tx-sender))) ERR-ZERO-ADDRESS)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? MILE amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; Update zone infrastructure data
(define-public (update-zone-infrastructure (zone-id (buff 8)) (stations-delta uint) (vehicles-delta uint))
    (let (
        (current-zone (default-to
            { station-count: u0, vehicle-count: u0, total-rides: u0, infrastructure-index: u0 }
            (map-get? zone-infrastructure zone-id)))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (map-set zone-infrastructure zone-id {
            station-count: (+ (get station-count current-zone) stations-delta),
            vehicle-count: (+ (get vehicle-count current-zone) vehicles-delta),
            total-rides: (get total-rides current-zone),
            infrastructure-index: (+ (+ (get station-count current-zone) stations-delta)
                                     (* (+ (get vehicle-count current-zone) vehicles-delta) u2))
        })

        (ok true)
    )
)

;; Admin: Mint initial tokens
(define-public (mint-tokens (amount uint) (recipient principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= (+ (ft-get-supply MILE) amount) MAX-SUPPLY) ERR-INVALID-AMOUNT)
        (ft-mint? MILE amount recipient)
    )
)

;; Admin: Pause/unpause protocol
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused paused)
        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance MILE account))
)

;; Get token supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply MILE))
)

;; Get token name
(define-read-only (get-name)
    (ok "LastMile Protocol Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "MILE")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get vehicle details
(define-read-only (get-vehicle (vehicle-id uint))
    (map-get? vehicles vehicle-id)
)

;; Get station details
(define-read-only (get-station (station-id uint))
    (map-get? stations station-id)
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (map-get? user-stats user)
)

;; Get active ride
(define-read-only (get-active-ride (user principal))
    (map-get? active-rides user)
)

;; Get mobility pass details
(define-read-only (get-mobility-pass (pass-id uint))
    (map-get? mobility-passes pass-id)
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    (ok {
        total-rides: (var-get total-rides-completed),
        total-distance: (var-get total-distance-tracked),
        total-vehicles: (var-get total-vehicles-registered),
        total-stations: (var-get total-stations),
        ev-adoption-score: (var-get ev-adoption-score),
        infrastructure-score: (var-get infrastructure-score)
    })
)

;; Get zone infrastructure data
(define-read-only (get-zone-infrastructure (zone-id (buff 8)))
    (map-get? zone-infrastructure zone-id)
)

;; Check if user has valid mobility pass
(define-read-only (has-valid-pass (user principal) (pass-id uint))
    (match (map-get? mobility-passes pass-id)
        pass (and
                (is-eq (get owner pass) user)
                (< stacks-block-height (get expires-at pass))
                (> (get rides-remaining pass) u0))
        false
    )
)

;; Get user's vehicles
(define-read-only (get-user-vehicles (user principal))
    (default-to (list) (map-get? user-vehicles user))
)

;; Check if protocol is paused
(define-read-only (is-protocol-paused)
    (var-get protocol-paused)
)
