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
`_` is currently beta software and does **not promise backwards compatibility**.

For more information about `_`'s goals and plans, please see the [announcement blog
post](https://raku-advent.blog/unix_philosophy_without_leftpad_part2).

## Installation

Install `_` with

```sh
zef install '_:auth<zef:codesections>'
```

(The quotes keep the shell from reading `<` and `>` as redirections.)

`_` needs Rakudo 2022.07 or later: its tests run on that version, on one in between, and on the latest.

## Usage

To use `_`, you can import all of `_`'s non-test functions with `use _`, all of its test functions
with `use _ :Test`, or both sets with `use _ :ALL`. This style of importing is intended for
prototyping/experimentation when you are not sure which `_` functions you may use.

Alternatively, you can selectively import exported functions (or other symbols) by passing their
name to the `use _` statement.  For example, here's how you could import the `&dbg` function from
the `Print::Dbg` sub-package and the `&wrap-words` function from the `Text::Wrap` sub-package using
a fully-qualified use statement:

```raku
use _:ver<0.0.3>:auth<zef:codesections> <&dbg &wrap-words>;
```

This style of imports is intended for later in the development process/when you want to pin to an
exact `_` version and ensure that `_` does not cause unexpected name clashes.

## sub-packages

`_` includes the following sub-packages.  You can find more information about each one in
the `README` file in its directory.

  * `Control::Retry` - provides a `retry` function that runs a block again (after a growing delay) when it fails.
    [README](https://github.com/codesections/_/blob/main/lib/Control/Retry/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Control/Retry/Retry.rakumod)

  * `File::Atomic` - provides a `spurt-atomically` function that replaces a file's contents in one step, so that
    no reader (and no crash of your program) ever finds the file half-written.
    [README](https://github.com/codesections/_/blob/main/lib/File/Atomic/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/File/Atomic/Atomic.rakumod)

  * `File::Temporary` - provides a `with-tempdir` function that gives a block a new, private directory and removes
    it (with all that's in it) when the block ends.
    [README](https://github.com/codesections/_/blob/main/lib/File/Temporary/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/File/Temporary/Temporary.rakumod)

  * `File::Walk` - provides a `find-files` function that lists the files in a directory and all those below it.
    [README](https://github.com/codesections/_/blob/main/lib/File/Walk/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/File/Walk/Walk.rakumod)

  * `Function::Memoize` - provides a `memoize` function that remembers the results of a slow function.
    [README](https://github.com/codesections/_/blob/main/lib/Function/Memoize/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Function/Memoize/Memoize.rakumod)

  * `Hash::Layers` - provides a `merge-hashes` function that merges nested hashes, such as defaults and settings.
    [README](https://github.com/codesections/_/blob/main/lib/Hash/Layers/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Hash/Layers/Layers.rakumod)

  * `List::Adjacent` - provides a `group-adjacent` function that splits a list into runs of neighbors with the same key.
    [README](https://github.com/codesections/_/blob/main/lib/List/Adjacent/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/List/Adjacent/Adjacent.rakumod)

  * `Pattern::Match` - pattern match with Raku's full destructuring from signature
    binding. [README](https://github.com/codesections/_/blob/main/lib/Pattern/Match/README.md); [src](https://github.com/codesections/_/blob/main/lib/Pattern/Match/Match.rakumod)

  * `Print::Dbg` - better print-line debugging than `.raku` or
    `dd`. [README](https://github.com/codesections/_/blob/main/lib/Print/Dbg/README.md); [src](https://github.com/codesections/_/blob/main/lib/Print/Dbg/Dbg.rakumod)

  * `Proc::Output` - provides an `output-of` function that runs a command and returns its output, or throws if
    the command fails.
    [README](https://github.com/codesections/_/blob/main/lib/Proc/Output/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Proc/Output/Output.rakumod)

  * `Self::Recursion` - provides `&_` as an alias for `&?ROUTINE` for anonymous self-recursion.
    [README](https://github.com/codesections/_/blob/main/lib/Self/Recursion/README.md); [src](https://github.com/codesections/_/blob/main/lib/Self/Recursion/Recursion.rakumod)

  * `Text::Align` - provides an `align-columns` function that lines text up in left-, right-, or center-justified
    columns.
    [README](https://github.com/codesections/_/blob/main/lib/Text/Align/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Text/Align/Align.rakumod)

  * `Text::Paragraphs` - provides a `paragraphs` function similar to
    [`lines`](https://docs.raku.org/routine/lines) except that it breaks text up into paragraphs
    rather than lines. [README](https://github.com/codesections/_/blob/main/lib/Text/Paragraphs/README.md); [src](https://github.com/codesections/_/blob/main/lib/Text/Paragraphs/Paragraphs.rakumod)

  * `Text::Suggest` - provides a `did-you-mean` function that finds the closest matches for a misspelled word
    (a better alternative to Rakudo's private `StrDistance`).
    [README](https://github.com/codesections/_/blob/main/lib/Text/Suggest/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Text/Suggest/Suggest.rakumod)

  * `Text::Wrap` - provides a `wrap-words` function that wraps text to a specified line length (a
    better alternative to Rakudo's private `naive-word-wrapper`). [README](https://github.com/codesections/_/blob/main/lib/Text/Wrap/README.md);
    [src](https://github.com/codesections/_/blob/main/lib/Text/Wrap/Wrap.rakumod)

  * `Test::Doctest::Markdown` - tests Raku code blocks from `README`s or other markdown files and,
    optionally, compares their output to `# OUTPUT: «…»`
    comments. [README](https://github.com/codesections/_/blob/main/lib/Test/Doctest/Markdown/README.md); [src](https://github.com/codesections/_/blob/main/lib/Test/Doctest/Markdown/Markdown.rakumod)

  * `Test::Fluent` - A thin wrapper over [Test](https://docs.raku.org/type/Test) that lets you
    describe tests in [declarator
    comments](https://docs.raku.org/language/pod#index-entry-declarator_blocks_#=) (`#|`) and to
    more fluently chain test methods. [README](https://github.com/codesections/_/blob/main/lib/Test/Fluent/README.md); [src](https://github.com/codesections/_/blob/main/lib/Test/Fluent/Fluent.rakumod)

## Contributing

You would be welcome to contribute to `_`'s development; you can help in any of the following ways:

  * by opening an issue
    - to report a section of the documentation that you found unclear
    - to report a bug in an existing sub-package
    - to suggest a feature for an existing sub-package
    - to suggest a new sub-package
    - to discuss future plans for `_`/and of the
      [questions from the announcement
      post](https://raku-advent.blog/unix_philosophy_without_leftpad_part2#future_plans)
  * by opening a pull request
    - to improve the documentation
    - to add tests for an exiting sub-package
    - to fix a bug
    - to add a feature for a sub-package
    - to add a new sub-package

  (For the last two, it'd probably be a good idea to mention your idea in an issue first; that's not
  a requirement, but it might prevent you spending time of a feature that isn't a great fit for `_`).

  All `_` contributors agree to abide by the [Raku Code of
  Conduct](https://raku.github.io/Raku-Steering-Council/papers/CoC).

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
