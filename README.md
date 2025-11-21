💡 AIGuidedGovernance
=====================

An AI-Enhanced Decentralized Autonomous Organization (DAO) Voting Smart Contract implemented in **Clarity**. This contract introduces sophisticated governance features, including **Quadratic Voting**, **AI-Powered Insight Scoring**, and **Voter Reputation** based on historical accuracy to enhance fairness, prevent vote manipulation, and provide data-driven decision support.

* * * * *

📚 Table of Contents
--------------------

-   Overview

-   Features

-   Contract Structure and Data Maps

    -   Constants

    -   Data Variables and Maps

-   Public Functions

-   Read-Only Functions

-   Private Functions

-   How it Works: Core Mechanics

    -   Quadratic Voting

    -   Voter Reputation Scoring

    -   AI-Powered Recommendation Engine

-   Deployment and Usage

-   Security Considerations

-   Contributing

-   License

* * * * *

✨ Overview
----------

The **AIGuidedGovernance** contract is designed to elevate the standard DAO voting mechanism by integrating external, analytical data. It ensures that voting power is not simply proportional to token holdings but is modulated by a user's proven reliability (**Reputation Score**) and the cost of voting (**Quadratic Voting**). Furthermore, every proposal is enriched with **AI-generated metadata** (Sentiment, Risk, Impact, Feasibility) to give voters an informed perspective before casting their vote.

This multi-layered approach aims to mitigate the common issues in DAO governance, such as low voter turnout, whale domination, and lack of comprehensive proposal analysis.

* * * * *

🚀 Features
-----------

-   **Quadratic Voting (QV):** Implements a QV cost calculation, where the tokens required to purchase a vote weight N is N2. This significantly increases the cost for a single entity to dominate the vote, promoting broader participation.

-   **AI-Enhanced Proposals:** Proposals are created with required AI-generated metadata, including `ai-sentiment-score`, `ai-confidence`, and an `ai-recommendation`.

-   **Voter Reputation System:** Tracks voter history (`total-votes`, `accurate-votes`) and calculates a `reputation-score`. This score is used to boost the effective weight of a vote, rewarding consistently insightful voters.

-   **Multi-Factor AI Analysis:** The contract accepts detailed AI analysis scores for Risk, Impact, Feasibility, and Community Alignment, providing a holistic view of the proposal's potential.

-   **Token Locking:** Tokens used for quadratic voting are locked until a mechanism (external to this contract's scope, but implied) or further function is implemented to handle their release or distribution.

-   **Advanced Recommendation Engine:** The `get-ai-voting-recommendation` function synthesizes all AI metrics and the voter's reputation score to provide a tailored, data-driven voting suggestion.

* * * * *

🏗️ Contract Structure and Data Maps
------------------------------------

### Constants

| Constant | Value | Description |
| --- | --- | --- |
| `contract-owner` | `tx-sender` | The principal allowed to perform owner-only actions. |
| `err-owner-only` | `u100` | Error for unauthorized owner-only calls. |
| `err-not-found` | `u101` | Error when a proposal is not found. |
| `err-already-voted` | `u102` | Error when a voter attempts to vote twice on the same proposal. |
| `err-proposal-closed` | `u103` | Error when attempting to vote on an inactive proposal. |
| `err-insufficient-tokens` | `u104` | Error for insufficient governance tokens. |
| `err-invalid-confidence` | `u105` | Error for AI confidence score out of the `[0, 100]` range. |
| `min-proposal-tokens` | `u1000` | Minimum token stake required to submit a proposal. |
| `max-confidence-score` | `u100` | Defines the maximum AI confidence score (100%). |

### Data Variables and Maps

| Map/Variable | Type | Key/Value Structure | Description |
| --- | --- | --- | --- |
| `proposal-count` | `uint` | `u0` (default) | Tracks the total number of proposals created. |
| `proposals` | `map` | `{ proposal-id: uint } -> { proposer: principal, title: (string-ascii 256), ...}` | Stores core proposal data, including voting period, execution status, and mandatory AI metadata (sentiment, confidence, recommendation). |
| `votes` | `map` | `{ proposal-id: uint, voter: principal } -> { vote-type: bool, vote-weight: uint, tokens-locked: uint, ...}` | Records individual votes, the calculated weighted power, and the tokens locked for the vote. |
| `voter-reputation` | `map` | `{ voter: principal } -> { total-votes: uint, accurate-votes: uint, reputation-score: uint }` | Calculates and stores a voter's historical reputation score based on alignment with successful proposals (or AI recommendation). |
| `ai-analysis` | `map` | `{ proposal-id: uint } -> { risk-score: uint, impact-score: uint, feasibility-score: uint, ...}` | Stores the detailed, optional AI analysis scores for the proposal (updated separately by the oracle). |
| `token-balances` | `map` | `{ holder: principal } -> { balance: uint }` | Simulates a governance token ledger for checking voting power and locking tokens. |

* * * * *

⚙️ Public Functions
-------------------

These functions mutate the contract state (write operations).

### `mint-tokens`

`(define-public (mint-tokens (amount uint)))`

-   **Description:** A simulated function for assigning governance tokens to the transaction sender for testing voting power.

-   **Returns:** `(ok true)` on success.

### `create-proposal`

`(define-public (create-proposal (title (string-ascii 256)) (description (string-utf8 1024)) (duration uint) (ai-sentiment int) (ai-confidence uint) (ai-recommendation (string-ascii 64))))`

-   **Description:** Creates a new proposal. Requires the proposer to hold `min-proposal-tokens` and must include initial AI sentiment and confidence data. The voting period starts immediately and lasts for `duration` blocks.

-   **Returns:** `(ok new-proposal-id)` on success.

### `cast-vote`

`(define-public (cast-vote (proposal-id uint) (vote-for bool) (vote-amount uint)))`

-   **Description:** Allows a user to cast a vote for or against a proposal. The `vote-amount` is the desired vote weight, which is then used to calculate the required locked tokens (Quadratic Cost: vote-amount2). The final vote weight is also adjusted by the voter's **Reputation Score**.

-   **Returns:** `(ok true)` on success.

### `submit-ai-analysis`

`(define-public (submit-ai-analysis (proposal-id uint) (risk-score uint) (impact-score uint) (feasibility-score uint) (community-alignment uint)))`

-   **Description:** Allows the `contract-owner` (simulating an authorized AI oracle) to submit detailed analytical scores for an active proposal.

-   **Returns:** `(ok true)` on success.

### `execute-proposal`

`(define-public (execute-proposal (proposal-id uint)))`

-   **Description:** Finalizes the proposal after its voting period has ended (`block-height > end-block`). Sets the `executed` flag to `true`. This function determines the final outcome based on a simple majority of weighted votes.

-   **Returns:** `(ok true)` if the proposal passes, `(ok false)` if it fails.

### `get-ai-voting-recommendation`

`(define-public (get-ai-voting-recommendation (proposal-id uint) (voter principal) (consider-reputation bool) (risk-tolerance uint)))`

-   **Description:** Provides an advanced, multi-factor voting recommendation. It combines the AI analysis scores (Risk, Impact, Feasibility, Alignment), adjusts for AI confidence, and optionally factors in the voter's historical reputation and specified risk tolerance to provide a final score, recommendation, and suggested vote weight.

-   **Returns:** A response tuple containing the calculated `recommendation`, `confidence-score`, `suggested-vote-weight`, and various raw scores.

* * * * *

👁️ Read-Only Functions
-----------------------

These functions do not mutate the contract state (read operations).

### `get-proposal-details`

`(define-read-only (get-proposal-details (proposal-id uint)))`

-   **Description:** Retrieves all available data for a specific proposal, including the core proposal details and the submitted AI analysis data (if available).

-   **Returns:** `(ok { proposal: (optional type), ai-analysis: (optional type) })`.

### `get-voter-reputation`

`(define-read-only (get-voter-reputation (voter principal)))`

-   **Description:** Retrieves the current reputation scores for a specific voter.

-   **Returns:** `(ok (optional type))` which contains `total-votes`, `accurate-votes`, and `reputation-score`.

### `get-token-balance`

`(define-read-only (get-token-balance (holder principal)))`

-   **Description:** Retrieves the available governance token balance for an address.

-   **Returns:** `(ok { balance: uint })` (defaults to `u0` if not found).

* * * * *

🔒 Private Functions
--------------------

| Function | Purpose |
| --- | --- |
| `calculate-quadratic-cost` | Calculates the quadratic cost: C=N2, where N is the desired vote weight. |
| `calculate-vote-power` | Applies the reputation multiplier to the base vote weight: Wfinal​=Wbase​×(1+100Reputation​). |
| `is-valid-confidence` | Checks if the AI confidence score is between 0 and 100. |
| `is-proposal-active` | Checks if the current block height is within the proposal's start and end blocks, and if it has not been executed. |
| `update-voter-reputation` | Logic to update a voter's reputation score based on whether their vote was accurate (i.e., aligned with the proposal's final outcome or the AI recommendation). **Note:** This function is currently uncalled in the public execution flow but provides the logic for future implementation. |

* * * * *

🛠️ How it Works: Core Mechanics
--------------------------------

### Quadratic Voting

Quadratic Voting is an advanced voting system designed to measure the *intensity* of preference rather than just the direction. The key mechanism implemented by the private function `calculate-quadratic-cost` is:

Tokens Locked=(Desired Vote Weight)2

| Desired Vote Weight (N) | Tokens Locked (N2) |
| --- | --- |
| 1 | 1 |
| 5 | 25 |
| 10 | 100 |
| 100 | 10,000 |

This structure ensures that achieving a large voting weight becomes exponentially expensive, preventing token "whales" from trivially overpowering a consensus of smaller token holders.

### Voter Reputation Scoring

The `voter-reputation` map tracks a user's historical voting success. The `reputation-score` is a percentage:

Reputation Score=Total VotesAccurate Votes​×100

This score is then used in `calculate-vote-power` to amplify the user's vote weight:

Weighted Votes=100Base Votes×(100+Reputation Score)​

A voter with a high reputation (e.g., 150%) receives a 50% boost to their effective vote weight, incentivizing thoughtful, accurate participation.

### AI-Powered Recommendation Engine

The public function `get-ai-voting-recommendation` synthesizes data from the proposal's AI metadata and the detailed `ai-analysis` map to provide a suggested action (VOTE-FOR, VOTE-AGAINST, ABSTAIN).

1.  **Composite Score Calculation:** Scores for Risk, Impact, Feasibility, and Alignment are combined.

2.  **Risk Tolerance Filter:** If the proposal's risk score exceeds the voter's personal `risk-tolerance`, the risk factor contributes 0 points to the composite score, reflecting a conservative stance.

3.  **Confidence Adjustment:** The composite score is then weighted by the AI's own `ai-confidence` in its analysis.

    Confidence Adjusted Score=100Composite Score×AI Confidence​

4.  **Reputation Bonus:** If requested, the voter's `reputation-score` further adjusts the final score, allowing seasoned, reliable voters to receive a recommendation with higher conviction.

* * * * *

🚀 Deployment and Usage
-----------------------

### Prerequisites

-   A Stacks 2.1 compatible environment (e.g., Clarity CLI, Clarinet).

-   Governance tokens available (simulated via `mint-tokens`).

### Suggested Flow

1.  **Mint Tokens:** Call `mint-tokens` to acquire voting power.

    Code snippet

    ```
    (contract-call? 'AIGuidedGovernance mint-tokens u10000)

    ```

2.  **Create Proposal:** Submit a new proposal with the required initial AI data.

    Code snippet

    ```
    (contract-call? 'AIGuidedGovernance create-proposal
      "Title"
      "Description of the proposal..."
      u1000
      i50
      u85
      "RECOMMEND-FOR")

    ```

3.  **Submit Analysis (Oracle):** The contract owner (simulating an authorized oracle) submits the detailed analysis.

    Code snippet

    ```
    (contract-call? 'AIGuidedGovernance submit-ai-analysis
      u1
      u20
      u90
      u75
      u88)

    ```

4.  **Get Recommendation:** A voter checks the AI's tailored recommendation.

    Code snippet

    ```
    (contract-call? 'AIGuidedGovernance get-ai-voting-recommendation
      u1
      'VOTER_ADDRESS
      true
      u30)

    ```

5.  **Cast Vote:** The voter casts a vote, specifying the desired vote weight (e.g., `u5` weight requires 52=25 tokens locked).

    Code snippet

    ```
    (contract-call? 'AIGuidedGovernance cast-vote
      u1
      true
      u5)

    ```

6.  **Execute Proposal:** Once the `end-block` is reached, execute the proposal to determine the final outcome.

    Code snippet

    ```
    (contract-call? 'AIGuidedGovernance execute-proposal u1)

    ```

* * * * *

🛡️ Security Considerations
---------------------------

### Quadratic Voting

-   **Sybil Resistance:** While Quadratic Voting helps, it does not fully prevent **Sybil attacks** (one person controlling many accounts). The **Voter Reputation** system partially mitigates this by diminishing the influence of new, unproven voters.

-   **Token Locking:** The current implementation locks tokens. A full production system requires a robust mechanism to handle the return or distribution of these locked tokens (e.g., after a challenge period or upon a *successful* vote).

### AI Oracle Dependency

-   The system relies on a trusted source (currently `contract-owner`) to provide the detailed AI analysis via `submit-ai-analysis`. In a true decentralized environment, this function should be restricted to a **decentralized oracle network** or a consensus-driven AI analysis method to prevent malicious or inaccurate data submission.

### Clarity Specific

-   **Integer Overflow:** All calculations involving multiplication (especially in quadratic cost and vote power) must be carefully monitored to prevent potential integer overflow, although Clarity's strict typing and error handling assist in catching these during development.

* * * * *

🤝 Contributing
---------------

We welcome contributions to enhance the AI-Enhanced Governance contract. Potential areas for improvement include:

1.  **Token Lock Release:** Implementation of a function to unlock tokens after the proposal is executed.

2.  **Reputation Update Trigger:** Integrating `update-voter-reputation` into the `execute-proposal` logic to automatically recalculate scores based on the outcome.

3.  **Decentralized Oracle Integration:** Refactoring `submit-ai-analysis` to work with a set of approved oracle principals rather than just the `contract-owner`.

4.  **Advanced Quorum/Thresholds:** Adding logic for minimum token participation or varying execution thresholds based on the proposal's content or AI risk score.

Please submit detailed pull requests and follow the standard Clarity formatting and style guidelines.

* * * * *

📄 License
----------

This project is licensed under the **MIT License**.

```
MIT License

Copyright (c) 2025 AI-Guided Governance Developers

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

```
