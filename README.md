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

## 🧭 Feature scope

Before 1.0 the app favours the everyday flows (discover, install, upgrade, uninstall and diagnose)
over power-user features.

- Build the smallest version that achieves the goal, then iterate.
- Change layout gradually, one visual change per pull request.
- Support performance changes with traces or measurements from the path that is actually slow. Do not
  add caches or indexes that duplicate existing state without them.

## ✅ Pull request expectations

Every pull request should be ready for a maintainer to review when you open it:

- **Run it on a Mac.** Build the change and check the affected workflow by hand. A pull request that
  has never run is not ready for review.
- **Show visible changes.** Include before and after screenshots, or a short video for an
  interaction.
- **Describe it.** Fill in the [pull request template](.github/PULL_REQUEST_TEMPLATE.md) with what
  changed, why and how you checked it. Say if AI helped, and check its output yourself.
- **Get CI green before asking for review.** Run the [Swift quality](AGENTS.md#swift-quality) checks
  and `scripts/test` locally first. If a check fails for a reason outside your change, say so.
- **Look for duplicates.** Search [open pull requests](https://github.com/Homebrew/BrewUI/pulls)
  first and build on an existing one rather than opening a second.

## 📏 Pull request size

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

## 🌍 Translations

Translations are community-sourced and a partial one is welcome: any string without a translation
falls back to English. Copy lives in one `Localizable.xcstrings` catalog per UI target, `Homebrew/`
for the window, sidebar and menus, and `Resources/` in `BrewUIComponents` and each `BrewFeature*`
package. Edit a catalog in Xcode. See [localisation](AGENTS.md#localisation) for the reasoning
behind the steps below.

### Adding a language

1. Open `Homebrew/Localizable.xcstrings`, press `+`, pick the language and translate at least one
   string there. macOS only lists a language in the per-app picker under *Applications* in System
   Settings when the app bundle ships it, so a language that exists only in a package catalog never
   loads and `scripts/localize verify` fails. Adding it also records the language in `knownRegions`
   in `Homebrew.xcodeproj`; commit that.
2. Add the language to each package catalog you want to translate and do as much of it as you like.
3. Never leave a translation blank. An empty value renders as empty text rather than falling back to
   English, so delete the entry instead of clearing it. `verify` fails on a blank.
4. Run `scripts/localize verify`, then `scripts/localize status` to see how far the language has got.

### Translating a string

1. Find the catalog that holds it:
   `grep -rl "Run Again" Homebrew/Localizable.xcstrings Sources/*/Resources/Localizable.xcstrings`.
2. Read the comment before translating. It says where the string appears and what each `%@` or
   `%lld` stands for. Check the [glossary](#glossary) for Homebrew terms that stay in English.
3. Keep every format specifier the English has, and number them (`%1$@`, `%2$lld`) if your language
   needs a different order. Nothing checks this for you and a mismatch shows the wrong value at
   runtime.
4. English needs only two plural forms, so the code picks between two keys itself (`1 package` and
   `%lld packages`). A language with more categories varies the `%lld` key by plural
   (*Vary By Plural* in Xcode) and translates `1 package` as well.
5. Mark the string as reviewed once you are happy with it. One left in *Needs Review* still ships,
   so the state is a note to yourself rather than a gate.
6. Run `scripts/localize verify`.

### Changing English copy

The key is the English text, so rewording a string makes a new entry rather than editing one.

1. Change the literal in the Swift source, keeping `bundle: #bundle` and updating the `comment:` if
   the meaning moved.
2. Run `scripts/localize sync`, which an Xcode build does for you. It adds the new key and marks the
   old one `"extractionState" : "stale"`, keeping its translations.
3. Carry each translation over to the new key where the wording still means the same thing. Where it
   does not, leave it behind so the string falls back to English until someone translates it again.
4. Delete the stale entry once its translations have been carried over or discarded. Nothing fails
   while one lingers, but a catalog full of them buries the entries still worth rescuing.
5. Commit the `.xcstrings` changes with the code. CI compares the catalogs against the built sources
   and fails if they have drifted.

### Glossary

Homebrew is an English command-line tool and the app is a window onto it. People move between the app,
Terminal, the Homebrew documentation and bug reports, so the words they type into `brew` and the words
`brew` prints must look the same everywhere. Use this glossary to decide what to translate.

#### Never translate

Most of these are shown with `Text(verbatim:)` or passed into `String(localized:)` as arguments, so
translators rarely see them. If one appears inside a key, keep it exactly as written in your
translation.

| Term | Examples | Why |
| --- | --- | --- |
| `brew` commands, subcommands and flags | `brew install`, `brew doctor`, `brew cleanup`, `--cask` | People type these |
| The kind badges | `FORMULA`, `CASK` | Homebrew keywords, matching `--formula` and `--cask` |
| Package, tap and service names | `wget`, `homebrew/core`, `postgresql@16` | Identifiers |
| Versions, paths and file names | `1.2.3`, `/opt/homebrew`, `~/.homebrew/brew.env` | Identifiers |
| Environment variables | `HOMEBREW_PREFIX`, `HOMEBREW_NO_AUTO_UPDATE` | Identifiers |
| Anything Homebrew printed | `brew doctor` findings, console output, caveats, package descriptions | It changes between Homebrew releases and must match what people report and search for |
| The product name | **Homebrew** | Say "the Homebrew app", translating only "app", so it is not confused with the command-line tool. "BrewUI" is only the repository name and never appears in the app |

#### Keep the Homebrew term in English inside a translated sentence

These are Homebrew's own words with specific meanings. Translate the sentence around them but keep the
term itself in English, so it matches the command line and the documentation. Adapt only what your
grammar strictly needs, such as a particle in Japanese or Korean, and never inflect the term itself.

| Term | Meaning in Homebrew |
| --- | --- |
| formula, formulae | A package built from source or installed from a bottle (`brew install <formula>`) |
| cask, casks | A package that installs a macOS app or binary (`brew install --cask`) |
| tap | A third-party repository of formulae and casks (`brew tap`) |
| bottle | A precompiled binary package. "Poured from bottle" means installed from one |
| keg, keg-only | The installed directory of a formula. Keg-only formulae are not linked into the prefix |
| Cellar | Where kegs are installed |
| Brewfile | The file `brew bundle` reads and writes |
| Doctor | The tab named after `brew doctor`. It stays "Doctor" in every language |

When a term needs explaining, put the explanation in the translator comment on the key, not as a gloss
in the translation.

#### Translate normally, and consistently

Everyday words are translated, even when they share a name with a command. Use the same translation for
a word everywhere in your language.

| Term | Note |
| --- | --- |
| Installed, Outdated, Deprecated | Including the upper-case badges `INSTALLED`, `OUTDATED` and `DEPRECATED` |
| Install, Uninstall, Upgrade, Upgrade All | Buttons and menu items, not the `brew` commands |
| Pinned, Dependencies, Services | Plain descriptions, even though `brew pin` and `brew services` exist |
| Clean Up, Discover, Configuration | Menu items and tab names |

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
   In a translation, check that the [glossary](#glossary) terms are still in English.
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
