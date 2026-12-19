# T3 Ava

A privacy-hardened build of [T3 Code](https://github.com/pingdotgg/t3code) (MIT, based on `v0.1.13`) with T3 product telemetry disabled, a reorganized collapsible sidebar, live job progress bars, expandable context breakdowns, and bundled multi-model & workflow skills (`/debate`, `/roundtable`, `/xreview`, `/handoff`, `/save-chat`).

> **Audit it and make it yours:** Treat this repo as a starting point, not a black box. Every change on top of upstream T3 Code is kept as a small, readable patch in [`patches/`](patches/). We strongly recommend pointing your own coding agents at this repo to independently audit the patches and scripts before installing or building — and to tailor the UI, defaults, and skills to fit your own workflow.

## Downloads

Grab the latest release files from the **Releases** tab on GitHub (verify checksums against `SHA256SUMS.txt`):

| Artifact | Platform | Purpose |
|---|---|---|
| `T3-Ava-0.1.13-ava.9-arm64.dmg` | macOS (Apple Silicon M1–M4) | Desktop app for local repos and connecting to remote Linux/AWS servers in one sidebar |
| `t3-0.1.13-ava.9-linux-x64.tar.gz` | Linux (`x86_64`, Ubuntu/Debian) | Headless server + web UI that keeps agents running 24/7 on remote boxes |

---

## 1. Run T3 Ava on a Remote Linux Server (e.g. AWS EC2)

Running the Linux server on an AWS box lets your coding agents keep working when your laptop is asleep. Repeat these steps on any Ubuntu 22.04+ / Debian `x86_64` host.

### Unpack the server binary

Copy `t3-0.1.13-ava.9-linux-x64.tar.gz` to your AWS box and unpack it into a versioned directory with a `current` symlink (makes upgrades a one-line swap):

```bash
mkdir -p ~/t3-ava/runtime
tar -xzf t3-0.1.13-ava.9-linux-x64.tar.gz -C ~/t3-ava/runtime
ln -sfn ~/t3-ava/runtime/t3-0.1.13-ava.9-linux-x64 ~/t3-ava/runtime/current
~/t3-ava/runtime/current/t3 --version
```

### Run it as a persistent background service (`systemd`)

All threads, settings, and provider state are stored in `~/.t3-ava`. Binding to `127.0.0.1` keeps the server off the public internet — **never open port 3774 in your AWS Security Group**.

```bash
mkdir -p ~/.config/systemd/user ~/.t3-ava

cat > ~/.config/systemd/user/t3-ava.service <<'EOF'
[Unit]
Description=T3 Ava Server
After=network-online.target

[Service]
Type=simple
WorkingDirectory=%h
Environment=T3CODE_TELEMETRY_ENABLED=false
Environment=T3CODE_OTEL_SDK_DISABLED=true
ExecStart=%h/t3-ava/runtime/current/t3 serve --host 127.0.0.1 --port 3774 --base-dir %h/.t3-ava --no-browser
Restart=on-failure
RestartSec=3

[Install]
WantedBy=default.target
EOF

sudo loginctl enable-linger "$USER"
systemctl --user daemon-reload
systemctl --user enable --now t3-ava.service
systemctl --user status t3-ava.service --no-pager
```

### Expose the server privately to your Mac

Pick either **Tailscale HTTPS** (recommended — works from anywhere with zero open AWS ports) or an **SSH tunnel**:

**Option A — Tailscale HTTPS (recommended)**

With Tailscale running on both your AWS box and your Mac:

```bash
tailscale serve --bg --https=7443 http://127.0.0.1:3774
~/t3-ava/runtime/current/t3 pair --base-dir ~/.t3-ava --tailscale --tailscale-serve-port 7443
```

This prints a one-time pairing code and your private tailnet URL (`https://<your-aws-box>.<your-tailnet>.ts.net:7443`).

**Option B — SSH port forward (no Tailscale needed)**

On the AWS box, mint a pairing code:

```bash
~/t3-ava/runtime/current/t3 pair --base-dir ~/.t3-ava
```

On your Mac, open a tunnel (use a different local port such as `3775` for a second AWS box):

```bash
ssh -N -L 3774:127.0.0.1:3774 ubuntu@<your-aws-box>
```

Your box URL is `http://127.0.0.1:3774`.

---

## 2. Install & Run T3 Ava on Your Mac

### Recommended — One-command Terminal install (no macOS Gatekeeper warning)

Because this private build is ad-hoc signed rather than Apple-notarized, downloading the DMG in a browser triggers macOS's "could not verify" popup. Installing from Terminal via GitHub CLI (`brew install gh && gh auth login` once) downloads the release, verifies its SHA-256 checksum, installs `T3 Ava.app` into `/Applications`, and clears quarantine automatically:

```bash
gh api -H "Accept: application/vnd.github.raw" repos/avaroad-bot/t3-ava/contents/scripts/install-mac.sh | bash
```

Prefer to inspect the script first? Open [`scripts/install-mac.sh`](scripts/install-mac.sh) or clone the repo and run `./scripts/install-mac.sh`.

### Alternative — Manual DMG download

1. Download `T3-Ava-0.1.13-ava.9-arm64.dmg` from Releases and verify its checksum:
   ```bash
   shasum -a 256 T3-Ava-0.1.13-ava.9-arm64.dmg
   ```
2. Open the DMG and drag **T3 Ava.app** into **Applications**.
3. Clear macOS quarantine once in Terminal before launching (or click **Open Anyway** in **System Settings → Privacy & Security**):
   ```bash
   xattr -cr "/Applications/T3 Ava.app"
   ```

### First launch & connecting your AWS box

Launch **T3 Ava** from Applications. You can immediately use it on local repos on your Mac. To connect your AWS box(es), open **Settings → Connections**, add a remote environment, and paste the box URL and pairing code from `t3 pair`. Every paired server appears together in the same sidebar.

---

## 3. Add Your AI Accounts (Claude, OpenAI, Google)

Open **Settings → Providers** and select the target machine (**Local device** or your **AWS box**) in the device bar at the top. Each machine stores its own provider logins locally.

> **Headless AWS OAuth tip:** When signing into OpenAI or Google for a remote AWS box, T3 opens the login page in your Mac browser. After you approve access, the browser redirects to a `localhost` URL that may show "can't connect" because the server is remote. Copy the full URL from your browser's address bar and paste it into T3's callback box to finish sign-in.

### Claude (Anthropic — Claude Code)

1. SSH into your AWS box (or open Terminal on your Mac) and install Claude Code:
   ```bash
   curl -fsSL https://claude.ai/install.sh | bash
   ```
2. Sign in:
   ```bash
   claude auth login
   ```
   Open the printed link in your browser, sign into your Anthropic account, and paste the code back into the terminal.
3. In T3 Ava, go to **Settings → Providers → Claude** (with the right device selected) and make sure Claude is enabled.

### OpenAI (Codex / ChatGPT)

- **Managed inside T3 (easiest):** Go to **Settings → Providers → Codex**, leave setup mode on **Managed** (T3 installs and manages Codex automatically), and click **Sign in with ChatGPT**. Paste the callback URL back if prompted on a remote box.
- **Multiple OpenAI accounts:** Click **Add provider → Codex** to add another ChatGPT account with its own isolated login.
- **Alternative CLI setup:** Install `npm install -g @openai/codex` on the host, run `codex login --device-auth`, and choose **System Codex** in Settings.

### Google (Gemini via Antigravity)

1. Go to **Settings → Providers** (with the right device selected) and click **Add provider → Antigravity** (or open the existing Antigravity card).
2. Enable Antigravity and click **Install Antigravity** — T3 downloads the runtime directly onto that machine (no manual CLI install required).
3. Click **Sign in with Google** (or select API Key mode for Gemini API billing). Paste the callback URL back if prompted on a remote box.

---

## 4. Added Features & Bundled Skills

### Multi-model & workflow skills (`/debate`, `/roundtable`, `/xreview`, `/handoff`, `/save-chat`)

This repo includes five ready-to-use skills under [`skills/`](skills/):

- **`/debate <question>`** ([`skills/debate/SKILL.md`](skills/debate/SKILL.md)) — Structured two-model debate for hard-to-reverse decisions. Seals the context and your current model's initial position with SHA-256 before consulting a model from another provider in an isolated worktree, runs cross-examination and rebuttal, and preserves both verdicts so you decide.
- **`/roundtable <topic>`** ([`skills/roundtable/SKILL.md`](skills/roundtable/SKILL.md)) — Open multi-round discussion between several models across providers in one chat, each seeing the full transcript and replying to the others verbatim without forced consensus.
- **`/xreview [target]`** ([`skills/xreview/SKILL.md`](skills/xreview/SKILL.md)) — Cross-model code review of uncommitted changes, a branch, or a commit range in an isolated worktree; the host model verifies every finding directly against the code before fixing or surfacing it.
- **`/handoff`** ([`skills/handoff/SKILL.md`](skills/handoff/SKILL.md)) — Cleanly rolls a long chat into a fresh thread on the same model before the context window degrades: checks live git/job facts, writes a concise secret-free `HANDOFF.md`, launches a new thread in the same project (and worktree, if any), links it, and archives the old thread.
- **`/save-chat`** ([`skills/save-chat/SKILL.md`](skills/save-chat/SKILL.md) + [`scripts/save-chat-note`](scripts/save-chat-note)) — Saves a full chat or highlighted excerpts (including T3 quote links) into any Obsidian vault or Markdown folder (`~/ai-memory` or `$AI_MEMORY_VAULT`) with a clean summary, automatic secret scrubbing, preserved `My notes`, and folder-to-area sorting rules (`_Rules/Sorting.md`). Also lets agents search your vault for past decisions.

Install the skills and helper CLIs on your Mac and/or AWS box so Claude Code, Codex, and Antigravity pick them up automatically:

```bash
mkdir -p ~/.claude/skills ~/.agents/skills ~/bin
cp -r skills/debate skills/roundtable skills/xreview skills/handoff skills/save-chat ~/.claude/skills/
cp -r skills/debate skills/roundtable skills/xreview skills/handoff skills/save-chat ~/.agents/skills/
cp scripts/save-chat-note ~/bin/save-chat-note
chmod +x ~/bin/save-chat-note
```

### Recommended agent rule — Grep first & 150-line reads

If you run agents across Claude, Codex, and Gemini in T3, adding this one rule to your global `~/AGENTS.md` / `~/.claude/CLAUDE.md` keeps context windows lean and avoids burning tokens dumping entire large files:

```markdown
- **Grep first, read in ~150-line slices:** Before reading a large file, grep/search for the relevant symbol or section and read targeted ~150-line blocks rather than dumping whole files (short files under ~150 lines can be read in one shot). Never re-read rules files already loaded at startup (AGENTS.md, CLAUDE.md).
```

### Live progress bar (`scripts/progress`)

T3 Ava watches `~/.progress/*.json` and displays a live green progress bar right above the composer for long-running jobs in the active project.

Install the helper CLI on your AWS box or Mac:

```bash
mkdir -p ~/bin
cp scripts/progress ~/bin/progress
chmod +x ~/bin/progress
```

Ensure `~/bin` is on your `PATH`, then call it from any script or agent command:

```bash
progress set my-job --done 0 --total 10 --name "Data build" --step "fetching batch 1"
progress set my-job --done 5 --total 10 --name "Data build" --step "scoring batch 5"
progress done my-job      # stays visible for 5 minutes, then hides automatically
progress clear my-job     # removes immediately
```

### Context breakdown, usage ring, and working indicator

- **Context breakdown:** The bottom status bar shows `context XX%` with a green/yellow/red dot. Click it to expand the per-category context window breakdown.
- **Usage limits ring:** Click the circular progress ring on the far right of the status bar to view live rate limits and reset times across your configured providers.
- **Quiet working dot:** The bottom-left dot shows how many background chats are actively working (blue) and turns yellow when a session needs your approval, input, proposed plan review, or ended its reply with an unanswered question — showing a 1-line preview of the question inside the popover so you can jump straight to that thread.

### Sidebar & chat UI additions

- Collapsible named sections in the sidebar with drag-and-drop for both projects and chats (synced two-way across devices).
- Compact single-line pill composer with solid high-contrast bottom status strip.
- Assistant message footer with live relative timestamps, per-thread **Pin message** jump bar, quote-selection popover, and OS **Read aloud**.
- One-click file downloads via a **Download file** button in the file preview bar and right-click **Download file** on chat file chips and the file explorer tree (works for both local and remote servers).

---

## 5. Privacy & Network Disclosure

T3 Ava is built for privacy-conscious local and self-hosted use:

- **Disabled in T3 Ava:**
  - T3 product analytics (`ingest.t3.codes`), relay/Axiom tracing, T3 agent feedback delivery, the GitHub star prompt, and hashed Connect account/device owner IDs on environment connections are disabled.
  - Agent CLI telemetry is opted out by default before spawning (`DO_NOT_TRACK`, `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` default to `1` unless explicitly overridden, and Codex app-server launches with `-c analytics.enabled=false`).
  - Built-in desktop auto-updating and upstream server self-update (`t3 update`, pinned runtime downloads, and the UI server updater) are disabled so stock upstream builds never overwrite T3 Ava.
  - Remote build task caching (`.task-cache.json`) is removed so source builds stay local.
  - Provider version update checks default to off (the toggle remains available in Settings if you want them).
  - Automatic external favicon lookups (Google `s2/favicons` and automatic `/favicon.ico` fetches) are disabled.
  - Remote `http://` and `https://` images and videos inside chat markdown require an explicit click to load (preventing markdown image URL data leaks), while local attachments and workspace screenshots still load normally.
  - Full side-by-side isolation from official T3 Code: dedicated `t3ava://` / `t3ava-dev://` protocol schemes, `t3ava` safe storage keychain entry, `~/.t3-ava` default home across desktop/server/CLI, and a dedicated CLI shim marker.
  - No T3 Connect relay keys or Clerk keys are compiled into these builds.
- **Expected outbound connections that remain (upstream T3 Code):**
  - Direct requests to whichever AI providers, MCP servers, Git hosts, or integrations you explicitly sign into or configure (note: if you enable the Cursor provider, its SDK bundles Statsig).
  - Unauthenticated read-only GitHub fetches for the model catalog (at most hourly during provider health checks) and the LiteLLM pricing table when viewing Usage.
  - Read-only provider version checks (npm / official provider release manifests) only if you turn **Provider update checks** back on in Settings, plus runtime downloads when you explicitly click Install/Update for a provider (such as Managed Codex or Antigravity).
  - Optional user-configured features if you turn them on yourself (such as OpenTelemetry export, cloud speech transcription, or T3 Connect).

---

## 6. Build, Verify & Customize from Source

All 39 changes on top of upstream `pingdotgg/t3code` (`v0.1.13`) are included as individual, readable patches in [`patches/`](patches/) so you can inspect every line changed, have your own agents audit or customize them, or build for another platform yourself:

```bash
git clone --branch v0.1.13 --depth 1 https://github.com/pingdotgg/t3code.git src
./scripts/apply-patches.sh src
./scripts/apply-icon.sh src
```

Then install dependencies and build inside `src/` using Vite+ (`vp`):

```bash
cd src
vp install
# macOS Apple Silicon desktop app:
T3CODE_SKIP_APPLE_SPEECH=1 node scripts/build-desktop-artifact.ts \
  --platform mac --arch arm64 --target dmg --build-version 0.1.13-ava.9 --output-dir release-mac
# Linux x64 headless server tarball:
vp run --filter t3 build
node apps/server/scripts/cli.ts build-exe
node scripts/build-cli-archive.ts --platform linux --arch x64 --version 0.1.13-ava.9 --output-dir release-cli
```

---

## Day-to-Day Operations & Upgrades

View logs or restart the Linux server on AWS:

```bash
journalctl --user -u t3-ava.service -n 50 -f
systemctl --user restart t3-ava.service
```

Upgrade to a newer release later (your chats and logins live in `~/.t3-ava` and stay untouched; never downgrade a running `~/.t3-ava` directory to an older release):

```bash
tar -xzf t3-<new-version>-linux-x64.tar.gz -C ~/t3-ava/runtime
ln -sfn ~/t3-ava/runtime/t3-<new-version>-linux-x64 ~/t3-ava/runtime/current
systemctl --user restart t3-ava.service
```

## License

MIT — see [`LICENSE`](LICENSE). Based on [pingdotgg/t3code](https://github.com/pingdotgg/t3code).
