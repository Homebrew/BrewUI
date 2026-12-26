# Contributing to BrewUI

Read this before opening a pull request. Setup is in the [README](README.md), coding conventions
and testing are in [AGENTS.md](AGENTS.md) and translation is in [TRANSLATING.md](TRANSLATING.md).

## Feature scope

Before 1.0 the app favours the everyday flows (discover, install, upgrade, uninstall and diagnose)
over power-user features.

- Build the smallest version that achieves the goal, then iterate.
- Change layout gradually, one visual change per pull request.
- Support performance changes with traces or measurements from the path that is actually slow. Do not
  add caches or indexes that duplicate existing state without them.

## Pull request expectations

Every pull request should be ready for a maintainer to review when you open it:

- **Run it on a Mac.** Build the change and check the affected workflow by hand. A pull request that
  has never run is not ready for review.
- **Show visible changes.** Include before and after screenshots, or a short video for an
  interaction. A pull request that changes views, theme, assets or menus without them gets
  a `needs screenshots` label and a comment, both removed once the description has screenshots or
  says "Not applicable" and why.
- **Describe it.** Fill in the [pull request template](.github/PULL_REQUEST_TEMPLATE.md) with what
  changed, why and how you checked it. Say if AI helped, and check its output yourself.
- **Get CI green before asking for review.** Run the [Swift quality](AGENTS.md#swift-quality) checks
  and `scripts/test` locally first. If a check fails for a reason outside your change, say so.
- **Look for duplicates.** Search [open pull requests](https://github.com/Homebrew/BrewUI/pulls)
  first and build on an existing one rather than opening a second.

## Pull request size

Keep each pull request to 1000 added lines of Swift or fewer. The *Swift lines added* check counts
lines added across every `.swift` file, tests and fixtures included, and fails above the limit.
Removed lines, string catalogs and documentation do not count, so delete as much as you like.

Small pull requests get reviewed sooner, are easier to verify by hand and are easier to revert. When a
change is bigger than that, split it into pull requests that each build, pass tests and are safe to
ship on their own.

### Splitting a large feature

Some features are big by nature. Land them in pieces, each of which is reachable in the app when it
merges. Code that nothing in the app reaches yet is reported as unused by
[dead-code analysis](AGENTS.md#dead-code-analysis).

1. **Write down the plan.** Put it in the first pull request's description, or in a gist that pull
   request links to, listing each pull request you intend to open. Later pull requests link back to
   it. An Apple platform maintainer reviews the plan along with the first pull request, so agreeing
   the design does not wait for the whole feature.
2. **Refactors first.** Reshape existing code in its own pull request, with no change in behaviour.
3. **Smallest complete version.** One pull request that goes all the way from the repository to the
   sidebar entry or menu command while doing as little as possible. A new tab might only list what
   it shows, with no detail pane or actions yet.
4. **Extend it a slice at a time.** Each later pull request adds one capability through every layer
   it touches, such as the detail pane, then the actions, then any settings.

Keep tests in the same pull request as the code they cover.

### Stacking pull requests

If you can push branches to this repository, use GitHub's
[stacked pull requests](https://docs.github.com/en/pull-requests/get-started/about-stacked-prs). Each
pull request in a stack is diffed against the one below it, so the size check counts each layer on
its own.

GitHub does not support stacks across forks, so from a fork:

1. Open the first pull request against `main` as usual.
2. Open each pull request that builds on it against `main` as a **draft**, and say which pull
   request it depends on and which commits are new. The size check skips drafts.
3. Once the pull request below has merged, rebase onto `main` and mark the draft ready for review.
   The size check then counts only what is left.

### Exceptions

Mechanical changes such as a formatter upgrade or a rename across the codebase can be larger. A
maintainer can add the `large pr approved` label to skip the check; say why in the pull request.
