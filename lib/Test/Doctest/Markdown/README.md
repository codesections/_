# _::Test::Doctest::Markdown

Provide `&doctest` that tests Raku code contained in a Markdown file (typically a README)
`&doctest`'s primary purpose is to run examples in READMEs and other documentation to ensure that
all examples compile and run – nothing’s worse than broken examples!  Import it with `use _ :Test` or
`use Test::Doctest::Markdown`.

`&doctest` scans the Markdown file for any [fenced code
blocks](https://spec.commonmark.org/0.30/#fenced-code-blocks) whose [info
string](https://spec.commonmark.org/0.30/#info-string) begins with `raku` and tests the code in each
block, including blocks in lists and quotations.  A fence shown inside another code block isn't a block.

If the code block has `# OUTPUT: «…»` comments, `&doctest` captures the code’s output (standard error
included) and tests it against the expected output (in which a `␤` stands for a newline); if the code
block doesn’t have `OUTPUT` comments, `&doctest` tests whether the code runs without an error.  Either
way, each block is one test, and its description says which line of the file the block starts on.

Each expected text has to match one or more whole lines, in the order of the comments; a `␤` at its end
makes no difference.  Other lines can come before, between and after them, so you needn't document
all that a block prints.  An empty `# OUTPUT: «»` says that nothing at all is printed at that point: between
the expected texts before and after it, or by the whole block if it is the only one.  An `# OUTPUT:` without
`«…»` fails the test.

Each code block runs as a program of its own.  Thus a block that doesn't compile (or that calls
`exit`, which would leave the rest of it untested) fails its own test and no other, two blocks can declare
the same class, and a block that begins with `use v6.e.PREVIEW;` runs as 6.e.  A block finds the modules that the test file finds: with
`raku -I. t/readme.rakutest`, that includes the ones you're documenting.  If a block declares a `MAIN`,
that `MAIN` is compiled but not called.

`&doctest` also supports adding configuration info by preceding the code block with a
`<!-- doctest -->` comment; currently, the only config option is `hidden`, which provides setup code
that’s run as part of the test without being displayed in the rendered Markdown file.
The comment can have several lines; one that isn't followed by a block of Raku is a failed test.

````markdown
<!-- doctest hidden => 'my $name = "Camelia";' -->
```raku
say "Hello, $name!" # OUTPUT: «Hello, Camelia!»
```
````

In the future, this will likely include more options, such as expecting tests to fail.
