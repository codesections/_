# Self::Recursion

Provides the variable `&_` as a shorter alias for `&?ROUTINE`, which allows for more concise
anonymous recursion.  For example, you can define a naive Fibonacci function as

<!--doctest hidden => 'use _;' -->
```raku
sub fib(UInt $n) { $n == 0|1  ?? $n !! &_($n-1) + &_($n-2) }
say fib(5);           # OUTPUT: «5»
say (^11).map(&fib);  # OUTPUT: «(0 1 1 2 3 5 8 13 21 34 55)»
```

Using `&_` has the same main advantages as using `&?ROUTINE` – namely that it clearly expresses the
intent to self-recurse, you don't need to change the name if you rename `fib`, and it can be used in
an anonymous function.  The only advantage `&_` provides over `&?ROUTINE` is a shorter name (well,
and that it completes the pattern created by [`$_`, `@_`, and
`%_`](https://docs.raku.org/language/functions#index-entry-@__)).

<!--doctest hidden => 'use _;' -->
```raku
say (sub (UInt $n) { $n == 0|1  ?? $n !! &_($n-1) + &_($n-2) })(5);  # OUTPUT: «5»
```

Like `&?ROUTINE`, `&_` in a block means the routine around that block, so you can use it inside a
`for` or a `map`.  (Outside of any routine, `&_` is the closest block that requires an argument, such as
`-> $n { … }`.)  In a method, pass the invocant on as the first argument: `&_(self, …)`.

<!--doctest hidden => 'use _;' -->
```raku
sub total($tree) { $tree ~~ Int ?? $tree !! $tree.map({ &_($_) }).sum }
say total([1, [2, [3, 4]], 5]);  # OUTPUT: «15»
```

In a `multi`, `&_` is the `proto`, so that a recursive call can reach every candidate.  This needs a
`proto` with a body of its own, `{{*}}`; with any other, or none, `&_` throws an
`X::_::Unsupported` exception.

<!--doctest hidden => 'use _;' -->
```raku
proto fact(|)  {{*}}
multi fact(0)  { 1 }
multi fact($n) { $n × &_($n-1) }
say fact(5);  # OUTPUT: «120»
```

Please note that (as the lack of a `?` in its name indicates) `&_` is a run-time construct rather
than a compile-time one and is thus slower than `&?ROUTINE`: about five times slower for a simple
function such as `fib` from above, where the call itself is most of the work.  Once Raku has stable
support for Raku-AST-based macros, I plan to add a `&?_` variable.  Until that time, you should avoid
using `&_` in performance-critical code.
