# `_`

`_` (pronounced "lowbar") is a meta utility package for the [Raku](https://raku.org) programming
language.  Being _meta_ means that `_` is comprised of independent sub-packages, each with their own
documentation and tests.  Being a _utility_ package means that each of `_`'s sub-packages
provides some helper functionality — the type of functionality that, if it weren't in `_`, might
live in a `./utils` directory or in a tiny module that would bloat your dependency tree.

`_`'s goal is to provide you with utilities that are [correct by
inspection](https://proofwiki.org/wiki/ProofWiki:Jokes#Proof_by_Inspection): that is, with code so
simple that you can look at it and _tell_ that it is correct.  To achieve this goal, each `_`
sub-package will always be:

  1. **A single file** (not counting tests/docs)
  2. **with zero dependencies** (not counting other `_` files or [core
     modules](https://docs.raku.org/language/modules-core))
  3. **with no more than 70 lines**

This means that you or any other Raku programmer can evaluate any `_` sub-package by opening a
single file and reading a page of code.  If you have questions or concerns about any `_`
sub-packages, I encourage you to do just that.

However, just because you can doesn't mean that you must: each `_` sub-package is also documented in
the accompanying `README` file located in its directory.  Similarly, as valuable as "proof by
inspection" may be, it's no substitute for tests. (Recall [Knuth's
warning to a colleague](https://www-cs-faculty.stanford.edu/~knuth/faq.html): "Beware of bugs in the above code; I
have only proved it correct, not tried it.").  Accordingly, each sub-package also has its own tests.

**NOTE**: Once `_` has a production release, it will guarantee backwards compatibility.  However,
`_` is currently beta software and does **not promise backwards compatibility**; the
[changelog](https://github.com/codesections/_/blob/main/CHANGELOG.md) lists what may break your code.

For more information about `_`'s goals and plans, please see the [announcement blog
post](https://raku-advent.blog/unix_philosophy_without_leftpad_part2).

## Installation

Install `_` with

```sh
zef install '_:auth<zef:codesections>'
```

`_` supports Rakudo releases from roughly the past year (currently 2025.12 and later), and you can use
it from both Raku 6.d and `v6.e.PREVIEW`.  The minimum version goes up when `_` has a new release.

## Usage

To use `_`, you can import all of `_`'s non-test functions with `use _`, all of its test functions
with `use _ :Test`, or both sets with `use _ :ALL`. This style of importing is intended for
prototyping/experimentation when you are not sure which `_` functions you may use.

Alternatively, you can selectively import functions by passing their names to the `use _` statement.
For example, here's how you could import the `&dbg` function from the `Print::Dbg` sub-package and
the `&wrap-words` function from the `Text::Wrap` sub-package:

```raku
use _ <&dbg &wrap-words>;
```

This style of imports is intended for later in the development process, when you want to ensure that
`_` does not cause unexpected name clashes.  At that point, you may also want a fully-qualified use
statement:

```raku
use _:ver<0.0.3>:auth<zef:codesections> <&dbg &wrap-words>;
```

You can also use any sub-package by itself, e.g., `use Text::Wrap;`.

## sub-packages

Each name links to the sub-package's `README`, and `src` to its code.

**Text**

  * [`Text::Align`](https://github.com/codesections/_/blob/main/lib/Text/Align/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Text/Align/Align.rakumod)) -
    `&align-columns` lines text up in left-, right-, or center-justified columns.
  * [`Text::Paragraphs`](https://github.com/codesections/_/blob/main/lib/Text/Paragraphs/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Text/Paragraphs/Paragraphs.rakumod)) -
    `&paragraphs` is similar to [`lines`](https://docs.raku.org/routine/lines) but breaks text up into paragraphs.
  * [`Text::Suggest`](https://github.com/codesections/_/blob/main/lib/Text/Suggest/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Text/Suggest/Suggest.rakumod)) -
    `&did-you-mean` finds the closest matches for a misspelled word.
  * [`Text::Wrap`](https://github.com/codesections/_/blob/main/lib/Text/Wrap/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Text/Wrap/Wrap.rakumod)) -
    `&wrap-words` wraps text to a specified line length (a better alternative to Rakudo's private
    `naive-word-wrapper`).

**Files and processes**

  * [`File::Atomic`](https://github.com/codesections/_/blob/main/lib/File/Atomic/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/File/Atomic/Atomic.rakumod)) -
    `&spurt-atomically` replaces a file's contents in one step, so nobody ever finds it half-written.
  * [`File::Temporary`](https://github.com/codesections/_/blob/main/lib/File/Temporary/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/File/Temporary/Temporary.rakumod)) -
    `&with-tempdir` gives a block a new, private directory and removes it, with all that's in it,
    when the block ends.
  * [`File::Walk`](https://github.com/codesections/_/blob/main/lib/File/Walk/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/File/Walk/Walk.rakumod)) -
    `&find-files` lists the files in a directory and all those below it.
  * [`Proc::Output`](https://github.com/codesections/_/blob/main/lib/Proc/Output/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Proc/Output/Output.rakumod)) -
    `&output-of` runs a command and returns its output, or throws if the command fails.

**Lists and hashes**

  * [`Hash::Layers`](https://github.com/codesections/_/blob/main/lib/Hash/Layers/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Hash/Layers/Layers.rakumod)) -
    `&merge-hashes` merges nested hashes, such as defaults and settings.
  * [`List::Adjacent`](https://github.com/codesections/_/blob/main/lib/List/Adjacent/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/List/Adjacent/Adjacent.rakumod)) -
    `&group-adjacent` splits a list into runs of neighbors with the same key.

**Functions and control flow**

  * [`Control::Retry`](https://github.com/codesections/_/blob/main/lib/Control/Retry/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Control/Retry/Retry.rakumod)) -
    `&retry` runs a block again, after a growing delay, when it fails.
  * [`Function::Memoize`](https://github.com/codesections/_/blob/main/lib/Function/Memoize/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Function/Memoize/Memoize.rakumod)) -
    `&memoize` remembers the results of a slow function.
  * [`Pattern::Match`](https://github.com/codesections/_/blob/main/lib/Pattern/Match/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Pattern/Match/Match.rakumod)) -
    `&choose` pattern matches with the full destructuring of Raku's signatures.
  * [`Self::Recursion`](https://github.com/codesections/_/blob/main/lib/Self/Recursion/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Self/Recursion/Recursion.rakumod)) -
    `&_` is a short alias for `&?ROUTINE`, for anonymous self-recursion.

**Debugging**

  * [`Print::Dbg`](https://github.com/codesections/_/blob/main/lib/Print/Dbg/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Print/Dbg/Dbg.rakumod)) -
    `&dbg` prints an expression and returns it: better print-line debugging than `.raku` or `dd`.

**Testing** (imported with `use _ :Test`)

  * [`Test::Doctest::Markdown`](https://github.com/codesections/_/blob/main/lib/Test/Doctest/Markdown/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Test/Doctest/Markdown/Markdown.rakumod)) -
    `&doctest` tests the Raku code blocks in a `README` or other Markdown file and, optionally,
    compares their output to `# OUTPUT: «…»` comments.
  * [`Test::Fluent`](https://github.com/codesections/_/blob/main/lib/Test/Fluent/README.md)
    ([src](https://github.com/codesections/_/blob/main/lib/Test/Fluent/Fluent.rakumod)) -
    `.is` and `.isn't` turn blocks into fluent [tests](https://docs.raku.org/type/Test), described in `#|` comments.

## Contributing

You would be welcome to contribute to `_`'s development; you can help in any of the following ways:

  * by opening an issue
    - to report a section of the documentation that you found unclear
    - to report a bug in an existing sub-package
    - to suggest a feature for an existing sub-package
    - to suggest a new sub-package
    - to discuss future plans for `_`/any of the
      [questions from the announcement
      post](https://raku-advent.blog/unix_philosophy_without_leftpad_part2#future_plans)
  * by opening a pull request
    - to improve the documentation
    - to add tests for an existing sub-package
    - to fix a bug
    - to add a feature for a sub-package
    - to add a new sub-package

  (For the last two, it'd probably be a good idea to mention your idea in an issue first; that's not
  a requirement, but it might prevent you from spending time on a feature that isn't a great fit for
  `_`).

  To run the tests, type `raku t/run-all.raku`; it needs nothing but Raku itself.  You can also name the
  files or directories that you care about (`raku t/run-all.raku t/TextWrap`), which is much faster.
  When something fails, the last line is the command that runs just the failed files again.

  All `_` contributors agree to abide by the [Raku Code of
  Conduct](https://github.com/Raku-Steering-Council/Papers/blob/main/papers/Raku_Code_of_Conduct.md).

## Security

Please report security issues privately, as described in
[SECURITY.md](https://github.com/codesections/_/blob/main/SECURITY.md).

## Roadmap

My initial goal for `_` is to get it to a 1.0.0/stable release as soon as possible in order to
provide guarantees regarding backwards compatibility.  To that end, my priority is to decide what
`_`'s overall approach to versioning will be and to implement that system. The [announcement blog
post](https://raku-advent.blog/unix_philosophy_without_leftpad_part2#versioning) has additional
details about the versioning considerations.

Once `_` has a stable release, the plan is to focus on growing `_` to address other needs in the
Raku ecosystem.
