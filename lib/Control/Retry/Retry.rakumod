unit module Control::Retry;

our sub retry(&block, Real :$attempts  where { $_ ≥ 1 and $_ ~~ Int | ∞ } = 3,
                      Real :$delay     where * ≥ 0 = 1,   # seconds
                      Real :$backoff   where 0 ≤ * < ∞ = 2,   # (0 × ∞ is NaN)
                      Real :$max-delay where * ≥ 0 = ∞,
                      Mu   :$on = Exception) is export {
    # This recurses because a loop here would catch any `next` or `last` that &block meant for its caller's loop
    sub attempt($n, $wait) {
        { CATCH { default { .rethrow if $n ≥ $attempts or $_ !~~ $on }}
          my \value = &block.arity ?? block($n) !! block();
          if value ~~ Failure:D { value.handled = False;
                                  value.self }   # throws, and (unlike .exception.throw) keeps the backtrace
          return value }
        sleep $wait;
        attempt $n + 1, min($wait × $backoff, $max-delay) }

    attempt 1, min($delay, $max-delay)
}
