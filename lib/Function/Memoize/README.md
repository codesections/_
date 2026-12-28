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

## Which calls are the same

  * Types count: `1`, `"1"`, `1.0` and `<1>` are four different arguments.
  * Named arguments count, but their order doesn't.
  * Arrays, lists, hashes, sets, pairs, `Buf`s and junctions are compared by type and by their
    contents _at the time of the call_, at any depth.  So after you `push` to an array, it's a new
    argument.  The order of a hash's keys is ignored.  Attributes that a subclass or a mixin adds to one of them count too:
    `[1, 2] but Unit('m')` isn't `[1, 2] but Unit('km')`.
  * An array in a `$` variable is different from one in an `@` variable, since a function with a
    slurpy parameter can tell them apart.
  * Any other object is compared with `===`.  For most classes that means that only the very same
    object matches, even if its attributes have changed since.  Two equal `IO::Path`s don't match
    either; pass strings instead.  And since `===` ignores what's mixed in to a number or a string,
    so does the cache: `5 but Unit('m')` gets the result of `5 but Unit('km')`.

```raku
use _ <&memoize>;

my $runs   = 0;
my &total  = memoize -> @numbers { $runs++; @numbers.sum };
my @scores = 1, 2;
total @scores;
total @scores;
@scores.push: 3;
say "{total @scores} after $runs runs"; # OUTPUT: «6 after 2 runs»
```

A lazy array can't be compared by its contents, so passing one is an error; and an array that
contains itself, directly or through an attribute, never finishes.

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
  * If the function returns a `Seq` (or a `HyperSeq` or `RaceSeq`, from `.hyper` or `.race`), you get
    a `List`, which can be read more than once.  It's computed in full unless the `Seq` says that
    it's lazy (`.is-lazy`).
  * You can call a memoized function from several threads.  Threads that ask for the same new
    result at the same moment may each compute it, but they all get the one that was stored first.
  * The new function accepts any arguments and passes them on, so it doesn't have the original's
    `.signature` or `.arity`.  Don't pass it where those matter, such as a two-argument comparison
    for `sort`.

## Alternatives

Raku has an experimental `is cached` trait, and Elizabeth Mattijsen's
[Memoize](https://raku.land/zef:lizmat/Memoize) and
[Sub::Memoized](https://raku.land/zef:lizmat/Sub::Memoized) offer more than this sub-package does; if
you need their features, use them.  `&memoize` is for when you'd rather have something small: it's
a page of code that you can read, it wraps any `Callable` (including one that you didn't write), and
it needs no pragma.
