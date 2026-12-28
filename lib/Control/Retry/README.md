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

`&retry` returns the block's value.  A block fails if it throws an exception or returns a `Failure`;
any other value counts as a success, including an undefined one.  When the last run fails too, its
exception is thrown unchanged, with a backtrace that leads to the original error.

## Options

| Option       | Default     | Meaning                                                            |
|--------------|-------------|--------------------------------------------------------------------|
| `:attempts`  | `3`         | the most times to run the block, counting the first; `∞` is allowed |
| `:delay`     | `1`         | seconds to wait before the second run                              |
| `:backoff`   | `2`         | what to multiply the wait by after each further failure            |
| `:max-delay` | `∞`         | the longest wait, in seconds                                       |
| `:on`        | `Exception` | which exceptions to retry; any other is thrown at once             |

`:attempts` must be a whole number (or `∞`) that's at least 1.  The others can't be negative, and
`:backoff` can't be `∞`.  For a constant wait, use `:backoff(1)`.

The exception is smartmatched against `:on`, so that can be a type, a junction of types, a regex
(which is matched against the exception's message) or a block:

```raku
use _ <&retry>;

my $runs = 0;
try retry { $runs++; die 'disk on fire' }, :on(/timeout/), :delay(.01);
say "$runs run: $!.message()"; # OUTPUT: «1 run: disk on fire»
```

A block that has a required parameter gets the number of the attempt, starting from 1:

```raku
use _ <&retry>;

say retry -> $n { $n < 3 ?? die("no luck") !! "attempt $n worked" }, :delay(.01), :backoff(1.5);
# OUTPUT: «attempt 3 worked»
```

(A block without a parameter doesn't, so `$_` inside it is still the `$_` from outside.)

## Good to know

  * `fail` and `return` written directly in the block leave the routine _around_ it, so nothing is
    retried.  Use `die` there.  A `Failure` returned by a function that the block calls is retried.
  * If the block returns a lazy `Seq`, the `Seq`'s code runs only after `&retry` has returned, too
    late to be retried.  End such a block with `.eager`.
  * `&retry` waits with `sleep`, which blocks the current thread.
  * There's no random variation in the waits.  If many clients might all retry at the same moment,
    you may want something more elaborate.
