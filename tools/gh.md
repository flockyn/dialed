# Tool: GitHub CLI

Every GitHub tracker and host operation runs through `gh`. Check it before the first one.

## Check

These behave the same on macOS, Linux and Windows:

1. `gh --version`: fails when `gh` is not installed.
2. `gh auth status`: fails when no account is logged in.
3. For GitHub Projects only, the `Token scopes` line of `gh auth status` must include `project`. When the
   login comes from a `GH_TOKEN` without a scopes line, skip this check; the first board call will tell.

## When a check fails

Never install software or log in on the user's behalf. Show the command for their system, ask them to run
it (in Claude Code, typing `! <command>` runs it in the session), and continue once they confirm. Offer
the `local` tracker if they would rather not set `gh` up now.

| Missing | Command |
|---|---|
| `gh` on macOS | `brew install gh` |
| `gh` on Windows | `winget install --id GitHub.cli` |
| `gh` on Debian or Ubuntu | `sudo apt install gh` |
| `gh` on Fedora | `sudo dnf install gh` |
| `gh` on Arch | `sudo pacman -S github-cli` |
| `gh` elsewhere | https://github.com/cli/cli#installation |
| Login | `gh auth login` |
| `project` scope | `gh auth refresh -s project` |
