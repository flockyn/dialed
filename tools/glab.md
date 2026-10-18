# Tool: GitLab CLI

Every GitLab tracker operation runs through `glab`. Check it before the first one.

## Check

These behave the same on macOS, Linux and Windows:

1. `glab --version`: fails when `glab` is not installed.
2. `glab auth status`: fails when no account is logged in. For a self-managed instance, add
   `--hostname <host>`.

## When a check fails

Never install software or log in on the user's behalf. Show the command for their system, ask them to run
it (in Claude Code, typing `! <command>` runs it in the session), and continue once they confirm. Offer
the `local` tracker if they would rather not set `glab` up now.

| Missing | Command |
|---|---|
| `glab` on macOS | `brew install glab` |
| `glab` on Windows | `winget install --id GLab.GLab` |
| `glab` on Fedora | `sudo dnf install glab` |
| `glab` on Arch | `sudo pacman -S glab` |
| `glab` elsewhere | https://gitlab.com/gitlab-org/cli#installation |
| Login | `glab auth login`, or `glab auth login --hostname <host>` for a self-managed instance |
