# _::Function::Memoize

Provides a `memoize` function that takes a function and returns one that remembers its results:
calling it again with the same arguments returns the earlier result instead of computing it again.

```raku
use _ <&memoize>;

my &slow-square = -> $n { say "computing $n²"; $n × $n };
my &square      = memoize &slow-square;

say square 12;
say square 12;
# OUTPUT: «computing 12²␤144␤144»
```

A recursive function profits from its own cache if it calls itself through the memoized variable:

```raku
use _ <&memoize>;

my &fib = memoize -> $n { $n < 2 ?? $n !! fib($n - 1) + fib($n - 2) };
say fib 90; # OUTPUT: «2880067194370816120»
```

**Only memoize pure functions**: ones whose result depends on nothing but their arguments and that
have no side effects you'd miss.  Every caller gets the _same_ result object, so don't modify an
array or hash that a memoized function returned.

## Which arguments are the same

  * Types count: `1`, `"1"` and `<1>` are three different arguments.  So a number from the command
    line, which is an `IntStr`, doesn't match the same `Int`.
  * Arrays, hashes and the other core collections are compared by their type and contents.
    That takes time on every call, about a second for an array of 100,000 numbers, so
    memoizing a fast function of a big array makes it slower.
  * **A `Seq`, such as the result of `.map`, never matches another**, so each call computes its
    result again and adds to the cache.  Pass a `List` instead: `total @prices.map(* × 2).List`.
  * An object of your own class matches only itself, even if its attributes have changed since:
    you'd get the old result.  Two equal `IO::Path`s don't match either; pass strings.
  * Anything mixed in to a number or a string is ignored: `5 but Unit('m')` gets the result of
    `5 but Unit('km')`.

## Limiting the cache

By default, the cache grows without limit.  With `:max-size`, it holds at most that many results and
makes room for a new one by dropping the one that was stored first (_not_ the least recently used):

```raku
use _ <&memoize>;

my &shout = memoize { print "($_) "; .uc }, :max-size(2);
shout $_ for <a b a c a>; # OUTPUT: «(a) (b) (c) (a) »
```

## Good to know

  * Exceptions aren't remembered, and neither is a returned `Failure`: the next call tries again.
  * If the function returns a `Seq`, you get a `List`, so that it can be read again.
  * It's safe to call a memoized function from several threads, though two of them may compute the
    same new result at once.
  * The new function doesn't have the original's `.signature` or `.arity`, so you can't use it as,
    say, a two-argument comparison for `sort`.

## Alternatives

Raku has an experimental `is cached` trait, and Elizabeth Mattijsen's
[Memoize](https://raku.land/zef:lizmat/Memoize) and
[Sub::Memoized](https://raku.land/zef:lizmat/Sub::Memoized) offer more than this sub-package does;
if you need their features, use them.  `&memoize` is for when you'd rather have something small that
wraps any `Callable` and needs no pragma.
