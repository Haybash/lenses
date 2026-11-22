# Voice file example (format only)

This shows the format of the voice file the Msg lens reads. It is an example with invented messages. Your real voice file never goes in this repo.

## Where your real files go

| File | Path | Purpose |
|---|---|---|
| `voice.md` | `~/.config/lenses/voice.md` | Your voice profile plus 20–30 example messages. Msg reads it. |
| `voice-raw.md` | `~/.config/lenses/voice-raw.md` | All the messages you collected, kept only so you can rebuild `voice.md` later. Msg doesn't read it. |

If `XDG_CONFIG_HOME` is set, use `$XDG_CONFIG_HOME/lenses/` instead of `~/.config/lenses/`. `LENSES_VOICE` can point to a different `voice.md` (the Msg skill in Claude Code checks it, and `$XDG_CONFIG_HOME`, only when `~/.config/lenses/voice.md` is missing).

Keep both files out of every git repo. `.gitignore` in this repo blocks `voice.md` and `voice-raw.md`, and `tests/check.sh` fails if either is ever tracked. Back them up somewhere private (for example a USB drive). Without `voice.md`, Msg still works and follows its rules alone; it just sounds generic.

## How to collect messages (voice-raw.md)

- **Only messages you sent.** No replies from other people.
- **15 or more.** About two thirds to colleagues (work chat), one third casual. More is fine: the profile is built from all of them.
- **Cover these situations, at least one each:** a request, a status update, pushing back or disagreeing, a thank-you, a follow-up or nudge, a quick yes/no. Pushback and nudges matter most: that's where rewrites usually go wrong.
- **Paste each message exactly as sent**: wording, typos, punctuation, emoji, line breaks.
- **Label each one** with `to:` (who and where) and `situation:`. For a reply in a group chat, you can add `replying to:` with a paraphrase of the other message, for context only.
- **Leave out** political or religious opinions, and anything describing a security weakness: the examples are sent to the AI with every rewrite.

## Scrubbing rules

Replace anything that identifies a real person or something private. Prefer role-based aliases over `[name]`: they keep who-is-who (a manager versus a friend), which shapes tone.

| Replace | With | Example |
|---|---|---|
| People's names, nicknames, @mentions | A role-based alias, numbered per person | `Manager-01`, `Colleague-01`, `Friend-01`; `@Manager-01` keeps the @ |
| Internal systems, projects, product or team names | A dummy name, numbered | `TOOL-01`, `PROJECT-01` |
| Company or client names | A role-based alias | `Company-01`, `Client-01` |
| Ticket IDs, server or host names | A dummy ID | `TICKET-01`, `HOST-01` |
| Phone numbers, emails, addresses | A placeholder | `[contact]` |
| Money amounts, confidential figures | A placeholder | `[amount]` |
| Internal links (wiki, tickets, code, dashboards, anything behind a login or VPN) | In `voice-raw.md`: a dummy URL on `example.com` that keeps what the link was (`https://issues.example.com/browse/TICKET-01`). In `voice.md`: `[link]`, in the same place in the sentence | `see [link] for the logs` |
| Public links | In `voice-raw.md`: keep. In `voice.md`: `[link]` | |

- One alias per person or thing, used everywhere; a new person gets the next number.
- List every alias and dummy host in a short context key at the top of `voice-raw.md`, with its role ("Manager-01: my line manager").
- Keep the map from real names to aliases outside both files and outside every repo.
- Keep public figures, public products and public technologies as they are.

## Format of voice.md

```markdown
# Voice profile for Msg

How to use this file: copy the voice, not the typos. Imitate the example group that
matches the tone (Work by default, Casual for casual chats, and any extra language group
only when the text is in that language). Names are aliases; never put an alias into a
rewrite.

## Profile

### Work messages
- **Greetings:** usually "Hi <name>," in DMs; none on quick replies.
- **Shape:** context first, then the ask.
- **Length:** short paragraphs; quick replies are one line.
- **Requests:** polite and direct: "Could you take a look when you get a chance?"
- **Pushback:** calm and factual; gives the reason; no apologising for disagreeing.
- **Nudges:** "Just following up on ...", tied to a date.
- **Thanks:** short and specific.
- **Hedging:** "I think", "probably". Keep it.
- **Emoji:** rare at work.

### Casual messages
- **Openers:** "haha", "yeah". Emoji at the end.

### Typos in the examples (don't copy these)
"teh", "recieve".

## Examples: Work (default)

### Request (teammate, Slack DM)
Hi Colleague-01, could you take a look at the TOOL-01 MR [link] when you get a chance? Want to merge before Thursday if possible

### Pushback (manager, Slack DM)
I don't think we can fit PROJECT-01 into this sprint, the migration is already taking most of my time. Can we look at it next sprint instead?

### Nudge (colleague on another team, Slack DM)
Hi Colleague-02, just following up on TICKET-01, is it still on track for Friday?

### Thanks (teammate, Slack DM)
thanks for jumping on that so quickly, saved me a lot of time

## Examples: Casual

### Pushback (friends group, WhatsApp)
nah that's not it haha, they played better in the first half

## Examples: <another language> (optional)

Only if you also write in another language or dialect; Msg keeps it when the text is in it.
```
