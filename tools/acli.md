# Tool: Atlassian CLI

Every Jira tracker operation runs through Atlassian's `acli`. Check it before the first one.

## Check

These behave the same on macOS, Linux and Windows:

1. `acli --version`: fails when `acli` is not installed.
2. `acli jira auth status`: fails when no account is logged in.

## When a check fails

Never install software or log in on the user's behalf. Show the command for their system, ask them to run
it (in Claude Code, typing `! <command>` runs it in the session), and continue once they confirm. Offer
the `local` tracker if they would rather not set `acli` up now.

| Missing | Command |
|---|---|
| `acli` on macOS | `brew tap atlassian/homebrew-acli && brew install acli` |
| `acli` on Windows | Download `https://acli.atlassian.com/windows/latest/acli_windows_amd64/acli.exe` and put it on the `PATH` |
| `acli` on Linux | https://developer.atlassian.com/cloud/acli/guides/install-linux/ |
| Login | `acli jira auth login --web` |
