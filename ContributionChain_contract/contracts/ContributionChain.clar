;; title: ContributionChain
;; version: 1.0.0
;; summary: Philanthropic contribution voting protocol enabling community-driven cause allocation
;; description: A smart contract that allows community members to propose causes, vote on them,
;;              contribute funds, and track impact through oracle integration

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CAUSE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-CAUSE-NOT-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-STATUS (err u107))

;; Minimum contribution amount (1 STX)
(define-constant MIN-CONTRIBUTION u1000000)

;; Data Variables
(define-data-var next-cause-id uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps

;; Causes registry
(define-map causes
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    target-amount: uint,
    current-amount: uint,
    vote-count: uint,
    status: (string-ascii 20),
    created-at: uint,
    recipient: principal
  }
)

;; Track voter participation per cause
(define-map votes
  { cause-id: uint, voter: principal }
  { weight: uint, voted-at: uint }
)

;; Track contributions per user per cause
(define-map contributions
  { cause-id: uint, contributor: principal }
  { amount: uint, timestamp: uint }
)

;; Impact tracking oracle data
(define-map impact-reports
  { cause-id: uint, report-id: uint }
  {
    reporter: principal,
    impact-score: uint,
    description: (string-ascii 500),
    timestamp: uint,
    verified: bool
  }
)

;; Track report count per cause
(define-map cause-report-count
  uint
  uint
)

;; Authorized oracles for impact reporting
(define-map authorized-oracles
  principal
  bool
)

;; Public Functions

;; Initialize contract and set owner as authorized oracle
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-oracles CONTRACT-OWNER true))
  )
)

;; Create a new cause
(define-public (create-cause
  (title (string-ascii 100))
  (description (string-ascii 500))
  (target-amount uint)
  (recipient principal))
  (let
    (
      (cause-id (var-get next-cause-id))
    )
    (asserts! (> target-amount u0) ERR-INVALID-AMOUNT)
    (map-set causes cause-id
      {
        title: title,
        description: description,
        creator: tx-sender,
        target-amount: target-amount,
        current-amount: u0,
        vote-count: u0,
        status: "active",
        created-at: stacks-block-height,
        recipient: recipient
      }
    )
    (var-set next-cause-id (+ cause-id u1))
    (ok cause-id)
  )
)

;; Vote for a cause (signaling support)
(define-public (vote-for-cause (cause-id uint) (weight uint))
  (let
    (
      (cause (unwrap! (map-get? causes cause-id) ERR-CAUSE-NOT-FOUND))
      (existing-vote (map-get? votes { cause-id: cause-id, voter: tx-sender }))
    )
    (asserts! (is-eq (get status cause) "active") ERR-CAUSE-NOT-ACTIVE)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (> weight u0) ERR-INVALID-AMOUNT)

    ;; Record vote
    (map-set votes
      { cause-id: cause-id, voter: tx-sender }
      { weight: weight, voted-at: stacks-block-height }
    )

    ;; Update vote count
    (map-set causes cause-id
      (merge cause { vote-count: (+ (get vote-count cause) weight) })
    )

    (ok true)
  )
)

;; Contribute funds to a cause
(define-public (contribute-to-cause (cause-id uint) (amount uint))
  (let
    (
      (cause (unwrap! (map-get? causes cause-id) ERR-CAUSE-NOT-FOUND))
      (existing-contribution (default-to
        { amount: u0, timestamp: u0 }
        (map-get? contributions { cause-id: cause-id, contributor: tx-sender })
      ))
    )
    (asserts! (is-eq (get status cause) "active") ERR-CAUSE-NOT-ACTIVE)
    (asserts! (>= amount MIN-CONTRIBUTION) ERR-INVALID-AMOUNT)

    ;; Transfer STX from contributor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update contribution record
    (map-set contributions
      { cause-id: cause-id, contributor: tx-sender }
      {
        amount: (+ (get amount existing-contribution) amount),
        timestamp: stacks-block-height
      }
    )

    ;; Update cause amount
    (map-set causes cause-id
      (merge cause {
        current-amount: (+ (get current-amount cause) amount)
      })
    )

    ;; Update contract balance
    (var-set contract-balance (+ (var-get contract-balance) amount))

    (ok true)
  )
)

;; Disburse funds to cause recipient (only cause creator or contract owner)
(define-public (disburse-funds (cause-id uint))
  (let
    (
      (cause (unwrap! (map-get? causes cause-id) ERR-CAUSE-NOT-FOUND))
      (amount (get current-amount cause))
    )
    (asserts!
      (or
        (is-eq tx-sender (get creator cause))
        (is-eq tx-sender CONTRACT-OWNER)
      )
      ERR-NOT-AUTHORIZED
    )
    (asserts! (is-eq (get status cause) "active") ERR-CAUSE-NOT-ACTIVE)
    (asserts! (> amount u0) ERR-INSUFFICIENT-FUNDS)

    ;; Transfer funds to recipient
    (try! (as-contract (stx-transfer? amount tx-sender (get recipient cause))))

    ;; Update cause status
    (map-set causes cause-id
      (merge cause {
        status: "disbursed",
        current-amount: u0
      })
    )

    ;; Update contract balance
    (var-set contract-balance (- (var-get contract-balance) amount))

    (ok amount)
  )
)

;; Submit impact report (authorized oracles only)
(define-public (submit-impact-report
  (cause-id uint)
  (impact-score uint)
  (description (string-ascii 500)))
  (let
    (
      (cause (unwrap! (map-get? causes cause-id) ERR-CAUSE-NOT-FOUND))
      (report-count (default-to u0 (map-get? cause-report-count cause-id)))
      (is-oracle (default-to false (map-get? authorized-oracles tx-sender)))
    )
    (asserts! is-oracle ERR-NOT-AUTHORIZED)

    ;; Record impact report
    (map-set impact-reports
      { cause-id: cause-id, report-id: report-count }
      {
        reporter: tx-sender,
        impact-score: impact-score,
        description: description,
        timestamp: stacks-block-height,
        verified: true
      }
    )

    ;; Update report count
    (map-set cause-report-count cause-id (+ report-count u1))

    (ok report-count)
  )
)

;; Add authorized oracle (contract owner only)
(define-public (add-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-oracles oracle true))
  )
)

;; Remove authorized oracle (contract owner only)
(define-public (remove-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-oracles oracle false))
  )
)

;; Close a cause (creator or contract owner only)
(define-public (close-cause (cause-id uint))
  (let
    (
      (cause (unwrap! (map-get? causes cause-id) ERR-CAUSE-NOT-FOUND))
    )
    (asserts!
      (or
        (is-eq tx-sender (get creator cause))
        (is-eq tx-sender CONTRACT-OWNER)
      )
      ERR-NOT-AUTHORIZED
    )

    (ok (map-set causes cause-id
      (merge cause { status: "closed" })
    ))
  )
)

;; Read-only Functions

;; Get cause details
(define-read-only (get-cause (cause-id uint))
  (ok (map-get? causes cause-id))
)

;; Get vote details
(define-read-only (get-vote (cause-id uint) (voter principal))
  (ok (map-get? votes { cause-id: cause-id, voter: voter }))
)

;; Get contribution details
(define-read-only (get-contribution (cause-id uint) (contributor principal))
  (ok (map-get? contributions { cause-id: cause-id, contributor: contributor }))
)

;; Get impact report
(define-read-only (get-impact-report (cause-id uint) (report-id uint))
  (ok (map-get? impact-reports { cause-id: cause-id, report-id: report-id }))
)

;; Get total report count for a cause
(define-read-only (get-report-count (cause-id uint))
  (ok (default-to u0 (map-get? cause-report-count cause-id)))
)

;; Check if principal is authorized oracle
(define-read-only (is-authorized-oracle (oracle principal))
  (ok (default-to false (map-get? authorized-oracles oracle)))
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (ok (var-get contract-balance))
)

;; Get next cause ID
(define-read-only (get-next-cause-id)
  (ok (var-get next-cause-id))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)
