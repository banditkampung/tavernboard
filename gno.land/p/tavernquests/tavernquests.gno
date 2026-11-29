// Package tavernquests holds the pure rules of the TavernBoard:
// quest records, posting validation, the quest lifecycle state machine,
// adventurer ranks, and safe one-line text for rendering.
//
// It imports nothing from the chain, so every rule here is unit-testable
// off-chain and the realm stays a thin shell over this logic.
package tavernquests

import (
	"errors"
	"strings"
)

// Status is the lifecycle state of one quest on the board.
type Status int

const (
	StatusOpen Status = iota
	StatusClaimed
	StatusCompleted
	StatusCancelled
)

func (s Status) String() string {
	switch s {
	case StatusOpen:
		return "open"
	case StatusClaimed:
		return "claimed"
	case StatusCompleted:
		return "completed"
	case StatusCancelled:
		return "cancelled"
	}
	return "unknown"
}

// Quest is one bounty posting. Poster and Hunter are bech32 addresses kept
// as strings so this package never depends on chain types. Bounty is the
// amount of ugnot the poster locked in escrow for the quest.
type Quest struct {
	ID     uint64
	Title  string
	Desc   string
	Poster string
	Hunter string
	Bounty uint64
	Status Status
}

// Posting limits, enforced identically by the realm before it accepts a quest.
const (
	MaxTitleLen = 80
	MaxDescLen  = 280
	MinBounty   = 1000 // ugnot: below this a quest is spam, not a bounty
)

var (
	ErrEmptyTitle    = errors.New("tavernquests: title is empty")
	ErrTitleTooLong  = errors.New("tavernquests: title too long")
	ErrDescTooLong   = errors.New("tavernquests: description too long")
	ErrBountyTooLow  = errors.New("tavernquests: bounty below minimum")
	ErrBadTransition = errors.New("tavernquests: invalid status transition")
)

// ValidatePosting checks a new posting before any coins move.
func ValidatePosting(title, desc string, bounty uint64) error {
	if strings.TrimSpace(title) == "" {
		return ErrEmptyTitle
	}
	if len([]rune(title)) > MaxTitleLen {
		return ErrTitleTooLong
	}
	if len([]rune(desc)) > MaxDescLen {
		return ErrDescTooLong
	}
	if bounty < MinBounty {
		return ErrBountyTooLow
	}
	return nil
}

// CanTransition reports whether a quest may move from one status to another:
//
//	open    -> claimed | cancelled
//	claimed -> completed | open (the hunter hands the quest back)
//
// Completed and cancelled are terminal.
func CanTransition(from, to Status) bool {
	switch from {
	case StatusOpen:
		return to == StatusClaimed || to == StatusCancelled
	case StatusClaimed:
		return to == StatusCompleted || to == StatusOpen
	}
	return false
}

// Transition moves the quest, or returns ErrBadTransition and changes nothing.
func (q *Quest) Transition(to Status) error {
	if !CanTransition(q.Status, to) {
		return ErrBadTransition
	}
	q.Status = to
	return nil
}

// RankFor names an adventurer by how many quests they have completed.
func RankFor(completed uint64) string {
	switch {
	case completed >= 10:
		return "Knight of the Tavern"
	case completed >= 5:
		return "Seasoned Hunter"
	case completed >= 2:
		return "Tavern Regular"
	case completed >= 1:
		return "Proven Wanderer"
	}
	return "Wanderer"
}

// SanitizeInline flattens user text for one line of rendered markdown:
// line breaks become spaces, markdown control characters are dropped,
// runs of spaces collapse, and the result is capped at maxLen runes.
// Render paths are attacker-controlled, so nothing reaches a page raw.
func SanitizeInline(s string, maxLen int) string {
	var b strings.Builder
	lastSpace := true // also trims leading spaces
	for _, r := range s {
		switch {
		case r == '\n' || r == '\r' || r == '\t':
			r = ' '
		case strings.ContainsRune("#*_`[]()<>|\\", r):
			continue
		}
		if r == ' ' {
			if lastSpace {
				continue
			}
			lastSpace = true
		} else {
			lastSpace = false
		}
		b.WriteRune(r)
	}
	out := strings.TrimSpace(b.String())
	if maxLen > 0 {
		if runes := []rune(out); len(runes) > maxLen {
			out = string(runes[:maxLen])
		}
	}
	return out
}
