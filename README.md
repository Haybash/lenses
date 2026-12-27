# Lenses

Response modes for Claude Code and GitHub Copilot. Type `/lens-brief`, `/lens-research`, `/lens-msg` and the others to change how the AI answers: short or thorough, sourced or not, a recommendation, a critique, or a rewrite of your own message in your voice.

No lens is on by default: a message without one gets the AI's normal answer. If you want every question to come back short without typing `/lens-brief`, you can [make Brief the default](#making-brief-the-default).

- Works in **Claude Code** (terminal and VS Code) and **GitHub Copilot Chat** in VS Code, on **macOS and Linux**.
- **Msg hotkey:** copy a draft message in any app (Slack, Teams, WhatsApp, email), press a key, and paste back a cleaned-up version that still sounds like you.

## Contents

- [The lenses](#the-lenses)
- [Install](#install)
- [Using lenses](#using-lenses)
- [Before and after](#before-and-after)
- [Copilot in VS Code](#copilot-in-vs-code)
- [Msg hotkey](#msg-hotkey)
- [Your voice file (optional)](#your-voice-file-optional)
- [Privacy](#privacy)
- [Tests](#tests)
- [Files](#files)

## The lenses

| Lens | Kind | What it does |
|---|---|---|
| `/lens-brief` | answer (can be made the default) | Answer in the first sentence, 3 to 5 takeaways, 200 words or fewer, ends with "Go deeper:" |
| `/lens-research` | answer | Sourced deep dive: bottom line, findings, sources; links only from pages fetched in the conversation, each point labelled sourced, inferred or unverified |
| `/lens-teach` | answer | Explains a concept or code: the problem it solves, how it works, a minimal example, common pitfalls |
| `/lens-decide` | answer | Picks one option: Recommendation, Comparison table, What would change it, Cost of being wrong. `/lens-decide walk` takes several decisions one at a time |
| `/lens-critique` | answer | Ranked weaknesses, each with Why and Fix, one line on what to keep; checks plans for gaps (failure, permissions, undo, how you know it worked) |
| `/lens-spar` | answer | Brainstorming partner: asks questions, pushes back, offers options with an opinion; writes no code or files |
| `/lens-msg` | rewrite | Rephrases your chat message so it reads clearly and still sounds like you. `/lens-msg email`, `/lens-msg casual`, `/lens-msg firmer`, `/lens-msg to my manager` |
| `/lens-write` | rewrite | A report, Confluence doc (how-to, design doc, builder-verifier plan, runbook, decision record, onboarding), slides, proposal or PRD that doesn't read as AI-written. With no type it asks which one |
| `/lens-digest` | rewrite | Compresses a thread, notes, an article, a PR or an email chain into Decisions, Action items, Open questions, What matters |
| `/lens-plain` | escape hatch | Turns lenses (and the Brief default, if on) off for the rest of the conversation |
| `/lenses` | reference | Prints the quick reference: whether Brief is on, every lens, the modifiers. `/lenses <name>` and `/lenses modifiers` give details |

Answer lenses use plain language by default: everyday words, technical terms explained the first time, short sentences. Rewrite lenses keep your own words and meaning.

## Install

There are two ways to install. Clone-and-link is the full setup; the plugin is for Claude Code only.

### Clone and link (recommended)

```bash
git clone https://github.com/Haybash/lenses.git ~/lenses    # any folder works
cd ~/lenses
./link.sh
```

`link.sh` asks before each change outside the repo (`./link.sh --yes` skips the questions). It:

1. Creates `~/.claude/lenses`, a link to wherever you cloned the repo. Everything else points through it, so you can keep the clone anywhere.
2. Links each lens into `~/.claude/skills/`, so `/lens-brief`, `/lens-msg` and the rest work in Claude Code.
3. Adds two import lines to `~/.claude/CLAUDE.md`: the core rules, and Brief as the default (commented out unless you [turn it on](#making-brief-the-default)).
4. Adds `Read(~/.config/lenses/**)` to `~/.claude/settings.json`, so Msg can read your voice file without asking.
5. Runs `copilot.sh` if VS Code or the Copilot CLI is installed (see [Copilot in VS Code](#copilot-in-vs-code)).
6. Checks for your voice file and prints the Msg hotkey command.

It never overwrites a real folder, or a link it didn't make. `./link.sh --check` reports anything missing or out of date without changing anything.

**New machine:** clone the repo anywhere, run `./link.sh`, copy your `voice.md` into `~/.config/lenses/` if you use one, and bind the Msg hotkey. The steps are the same on macOS and Linux.

### Plugin (Claude Code only)

```
/plugin marketplace add Haybash/lenses
/plugin install lenses@lenses
```

Plugin skills get a prefix: `/lenses:lens-brief`, `/lenses:lens-msg` and so on. A SessionStart hook loads the core rules, plus Brief as the default if you've turned it on; it stays silent if clone-and-link is also set up, so nothing loads twice.

### What each route covers

| | Plugin | Clone and link |
|---|---|---|
| Lens commands | yes, as `/lenses:lens-brief` | yes, as `/lens-brief` |
| Core rules | yes (SessionStart hook) | yes (CLAUDE.md import lines) |
| Brief as the default (optional) | yes (config file) | yes (`./link.sh --brief on`) |
| Read permission for the voice folder | add it yourself | yes |
| Copilot | no | yes (`copilot.sh`) |
| Msg hotkey | no | yes (`msg.sh`; you bind the key) |
| Voice file | copy it yourself | copy it yourself |

If you only use Claude Code, the plugin is enough. For Copilot or the hotkey, clone the repo and run `./link.sh`.

## Using lenses

Type a lens at the start of your message:

```
/lens-research how do passkeys work?
/lens-decide tabs or spaces for a new Python project?
/lens-msg hey can u look at my PR when u get a sec
```

Every lens name starts with `lens-`, so it can't clash with other skills such as a built-in `/research` or `/review`. Type `/lens` to see them all. (Before 0.5.0 they had no prefix; run `./link.sh` once to switch over.)

A lens applies to that message and its direct follow-ups. Calling another lens replaces it; a new, unrelated question goes back to a normal answer (or to Brief, if you've made it the default). Lenses never announce themselves ("Brief mode:"); the answer just comes back in that shape. If a lens's shape would hide something serious (data loss, a security problem), it breaks the shape and says so.

### Modifiers

Add a modifier to any lens, or to no lens. Each one changes one setting, for one message.

| Modifier | Effect |
|---|---|
| `+brief` | Short (up to about 200 words) |
| `+sources` | Every claim from a page fetched in the conversation |
| `+simple` | Simpler: no unexplained jargon, shorter sentences, an everyday comparison |
| `+expert` | Technical terms used freely, without explanations |
| `+table` | Structured, with a table |
| `+code` | Code or diff only, no prose |
| `+plain` | No lens (and no Brief default, if on), for this message |

A modifier never overrides a lens's own rules: `/lens-research +brief` is still sourced and thorough, just short. If you use both `+simple` and `+expert`, the last one wins.

### Looking a lens up

| Command | Shows |
|---|---|
| `/lenses` | The quick reference: whether Brief is on, one line per lens, the modifiers |
| `/lenses research` (any lens name) | That lens in detail: what it's for, how to call it, the parts of its answer, its key rules, its settings and what they mean, and how modifiers apply. Read from the lens's own file, so it's always current |
| `/lenses modifiers` | Every modifier with what it changes and an example, plus the rules for combining them |

With the plugin, type `/lenses:lenses research`.

### Making Brief the default

Out of the box no lens is on, and a message without one gets the AI's normal answer. To have every question come back in Brief's shape without typing `/lens-brief`:

| | How |
|---|---|
| Turn it on, on this machine | `./link.sh --brief on`. Plugin only, without the repo: put `default=on` in `~/.config/lenses/config` |
| Turn it off again | `./link.sh --brief off` (or remove the line from the config file) |
| Skip it for one message | add `+plain` |
| Skip it for the rest of the conversation | `/lens-plain` |

`--brief on` writes `default=on` to `~/.config/lenses/config`, which switches Brief on for Claude Code (both install routes) and Copilot on that machine. The file isn't synced anywhere, so Brief can be on at home and off at work. Changes take effect in new sessions. Brief only shapes answers to questions; it never applies while the AI is editing files, running tools, reviewing code or planning.

## Before and after

The same prompt answered without a lens (`+plain`) and with one. These are real answers from Claude Code, trimmed where marked […].

<details>
<summary><strong>/lens-brief</strong>: "What is a CDN?"</summary>

**Without a lens**

> A CDN (Content Delivery Network) is a network of servers spread around the world that stores copies of your website's files so they can be served from a location close to each visitor.
>
> Instead of every user hitting one central server (say, in the US), a visitor in Japan gets the files from a nearby server in Tokyo. This cuts the distance data has to travel, which makes pages load faster.
>
> **Key points:**
> - Speeds up load times by reducing the physical distance between server and user
> - Reduces load on your origin server by handling most traffic at the edge
> - Improves reliability — if one server goes down, another takes over
> - Commonly used for static assets: images, CSS, JavaScript, videos
> - Popular providers include Cloudflare, AWS CloudFront, and Fastly

**With Brief**

> A CDN (Content Delivery Network) is a network of servers spread around the world that stores copies of your files so users get them from a nearby server instead of one far away.
>
> - **Faster load times**: Files travel a shorter distance, so pages load quicker for users anywhere in the world.
> - **Less load on your main server**: The CDN handles most file requests, so your server only deals with dynamic content.
> - **Better reliability**: If one CDN server goes down, traffic shifts to another automatically.
> - **Common use**: Images, CSS, JavaScript, and videos are typical candidates — static files that don't change per user.
> - **Catch**: It adds cost and a layer of complexity; for small sites with users in one region, the benefit is minimal.
>
> Go deeper: cache invalidation strategies, CDN vs. edge computing, choosing a CDN provider (Cloudflare, Fastly, AWS CloudFront)

</details>

<details>
<summary><strong>/lens-research</strong>: "When did the EU AI Act start applying to general-purpose AI models?" (with <code>+brief</code>)</summary>

**Without a lens**

> August 2, 2025. That's when the GPAI (general-purpose AI) provisions of the EU AI Act came into force — 12 months after the Act entered into force on August 2, 2024.

**With Research**

> **Bottom line:** The EU AI Act's rules for general-purpose AI (GPAI) models — Chapter 5, Articles 51–56 — started applying on **2 August 2025**. [**sourced**]
>
> **Findings**
>
> | Date | What kicks in |
> |---|---|
> | 2 Aug 2025 | GPAI provider obligations active for new models [sourced] |
> | 2 Aug 2026 | Commission gains enforcement powers; can fine and order recalls [sourced] |
> | 2 Aug 2027 | Deadline for models already on market before Aug 2025 to comply [inferred from phased timeline] |
>
> - Models with "systemic risk" (above a compute threshold) face extra obligations from the same date. [sourced]
>
> **Sources**
>
> - What Is a GPAI Model? Rules in Force Since 2025 — regulation-ai.eu
> - EU AI Act Timeline: Key Compliance Dates to 2028 — dataguard.com
> - […]

</details>

<details>
<summary><strong>/lens-teach</strong>: "what a hash map is"</summary>

**Without a lens**

> A hash map is a data structure that stores key-value pairs and lets you look up a value instantly by its key.
>
> Here's the idea: you have a function called a "hash function" that takes a key (say, the string `"alice"`) and converts it into a number. That number is used as an index into an array […] This makes lookups, insertions, and deletions all O(1) on average […]

**With Teach**

> **What problem it solves**
>
> A hash map (also called a dictionary or hash table) lets you look up a value by a named key in constant time — it doesn't matter if you have 10 items or 10 million, the lookup takes roughly the same number of steps. […]
>
> **How it works**
>
> Think of a post office with 100 numbered boxes. When you store a letter for "alice", the clerk runs the name through a formula (the **hash function**) that spits out a box number, say 42. To retrieve it, the clerk runs the same formula again and walks directly to box 42. […]
>
> **A minimal example**
>
> ```python
> ages = {}
> ages["alice"] = 30   # store: hash("alice") → slot → write 30
> print(ages["alice"])  # retrieve: hash("alice") → same slot → read 30
> ```
>
> **Common pitfalls** […]

</details>

<details>
<summary><strong>/lens-decide</strong>: "Postgres or SQLite for a single-user desktop note-taking app?"</summary>

**Without a lens**

> SQLite. For a single-user desktop app, there's no network layer needed, no server to manage, and the entire database is one file you can copy or back up trivially. Postgres is designed for concurrent multi-client access — that overhead buys you nothing here.

**With Decide**

> **Recommendation:** SQLite — it's a self-contained file database, requires zero server setup, and is the standard choice for single-user desktop apps.
>
> **Comparison:**
>
> | Criterion | SQLite | Postgres |
> |---|---|---|
> | Setup | Zero — a single file | Requires a running server process |
> | Single-user concurrency | Sufficient | Overkill |
> | Portability | Copy one file to back up or move | Dump/restore cycle |
> | Operational overhead | None | Service management, updates, ports |
>
> **What would change it:**
> - Multiple users or devices syncing to a shared backend (Postgres wins).
> - You need advanced JSON querying, PostGIS, or pg-specific extensions.
>
> **Cost of being wrong:** Low. SQLite → Postgres migration means exporting data and rewriting the connection layer — a day or two of work. The schema stays the same; only the driver changes.

</details>

<details>
<summary><strong>/lens-critique</strong>: "Plan: we'll skip code review for small PRs to move faster."</summary>

**Without a lens**

> It tends to backfire. "Small" is hard to define consistently, and some of the most damaging bugs ship in one-line changes — a flipped boolean, a wrong default, a missed null check. […] A better trade-off: keep reviews mandatory but make them lighter for small PRs […]

**With Critique**

> **Most serious:** "Small" is undefined, so the category will expand.
> **Why:** Without a size threshold written down and agreed upon, developers will rationalize larger and riskier changes as small.
> **Fix:** Set a hard, measurable limit — lines changed, files touched, or scope — and write it down in the contributing guide.
>
> 1. Size is a poor proxy for risk.
> **Why:** A one-line auth check removal, an off-by-one in a payment calculation, a leaked secret in an env file — none of these are "large" PRs.
> **Fix:** Use risk as the gating criterion, not size. […]
>
> **Keep:** […]
>
> **Open:** […] (gaps in the plan: what happens if it fails, who may do it, how it's undone, how you know it worked)

</details>

<details>
<summary><strong>/lens-spar</strong>: "I want to start a newsletter about personal finance"</summary>

**Without a lens**

> Starting a personal finance newsletter is a solid project. Here are the key decisions to make upfront:
>
> **Pick a niche** […] **Choose a platform** […] **Decide on cadence before you launch** […] **First 100 subscribers** […]

**With Spar**

> Personal finance is one of the most crowded newsletter categories out there — so the interesting question isn't whether to do it, but why anyone would read *yours* instead of the dozens already in their inbox.
>
> Two things I'd push on first:
>
> Who's the reader, specifically? "People who want to be better with money" is everyone and no one. […]
>
> And what's your unfair advantage? […] "I'm interested in this topic" is not an advantage — it's table stakes.
>
> So — who do you actually want to write for, and why are you the right person to do it?

</details>

<details>
<summary><strong>/lens-msg</strong>: rewriting your own messages</summary>

These ran without a voice file; with one, the rewrites follow your own habits (greetings, length, phrasing).

| You wrote | Msg |
|---|---|
| hey just wanted to reach out and ask if u could possibly look at my PR whenever u have some time, no rush | hey, could you take a look at my PR when you have some time? no rush |
| no i cant take on the migration this sprint, too much on my plate already. can someone else pick it up | No, I can't take on the migration this sprint. I've got too much on my plate already. Can someone else pick it up? |
| `/lens-msg email` can u send me the report b4 friday pls, i need it for the meeting | Could you send me the report before Friday, please? I need it for the meeting. |

Msg keeps your meaning: "might" stays "might", a "no" stays a "no", a question stays a question (it never answers it), and Nigerian Pidgin stays Pidgin.

</details>

<details>
<summary><strong>/lens-write</strong>: "slides: our team cut cloud costs 18% last quarter by rightsizing VMs and deleting unused storage; next we want to try reserved instances. Audience: leadership, 3 slides."</summary>

> **Slide 1: We cut cloud costs by 18% last quarter**
> - Rightsized virtual machines to match actual usage
> - Deleted unneeded storage and idle resources
> - Result: [TODO: exact dollar figure] saved against baseline
>
> **Visual:** Bar chart comparing monthly cloud spend over the last four quarters.
> **Speaker notes:** Last quarter the team ran a focused audit of our cloud environment. […]
>
> **Slide 2: Reserved instances are the natural next step** […]

Write never makes up figures or sources: anything it doesn't know becomes a `[TODO: ...]`.

</details>

<details>
<summary><strong>/lens-digest</strong>: a short team thread</summary>

**Input:** "Ana: we should move the standup to 10am. Ben: fine by me, but I can't do Fridays. Ana: ok, 10am Mon-Thu, Friday async. Chi: who updates the calendar? Ana: I will by Wednesday. Ben: still not sure if the client demo is next week or the week after."

> **Decisions:**
> - Standup moved to 10am, Mon–Thu; Fridays are async.
>
> **Action items:**
> - Ana to update the calendar by Wednesday.
>
> **Open questions:**
> - Whether the client demo is next week or the week after (Ben).
>
> **What matters:**
> - Standup schedule changed: 10am Mon–Thu, async on Fridays.
> - Ana owns the calendar update, due Wednesday.
> - Client demo timing is unconfirmed — someone may need to follow up.

</details>

<details>
<summary><strong>/lens-plain</strong>: "What is a CDN?" after <code>/lens-plain</code></summary>

The answer comes back the way it would without Lenses: longer, with its own sections, and no "Go deeper:".

> A CDN (Content Delivery Network) is a geographically distributed network of servers that cache and serve content to users from locations closer to them. […]
>
> **How it works:** […] **Key benefits:** […] **Common providers:** Cloudflare, AWS CloudFront, Fastly, Akamai. […]

</details>

## Copilot in VS Code

`./copilot.sh` (run for you by `./link.sh` when VS Code or the Copilot CLI is installed) sets Lenses up for GitHub Copilot under `~/.copilot`, the same on macOS and Linux:

- **Every lens as a skill:** `/lens-brief`, `/lens-msg`, `/lenses` and the rest appear in Copilot Chat's `/` menu (VS Code Agent Skills).
- **Core rules:** `~/.copilot/instructions/lenses.instructions.md`, applied to every chat. If you've [made Brief the default](#making-brief-the-default), it holds Brief's rules too.
- **Agents for whole sessions (optional):** Lens Research (with web tools), Lens Write and Lens Spar in the agent dropdown. Pick one to keep that lens for a whole chat. You don't need them for the `/` skills or for Msg. To drop them, delete `~/.copilot/agents/lens-*.agent.md`; for now, the next `./copilot.sh` run puts them back.

`./copilot.sh --check` reports stale files (after you change a lens, re-run `./copilot.sh`). It never overwrites a file it didn't make, and it leaves your other agents, skills and instructions alone. Your voice file is never copied into these files: Msg reads it when it runs, so VS Code Settings Sync can't upload it.

Needs a recent VS Code with Agent Skills support (built with VS Code 1.143; also used with 1.147 on Linux). Copilot reads user skills and instructions on the machine where the VS Code window runs, so with Remote-SSH or WSL, run `./copilot.sh` on your local machine.

**Copilot only (no Claude Code):** `copilot.sh` needs the `~/.claude/lenses` link, even though nothing else of Claude's is set up. From the clone, run `mkdir -p ~/.claude && ln -s "$(pwd -P)" ~/.claude/lenses`, then `./copilot.sh`. Keep the clone where it is afterwards: the skills are links into it. A proper Copilot-only route is planned.

**Check it works:** open a new Copilot chat and type `/`: every lens should be listed. `/lenses` should print the quick reference. Ask a question: a normal answer. Ask it again with `/lens-brief`: it should come back in Brief's shape (answer first, takeaways, "Go deeper:"). Pick Lens Research in the agent dropdown: it should search the web and label its points.

**`/lens-msg` in Copilot Chat vs the hotkey:** `/lens-msg` in Copilot Chat uses the model selected in that chat and VS Code's sign-in. The hotkey runs the Copilot CLI, which has its own sign-in and uses the CLI's default model unless you set `LENSES_MSG_MODEL`.

## Msg hotkey

`msg.sh` rewrites whatever is on your clipboard and puts the result back, so Msg works in any app. It uses Claude Code (`claude -p`) if installed, otherwise the [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli) (`copilot -p`). With Claude Code on macOS, a rewrite takes about 2 to 5 seconds; the Copilot CLI hasn't been timed yet. If anything goes wrong, your clipboard keeps the original text and you get an error.

### Daily use

1. Type your rough message in Slack, Teams, WhatsApp or email. Don't send it yet.
2. Select it and copy: Cmd+A, Cmd+C (Ctrl on Linux).
3. Press your Msg key and wait a few seconds for "Ready to paste".
4. Paste over your draft: Cmd+A, Cmd+V.
5. Read it, and send.

It rewrites your own draft; it doesn't reply to other people's messages. For other tones, bind extra keys to `msg.sh casual`, `msg.sh firmer` or `msg.sh email`. Nigerian Pidgin needs no separate key: Msg keeps Pidgin with any of them.

### macOS: bind the key with Shortcuts

1. **Allow scripts (once):** open the Shortcuts app, then the **Shortcuts** menu (top left, next to the Apple logo) → **Settings…** (Cmd+,) → **Advanced** → tick **Allow Running Scripts**. If your macOS has no such option, Shortcuts asks the first time the script runs; click Allow.
2. **Create the shortcut:** click **All Shortcuts** in the sidebar (not Menu Bar), then **+**.
3. **Add the action:** search the actions on the right for **Run Shell Script** and double-click it. Replace the sample text with:
   ```
   ~/.claude/lenses/msg.sh
   ```
   Set **Shell** to `bash` (zsh also works). Leave the input settings alone: msg.sh reads the clipboard itself.
4. **Name it** "Lenses Msg".
5. **Test before adding a key:** copy some text, click the shortcut's **▶** button, wait a few seconds and paste. This separates script problems from key clashes.
6. **Feedback while you wait:** drag a **Show Notification** action *above* Run Shell Script with the text "Rewriting…", and another *below* it with "Ready to paste". Keep or turn off their sound under **Show More**. If the script fails, the shortcut stops and shows the error, so "Ready to paste" never appears by mistake. Make sure **System Settings → Notifications → Shortcuts** allows notifications (Banners). msg.sh's own notifications are off on macOS, because macOS files script notifications under Script Editor, which often isn't listed in Notifications settings.
7. **Add the key:** click **ⓘ** (Shortcut Details) → **Add Keyboard Shortcut**, and press your keys. Pick a combination the app in front won't catch: Ctrl+Option+L, for example, opens a new tab in a browser and never reaches Shortcuts. Ctrl+Cmd+B or Ctrl+Option+Cmd+M work well. Instead of a key, you can also tick **Pin in Menu Bar** in the same panel.
8. **More tones:** duplicate the shortcut, change the line to `~/.claude/lenses/msg.sh casual` (or `firmer`, `email`), and give it its own key.

### Linux: set up the key

Tested once, on 2026-11-30: Ubuntu GNOME on Wayland with the Copilot CLI 1.0.117, where a rewrite through the registered shortcut command worked. Not tested yet: pressing the key in a real app, KDE and other desktops, X11, and a voice file on Linux.

1. **Clipboard tool.** Run `echo $XDG_SESSION_TYPE`. On `wayland` (most current GNOME and KDE desktops), install `wl-clipboard` (`sudo apt install wl-clipboard`). It's required there: `xclip` can't read the clipboard of Wayland apps, so msg.sh stops with an error instead of trying it. On `x11`, install `xclip` or `xsel`.
2. **Backend.** Install Claude Code, or the GitHub Copilot CLI with GitHub's [installer](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/install-copilot-cli), which puts `copilot` in `~/.local/bin`. VS Code also puts a `copilot` command in `/usr/bin`, which only works once the real CLI is installed, and can be found first. Step 4 shows which one runs.
3. **Sign the CLI in:** `copilot login` (add `--web-flow` if no browser window opens). Being signed in to Copilot in VS Code doesn't sign in the CLI. Only a real rewrite proves the sign-in worked.
4. **Check:** `~/.claude/lenses/msg.sh --dry-run`. It shows the clipboard tool (after a test read, which needs something copied), the backend file it would run and whether that starts, any other copies on PATH, and the voice file. It exits 1 if a check fails; fix what it reports before binding the key.
5. **Bind the key.** Desktop shortcuts don't read your shell's startup files and don't expand `~` or `$HOME`, so give full paths and set PATH in the command itself:
   ```
   /usr/bin/env PATH=/home/YOU/.local/bin:/usr/local/bin:/usr/bin:/bin LENSES_MSG_BACKEND=copilot /usr/bin/bash /home/YOU/.claude/lenses/msg.sh
   ```
   Replace `YOU` with your user name. Putting `~/.local/bin` first makes the real CLI win over the `/usr/bin` stand-in, and `LENSES_MSG_BACKEND=copilot` keeps the key on Copilot even if you install Claude Code later. GNOME: Settings → Keyboard → View and Customize Shortcuts → Custom Shortcuts. KDE: System Settings → Shortcuts → Custom Shortcuts. Pick a key no app uses (Ctrl+Alt+M was free on the tested GNOME desktop), and check it isn't already taken.
6. **Test:** copy a draft in Slack or Teams, press the key, and paste.

On Linux, msg.sh shows its own "Rewriting…" and "Ready to paste" notifications with `notify-send`, plus a sound if `paplay` is installed (package `pulseaudio-utils`); both are optional.

### Troubleshooting and settings

- `~/.claude/lenses/msg.sh --dry-run` shows the clipboard tool, backend file and voice file it would use, and checks that the clipboard can be read and the backend starts. It sends nothing to a model and changes nothing, so it can't test sign-in.
- An error about signing in from the Copilot CLI: run `copilot login` (step 3 above). Your clipboard is unchanged.
- "does NOT start" in the dry run, with "other copies on PATH": the first copy on PATH is broken. Put the working copy's folder first on PATH in the key's command.
- `LENSES_MSG_BACKEND=claude|copilot` forces a backend; `LENSES_MSG_MODEL` picks the model (Claude default: `claude-haiku-5-5`).
- `LENSES_MSG_NOTIFY=1|0` turns msg.sh's progress notifications and sounds on or off (default: on for Linux, off for macOS).
- `LENSES_VOICE` points to a voice file somewhere else. The hotkey checks `LENSES_VOICE` first, then `~/.config/lenses/voice.md`; the `/lens-msg` skill checks `~/.config/lenses/voice.md` first. With a single voice file in the usual place, both use the same one.

## Your voice file (optional)

Msg sounds much more like you with a voice file: a short profile of how you write plus 20 to 30 of your own messages, grouped by tone (work, casual, and any other language you write in). Without it, Msg still works and follows its rules; it just sounds generic.

- It lives in `~/.config/lenses/voice.md` (or `$XDG_CONFIG_HOME/lenses/voice.md`), outside this repo.
- [`skills/lens-msg/voice.example.md`](skills/lens-msg/voice.example.md) shows the format, how to collect messages and how to remove names and private details.
- Never commit it: `.gitignore` blocks `voice.md` and `voice-raw.md`, and `tests/check.sh` fails if either is tracked. Back it up somewhere private, such as a USB drive.

## Privacy

- Your prompts go to the model you use: Anthropic for Claude Code, GitHub for Copilot.
- With Msg (the skill or the hotkey), the text you rewrite and your voice file are sent with every rewrite. Think twice before rewriting anything sensitive, and follow your employer's rules on AI tools for work messages.
- msg.sh's Claude backend passes your text and voice file through a private temporary file and standard input. The Copilot CLI backend has to pass them as a command-line argument, which other users on a shared machine could see with `ps`. The Copilot CLI also keeps its own session history (in `~/.copilot/session-state/`), which includes the hotkey's requests, with your copied text and voice file. A review of what the CLI can do instead is planned.
- The voice file, the config file and these Copilot files stay on your machine; Lenses syncs nothing.

## Tests

```bash
tests/check.sh            # file checks, plus link.sh, copilot.sh and msg.sh tests (a few seconds)
tests/check.sh --quick    # file checks only
tests/cases.sh            # example prompts through Claude Code, with automatic checks
tests/cases.sh --list     # list the example prompts
```

`check.sh` checks every lens (name, "Lens ·" description, slash-command only), that `/lens-plain` and `/lenses` list every lens, that `/lenses modifiers` lists every modifier, that Msg still contains its original spec word for word, that no voice file is tracked, and that the Copilot files are up to date. The script tests use throwaway home folders and stand-in commands, so they never touch your real setup, clipboard or a model.

`cases.sh` sends the prompts in [`tests/cases.json`](tests/cases.json) through `claude -p` using your real setup and checks the answers (for example: Msg keeps "might", Brief stays under 200 words, Digest uses its four labels). It saves every answer so you can read them too. It needs `claude` and `jq`.

## Files

```
core.md            settings, modifiers, precedence, plain-language and safety rules
default.md         Brief as the default, loaded only when turned on (imports skills/lens-brief/SKILL.md)
skills/            one folder per lens (SKILL.md); write/templates/; msg/voice.example.md
hooks/             SessionStart hook for plugin installs
link.sh            one-step setup for Claude Code (and Copilot, via copilot.sh)
copilot.sh         Copilot setup under ~/.copilot
msg.sh             the Msg hotkey script
tests/             check.sh, cases.sh and cases.json, script tests
.claude-plugin/    plugin and marketplace manifests
```

Platforms: macOS and Linux. Windows isn't supported. The scripts run on bash 3.2 (macOS) and later.

## License

[MIT](LICENSE)
