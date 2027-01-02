# Translating BrewUI

Translations are community-sourced and a partial one is welcome: any string without a translation
falls back to English. Copy lives in one `Localizable.xcstrings` catalog per UI target, `Homebrew/`
for the window, sidebar and menus, and `Resources/` in `BrewUIComponents` and each `BrewFeature*`
package. Edit a catalog in Xcode. See [localisation](AGENTS.md#localisation) for the reasoning
behind the steps below.

## Adding a language

1. Open `Homebrew/Localizable.xcstrings`, press `+`, pick the language and translate at least one
   string there. macOS only lists a language in the per-app picker under *Applications* in System
   Settings when the app bundle ships it, so a language that exists only in a package catalog never
   loads and `scripts/localize verify` fails. Adding it also records the language in `knownRegions`
   in `Homebrew.xcodeproj`; commit that.
2. Add the language to each package catalog you want to translate and do as much of it as you like.
3. Never leave a translation blank. An empty value renders as empty text rather than falling back to
   English, so delete the entry instead of clearing it. `verify` fails on a blank.
4. Run `scripts/localize verify`, then `scripts/localize status` to see how far the language has got.

## Translating a string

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

## Changing English copy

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

## Glossary

Homebrew is an English command-line tool and the app is a window onto it. People move between the app,
Terminal, the Homebrew documentation and bug reports, so the words they type into `brew` and the words
`brew` prints must look the same everywhere. Use this glossary to decide what to translate.

### Never translate

Most of these are shown with `Text(verbatim:)` or passed into `String(localized:)` as arguments, so
translators rarely see them. If one appears inside a key, keep it exactly as written in your
translation. `scripts/localize verify` enforces this for `brew` commands, flags, `HOMEBREW_*`
variables, `~/` paths, "Homebrew" and "Brewfile".

| Term | Examples | Why |
| --- | --- | --- |
| `brew` commands, subcommands and flags | `brew install`, `brew doctor`, `brew cleanup`, `--cask` | People type these |
| The kind badges | `FORMULA`, `CASK` | Homebrew keywords, matching `--formula` and `--cask` |
| Package, tap and service names | `wget`, `homebrew/core`, `postgresql@16` | Identifiers |
| Versions, paths and file names | `1.2.3`, `/opt/homebrew`, `~/.homebrew/brew.env` | Identifiers |
| Environment variables | `HOMEBREW_PREFIX`, `HOMEBREW_NO_AUTO_UPDATE` | Identifiers |
| Anything Homebrew printed | `brew doctor` findings, console output, caveats, package descriptions | It changes between Homebrew releases and must match what people report and search for |
| The product name | **Homebrew** | Say "the Homebrew app", translating only "app", so it is not confused with the command-line tool. "BrewUI" is only the repository name and never appears in the app |

### Keep the Homebrew term in English inside a translated sentence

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

`scripts/localize verify` enforces this table: a translation of a key that uses one of these terms must
contain it in English, ignoring case and plural endings. It cannot spot a gloss added alongside the
term, so reviewers still check for those.

### Translate normally, and consistently

Everyday words are translated, even when they share a name with a command. Use the same translation for
a word everywhere in your language.

| Term | Note |
| --- | --- |
| Installed, Outdated, Deprecated | Including the upper-case badges `INSTALLED`, `OUTDATED` and `DEPRECATED` |
| Install, Uninstall, Upgrade, Upgrade All | Buttons and menu items, not the `brew` commands |
| Pinned, Dependencies, Services | Plain descriptions, even though `brew pin` and `brew services` exist |
| Clean Up, Discover, Configuration | Menu items and tab names |
