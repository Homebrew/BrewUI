# 🧑‍💻 BrewUI

<img width="1476" height="975" alt="BrewUI user interface" src="docs/images/brewui.png" />

Homebrew's official macOS GUI: making package management approachable for users who prefer graphical interfaces over Terminal, while maintaining complete transparency about underlying Homebrew operations.

## 💡 Motivation

Enable CLI-averse users to safely discover, install, update and manage Homebrew packages through a native SwiftUI interface that never hides what Homebrew is doing.

## 📲 Tech

- **Swift** with strict concurrency · **SwiftUI** · **Swift Package Manager**
- Toolchain and macOS requirements: [Package.swift](Package.swift), [.swift-version](.swift-version) and [Xcode project](Homebrew.xcodeproj/project.pbxproj)
- Data from the `brew` CLI and the [Homebrew JSON API](https://formulae.brew.sh/docs/api/)

## 📦 Installation

```bash
brew install --cask homebrew-app
```

## Homebrew configuration

Put Homebrew options in `brew.env` and relaunch the Homebrew app after changing them. Shell aliases and
exported variables do not configure the app. See [Homebrew configuration](ARCHITECTURE.md#homebrew-configuration).

## 🛠️ Development

Build and test with the latest release of Xcode. Older versions write the string catalogs differently,
which shows up as unrelated changes in pull requests.

After cloning:

```bash
./scripts/bootstrap
```

This installs Mint from `Brewfile`, runs `mint bootstrap` to build the SwiftFormat and SwiftLint versions pinned in `Mintfile`, enables repository git hooks and resolves Swift package dependencies for `Homebrew.xcodeproj`.

After bootstrap, commits automatically run checks on staged Swift files:

1. `mint run swiftformat`
2. `mint run swiftlint` (with `--fix`, then strict validation)

The hook also runs BrewUILint over the production tree. If unresolved lint violations remain, the commit is blocked and the hook prints the failures so you can fix and re-commit.

See [development setup](AGENTS.md#development-setup) for signing configuration, [conventions and testing](AGENTS.md#coding-conventions)
for contributor guidance and [architecture](ARCHITECTURE.md) for system design.

## 🤝 Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request. It covers feature scope, what a
pull request needs and the size limit.

## 🌍 Translations

Translations are community-sourced and a partial one is welcome. [TRANSLATING.md](TRANSLATING.md)
walks through adding a language and translating strings, and its glossary lists the Homebrew terms
that stay in English.

## 🔍 Reviewing pull requests

This section is for Homebrew maintainers. The app's main maintainer is sometimes unavailable for a
while, and most pull requests do not need Swift or macOS expertise to review, so any Homebrew
maintainer can help keep them moving. What a pull request needs before it can merge depends on what
it changes:

| Change | Who can approve and merge | Before merging |
| --- | --- | --- |
| Translations and documentation | Any Homebrew maintainer | CI and the CodeRabbit review |
| Bug fixes | Any Homebrew maintainer | The above, plus manual verification |
| Features, enhancements and UX or UI changes | An Apple platform maintainer | Design and architecture review |

If a pull request mixes categories, it needs whatever the strictest one requires. If you are unsure
which category it falls into, treat it as a feature.

### Translations and documentation

1. Check the diff only touches what it should. A translation changes `.xcstrings` catalogs, and
   `knownRegions` in `Homebrew.xcodeproj` when it adds a language. Documentation changes Markdown.
   In a translation, check that the [glossary](TRANSLATING.md#glossary) terms are still in English.
2. Wait for CI to pass. *Swift Quality* runs `scripts/localize verify`, which catches blank
   translations and languages missing from the app catalog.
3. Read the CodeRabbit review and check that each comment has been fixed or answered.
4. Approve and merge.

You do not need to read the language. A translation that is wrong in places is still better than
falling back to English, and native speakers can correct it later.

### Bug fixes

Do the same checks, then confirm the fix in the app before approving:

1. Follow [development setup](AGENTS.md#development-setup), build `main` in Xcode and reproduce the
   bug using the steps in the pull request.
2. Check out the pull request with `gh pr checkout <number>`, build it and confirm the bug is gone
   and nothing nearby has broken.
3. Check that the pull request adds a regression test, or explains why one is impractical.
4. Approve and merge, noting in your review what you checked.

If the fix changes how something looks or behaves beyond the bug itself, treat it as a feature.

### Features, enhancements and UX or UI changes

These need a review from a maintainer with Apple platform experience. They decide whether the change
fits the app, follows the [architecture](ARCHITECTURE.md), [conventions](AGENTS.md#coding-conventions)
and [design system](AGENTS.md#design-system), and works with the keyboard, VoiceOver and both
appearances. Other maintainers are still welcome to review them and leave comments.

## 🚧 Status

Stable and under active development.

## 📄 Licence

[AGPL-3.0](LICENSE). If you reuse or adapt the source the AGPL terms apply, including the network-use clause.
