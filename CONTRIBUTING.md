# Contributing

[Português (Brasil)](docs/pt-BR/CONTRIBUTING.md) (translation)

Thanks for helping. Read [DISCLAIMER.md](DISCLAIMER.md) first: every test runs on a disposable account, with `-insecure -dev`, offline, and ends with `scripts\uninstall-all.ps1`.

**Issues** use a small set of labels: `type:` (what kind of work), `area:` (which part), `priority:` and `status:` (for example `status: blocked` or `status: needs-test`). Milestones follow the roadmap, from M0 (setup and docs) to M5 (public release).

**Test reports** are the most useful contribution right now. Follow [docs/TESTING.md](docs/TESTING.md) and open an issue with the **Test report** template. Attach `ReShade.log`, FrameWarp's logs and, if you can, screenshots or a short clip.

**Branches:**

- Open every pull request against **`dev`**, never against `main`. Pull requests to `main` are closed or retargeted to `dev`.
- Only the maintainer merges into `dev`, after review.
- Only the maintainer moves `dev` into `main`, when a set of changes is tested.

**Code and patches:**

- Changes to FrameWarp go in `patches/` as `git format-patch` files, one problem per patch, listed in `patches/series`. See [patches/README.md](patches/README.md).
- Scripts must run on Windows PowerShell 5.1. Keep console output ASCII.
- Say in the pull request what you tested and where: Windows version, GPU, CS2 build. "Not tested in game" is a fine answer; just say it.
- Claim no performance or latency gain without the measurement behind it.

**Never accepted:**

- Anything that bypasses, disables or hides from VAC or any other anti-cheat.
- Anything meant for online, matchmaking, Premier or FACEIT play.
- NVIDIA runtime DLLs (`nvngx_*.dll`) or other files we may not redistribute.

By contributing you agree that your work is licensed under the GPL-3.0, like the rest of the project.

Remove ReShade separately with its installer after testing. Redact private paths, account IDs and launch options before sharing logs. Show original is a visual comparison only. Disable XPAR for the off baseline.
