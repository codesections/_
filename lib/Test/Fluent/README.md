# _::Test::Fluent

Provides a thin wrapper over the Core
[`Test`](https://docs.raku.org/type/Test) module that lets you write tests in a more fluent style
inspired by the [Fluent Assertions](https://fluentassertions.com/) (.NET’s) and
[Chai](https://www.chaijs.com/) (JS) packages.  Additionally, `Test::Fluent` lets you set the
descriptions for these tests in doc comments ([declarator
blocks](https://docs.raku.org/language/pod#index-entry-declarator_blocks_#=)) rather than as a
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

Specifically, `Test::Fluent` works by
[augmenting](https://docs.raku.org/language/typesystem#Augmenting_a_class) `Block`s with two
new methods.  (Note: in general, augmenting a built-in class is a very bad idea.  But doing so in
test code is significantly less likely to cause conflicts – I advise against using this approach
in non-test code).

The primary method that `Test::Fluent` adds is `.is`.  `.is` begins a test chain, letting you use
all of the test methods described below.  Once in the test chain, you can use the `.not` method to
invert the result of a test (i.e., results that would have passed now fail; those that would have
failed now pass).  The other method `Test::Fluent` adds to `Block`s is `.isn't`, which is simply a
contraction of `.is.not`.

Import `Test::Fluent` with `use _ :Test`.  That also provides the functions from the core `Test`
module that do not logically belong in a test chain: `&plan`, `&done-testing`, `&subtest`, `&diag`,
`&todo`, `&skip`, `&skip-rest`, `&pass`, `&flunk`, `&bail-out`, `&use-ok`, `&eval-dies-ok`, and
`&eval-lives-ok`.  You can `use Test` in the same file if you want the rest of its functions too.

## Provided methods

`Test::Fluent` provides the following methods for use in a test chain:

* `.not`            - inverts the meaning of the test result
* `.true`           - is the result true?
* `.ok`             - synonym for `.true`
* `.eq($expected)`  - is the result `eq` to (that is, the same `Str` as) the argument?
* `.like(/regex/)`  - does the result match the `Regex`?
* `.eqv($expected)` - is the result `eqv` to the argument?  (As with `is-deeply`, a `Seq` counts as a `List`)
* `.deeply($expected)` - synonym for `.eqv`
* `.cmp($op, $expected)` - does the comparison hold?  `$op` is the name of a built-in operator (`'<'`)
  or any function of two arguments (`&[<]`); pass an operator of your own as a function
* `.approx($expected)` - is the result approximately equal to the number?  Takes the same `:abs-tol`
  and `:rel-tol` as `is-approx`
* `.isa(Type)`      - is the result of that type (or, given a `Str`, of a class with that name)?
* `.does(Role)`     - does the result do that role?  (Takes the role itself, not its name)
* `.can('name')`    - does the result have a method with that name?
* `.dies`           - does the block throw an exception?
* `.lives`          - does the block run without throwing one?  (As with `lives-ok`, returning a
  `Failure` counts as throwing)
* `.throws(X::Type, …)` - does the block throw an exception of that type (by default, of any)?  Takes
  the same named matchers as `throws-like`
* `.fails(X::Type, …)`  - does the block return a `Failure` with an exception of that type (by default,
  of any)?  Takes the same named matchers as `fails-like`

`.is($expected)` and `.isn't($expected)` are short for `.is.eq($expected)` and `.isn't.eq($expected)`.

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
{ 'seven'.Int.sink }.is.throws: X::Str::Numeric, :source('seven');
{ +'seven' }.is.fails(X::Str::Numeric);
{ +'7' }.is.lives;
```

A test without a `#|` comment is described by its chain.  The output of the code above includes, for
example, `ok 3 - is.cmp("<", 10)`.  Describe a test with a `#|` comment if its expected value is
large, since the whole value would otherwise be in the output.

Some details to be aware of:

* The block runs when the chain reaches its last method, once.  An exception that it throws ends
  the test file, as it would with `Test`, unless that method is `.dies`, `.lives`, `.throws` or
  `.fails`.
* `.not` throws an exception in front of `.approx`, `.throws` and `.fails`.  `Test` has no opposite of
  these, and "doesn't throw `X::Foo`" could mean that the block lives or that it throws something
  else.  Write `.isn't.cmp('≅', …)` (which compares within `$*TOLERANCE`, by default much stricter than
  `.approx`), `.is.lives` or `.isn't.isa(Failure)`.
* A named argument that a method does not take is an error.  To expect a `Pair`, put it in parentheses:
  `{ $pair }.is((a => 1))`.
* Raku reads `{ %hash }` and `{ a => 1 }` as a `Hash`, not as a `Block`.  Begin the block with a
  semicolon to test one: `{; %hash }.is.eqv(%expected)`.
