# _::Test::Doctest::Markdown

Provides `&doctest`, which tests the Raku code contained in a Markdown file (typically a README).
`&doctest`'s primary purpose is to run examples in READMEs and other documentation to ensure that
all examples compile and run – nothing’s worse than broken examples!  A whole test file can be as
short as this:

```
use _ :Test;
plan 1;
doctest 'README.md'.IO;
```

Note the `.IO`: a `Str` is taken as the Markdown itself.

`&doctest` scans the Markdown file for any [fenced code
blocks](https://spec.commonmark.org/0.30/#fenced-code-blocks) whose [info
string](https://spec.commonmark.org/0.30/#info-string) starts with the word `raku` and tests the
code in each block.  Each of these blocks is one test, so `plan` accordingly.  Markdown without any
of them fails.

If the code block has `OUTPUT` comments, as in `say 6 × 7;  # OUTPUT: «42␤»`, `&doctest` captures
the code’s output (standard error included) and tests it against the expected output (in which a `␤`
stands for a newline); if the code block doesn’t have `OUTPUT` comments, `&doctest` tests whether
the code runs without an error.

Each expected text has to match whole lines, in order.  Other lines can come between them, so you
needn't document everything that a block prints.  An empty `# OUTPUT: «»` says that nothing is
printed there.  A near miss, such as `# Output: «42»` or `# OUTPUT: 42`, fails the test rather than
being ignored.

Each block runs as a program of its own, so it needs its own `use` lines, and one that doesn't
compile fails only its own test.  It finds the modules that the test file finds: to test the README
of a module you haven't installed, run `raku -I. t/readme.rakutest`.  If a block declares a `MAIN`,
that `MAIN` is compiled but not called.

`&doctest` also supports adding configuration info by preceding the code block with a
`<!-- doctest -->` comment; currently, the only config option is `hidden`, which provides setup code
that’s run as part of the test without being displayed in the rendered Markdown file.

````markdown
<!-- doctest hidden => 'my $name = "Camelia";' -->
```raku
say "Hello, $name!" # OUTPUT: «Hello, Camelia!»
```
````

In the future, this will likely include more options, such as expecting tests to fail.
