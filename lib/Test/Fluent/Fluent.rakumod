unit module Test::Fluent;
use Test;
# Not for a test chain; re-exported in _.rakumod  (BEGIN: Rakudos before 2026.09 can't look these up at run time)
BEGIN OUR::{$_} := Test::EXPORT::DEFAULT::{$_}
    for <&plan &done-testing &subtest &diag &todo &skip &skip-rest &pass &flunk &bail-out &use-ok &eval-dies-ok &eval-lives-ok>;

# `is test-assertion` has a failure reported at the caller's line; `*% ()` refuses named arguments, not ignores them
class TestBlock {
    has &.block is required;
    has ($.negated, $.description);
    method sink { die "{self!desc: '…'}: a chain without a test at its end checks nothing" }
    method not(*% ()) { self.clone: :negated(!$!negated) }
    method described(Str:D(Cool:D) $description, *% ()) { self.clone: :$description }

    method true(*% ())          is test-assertion { self!test: self!desc('true'), $!negated ?? &nok !! &ok }
    method eq(Mu \exp, *% ())   is test-assertion { self!test: self!desc('eq', exp), $!negated ?? &isnt !! &is, exp }
    method like(Mu \exp, *% ()) is test-assertion { self!test: self!desc('like', exp), $!negated ?? &unlike !! &like, exp }
    method approx(\exp, *%tolerance) is test-assertion {
        die ".not.approx is not supported: use .isn't.cmp('≅', …), which compares within \$*TOLERANCE" if $!negated;
        self!test: self!desc('approx', exp), &is-approx, exp, |%tolerance }
    method ok(*% ())              is test-assertion { self.true }
    method deeply(Mu \exp, *% ()) is test-assertion { self.eqv(exp) }
    method cmp($op, Mu \exp, *% ()) is test-assertion {
        my &op = $op ~~ Callable ?? $op !! (try "\&[$op]".EVAL)
            // die ".cmp takes a function or the name of a built-in operator, not $op.raku()";
        self!compare: &op, exp, self!desc('cmp', $op ~~ Str ?? $op !! &op.name || 'a function', exp) }
    method eqv(Mu \exp, *% ())     is test-assertion { self!compare: sub eqv(Mu \a, Mu \b) { cached(a) eqv cached(b) }, exp }
    method does(Mu:U \type, *% ()) is test-assertion { self!compare: sub does(Mu \a, Mu \b) { a.does(b) }, type }
    method can(Str \name, *% ())   is test-assertion { self!compare: sub can(Mu \a, \b) { a.^can(b) }, name }
    my subset TypeOrName of Mu where Mu:U | Str:D;
    method isa(TypeOrName \type, *% ()) is test-assertion {
        self!compare: sub isa(Mu \a, Mu \b) { b ~~ Str:D ?? a.isa(b) !! Metamodel::Primitives.is_type(a, b) }, type,
                      :failure-ok((type // type.^name) eq 'Failure') }
    method dies(*% ())  is test-assertion { ($!negated ?? &lives-ok !! &dies-ok)(&!block, self!desc: 'dies') }
    method lives(*% ()) is test-assertion { ($!negated ?? &dies-ok !! &lives-ok)(&!block, self!desc: 'lives') }
    method throws(Mu \type = Exception, *%matchers) is test-assertion {
        die ".not.throws is ambiguous: use .is.lives" if $!negated;
        throws-like { &!block() // False }, type, self!desc('throws', type), |%matchers }   # (or it would throw a Failure)
    method fails(Mu \type = Exception, *%matchers) is test-assertion {
        die ".not.fails is ambiguous: use .isn't.isa(Failure)" if $!negated;
        fails-like &!block, type, self!desc('fails', type), |%matchers }

    method !desc($test, |args) {
        $!description // ~(&!block.WHY // "is{'.not' if $!negated}.$test" ~ (args ?? args.raku.substr(1) !! '')) }
    method !compare(&op, Mu \exp, $desc = self!desc(&op.name, exp), :$failure-ok) {
        my \name = $!negated ?? "not &op.name()" !! &op.name;
        my &checked = -> Mu \a, Mu \b { my \holds = no-failure(op(a, b)); $!negated ?? not holds !! holds }
        self!test: $desc, &cmp-ok, &checked but role { method name { name } }, exp, :$failure-ok }
    # Every test of the block's value is made here; it fails, negated or not, if the block gave no value
    method !test($desc, &test, :$failure-ok, |expected) {
        my sub outcome {
            CONTROL { when CX::Next | CX::Last { die "the block was left by a `next` or `last`" }}
            my \got = $failure-ok ?? &!block() !! no-failure(&!block());
            test got, |expected, $desc }
        # (lives-ok shows the exception after the failed test, and before RAKU_TEST_DIE_ON_FAIL ends the program)
        (try outcome) // lives-ok { die $!.gist.lines.toggle(!*.contains: '(Test::Fluent)').join("\n") }, $desc }
}
# Returns the value, but throws a Failure, also one inside a Junction, which `not` would take for False
multi no-failure(Failure:D $_)  { .handled = False; .self }
multi no-failure(Junction:D $_) { .THREAD: { try no-failure $_ }; .THREAD: &no-failure }   # (`try` handles them all, or some would warn later)
multi no-failure(Mu \value)     { value }
multi cached(Seq:D \seq) { seq.cache }
multi cached(Mu \value)  { value }
use MONKEY-TYPING;
augment class Block {
    multi method is(&b: *% ())                             { TestBlock.new: :block(&b) }
    multi method is(&b: Mu \exp, *% ())    is test-assertion { &b.is.eq(exp) }
    multi method isn't(&b: *% ())                          { &b.is.not }
    multi method isn't(&b: Mu \exp, *% ()) is test-assertion { &b.is.not.eq(exp) }}
BEGIN Block.^set_name: 'Block';   # since `augment` in a module renames it to Test::Fluent::Block on new Rakudos
