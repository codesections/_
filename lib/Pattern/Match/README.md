# _::Pattern::Match

This package provides the `&choose` function, which allows pattern-matching using Raku's [signature
destructuring](https://docs.raku.org/language/signatures#Destructuring_arguments) as a more-powerful
alternative to smartmatch's [partial pattern
matching](https://docs.raku.org/language/syntax#Signature_literals). `&choose` takes a list of
blocks and runs the first block with a signature that matches the current
[topic](https://docs.raku.org/language/variables#The_$__variable).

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
use _ <&choose>;
for (:add(1, 5), :sub(9, 8), :mult(7, 7)) {
    choose -> :$add  ($a, $b) { say "$a + $b is {$a+$b}" },
           -> :$sub  ($a, $b) { say "$a - $b is {$a-$b}" },
           -> :$mult ($a, $b) { say "$a × $b is {$a×$b}" },
           -> |cap            { die "Unknown op: " ~cap.raku }
}
# OUTPUT: «1 + 5 is 6␤9 - 8 is 1␤7 × 7 is 49␤»
```

`&choose` can work especially well with [formal
parameters](https://docs.raku.org/language/variables#The_:_twigil) and [automatic
signatures](https://docs.raku.org/language/functions#Automatic_signatures).  Using those features, you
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

The last block uses `%_` rather than `@_` because a `Pair` matches as a _named_ argument.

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

This catches only the clear cases: it won't notice, for example, that `-> $ where 400..500` shadows
`-> 404`.

`&choose` will also throw an error if the topic does not match any of the cases.  If you want to
allow non-matching input, you can set a default pattern with `-> |` (as in the prior example).

When you provide conditions for `&choose`, you are passing a list of `Block`s to a function.  This
means that, unlike `when` blocks, the conditional blocks must use [list
syntax](https://docs.raku.org/language/list#Literal_lists) – that is, in the examples above, the
**trailing commas are required** (except after the last block).  If you forget one at the end of a
line, `&choose` never sees the blocks below it, and the next one may run as an ordinary block.  An
error that lists fewer branches than you wrote usually means a missing comma.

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
`:on` named parameter.  Either way, `&choose` returns the value of the block it ran.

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

## How the topic becomes arguments

`&choose` calls the block with the topic's elements as its arguments, so `-> $a, $b` matches `(1, 2)`
but `-> @list` does not; to match a list as a whole, use `-> *@list`.  A `Range` such as `1..3`
counts as a list, but a lazy list (such as `1..*`) is one argument.  A `Pair` (even one in a list) or
a hash supplies named arguments, and any other value is one positional argument.

Named arguments follow the same rules as in any other call.  `-> :$a` doesn't match
`{a => 1, b => 2}`, because nothing accepts `b`; add `*%` to allow other keys.  And because named
parameters are optional, `-> :$a` does match an empty hash; write `:$a!` to require one.

If a `where` clause or a destructuring throws an exception, that counts as not matching, and
`&choose` silently goes on to the next block.

## A side effect of importing `&choose`

Rakudo may optimize away a `$_` that your code never mentions – and in `for @ops { choose … }`, only
`&choose` uses the `$_`.  It would then silently match against a `$_` from _outside_ the `for`.  To
prevent that, importing `&choose` (a plain `use _` does so too) into a file that mentions `choose`
turns this optimization off for all code compiled from then on.  A tight loop can then take three
times as long.

This doesn't happen if you load `&choose` with `require`, with `need` and `import`, or through a
module that re-exports it (unless that module calls `Pattern::Match::keep-topics` in its
`sub EXPORT`).  In those cases, pass the topic yourself, with `:on($_)`.  Before Rakudo 2026.09, you
also have to do that if the blocks aren't written in place, as in `choose :on($_), |@blocks`; if you
forget, `&choose` throws.
