;; title: DelegateChain
;; version: 1.0.0
;; summary: Remote delegation protocol for distributed shareholder participation
;; description: A smart contract that enables shareholders to delegate their voting power
;;              to other participants, create proposals, and vote on them with delegated authority.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-inactive (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-delegation (err u105))
(define-constant err-proposal-expired (err u106))
(define-constant err-proposal-active (err u107))

;; data vars
;;
(define-data-var proposal-count uint u0)

;; data maps
;;

;; Map to track shareholder stakes (voting power)
(define-map shareholder-stakes principal uint)

;; Map to track delegation: delegator -> delegate
(define-map delegations principal principal)

;; Map to track total delegated power received by each delegate
(define-map delegated-power principal uint)

;; Map to store proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        active: bool
    }
)

;; Map to track who voted on which proposal
(define-map votes { proposal-id: uint, voter: principal } bool)

;; public functions
;;

;; Register or update a shareholder's stake
(define-public (register-stake (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-delegation)
        (ok (map-set shareholder-stakes tx-sender amount))
    )
)

;; Delegate voting power to another principal
(define-public (delegate-to (delegate principal))
    (let
        (
            (delegator-stake (default-to u0 (map-get? shareholder-stakes tx-sender)))
            (current-delegate (map-get? delegations tx-sender))
        )
        (asserts! (> delegator-stake u0) err-unauthorized)
        (asserts! (not (is-eq tx-sender delegate)) err-invalid-delegation)

        ;; Remove delegation from previous delegate if exists
        (match current-delegate
            prev-delegate
                (map-set delegated-power
                    prev-delegate
                    (- (get-delegated-power prev-delegate) delegator-stake)
                )
            true
        )

        ;; Add delegation to new delegate
        (map-set delegations tx-sender delegate)
        (map-set delegated-power
            delegate
            (+ (get-delegated-power delegate) delegator-stake)
        )

        (ok true)
    )
)

;; Remove delegation and reclaim voting power
(define-public (revoke-delegation)
    (let
        (
            (delegator-stake (default-to u0 (map-get? shareholder-stakes tx-sender)))
            (current-delegate (map-get? delegations tx-sender))
        )
        (asserts! (is-some current-delegate) err-not-found)

        (match current-delegate
            delegate
                (begin
                    (map-set delegated-power
                        delegate
                        (- (get-delegated-power delegate) delegator-stake)
                    )
                    (map-delete delegations tx-sender)
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (voting-power (get-total-voting-power tx-sender))
        )
        (asserts! (> voting-power u0) err-unauthorized)
        (asserts! (> duration u0) err-invalid-delegation)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration),
                executed: false,
                active: true
            }
        )

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-power (get-total-voting-power tx-sender))
            (has-voted (default-to false (map-get? votes { proposal-id: proposal-id, voter: tx-sender })))
        )
        (asserts! (> voter-power u0) err-unauthorized)
        (asserts! (not has-voted) err-already-voted)
        (asserts! (get active proposal) err-proposal-inactive)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)

        ;; Record the vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } true)

        ;; Update vote counts
        (if support
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) })
            )
            (map-set proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) })
            )
        )

        (ok true)
    )
)

;; Close a proposal (can only be done after end-block)
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (get active proposal) err-proposal-inactive)
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-active)

        (map-set proposals proposal-id
            (merge proposal { active: false, executed: true })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get shareholder's own stake
(define-read-only (get-stake (shareholder principal))
    (default-to u0 (map-get? shareholder-stakes shareholder))
)

;; Get who a shareholder has delegated to
(define-read-only (get-delegation (delegator principal))
    (map-get? delegations delegator)
)

;; Get total delegated power received by a delegate
(define-read-only (get-delegated-power (delegate principal))
    (default-to u0 (map-get? delegated-power delegate))
)

;; Get total voting power (own stake + delegated power)
(define-read-only (get-total-voting-power (shareholder principal))
    (let
        (
            (own-stake (get-stake shareholder))
            (has-delegated (is-some (map-get? delegations shareholder)))
            (received-power (get-delegated-power shareholder))
        )
        ;; If the shareholder has delegated their power, they can't use their own stake
        ;; But they can still use power delegated to them
        (if has-delegated
            received-power
            (+ own-stake received-power)
        )
    )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Check if a voter has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (default-to false (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Get proposal result (for > against returns true)
(define-read-only (get-proposal-result (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok (> (get votes-for proposal) (get votes-against proposal)))
        err-not-found
    )
)

;; private functions
;;
