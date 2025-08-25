;; DECENTRALIZED SPORTS BETTING PLATFORM SMART CONTRACT
;; A comprehensive smart contract for creating and managing sports betting events
;; with multiple betting types including winner-take-all, proportional payouts,
;; and fixed-odds betting. Supports multi-option betting events with secure
;; stake management and automated payout distribution.

;; ERROR CONSTANTS
(define-constant contract-administrator tx-sender)
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-BETTING-EVENT-EXISTS (err u101))
(define-constant ERR-BETTING-EVENT-NOT-FOUND (err u102))
(define-constant ERR-BETTING-PERIOD-CLOSED (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-EVENT-ALREADY-RESOLVED (err u105))
(define-constant ERR-BETTING-STILL-ACTIVE (err u106))
(define-constant ERR-EVENT-NOT-CANCELABLE (err u107))
(define-constant ERR-INVALID-BETTING-OPTIONS (err u108))
(define-constant ERR-INVALID-CLOSING-BLOCK (err u109))
(define-constant ERR-UNSUPPORTED-BET-TYPE (err u110))
(define-constant ERR-BETTING-ODDS-REQUIRED (err u111))
(define-constant ERR-INVALID-BETTING-OPTION (err u112))
(define-constant ERR-BETTING-DEADLINE-PASSED (err u113))
(define-constant ERR-NO-WINNING-SELECTIONS (err u114))
(define-constant ERR-TOO-MANY-WINNERS (err u115))
(define-constant ERR-INVALID-WINNER-SELECTION (err u116))
(define-constant ERR-USER-NOT-WINNER (err u117))
(define-constant ERR-REFUND-TRANSACTION-FAILED (err u118))
(define-constant ERR-REFUND-IN-PROGRESS (err u119))
(define-constant ERR-EMPTY-EVENT-DESCRIPTION (err u120))
(define-constant ERR-INVALID-STAKE-VALUE (err u121))

;; DATA VARIABLES AND CONSTANTS
(define-data-var next-event-identifier uint u0)
(define-data-var supported-betting-types (list 10 (string-ascii 20)) 
  (list "winner-take-all" "proportional-payout" "fixed-odds"))

;; DATA STRUCTURES

;; Primary betting event structure
(define-map betting-events
  { event-id: uint }
  {
    event-organizer: principal,
    event-title: (string-ascii 256),
    available-options: (list 10 (string-ascii 64)),
    total-pool-amount: uint,
    betting-active: bool,
    resolved-winners: (list 5 uint),
    betting-deadline: uint,
    payout-mechanism: (string-ascii 20),
    betting-odds: (optional (list 10 uint))
  }
)

;; Individual user stake tracking
(define-map user-stakes
  { event-id: uint, participant: principal }
  { selected-option: uint, wagered-amount: uint }
)

;; READ-ONLY FUNCTIONS

(define-read-only (get-betting-event (event-id uint))
  (map-get? betting-events { event-id: event-id })
)

(define-read-only (get-user-stake-info (event-id uint) (participant principal))
  (map-get? user-stakes { event-id: event-id, participant: participant })
)

(define-read-only (get-current-blockchain-height)
  block-height
)

(define-read-only (get-next-event-id)
  (var-get next-event-identifier)
)

(define-read-only (get-supported-bet-types)
  (var-get supported-betting-types)
)

;; PRIVATE UTILITY FUNCTIONS

;; Calculate payout amount based on betting type and winning conditions
(define-private (compute-winner-payout 
  (betting-event { 
    event-organizer: principal, 
    event-title: (string-ascii 256), 
    available-options: (list 10 (string-ascii 64)), 
    total-pool-amount: uint, 
    betting-active: bool, 
    resolved-winners: (list 5 uint), 
    betting-deadline: uint, 
    payout-mechanism: (string-ascii 20), 
    betting-odds: (optional (list 10 uint)) 
  }) 
  (user-stake { selected-option: uint, wagered-amount: uint }) 
  (winning-option-list (list 5 uint)))
  (let
    (
      (payout-type (get payout-mechanism betting-event))
      (total-prize-pool (get total-pool-amount betting-event))
      (individual-stake (get wagered-amount user-stake))
      (winner-count (len winning-option-list))
    )
    (if (is-eq payout-type "winner-take-all")
      ;; Winner-take-all: divide total pool equally among winners
      (/ total-prize-pool winner-count)
      (if (is-eq payout-type "proportional-payout")
        ;; Proportional: return original stake (simplified version)
        individual-stake
        ;; Fixed-odds: apply odds multiplier
        (let
          (
            (odds-configuration (unwrap! (get betting-odds betting-event) u0))
            (applicable-odds (unwrap! (element-at odds-configuration (- (get selected-option user-stake) u1)) u0))
          )
          (+ individual-stake (* individual-stake (/ applicable-odds u100)))
        )
      )
    )
  )
)

;; Get stake amount for specific option and event
(define-private (retrieve-option-stake-amount (option-number uint) (event-id uint))
  (let
    (
      (user-stake-data (get-user-stake-info event-id tx-sender))
    )
    (if (is-some user-stake-data)
      (let
        ((stake-info (unwrap! user-stake-data u0)))
        (if (is-eq (get selected-option stake-info) option-number)
          (get wagered-amount stake-info)
          u0
        )
      )
      u0
    )
  )
)

;; Process refunds for cancelled betting events
(define-private (execute-stake-refund (event-id uint))
  (let
    ((user-stake-data (get-user-stake-info event-id tx-sender)))
    (match user-stake-data
      stake-info (match (as-contract (stx-transfer? (get wagered-amount stake-info) tx-sender tx-sender))
        transfer-success (begin
          (map-delete user-stakes { event-id: event-id, participant: tx-sender })
          (ok true)
        )
        transfer-error ERR-REFUND-TRANSACTION-FAILED
      )
      ERR-REFUND-IN-PROGRESS
    )
  )
)

;; Validate that winning options are within valid range
(define-private (validate-winning-options (winner-list (list 5 uint)) (max-valid-option uint))
  (let
    (
      (option-one (element-at winner-list u0))
      (option-two (element-at winner-list u1))
      (option-three (element-at winner-list u2))
      (option-four (element-at winner-list u3))
      (option-five (element-at winner-list u4))
    )
    (and
      ;; Validate first option (required)
      (match option-one
        value (and (> value u0) (<= value max-valid-option))
        true)
      ;; Validate additional options (optional)
      (match option-two
        value (and (> value u0) (<= value max-valid-option))
        true)
      (match option-three
        value (and (> value u0) (<= value max-valid-option))
        true)
      (match option-four
        value (and (> value u0) (<= value max-valid-option))
        true)
      (match option-five
        value (and (> value u0) (<= value max-valid-option))
        true)
    )
  )
)

;; PUBLIC FUNCTIONS

;; Create a new betting event with specified parameters
(define-public (create-betting-event 
  (event-title (string-ascii 256)) 
  (betting-options (list 10 (string-ascii 64))) 
  (closing-block-height uint) 
  (betting-type (string-ascii 20)) 
  (odds-configuration (optional (list 10 uint))))
  (let
    (
      (new-event-id (var-get next-event-identifier))
    )
    ;; Input validation
    (asserts! (> (len event-title) u0) ERR-EMPTY-EVENT-DESCRIPTION)
    (asserts! (> (len betting-options) u1) ERR-INVALID-BETTING-OPTIONS)
    (asserts! (> closing-block-height block-height) ERR-INVALID-CLOSING-BLOCK)
    (asserts! (is-some (index-of (var-get supported-betting-types) betting-type)) ERR-UNSUPPORTED-BET-TYPE)
    (asserts! (or 
      (is-eq betting-type "winner-take-all") 
      (is-eq betting-type "proportional-payout") 
      (is-some odds-configuration)) ERR-BETTING-ODDS-REQUIRED)
    
    ;; Create betting event
    (map-set betting-events
      { event-id: new-event-id }
      {
        event-organizer: tx-sender,
        event-title: event-title,
        available-options: betting-options,
        total-pool-amount: u0,
        betting-active: true,
        resolved-winners: (list),
        betting-deadline: closing-block-height,
        payout-mechanism: betting-type,
        betting-odds: odds-configuration
      }
    )
    
    ;; Increment event counter
    (var-set next-event-identifier (+ new-event-id u1))
    (ok new-event-id)
  )
)

;; Place a stake on a specific betting option
(define-public (place-betting-stake (event-id uint) (selected-option uint) (stake-value uint))
  (let
    (
      (betting-event (unwrap! (get-betting-event event-id) ERR-BETTING-EVENT-NOT-FOUND))
      (current-stake (default-to { selected-option: u0, wagered-amount: u0 } 
        (get-user-stake-info event-id tx-sender)))
    )
    ;; Validation checks
    (asserts! (> stake-value u0) ERR-INVALID-STAKE-VALUE)
    (asserts! (get betting-active betting-event) ERR-BETTING-PERIOD-CLOSED)
    (asserts! (>= (len (get available-options betting-event)) selected-option) ERR-INVALID-BETTING-OPTION)
    (asserts! (< block-height (get betting-deadline betting-event)) ERR-BETTING-DEADLINE-PASSED)
    
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-value tx-sender (as-contract tx-sender)))
    
    ;; Update user stake record
    (map-set user-stakes
      { event-id: event-id, participant: tx-sender }
      {
        selected-option: selected-option,
        wagered-amount: (+ stake-value (get wagered-amount current-stake))
      }
    )
    
    ;; Update total pool amount
    (map-set betting-events
      { event-id: event-id }
      (merge betting-event { total-pool-amount: (+ (get total-pool-amount betting-event) stake-value) })
    )
    (ok true)
  )
)

;; Close betting for a specific event
(define-public (close-betting-period (event-id uint))
  (let
    (
      (betting-event (unwrap! (get-betting-event event-id) ERR-BETTING-EVENT-NOT-FOUND))
    )
    ;; Authorization check
    (asserts! (or 
      (is-eq (get event-organizer betting-event) tx-sender) 
      (is-eq contract-administrator tx-sender)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get betting-active betting-event) ERR-BETTING-PERIOD-CLOSED)
    (asserts! (>= block-height (get betting-deadline betting-event)) ERR-BETTING-STILL-ACTIVE)
    
    ;; Close betting period
    (map-set betting-events
      { event-id: event-id }
      (merge betting-event { betting-active: false })
    )
    (ok true)
  )
)

;; Cancel a betting event and initiate refunds
(define-public (cancel-betting-event (event-id uint))
  (let
    (
      (betting-event (unwrap! (get-betting-event event-id) ERR-BETTING-EVENT-NOT-FOUND))
    )
    ;; Authorization and validation
    (asserts! (is-eq (get event-organizer betting-event) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get betting-active betting-event) ERR-BETTING-PERIOD-CLOSED)
    (asserts! (< block-height (get betting-deadline betting-event)) ERR-EVENT-NOT-CANCELABLE)
    
    ;; Close betting event
    (map-set betting-events
      { event-id: event-id }
      (merge betting-event { betting-active: false })
    )
    
    ;; Process refund for caller
    (execute-stake-refund event-id)
  )
)

;; Claim winnings for resolved betting events
(define-public (claim-betting-winnings (event-id uint))
  (let
    (
      (betting-event (unwrap! (get-betting-event event-id) ERR-BETTING-EVENT-NOT-FOUND))
      (user-stake-data (unwrap! (get-user-stake-info event-id tx-sender) ERR-BETTING-EVENT-NOT-FOUND))
      (winner-options (get resolved-winners betting-event))
    )
    ;; Verify user is a winner
    (asserts! (is-some (index-of winner-options (get selected-option user-stake-data))) ERR-USER-NOT-WINNER)
    
    ;; Calculate and transfer payout
    (let
      (
        (payout-amount (compute-winner-payout betting-event user-stake-data winner-options))
      )
      (try! (as-contract (stx-transfer? payout-amount tx-sender tx-sender)))
      (map-delete user-stakes { event-id: event-id, participant: tx-sender })
      (ok payout-amount)
    )
  )
)

;; Resolve betting event with winning options
(define-public (resolve-betting-event (event-id uint) (winning-selections (list 5 uint)))
  (let
    (
      (betting-event (unwrap! (get-betting-event event-id) ERR-BETTING-EVENT-NOT-FOUND))
    )
    ;; Authorization and validation
    (asserts! (is-eq contract-administrator tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get betting-active betting-event)) ERR-BETTING-PERIOD-CLOSED)
    (asserts! (is-eq (len (get resolved-winners betting-event)) u0) ERR-EVENT-ALREADY-RESOLVED)
    (asserts! (> (len winning-selections) u0) ERR-NO-WINNING-SELECTIONS)
    (asserts! (<= (len winning-selections) u5) ERR-TOO-MANY-WINNERS)
    
    ;; Validate winning options
    (asserts! (validate-winning-options winning-selections (len (get available-options betting-event))) ERR-INVALID-WINNER-SELECTION)
    
    ;; Set winners
    (map-set betting-events
      { event-id: event-id }
      (merge betting-event { resolved-winners: winning-selections })
    )
    (ok true)
  )
)

;; CONTRACT INITIALIZATION
(begin
  (var-set next-event-identifier u0)
)