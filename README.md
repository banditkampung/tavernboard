# TavernBoard

**An on-chain quest board with GNOT escrow, built on Gno.land.**

Every tavern has a notice board. TavernBoard is that board as a Gno.land
realm: an adventurer posts a quest with a bounty, the GNOT is locked in the
realm's escrow the moment the quest is posted, another adventurer claims
the quest, and when the poster confirms the work is done, the escrow pays
the hunter. No middleman holds the coins — the realm does, and its rules
are public code.

## How it works

1. **Post a quest** — title, description, and a bounty. The bounty leaves
   the poster's account and sits in escrow (`PostQuest`, payable).
2. **Claim it** — a hunter takes the quest. Only one hunter at a time.
3. **Hand it back** — the hunter may release a quest they cannot finish;
   it returns to the board untouched.
4. **Complete it** — the poster confirms completion and the escrow pays
   the hunter in full. Completed quests build the hunter's record.
5. **Cancel it** — the poster can cancel an unclaimed quest and the
   escrow refunds them in full.

The realm tracks a leaderboard: hunters ranked by completed quests, with
titles from **Wanderer** (0) through **Proven Wanderer** (1),
**Tavern Regular** (2), **Seasoned Hunter** (5), to
**Knight of the Tavern** (10+).

Safety properties, enforced by construction and covered by tests:

- The escrow counter always equals the sum of bounties on open and
  claimed quests — coins can only leave escrow to a hunter on completion
  or back to the poster on cancel.
- Only the poster can complete or cancel their quest; only the hunter
  can release a claimed one; a poster cannot claim their own quest.
- Completed and cancelled quests are terminal.
- All user text is sanitized before it is rendered (no raw newlines or
  markdown control characters reach a page).

## Architecture

Two components, split so the rules are testable without a chain:

| Component | Path | Role |
| --- | --- | --- |
| Pure package | `gno.land/p/<deployer>/tavernquests` | Quest record, posting validation, the lifecycle state machine, adventurer ranks, render-safe text handling. Imports nothing from the chain. |
| Realm | `gno.land/r/<deployer>/tavernboard` | On-chain state, escrow accounting, the payable entry points, and `Render` for the board, quest detail, and leaderboard pages. |

The realm is a thin shell over the package: every state change is checked
against the package's transition table before any coin moves.

## Deployment (Gno.land testnet — Onyx)

- Deployer: `g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx`
- Package: `gno.land/p/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/tavernquests`
  — deploy tx `Twqm9ihirjhUVYLBc+Sa3mAxdoX7joFWi2L3O1R6HB0=`, block 1479599, active.
- Realm: `gno.land/r/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/tavernboard`
  — deploy tx `ATA6hqdMqB+qWloiKe4cUoacx/yg7uv95TyriZd0Ggk=`, block 1479623, active.
- Smoke-test realm (proved the deploy pipeline): `gno.land/r/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/hello`
  — tx `91sM/T5BsE+VPLaGeUnklzrNe69BMxZFSc+CMLhW2jk=`, block 1467256.

Verified live on Onyx with a full quest cycle (28 Nov 2026): quest #0
"Fix the mill wheel" was posted with a 1.5 GNOT bounty (tx
`myij1JkXFr7lFp0gM8yDIOk1U2f2Ku3M4KlYkV07n2M=`), claimed by a second
account (tx `23UYVBODVmS7scjrkCdNwLZaTYchj+VU/DQgi8MNbVY=`), and
completed (tx `exnPF6copUNCO10JdI4ge6bzb6N1USKEgG4idOCCT/U=`) — the
escrow paid the hunter out, the board's escrow returned to 0, and the
leaderboard now lists the hunter as a "Proven Wanderer".

## Try the board

Once enabled, the realm renders as web pages through any Gno.land web
frontend:

- Board: `gno.land/r/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/tavernboard`
- One quest: `…/tavernboard/quest/<id>`
- Leaderboard: `…/tavernboard/leaderboard`

Posting and claiming are `MsgCall` transactions against the realm's
exported functions (`PostQuest`, `ClaimQuest`, `ReleaseQuest`,
`CompleteQuest`, `CancelQuest`), e.g. with `gnokey maketx call`.

## Tests

Both components ship with unit tests covering the full lifecycle
(post → claim → complete with escrow payout and rank promotion), cancel
with refund, release handing a quest back to the board, terminal-state
locks, validation limits, and render output.

```sh
# inside a checkout of the gno repository, with this project copied to
# examples/gno.land/{p,r}/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/
gno test gno.land/p/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/tavernquests
gno test gno.land/r/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/tavernboard
```

Latest local run: package ok, realm ok (all tests pass).

## Demo

_A demo video link is added here for the hackathon submission._

## License

MIT
