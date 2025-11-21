;; AI-Guided Governance Voting Enhancer
;; This smart contract enhances governance voting by integrating AI-powered insights,
;; sentiment analysis, and voting recommendations. It tracks proposals, voter participation,
;; AI confidence scores, and implements quadratic voting to prevent vote manipulation.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-closed (err u103))
(define-constant err-insufficient-tokens (err u104))
(define-constant err-invalid-confidence (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-proposal-active (err u107))

;; Minimum tokens required to create a proposal
(define-constant min-proposal-tokens u1000)

;; Maximum AI confidence score (100%)
(define-constant max-confidence-score u100)

;; data maps and vars

;; Tracks the total number of proposals created
(define-data-var proposal-count uint u0)

;; Stores proposal details with AI enhancement metadata
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        ai-sentiment-score: int,
        ai-confidence: uint,
        ai-recommendation: (string-ascii 64)
    }
)

;; Tracks individual votes with quadratic voting weight
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-type: bool,
        vote-weight: uint,
        tokens-locked: uint,
        timestamp: uint
    }
)

;; Stores voter reputation scores based on historical accuracy
(define-map voter-reputation
    { voter: principal }
    {
        total-votes: uint,
        accurate-votes: uint,
        reputation-score: uint
    }
)

;; Tracks AI analysis metadata for each proposal
(define-map ai-analysis
    { proposal-id: uint }
    {
        risk-score: uint,
        impact-score: uint,
        feasibility-score: uint,
        community-alignment: uint,
        analyzed-at: uint
    }
)

;; Stores governance token balances for voting power
(define-map token-balances
    { holder: principal }
    { balance: uint }
)

;; private functions

;; Calculate quadratic voting cost (tokens required = vote-count^2)
(define-private (calculate-quadratic-cost (vote-count uint))
    (* vote-count vote-count)
)

;; Calculate reputation-weighted vote power
(define-private (calculate-vote-power (voter principal) (base-votes uint))
    (let
        (
            (reputation (default-to { total-votes: u0, accurate-votes: u0, reputation-score: u100 }
                (map-get? voter-reputation { voter: voter })))
            (reputation-multiplier (/ (get reputation-score reputation) u100))
        )
        (/ (* base-votes (+ u100 reputation-multiplier)) u100)
    )
)

;; Validate AI confidence score is within acceptable range
(define-private (is-valid-confidence (confidence uint))
    (and (>= confidence u0) (<= confidence max-confidence-score))
)

;; Check if proposal voting period is active
(define-private (is-proposal-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal
            (and
                (>= block-height (get start-block proposal))
                (<= block-height (get end-block proposal))
                (not (get executed proposal))
            )
        false
    )
)

;; Update voter reputation based on vote outcome alignment with AI recommendation
(define-private (update-voter-reputation (voter principal) (was-accurate bool))
    (let
        (
            (current-rep (default-to { total-votes: u0, accurate-votes: u0, reputation-score: u100 }
                (map-get? voter-reputation { voter: voter })))
            (new-total (+ (get total-votes current-rep) u1))
            (new-accurate (if was-accurate (+ (get accurate-votes current-rep) u1) (get accurate-votes current-rep)))
            (new-score (/ (* new-accurate u100) new-total))
        )
        (map-set voter-reputation
            { voter: voter }
            {
                total-votes: new-total,
                accurate-votes: new-accurate,
                reputation-score: new-score
            }
        )
    )
)

;; public functions

;; Initialize governance tokens for a user (simulated for testing)
(define-public (mint-tokens (amount uint))
    (let
        (
            (current-balance (default-to { balance: u0 } (map-get? token-balances { holder: tx-sender })))
        )
        (ok (map-set token-balances
            { holder: tx-sender }
            { balance: (+ (get balance current-balance) amount) }
        ))
    )
)

;; Create a new governance proposal with AI analysis
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (duration uint)
    (ai-sentiment int)
    (ai-confidence uint)
    (ai-recommendation (string-ascii 64)))
    (let
        (
            (proposer-balance (default-to { balance: u0 } (map-get? token-balances { holder: tx-sender })))
            (new-proposal-id (+ (var-get proposal-count) u1))
        )
        (asserts! (>= (get balance proposer-balance) min-proposal-tokens) err-insufficient-tokens)
        (asserts! (is-valid-confidence ai-confidence) err-invalid-confidence)
        
        (map-set proposals
            { proposal-id: new-proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: block-height,
                end-block: (+ block-height duration),
                executed: false,
                ai-sentiment-score: ai-sentiment,
                ai-confidence: ai-confidence,
                ai-recommendation: ai-recommendation
            }
        )
        
        (var-set proposal-count new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Cast a vote with quadratic voting mechanism
(define-public (cast-vote (proposal-id uint) (vote-for bool) (vote-amount uint))
    (let
        (
            (voter-balance (default-to { balance: u0 } (map-get? token-balances { holder: tx-sender })))
            (tokens-required (calculate-quadratic-cost vote-amount))
            (weighted-votes (calculate-vote-power tx-sender vote-amount))
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (is-proposal-active proposal-id) err-proposal-closed)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
        (asserts! (>= (get balance voter-balance) tokens-required) err-insufficient-tokens)
        
        ;; Lock tokens for voting
        (map-set token-balances
            { holder: tx-sender }
            { balance: (- (get balance voter-balance) tokens-required) }
        )
        
        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote-type: vote-for,
                vote-weight: weighted-votes,
                tokens-locked: tokens-required,
                timestamp: block-height
            }
        )
        
        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) weighted-votes) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) weighted-votes))
            })
        )
        
        (ok true)
    )
)

;; Submit AI analysis for a proposal (restricted to authorized AI oracles)
(define-public (submit-ai-analysis
    (proposal-id uint)
    (risk-score uint)
    (impact-score uint)
    (feasibility-score uint)
    (community-alignment uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (asserts! (is-some (map-get? proposals { proposal-id: proposal-id })) err-not-found)
        
        (ok (map-set ai-analysis
            { proposal-id: proposal-id }
            {
                risk-score: risk-score,
                impact-score: impact-score,
                feasibility-score: feasibility-score,
                community-alignment: community-alignment,
                analyzed-at: block-height
            }
        ))
    )
)

;; Execute proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (not (is-proposal-active proposal-id)) err-proposal-active)
        (asserts! (not (get executed proposal)) err-proposal-closed)
        
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { executed: true })
        )
        
        (ok (> (get votes-for proposal) (get votes-against proposal)))
    )
)

;; Get comprehensive proposal details including AI insights
(define-read-only (get-proposal-details (proposal-id uint))
    (ok {
        proposal: (map-get? proposals { proposal-id: proposal-id }),
        ai-analysis: (map-get? ai-analysis { proposal-id: proposal-id })
    })
)

;; Get voter's reputation score
(define-read-only (get-voter-reputation (voter principal))
    (ok (map-get? voter-reputation { voter: voter }))
)

;; Get token balance for an address
(define-read-only (get-token-balance (holder principal))
    (ok (default-to { balance: u0 } (map-get? token-balances { holder: holder })))
)

;; Advanced AI-powered voting recommendation engine with multi-factor analysis
;; This function combines multiple AI metrics to provide a comprehensive voting recommendation
;; It analyzes risk, impact, feasibility, community alignment, and historical voting patterns
(define-public (get-ai-voting-recommendation
    (proposal-id uint)
    (voter principal)
    (consider-reputation bool)
    (risk-tolerance uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (ai-data (unwrap! (map-get? ai-analysis { proposal-id: proposal-id }) err-not-found))
            (voter-rep (default-to { total-votes: u0, accurate-votes: u0, reputation-score: u100 }
                (map-get? voter-reputation { voter: voter })))
            
            ;; Calculate weighted scores based on AI analysis
            (risk-factor (if (> (get risk-score ai-data) risk-tolerance) u0 u25))
            (impact-factor (/ (get impact-score ai-data) u4))
            (feasibility-factor (/ (get feasibility-score ai-data) u4))
            (alignment-factor (/ (get community-alignment ai-data) u4))
            
            ;; Combine all factors into a composite score
            (composite-score (+ risk-factor (+ impact-factor (+ feasibility-factor alignment-factor))))
            
            ;; Adjust for AI confidence level
            (confidence-adjusted-score (/ (* composite-score (get ai-confidence proposal)) u100))
            
            ;; Factor in voter's historical accuracy if requested
            (final-score (if consider-reputation
                (/ (* confidence-adjusted-score (get reputation-score voter-rep)) u100)
                confidence-adjusted-score))
            
            ;; Determine recommendation threshold (>60 = vote for, <40 = vote against, else abstain)
            (recommendation (if (> final-score u60)
                "VOTE-FOR"
                (if (< final-score u40)
                    "VOTE-AGAINST"
                    "ABSTAIN")))
            
            ;; Calculate suggested vote weight based on confidence
            (suggested-weight (if (> (get ai-confidence proposal) u80)
                u10
                (if (> (get ai-confidence proposal) u60)
                    u5
                    u3)))
        )
        (ok {
            recommendation: recommendation,
            confidence-score: final-score,
            suggested-vote-weight: suggested-weight,
            risk-assessment: (get risk-score ai-data),
            impact-potential: (get impact-score ai-data),
            feasibility-rating: (get feasibility-score ai-data),
            community-alignment: (get community-alignment ai-data),
            voter-reputation-bonus: (if consider-reputation (get reputation-score voter-rep) u0),
            ai-sentiment: (get ai-sentiment-score proposal),
            tokens-required: (calculate-quadratic-cost suggested-weight)
        })
    )
)


