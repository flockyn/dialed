---
name: design
description: Settle the approach for a card before coding when it is not obvious - a new module, data model, API shape, or work across several repositories - and record the decision where the project keeps them. Use when a card needs an approach chosen; skip it for small cards.
---

# Design

Only for a real choice. A card whose approach is clear from the code goes straight to `plan`. When a
dedicated design or architecture skill is installed, prefer it, then record the decision as in step 4.

## 1. Read first

- The card, with the adapter for `tracker.type` ("Read a card").
- The code the card touches, and how similar things are already done in the project.
- The project's conventions and architecture docs: `conventions` in `.claude/dialed.json`, and any
  architecture or decision records it already has.

## 2. Find the real choice

- Name the question in one line: what has to be decided, and why it matters for this card.
- When the code or the docs already settle it, say so and follow them; there is nothing to design.

## 3. Options

- Two or three at most, each one viable. Never pad with a straw man.
- Per option: what it is, what it costs, what it rules out later, in a few lines.
- Recommend one, and say why in a sentence.
- Prefer the option that fits the existing code and needs the least new structure.
- Wait for the user to agree, or to choose another.

```markdown
**Design · #42 Export invoices as CSV:** where does the export run?
1. **In the request**: simple; slow for large accounts. *Recommended:* accounts stay small today.
2. **As a background job**: scales; needs a job queue the project does not have yet.
```

## 4. Record the decision

- Where the project keeps decisions: its decision records or architecture docs, in their format.
- Without one, a comment on the card with the adapter.
- Never create a new docs location or format unasked.
- The record says the decision, the reason, and the options set aside.
- A decision that changes the card's points: update the points with the user before `plan`.
