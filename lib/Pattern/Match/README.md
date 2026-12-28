## _::Pattern::Match

This package provides the `&choose` function, which allows pattern-matching using Raku's [signature
destructuring](https://docs.raku.org/type/Signature#Destructuring_arguments) as a more-powerful
alternative to smartmatch's [partial pattern
matching](https://docs.raku.org/language/syntax#Signature_literals). `&choose` takes a list of
blocks and runs the first block with a signature that matches the current
[topic](https://docs.raku.org/language/variables#index-entry-topic_variable).

Because `&choose` uses signature destructuring, it supports binding to elements of the
sub-signature.  Thus, instead of this:

```raku
# Without Pattern::Match
for (:add(1, 5), :sub(9, 8), :mult(7, 7)) {
    when .key eq 'add' {
        say "{.value[0]} + {.value[1]} is {sum .value}" }
    when .key eq 'sub' {
        say "{.value[0]} - {.value[1]} is {[-] .value}" }
    when .key eq 'mult' {
        say "{.value[0]} × {.value[1]} is {[×] .value}" }
    default  { die "Unknown op: $_" }
}
# OUTPUT: «1 + 5 is 6␤9 - 8 is 1␤7 × 7 is 49␤»
```

You can write:

```raku
use Pattern::Match;
for (:add(1, 5), :sub(9, 8), :mult(7, 7)) {
    choose -> :$add  ($a, $b) { say "$a + $b is {$a+$b}" },
           -> :$sub  ($a, $b) { say "$a - $b is {$a-$b}" },
           -> :$mult ($a, $b) { say "$a × $b is {$a×$b}" },
           -> |cap            { die "Unknown op: " ~cap.raku }
}
# OUTPUT: «1 + 5 is 6␤9 - 8 is 1␤7 × 7 is 49␤»
```

`&choose` can work especially well with [formal
parameters](https://docs.raku.org/language/variables#index-entry-twigil_$:) and [automatic
signatures](https://docs.raku.org/language/functions#index-entry-@__).  Using those features, you
could re-write the expression above as:

<!--doctest hidden => 'use Pattern::Match;' -->
```raku
for (:add(1, 5), :sub(9, 8), :mult(7, 7)) {
    choose { say "$:add[0] + $:add[1] is {  [+] $add[*]}"  },
           { say "$:sub[0] - $:sub[1] is {  [-] $sub[*]}"  },
           { say "$:mult[0] × $:mult[1] is {[×] $mult[*]}" },
           { die "Unknown op: " ~%_                        }
}
# OUTPUT: «1 + 5 is 6␤9 - 8 is 1␤7 × 7 is 49␤»
```

(The last block uses `%_` rather than `@_` because a `Pair` matches as a _named_ argument.)

As with signatures, you can match against literals. Matches are evaluated from top to bottom (just
as with `given`/`when`), so you can place more specific cases above more general ones:

<!--doctest hidden => 'use Pattern::Match;' -->
```raku
my $today = Date.new: '2021-12-11';
say do given $today {
    choose -> $ (12 :$month, 25 :$day, |)          { "Merry Christmas!" },
           -> $ (12 :$month, :$day where 26..*, |) { "I hope you had a nice Christmas :)" },
           -> | { "Only {359 - .day-of-year} days 'till Christmas" }
    }
# OUTPUT: «Only 14 days 'till Christmas␤»
```

But if you put a more general type above specific type, it could make it impossible to match the
more specific type.  This is known as "shadowing"; `&choose` will throw an error if it detects a
shadowed case:

<!--doctest hidden => 'use Pattern::Match;' -->
```raku
given Date.new: '2021-12-11' {
    choose -> | { "Only {359 - .day-of-year} days 'till Christmas" },
           -> $ (12 :$month, 25 :$day, |) { "Merry Christmas!" };

    CATCH { when X::PatternMatch::Unreachable { say .message } }
}
# OUTPUT: «The pattern␤    ($ (Int :$month where { ... }, Int :$day where { ... }, |))␤will never be matched because it is entirely shadowed by the prior pattern␤    (|)␤»
```

This detection can't catch everything: `&choose` throws that error only when it is certain that the prior
pattern accepts everything the later one does.  In particular, it doesn't know what a `where` clause, a
coercion (`Int() $`) or a destructuring sub-signature (`$ ($a, $b)`) accepts.  So it won't tell you that
`-> $ where 400..500` shadows `-> 404`, or that you wrote `-> $ ($a, $b)` twice.

`&choose` will also throw an error if the topic does not match any of the cases.  If you want to
allow non-matching input, you can set a default pattern with `-> |` (as in the prior example).

When you provide conditions for `&choose`, you are passing a list of `Block`s to a function.  This
means that, unlike `when` blocks, the conditional blocks must use [list
syntax](https://docs.raku.org/language/list#Literal_lists) – that is, in the examples above, the
**trailing commas are required** (except after the last block).

If you don't care for the look of the `,`, Raku allows you to separate list items with `;` so
long as it's clear that the semicolon isn't ending a statement.  Here, this means using
parentheses to call `&choose`; using this syntax, the first example could be written as:

<!--doctest hidden => 'use Pattern::Match;' -->
```raku
for (:add(1, 5), :sub(9, 8), :mult(7, 7)) {
    choose( { say "$:add[0] + $:add[1] is {  [+] $add[*]}"  };
            { say "$:sub[0] - $:sub[1] is {  [-] $sub[*]}"  };
            { say "$:mult[0] × $:mult[1] is {[×] $mult[*]}" };
            { die "Unknown op: " ~%_                        })
}
# OUTPUT: «1 + 5 is 6␤9 - 8 is 1␤7 × 7 is 49␤»
```

In all of the examples above, `&choose` has matched against `$_` (the current topic), which is its
default behavior.  But if you want it to match on some other value, you can pass that value with the
`:on` named parameter.

<!--doctest hidden => 'use Pattern::Match;' -->
```raku
sub describe($response) {
    choose :on($response),
           -> 200, $body      { "Got $body" },
           -> 404, |          { "Not found" },
           -> Int $status, |  { "Unexpected status: $status" }
}
say describe (200, 'some text'); # OUTPUT: «Got some text␤»
say describe (404, '');          # OUTPUT: «Not found␤»
say describe (500, '');          # OUTPUT: «Unexpected status: 500␤»
```

### How the topic becomes arguments

`&choose` calls the block with the topic's elements as its arguments: a list supplies one positional
argument per element, a `Pair` or a hash supplies named arguments, and any other single value is one
positional argument.  (A topic that `.List` turns into several elements, such as the `Range` `1..3`, counts as
a list.)  So `-> $a, $b` matches `(1, 2)` but `-> @list` does not; to match a list as a
whole, use `-> *@list`.

Three kinds of topic can't be taken apart into elements:

  * An endless list, such as `1..*` (or any other that is lazy), is one argument.  `-> @list`, `-> $list` and
    `-> |` match it.
  * `Mu`, or an object of a class that isn't an `Any`, is one argument too.
  * With a `Junction`, `&choose` runs once for each of its values, like any function that is called with one, and
    returns a `Junction` of the results.  So with the topic `1|2`, `-> |` runs twice.

### A side effect of importing `&choose`

Since Raku 6.d, Rakudo is free to optimize away a `$_` that your code sets but never mentions – and in
`for @ops { choose … }`, only `&choose` uses the `$_`.  `&choose` would then match against the topic
_outside_ the `for`, without any error.  To prevent that, importing `&choose` (with `use Pattern::Match`,
`use _`, or `use _ <&choose>`) turns this optimization (the “lowering” of lexical variables) off for the
code that the process compiles from then on, just as the `RAKUDO_NO_LEX2LOCAL` environment variable does.
Some code may run slightly more slowly as a result.

`require` doesn't turn the optimization off, and neither does `need Pattern::Match` followed by `import
Pattern::Match`, or a module of yours that re-exports `&choose`.  Such a module
can call `Pattern::Match::keep-topics` in its `sub EXPORT`; otherwise, pass the topic yourself, with `:on($_)`.
