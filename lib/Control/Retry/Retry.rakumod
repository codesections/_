unit module Control::Retry;

my subset PositiveIntOrInf of Real where { $_ ≥ 1 and $_ ~~ Int | ∞ }
my subset NonNegative      of Real where * ≥ 0;
my subset Finite           of NonNegative where * < ∞;   # since 0 × ∞ is NaN

our sub retry(&block, PositiveIntOrInf :$attempts  = 3,
                      NonNegative      :$delay     = 1,   # seconds
                      Finite           :$backoff   = 2,
                      NonNegative      :$max-delay = ∞,
                      Mu               :$on        = Exception) is export {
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
