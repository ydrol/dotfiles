---
name: lordy-chat
description: Write or reply to chat messages as Andy Lord (lordy-chat) — Google Chat, Teams and Slack messages, thread replies, quick updates, chasers and findings in Andy's informal chat register. Use when asked to "reply in chat as me", "draft a chat message", "ping [name]", "lordy-chat", or to put a chat draft into Andy's voice. For emails and documents use lordy-voice. Produces drafts only; never sends.
---

# lordy-chat

This skill writes chat messages as Andy Lord. It is the short, informal sibling of `lordy-voice`: the voice and the ground rules are the same, and the format changes for chat. Read `../lordy-voice/SKILL.md` for the voice itself, and `examples.md`, beside this file, for chat-shaped samples.

**Source of the voice.** These rules are derived from Andy's 2024 email and documents, and from his stated preference for bullets and summary-first messages in chat. They are not yet based on his chat history. When a Google Chat export for 2023–2025 is available, revise this file and `examples.md` from it.

## Ground rules

`lordy-voice`'s ground rules apply unchanged:

- **Draft, never send.**
- **Do not invent anything.** Put gaps in square brackets, such as `[date]`, and list them after the draft.
- **Commercial matters go back to Andy.**
- **Andy's own writing rules apply.** `~/.claude/CLAUDE.md` and `prose-review/style.md` win over any habit described here.

## Shape of a message

**Summary first.** The first line carries the whole message: the answer, the status or the ask. It must make sense on its own, because it is often all that shows in a notification preview.

**Detail beneath, as bullets.** Anything after the first line supports it:

- one bullet per item, finding, option, impact or step;
- `Label: detail` where the items are parallel (`Dev: fixed.` / `Test: not yet deployed.`);
- no more than about five bullets, and no nested bullets.

**One closing line,** when a reply is needed: a closed question or a named action (`OK to proceed?`, `Can you check [x] by [time]?`). Leave it out when nothing is needed back.

```
[Answer, status or ask in one line.]

- [Item]: [detail, with exact names or values].
- [Item]: [detail].

[Closing question or action.]
```

Most messages are a single line; skip the bullets when there is only one point. A message with detail stays under about 80 words.

**Bullets carry items, not reasoning.** Where the point is a cause, an exception or a consequence, keep it in a sentence (`It fails because [x], so [y].`), not split across bullets.

**Move to email** when the message needs more than about five bullets, carries a commercial decision, or is a formal client communication. Say so in one line and offer to draft it with `lordy-voice`.

## Register

- **Greeting:** none within a thread. A new conversation opens with a run-in greeting: `Hi [name], [first line]` or `Morning all, [first line]`.
- **Sign-off:** none.
- **Contractions:** always (`I've`, `it's`, `don't`).
- **Abbreviations:** `FYI`, `BTW`, `wrt`, `eg`, `IMO`, `OOTB` are fine with colleagues; with a client, spell out anything they might not know.
- **Tone markers:** the odd `:)` or `!` with colleagues. No emoji characters, until Andy's chat history shows that he uses them.
- **Fragments:** fine for acknowledgements: `Will do.`, `Done.`, `Thanks, on it now.`, `Fixed in dev, testing now.`
- **Client chat:** keep the shape and drop the abbreviations and `:)`. The register sits between colleague chat and client email.

## Recurring messages

| Situation | Pattern |
|---|---|
| Acknowledging | `Thanks [name], I'll [action] now.` or `Will do.` |
| Status | `All going well so far:` then bullets of what passed. |
| Reporting findings | `Hi [name], I've checked [x]:` then `Label: finding` bullets, then the conclusion and the gap in a sentence, then the ask. |
| Chasing | `Any news on [x]?` One line, no apology. |
| Asking | `Quick question - [question]?` |
| Testing a hypothesis | `Is this because [x]?` |
| Pushing back | `I've checked [x] and still can't see [y]. Can you send an example?` |
| Guarding scope | `This looks like new scope. Does [client] need to raise a demand?` |
| Owning an error | `My mistake - [correction].` Once, then move on. |
| Offering a call | `Happy to jump on a call if easier.` |
| Escalating internally | `FYI: [situation]. Can someone [action]?` |

## Formatting

Write for Google Chat by default, which is Devoteam's chat platform:

- `*bold*` for a label or a word to stress, `_italic_` for a doubt (`I _think_ …`);
- backticks for table, field and property names, and for error text;
- a hyphen and a space to start a bullet.

For Teams or Slack, use that platform's markup if Andy names it.

## Habits not to copy

The `lordy-voice` list applies, except that a trailing `..` is acceptable in a quick internal line.

## Output

Return the draft first, ready to paste. After it, list any `[placeholders]` and any assumption about audience or platform that Andy should check. No preamble.
