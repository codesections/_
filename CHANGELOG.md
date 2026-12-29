# Changelog

## 0.0.3 (unreleased)

### Added

  * `Control::Retry`: `&retry` runs a block again when it fails.
  * `File::Atomic`: `&spurt-atomically` replaces a file's contents in one step.
  * `File::Temporary`: `&with-tempdir` gives a block a private directory and removes it afterwards.
  * `File::Walk`: `&find-files` lists the files in a directory and all those below it.
  * `Function::Memoize`: `&memoize` remembers the results of a slow function.
  * `Hash::Layers`: `&merge-hashes` merges nested hashes.
  * `List::Adjacent`: `&group-adjacent` splits a list into runs of neighbors with the same key.
  * `Proc::Output`: `&output-of` runs a command and returns its output, or throws.
  * `Text::Align`: `&align-columns` lines text up in columns (#11).
  * `Text::Suggest`: `&did-you-mean` finds the closest matches for a misspelled word.
  * `Test::Fluent`: `.cmp`, `.approx`, `.isa`, `.does`, `.can`, `.dies`, `.lives`, `.throws` and
    `.fails` (#1), and `.described` for descriptions made at run time.
  * `use _ :Test` also imports `&todo`, `&skip`, `&pass`, `&flunk`, `&use-ok`, `&eval-dies-ok` and
    `&eval-lives-ok` (#1).
  * `use Test::Doctest::Markdown` provides `&doctest`; before, only `_` did.
  * A security policy (#5).

### Changed (may break your code)

  * `use _` imports the ten new functions above, which may clash with yours; to avoid that,
    import by name.
  * `Pattern::Match`: importing `&choose` into a file that mentions it turns off a Rakudo optimization,
    and a tight loop can then take three times as long.
  * `Pattern::Match`: the `.capture` of `X::PatternMatch::NoMatch` is a `Capture`, not a `Str`.
  * `Test::Doctest::Markdown`: each code block runs as its own program, so it can't use an earlier
    block's variables.
  * `Test::Doctest::Markdown`: expected output has to match whole lines: `«4»` no longer matches `42`.
  * `Test::Doctest::Markdown`: a file without any Raku code blocks fails.
  * `Test::Fluent`: a chain without a test at its end, such as `{ 5 }.is;`, dies.
  * `Test::Fluent`: if the block throws, returns a `Failure` or is left by `next` or `last`, a test of
    its result fails, also after `.not`, and the file goes on.
  * `Test::Fluent`: a named argument that a method doesn't take is an error.
  * `Text::Paragraphs`: `:!chomp` keeps each paragraph's indentation.
  * `Text::Paragraphs`: `:nl-in`, which did nothing, is now an error.
  * `Text::Wrap`: the text's own indentation is kept (except with `:reflow-all`) and counts towards
    `:length`; `:indent` and `:prefix` are added to it instead of replacing it.
  * `Text::Wrap`: `:!keep-paragraphs` without another mode is an error.

### Fixed

  * `_` can be installed on current Rakudos again (#16; reported and first fixed by lizmat in #15).
  * `_` no longer loads another author's `Text::Wrap` (#12).
  * The README's install command (#10) and its links on raku.land (#13).
  * Importing several unknown names from `_` gives a readable error, which suggests the right names.
  * `Pattern::Match`: `&choose` sees the topic of a `for` or `given` that doesn't mention `$_` (#2).
  * `Pattern::Match`: `&choose` no longer rejects branches that can be reached.
  * `Print::Dbg`: `&dbg` reports the line that called it, and accepts pairs.
  * `Self::Recursion`: `&_` works in a block inside a routine, such as one in `map`, and in several
    threads.
  * `Test::Doctest::Markdown`: a block that doesn't compile fails its own test instead of ending the run.
  * `Test::Doctest::Markdown`: code blocks in lists and quotations are no longer skipped.
  * `Test::Fluent`: `.isn't.eqv` compares with `eqv`: `{ [1, 2] }.isn't.eqv([1, 2])` passed before.
  * `Test::Fluent`: failures are reported at the line of your test.
  * `Text::Paragraphs`: a line that begins with a number, such as a year, no longer starts a paragraph.
  * `Text::Paragraphs`: blank lines no longer produce empty paragraphs.
  * `Text::Wrap`: a long first word no longer gets an empty line before it.
