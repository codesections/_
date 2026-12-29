# _::Test::Fluent

Provides a thin wrapper over the Core
[`Test`](https://docs.raku.org/type/Test) module that lets you write tests in a more fluent style
inspired by the [Fluent Assertions](https://fluentassertions.com/) (.NET’s) and
[Chai](https://www.chaijs.com/) (JS) packages.  Additionally, `Test::Fluent` lets you set the
descriptions for these tests in doc comments ([declarator
blocks](https://docs.raku.org/language/pod#Declarator_blocks)) rather than as a
string:

<!-- doctest hidden => 'use Test; use _ :Test; my $str = "a b"; sub escape-str($_) { .trans(" " => "_") }; my regex invalid-chars { \s };' -->
```raku
# with Raku's Test:
unlike escape-str($str), /<invalid-chars>/,
    "Escaped strings don't contain invalid characters";

# with Test::Fluent:
#| Escaped strings don't contain invalid characters
{ escape-str($str) }.is.not.like: /<invalid-chars>/;
```

Import `Test::Fluent` with `use _ :Test`.  That also provides the functions from the core `Test`
module that do not logically belong in a test chain, such as `&plan`, `&done-testing`, `&subtest`,
`&skip` and `&todo`.  You can `use Test` in the same file if you want the rest of its functions
too.  A whole test file could look like this:

```raku
use _ :Test;
plan 8;

#| Upper-cases ASCII
{ 'foo'.uc }.is('FOO');

#| Sorts numerically
{ (10, 9, 1).sort }.is.eqv((1, 9, 10));

{ 7 }.is.cmp('<', 10);
{ 7 }.isn't.isa(Str);
{ 22 / 7 }.is.approx(π, :abs-tol(.01));

#| Refuses text that is not a number
{ 'seven'.Int.sqrt }.is.throws: X::Str::Numeric, :source('seven');
{ 'seven'.Int }.is.fails(X::Str::Numeric);
{ +'7' }.is.lives;
```

A test without a `#|` comment is described by its chain: the third one above prints
`ok 3 - is.cmp("<", 10)`.  Since comments are fixed text, a test in a loop can use `.described`
instead, anywhere in the chain before the test itself:

```raku
use _ :Test;
for 2 => 4, 3 => 9 -> (:key($n), :value($square)) {
    { $n² }.is.described("$n squared").eq($square) }
```

`Test::Fluent` works by [augmenting](https://docs.raku.org/language/typesystem#Augmenting_a_class)
`Block`s with two new methods.  (Note: in general, augmenting a built-in class is a very bad idea.
But doing so in test code is significantly less likely to cause conflicts – I advise against using
this approach in non-test code).

The primary method that `Test::Fluent` adds is `.is`.  `.is` begins a test chain, letting you use
all of the test methods described below.  Once in the test chain, you can use the `.not` method to
invert the result of a test (i.e., results that would have passed now fail; those that would have
failed now pass).  The other method `Test::Fluent` adds to `Block`s is `.isn't`, which is simply a
contraction of `.is.not`.

## Provided methods

`Test::Fluent` provides the following methods for use in a test chain:

* `.not`            - inverts the meaning of the test result
* `.described($text)` - describes the test, in place of a `#|` comment
* `.true`           - is the result true?
* `.ok`             - synonym for `.true`
* `.eq($expected)`  - is the result `eq` to the argument?  `.is($expected)` is short for
  `.is.eq($expected)`, and `.isn't($expected)` for `.isn't.eq($expected)`
* `.like(/regex/)`  - does the result match the `Regex`?
* `.eqv($expected)` - is the result `eqv` to the argument?
* `.deeply($expected)` - synonym for `.eqv`
* `.cmp('<', $expected)` - does the comparison hold?  Takes the name of a built-in operator or any
  function of two arguments
* `.approx($expected)` - is the result approximately equal to the number?  Takes the same `:abs-tol`
  and `:rel-tol` as `is-approx`
* `.isa(Type)`      - is the result of that type?
* `.does(Role)`     - does the result do that role?
* `.can('name')`    - does the result have a method with that name?
* `.dies`           - does the block throw an exception?
* `.lives`          - does the block run without throwing one?  As with `lives-ok`, returning a
  `Failure` counts as throwing
* `.throws(X::Type, …)` - does the block throw an exception of that type?  Takes the same named
  matchers as `throws-like`, but a returned `Failure` doesn't count: test that with `.fails`
* `.fails(X::Type, …)`  - does the block return a `Failure` with an exception of that type?  Takes the
  same matchers

`.not` doesn't work with `.approx`, `.throws` or `.fails`; the error says what to write instead.  A
chain without a test at its end, such as `{ 1 }.is;`, is an error too.

If the block throws, returns a `Failure` (or a `Junction` with one in it), or is left by a `next` or
`last`, it has no result.  Every test of the result then fails,
even after `.not`, and shows the exception; the rest of the file still runs.  So
`{ 'missing'.IO.d }.isn't.true` fails, because `.d` returns a `Failure` when there is no such path; if
that is what you expect, use `.fails`, or `{ so 'missing'.IO.d }`.  The one exception is
`.isa(Failure)`.

What `Test::Fluent` can't see is a `return` in the block: that leaves the routine around it, and the
test with it, without a word.  So do `next` and `last` in a test of the block itself, such as `.dies`
or `.throws`.  A `plan` notices the missing test; `done-testing` doesn't.

Two things to watch out for.  Begin the chain on the line of the block's `}`.  Raku ends a statement
at a `}` that ends a line, so a next line that begins with `.is` is called on `$_`, not on your block,
and usually dies with "No such method 'is'".

And Raku reads `{ %hash }` and `{ a => 1 }` as a `Hash`, not as a `Block`.  To test one, begin the
block with a semicolon: `{; %hash }.is.eqv(%expected)`.
