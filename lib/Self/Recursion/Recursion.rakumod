unit module Self::Recursion;
use nqp;

class X::_::Unsupported is Exception is export {
    has Str $.multi is required;

    method message { "Sorry, \&_ doesn't currently work in the multi '$.multi', which has no proto\n"
                     ~"(or an onlystar one).  Either call it by name instead, or add a proto with " ~ '{{*}}' }
}

#| The routine that lexically encloses the call (or, outside of any routine, the closest block that requires
#| an argument – and thus not the block of an `if`)
our sub term:<&_> is export {
    # Only nqp can walk outwards through the enclosing blocks: `callframe` walks through the callers
    # (These are $variables because a &variable could not be rebound before Rakudo 2026.09)
    my $scope   := nqp::ctxcaller(nqp::ctx);
    my $calling := nqp::getcodeobj(nqp::ctxcode($scope));
    my $fn      := $calling;
    my $block;
    until $fn ~~ Routine or nqp::isnull($scope := nqp::ctxouter($scope)) {
        $block //= $fn if $fn ~~ Block and $fn.arity;   # (A scope that isn't a block has no code object)
        $fn := nqp::getcodeobj(nqp::ctxcode($scope)) }

    if    $fn !~~ Routine          { $block // $calling }
    elsif not $fn.multi            { $fn }
    elsif $fn.dispatcher.onlystar  { die X::_::Unsupported.new: :multi($fn.name) }
    else                           { $fn.dispatcher }
}
