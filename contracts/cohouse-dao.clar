;; CoHouse DAO - Blockchain Housing Cooperative
;; A decentralized autonomous organization for housing cooperative management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-not-approved (err u107))
(define-constant err-unit-not-found (err u108))
(define-constant err-unit-occupied (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-member-inactive (err u111))
(define-constant err-quorum-not-met (err u112))
(define-constant err-proposal-expired (err u113))

;; Membership stake and fees (in microSTX)
(define-constant membership-stake u1000000)
(define-constant monthly-contribution u100000)
(define-constant proposal-quorum u51)

;; Data Variables
(define-data-var total-members uint u0)
(define-data-var total-proposals uint u0)
(define-data-var total-units uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var next-proposal-id uint u1)
(define-data-var next-unit-id uint u1)

;; Data Maps

;; Member information
(define-map members
    principal
    {
        joined-at: uint,
        stake: uint,
        reputation: uint,
        total-contributions: uint,
        is-active: bool,
        votes-cast: uint,
        proposals-created: uint
    }
)

;; Proposal information
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: (string-ascii 50),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        approved: bool,
        total-voters: uint
    }
)

;; Vote tracking
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; Housing unit information
(define-map housing-units
    uint
    {
        address: (string-ascii 200),
        assigned-to: (optional principal),
        monthly-fee: uint,
        is-occupied: bool,
        registered-at: uint,
        maintenance-fund: uint
    }
)

;; Member contributions tracking
(define-map member-contributions
    {member: principal, period: uint}
    {amount: uint, paid-at: uint}
)

;; Unit assignments tracking
(define-map unit-assignments
    principal
    {unit-id: uint, assigned-at: uint}
)

;; Read-only functions

(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-unit-info (unit-id uint))
    (map-get? housing-units unit-id)
)

(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

(define-read-only (get-total-members)
    (ok (var-get total-members))
)

(define-read-only (get-total-proposals)
    (ok (var-get total-proposals))
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (is-member (address principal))
    (match (map-get? members address)
        member (get is-active member)
        false
    )
)

(define-read-only (get-member-unit (member principal))
    (map-get? unit-assignments member)
)

(define-read-only (calculate-voting-power (member principal))
    (match (map-get? members member)
        member-data 
            (+ (/ (get reputation member-data) u10)
               (if (> (get total-contributions member-data) u0) u2 u0))
        u1
    )
)

;; Private functions

(define-private (increase-reputation (member principal) (amount uint))
    (match (map-get? members member)
        member-data
            (map-set members member
                (merge member-data {reputation: (+ (get reputation member-data) amount)})
            )
        false
    )
)

;; Public functions

;; Join the cooperative
(define-public (join-cooperative)
    (let
        (
            (sender tx-sender)
        )
        (asserts! (is-none (map-get? members sender)) err-already-member)
        (try! (stx-transfer? membership-stake sender (as-contract tx-sender)))
        (map-set members sender
            {
                joined-at: stacks-block-height,
                stake: membership-stake,
                reputation: u10,
                total-contributions: u0,
                is-active: true,
                votes-cast: u0,
                proposals-created: u0
            }
        )
        (var-set treasury-balance (+ (var-get treasury-balance) membership-stake))
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Leave the cooperative
(define-public (leave-cooperative)
    (let
        (
            (sender tx-sender)
            (member-data (unwrap! (map-get? members sender) err-not-member))
        )
        (asserts! (get is-active member-data) err-member-inactive)
        (map-set members sender
            (merge member-data {is-active: false})
        )
        (as-contract (stx-transfer? (get stake member-data) tx-sender sender))
    )
)

;; Create a proposal
(define-public (create-proposal 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 50))
    (voting-period uint))
    (let
        (
            (sender tx-sender)
            (proposal-id (var-get next-proposal-id))
            (member-data (unwrap! (map-get? members sender) err-not-member))
        )
        (asserts! (get is-active member-data) err-member-inactive)
        (map-set proposals proposal-id
            {
                proposer: sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                votes-for: u0,
                votes-against: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height voting-period),
                executed: false,
                approved: false,
                total-voters: u0
            }
        )
        (map-set members sender
            (merge member-data 
                {proposals-created: (+ (get proposals-created member-data) u1)}
            )
        )
        (increase-reputation sender u5)
        (var-set next-proposal-id (+ proposal-id u1))
        (var-set total-proposals (+ (var-get total-proposals) u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (sender tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (member-data (unwrap! (map-get? members sender) err-not-member))
            (voting-power (calculate-voting-power sender))
        )
        (asserts! (get is-active member-data) err-member-inactive)
        (asserts! (< stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (has-voted proposal-id sender)) err-already-voted)
        
        (map-set votes {proposal-id: proposal-id, voter: sender}
            {vote: vote-for, weight: voting-power}
        )
        
        (map-set proposals proposal-id
            (merge proposal 
                {
                    votes-for: (if vote-for 
                        (+ (get votes-for proposal) voting-power)
                        (get votes-for proposal)
                    ),
                    votes-against: (if (not vote-for)
                        (+ (get votes-against proposal) voting-power)
                        (get votes-against proposal)
                    ),
                    total-voters: (+ (get total-voters proposal) u1)
                }
            )
        )
        
        (map-set members sender
            (merge member-data {votes-cast: (+ (get votes-cast member-data) u1)})
        )
        (increase-reputation sender u2)
        (ok true)
    )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (approval-percentage (if (> total-votes u0)
                (/ (* (get votes-for proposal) u100) total-votes)
                u0
            ))
        )
        (asserts! (>= stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-proposal-not-approved)
        (asserts! (>= approval-percentage proposal-quorum) err-quorum-not-met)
        
        (map-set proposals proposal-id
            (merge proposal {executed: true, approved: true})
        )
        (ok true)
    )
)

;; Register a housing unit
(define-public (register-unit 
    (address (string-ascii 200))
    (monthly-fee uint))
    (let
        (
            (unit-id (var-get next-unit-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set housing-units unit-id
            {
                address: address,
                assigned-to: none,
                monthly-fee: monthly-fee,
                is-occupied: false,
                registered-at: stacks-block-height,
                maintenance-fund: u0
            }
        )
        (var-set next-unit-id (+ unit-id u1))
        (var-set total-units (+ (var-get total-units) u1))
        (ok unit-id)
    )
)

;; Assign unit to member
(define-public (assign-unit (unit-id uint) (member principal))
    (let
        (
            (unit (unwrap! (map-get? housing-units unit-id) err-unit-not-found))
            (member-data (unwrap! (map-get? members member) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get is-occupied unit)) err-unit-occupied)
        (asserts! (get is-active member-data) err-member-inactive)
        
        (map-set housing-units unit-id
            (merge unit {assigned-to: (some member), is-occupied: true})
        )
        (map-set unit-assignments member
            {unit-id: unit-id, assigned-at: stacks-block-height}
        )
        (ok true)
    )
)

;; Contribute funds to the cooperative
(define-public (contribute-funds (amount uint))
    (let
        (
            (sender tx-sender)
            (member-data (unwrap! (map-get? members sender) err-not-member))
            (period (/ stacks-block-height u4320))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (get is-active member-data) err-member-inactive)
        (try! (stx-transfer? amount sender (as-contract tx-sender)))
        
        (map-set member-contributions {member: sender, period: period}
            {amount: amount, paid-at: stacks-block-height}
        )
        (map-set members sender
            (merge member-data 
                {total-contributions: (+ (get total-contributions member-data) amount)}
            )
        )
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (increase-reputation sender u3)
        (ok true)
    )
)

;; Withdraw from treasury (requires governance approval)
(define-public (withdraw-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (as-contract (stx-transfer? amount tx-sender recipient))
    )
)

