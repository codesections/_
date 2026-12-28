# _::Control::Retry

Provides a `retry` function that runs a block and, if the block fails, waits a moment and runs it
again.  It's meant for the things that sometimes fail for no fault of yours: a network request, a
locked file, a service that's still starting.

<!-- doctest hidden => 'sub fetch($url) { state $calls = 0; die "timeout" if ++$calls < 3; "contents of $url" }; my $url = "example.com";' -->
```raku
use _ <&retry>;

my $page = retry { fetch $url }, :delay(.1);   # up to 3 runs, with waits of .1 and .2 seconds
say $page; # OUTPUT: «contents of example.com»
```

`&retry` returns the block's value.  A block fails if it throws an exception or if its value is a
`Failure`; any other value is a success, even an undefined one.  When the last run fails too,
`&retry` throws that run's exception.

**Use `die`, not `fail`, in the block itself.**  A block isn't a routine, so `fail` and `return`
leave the routine _around_ it, and nothing is retried.  (`next` and `last` leave your loop in the
same way.)  A function that the block calls can `fail` as usual.

## Options

| Option       | Default     | Meaning                                                                |
|--------------|-------------|------------------------------------------------------------------------|
| `:attempts`  | `3`         | the most times to run the block, counting the first; can be `∞`        |
| `:delay`     | `1`         | seconds to wait before the second run                                  |
| `:backoff`   | `2`         | what to multiply the wait by after each run; `1` keeps it constant     |
| `:max-delay` | `∞`         | the longest wait, in seconds                                           |
| `:on`        | `Exception` | which exceptions to retry; any other is thrown at once                 |

So, by default, a block that keeps failing runs three times, with waits of 1 and 2 seconds.

`:on` is usually a type, such as `:on(X::IO)`, but it can be anything that you can smartmatch an
exception against.  A regex matches the exception's message:

```raku
use _ <&retry>;

my $runs = 0;
try retry { $runs++; die 'disk on fire' }, :on(/timeout/);
say "$runs run: $!.message()"; # OUTPUT: «1 run: disk on fire»
```

If you give the block a parameter, it gets the number of the attempt, starting from 1:

```raku
use _ <&retry>;

say retry -> $n { $n < 3 ?? die("no luck") !! "attempt $n worked" }, :delay(.01);
# OUTPUT: «attempt 3 worked»
```

If the block returns a lazy `Seq`, such as the result of `.map`, the `Seq`'s code runs only after
`&retry` has returned, too late to be retried.  End such a block with `.eager`.
