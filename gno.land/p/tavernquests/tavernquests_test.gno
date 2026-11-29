package tavernquests

import "testing"

func TestValidatePosting(t *testing.T) {
	if err := ValidatePosting("Fix the mill wheel", "It creaks.", 5000); err != nil {
		t.Fatalf("valid posting rejected: %v", err)
	}
	if err := ValidatePosting("   ", "desc", 5000); err != ErrEmptyTitle {
		t.Fatalf("blank title: got %v", err)
	}
	long := make([]rune, MaxTitleLen+1)
	for i := range long {
		long[i] = 'a'
	}
	if err := ValidatePosting(string(long), "desc", 5000); err != ErrTitleTooLong {
		t.Fatalf("long title: got %v", err)
	}
	if err := ValidatePosting("Title", "desc", MinBounty-1); err != ErrBountyTooLow {
		t.Fatalf("low bounty: got %v", err)
	}
}

func TestTransitions(t *testing.T) {
	q := &Quest{Status: StatusOpen}
	if err := q.Transition(StatusCompleted); err != ErrBadTransition {
		t.Fatalf("open->completed must fail, got %v", err)
	}
	if q.Status != StatusOpen {
		t.Fatal("failed transition changed the status")
	}
	if err := q.Transition(StatusClaimed); err != nil {
		t.Fatalf("open->claimed: %v", err)
	}
	if err := q.Transition(StatusOpen); err != nil {
		t.Fatalf("claimed->open (hand back): %v", err)
	}
	if err := q.Transition(StatusClaimed); err != nil {
		t.Fatalf("open->claimed again: %v", err)
	}
	if err := q.Transition(StatusCompleted); err != nil {
		t.Fatalf("claimed->completed: %v", err)
	}
	if err := q.Transition(StatusOpen); err != ErrBadTransition {
		t.Fatalf("completed is terminal, got %v", err)
	}

	c := &Quest{Status: StatusOpen}
	if err := c.Transition(StatusCancelled); err != nil {
		t.Fatalf("open->cancelled: %v", err)
	}
	if err := c.Transition(StatusClaimed); err != ErrBadTransition {
		t.Fatalf("cancelled is terminal, got %v", err)
	}
}

func TestRankFor(t *testing.T) {
	cases := map[uint64]string{
		0:  "Wanderer",
		1:  "Proven Wanderer",
		2:  "Tavern Regular",
		5:  "Seasoned Hunter",
		10: "Knight of the Tavern",
		25: "Knight of the Tavern",
	}
	for n, want := range cases {
		if got := RankFor(n); got != want {
			t.Fatalf("RankFor(%d) = %q, want %q", n, got, want)
		}
	}
}

func TestSanitizeInline(t *testing.T) {
	got := SanitizeInline("Hi\n# Quest *now* [click](x)", 100)
	if got != "Hi Quest now clickx" {
		t.Fatalf("sanitize: got %q", got)
	}
	if got := SanitizeInline("  spaced   out  ", 100); got != "spaced out" {
		t.Fatalf("collapse: got %q", got)
	}
	if got := SanitizeInline("abcdefghij", 4); got != "abcd" {
		t.Fatalf("cap: got %q", got)
	}
}
