# _::Self::Recursion

Provides the variable `&_` as a shorter alias for `&?ROUTINE`, which allows for more concise
anonymous recursion.  For example, you can define a naive Fibonacci function as

```raku
use _ <&_>;
sub fib(UInt $n) { $n == 0|1  ?? $n !! &_($n-1) + &_($n-2) }
say fib(5);           # OUTPUT: «5»
say (^11).map(&fib);  # OUTPUT: «(0 1 1 2 3 5 8 13 21 34 55)»
```

Using `&_` has the same main advantages as using `&?ROUTINE` – namely that it clearly expresses the
intent to self-recurse, you don't need to change the name if you rename `fib`, and it can be used in
an anonymous function.  The only advantage `&_` provides over `&?ROUTINE` is a shorter name (well,
and that it completes the pattern created by [`$_`, `@_`, and
`%_`](https://docs.raku.org/language/functions#Automatic_signatures)).

<!--doctest hidden => 'use _;' -->
```raku
# The greatest common divisor
say (sub ($a, $b) { $b ?? &_($b, $a % $b) !! $a })(84, 36);  # OUTPUT: «12»
```

Inside a `for` or a `map`, `&_` is still the routine around it, just like `&?ROUTINE`:

<!--doctest hidden => 'use _;' -->
```raku
sub total($tree) { $tree ~~ Int ?? $tree !! $tree.map({ &_($_) }).sum }
say total([1, [2, [3, 4]], 5]);  # OUTPUT: «15»
```

In a method, pass the invocant as the first argument: `&_(self, …)`.  Outside of any routine, `&_`
also works in a pointy block.

In a `multi`, `&_` is the `proto`, so that a recursive call can reach every candidate.  You have to
write that `proto` out, with the body `{{*}}`:

<!--doctest hidden => 'use _;' -->
```raku
proto fact(|)  {{*}}
multi fact(0)  { 1 }
multi fact($n) { $n × &_($n-1) }
say fact(5);  # OUTPUT: «120»
```

Please note that (as the lack of a `?` in its name indicates) `&_` is a run-time construct rather
than a compile-time one and is thus slower than `&?ROUTINE`, especially in deeply recursive calls to
a simple function, such as `fib` from above.  Once Raku has stable support for Raku-AST-based
macros, I plan to add a `&?_` variable.  Until that time, you should avoid using `&_` in
performance-critical code.