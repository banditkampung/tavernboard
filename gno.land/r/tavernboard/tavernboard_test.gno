package tavernboard

import (
	"chain"
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

var (
	poster = testutils.TestAddress("poster")
	hunter = testutils.TestAddress("hunter")
)

func resetState() {
	quests = nil
	nextID = 0
	escrowed = 0
	finished = make(map[address]uint64)
}

func fundBoard() {
	pkgAddr := chain.PackageAddress("gno.land/r/g1xv08v54y58mszyhk8s9gy0lxa0k4z2wfh8wnnx/tavernboard")
	testing.IssueCoins(pkgAddr, chain.NewCoins(chain.NewCoin("ugnot", 100_000_000)))
}

func postAs(cur realm, who address, bounty int64, title string) uint64 {
	testing.SetRealm(testing.NewUserRealm(who))
	testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", bounty)))
	return PostQuest(cross(cur), title, "It creaks at dawn.")
}

func TestQuestLifecycle(cur realm, t *testing.T) {
	resetState()
	fundBoard()

	id := postAs(cur, poster, 2_000_000, "Fix the mill wheel")
	uassert.Equal(t, uint64(0), id)
	uassert.Equal(t, uint64(2_000_000), Escrowed())

	// The poster cannot hunt their own quest.
	testing.SetRealm(testing.NewUserRealm(poster))
	uassert.AbortsWithMessage(t, cur, "tavernboard: the poster cannot claim their own quest", func() {
		ClaimQuest(cross(cur), id)
	})

	// The hunter claims; only the poster may confirm completion.
	testing.SetRealm(testing.NewUserRealm(hunter))
	ClaimQuest(cross(cur), id)
	uassert.AbortsWithMessage(t, cur, "tavernboard: only the poster can complete this quest", func() {
		CompleteQuest(cross(cur), id)
	})

	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteQuest(cross(cur), id)
	uassert.Equal(t, uint64(0), Escrowed())
	uassert.Equal(t, uint64(1), CompletedBy(hunter))

	board := Render("leaderboard")
	if !strings.Contains(board, "Proven Wanderer") {
		t.Fatalf("leaderboard missing hunter rank:\n%s", board)
	}
}

func TestCancelRefundsAndLocks(cur realm, t *testing.T) {
	resetState()
	fundBoard()

	id := postAs(cur, poster, 3_000_000, "Escort the grain cart")

	// A stranger cannot cancel someone else's quest.
	testing.SetRealm(testing.NewUserRealm(hunter))
	uassert.AbortsWithMessage(t, cur, "tavernboard: only the poster can cancel this quest", func() {
		CancelQuest(cross(cur), id)
	})

	testing.SetRealm(testing.NewUserRealm(poster))
	CancelQuest(cross(cur), id)
	uassert.Equal(t, uint64(0), Escrowed())

	// A cancelled quest cannot be claimed any more.
	testing.SetRealm(testing.NewUserRealm(hunter))
	uassert.AbortsWithMessage(t, cur, "tavernquests: invalid status transition", func() {
		ClaimQuest(cross(cur), id)
	})
}

func TestReleaseHandsQuestBack(cur realm, t *testing.T) {
	resetState()
	fundBoard()

	id := postAs(cur, poster, 1_500_000, "Mend the tavern roof")

	testing.SetRealm(testing.NewUserRealm(hunter))
	ClaimQuest(cross(cur), id)
	ReleaseQuest(cross(cur), id)

	board := Render("")
	if !strings.Contains(board, "Mend the tavern roof") {
		t.Fatalf("released quest should be back on the board:\n%s", board)
	}
	if !strings.Contains(board, "1.5 GNOT") {
		t.Fatalf("board should show the formatted bounty:\n%s", board)
	}
}
