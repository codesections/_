# _::Test::Doctest::Markdown

Provide `&doctest` that tests Raku code contained in a Markdown file (typically a README)
`&doctest`'s primary purpose is to run examples in READMEs and other documentation to ensure that
all examples compile and run – nothing’s worse than broken examples!

`&doctest` scans the Markdown file for any [fenced code
blocks](https://spec.commonmark.org/0.30/#fenced-code-blocks) with 'raku' in their [info
string](https://spec.commonmark.org/0.30/#info-string) and tests the code in each block.

If the code block has `# OUTPUT: «…»` comments, `&doctest` captures the code’s output and tests it
against the expected output (in which a `␤` stands for a newline); if the code block doesn’t have
`OUTPUT` comments, `&doctest` tests whether the code runs without an error.  Either way, each block
is one test, and its description says which line of the file the block starts on.

Each code block runs as a program of its own.  Thus a block that doesn't compile (or that calls
`exit`) fails its own test and no other, two blocks can declare the same class, and a block that
begins with `use v6.e.PREVIEW;` runs as 6.e.  A block finds the modules that the test file finds: with
`raku -I. t/readme.rakutest`, that includes the ones you're documenting.  If a block declares a `MAIN`,
that `MAIN` is compiled but not called.

`&doctest` also supports adding configuration info by preceding the code block with a
`<!-- doctest -->` comment; currently, the only config option is `hidden`, which provides setup code
that’s run as part of the test without being displayed in the rendered Markdown file:

````markdown
<!-- doctest hidden => 'my $name = "Camelia";' -->
```raku
say "Hello, $name!" # OUTPUT: «Hello, Camelia!»
```
````

In the future, this will likely include more options, such as expecting tests to fail.
