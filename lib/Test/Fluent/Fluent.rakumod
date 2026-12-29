unit module Test::Fluent;
use Test;

# These don't belong in a test chain; re-exported in _.rakumod
# (At BEGIN time because Rakudos before 2026.09 can't look up Test::EXPORT::DEFAULT at run time)
BEGIN OUR::{$_} := Test::EXPORT::DEFAULT::{$_}
    for <&plan &done-testing &subtest &diag &todo &skip &skip-rest &pass &flunk &bail-out &use-ok &eval-dies-ok &eval-lives-ok>;

# `is test-assertion` makes Test report a failure at the line that called the method
# `*% ()` refuses named arguments, which a method would otherwise ignore
class TestBlock {
    has &.block is required;
    has ($.negated, $.description);
    method sink { die "{self!desc: {'…'}}: a chain without a test at its end checks nothing" }
    method not(*% ()) { self.clone: :negated(!$!negated) }
    method described(Str:D(Cool:D) $description, *% ()) { self.clone: :$description }

    method true(*% ())          is test-assertion { self!test: {'true'}, $!negated ?? &nok !! &ok }
    method eq(Mu \exp, *% ())   is test-assertion { self!test: {"eq({exp.raku})"}, $!negated ?? &isnt !! &is, exp }
    method like(Mu \exp, *% ()) is test-assertion { self!test: {"like({exp.raku})"}, $!negated ?? &unlike !! &like, exp }
    method approx(\exp, *%tolerance) is test-assertion {
        die ".not.approx is not supported: use .isn't.cmp('≅', …), which compares within \$*TOLERANCE" if $!negated;
        self!test: {"approx({exp.raku})"}, &is-approx, exp, |%tolerance }
    method ok(*% ())              is test-assertion { self.true }
    method deeply(Mu \exp, *% ()) is test-assertion { self.eqv(exp) }
    method cmp($op, Mu \exp, *% ()) is test-assertion {
        my &op = $op ~~ Callable ?? $op !! (try "\&[$op]".EVAL)
            // die ".cmp takes a function or the name of a built-in operator, not $op.raku()";
        self!compare: &op, exp, {"cmp({$op ~~ Str ?? $op.raku !! &op.name || '{ … }'}, {exp.raku})"} }
    my subset TypeOrName of Mu where { !.defined || $_ ~~ Str };   # (an object would be checked against its type)
    method isa(TypeOrName \type, *% ()) is test-assertion {
        self!compare: sub isa(Mu \a, Mu \b) { b ~~ Str:D ?? a.isa(b) !! Metamodel::Primitives.is_type(a, b) }, type,
                      :failure-ok((type // type.^name) eq 'Failure') }
    method eqv(Mu \exp, *% ()) is test-assertion { self!compare: sub eqv(Mu \a, Mu \b) { cached(a) eqv cached(b) }, exp }
    method does(Mu:U \type, *% ()) is test-assertion { self!compare: sub does(Mu \a, Mu \b) { a.does(b) }, type }
    method can(Str \name, *% ())   is test-assertion { self!compare: sub can(Mu \a, \b) { a.^can(b) }, name }
    method dies(*% ())  is test-assertion { ($!negated ?? &lives-ok !! &dies-ok)(&!block, self!desc: {'dies'}) }
    method lives(*% ()) is test-assertion { ($!negated ?? &dies-ok !! &lives-ok)(&!block, self!desc: {'lives'}) }
    method throws(Mu \type = Exception, *%matchers) is test-assertion {
        die ".not.throws is ambiguous: use .is.lives" if $!negated;
        my &block = { my \got = &!block(); got.WHAT =:= Failure ?? got.so !! got }   # or throws-like would throw it
        throws-like &block, type, self!desc({"throws({type.raku})"}), |%matchers }
    method fails(Mu \type = Exception, *%matchers) is test-assertion {
        die ".not.fails is ambiguous: use .isn't.isa(Failure)" if $!negated;
        fails-like &!block, type, self!desc({"fails({type.raku})"}), |%matchers }

    method !desc(&call) { $!description // ~(&!block.WHY // "is{'.not' if $!negated}.&call()") }
    # (.self throws a Failure, such as that of 'abc' == 5, which `not` would take for False)
    method !compare(&op, Mu \exp, &call = {"{&op.name}({exp.raku})"}, :$failure-ok) {
        my &not-op = -> Mu \a, Mu \b { not op(a, b).self } but role { method name { "not &op.name()" } }
        self!test: &call, &cmp-ok, $!negated ?? &not-op !! &op, exp, :$failure-ok }
    # Every test of the block's value is made here; it fails, negated or not, if the block gave no value
    method !test(&call, &test, :$failure-ok, |expected) {
        my sub outcome {
            my \got = &!block();
            if got.WHAT =:= Failure && !$failure-ok { got.handled = False; got.self }   # throws its exception
            test got, |expected, self!desc: &call }
        (try outcome) // do {
            flunk self!desc: &call;
            diag $!.gist.lines.toggle(!*.contains: '(Test::Fluent)').join("\n");
            False }}
}
sub cached(Mu \obj) { obj.WHAT =:= Seq && obj.DEFINITE ?? obj.cache !! obj }   # (~~ would look inside a Junction)
use MONKEY-TYPING;
augment class Block {
    multi method is(&b: *% ())                             { TestBlock.new: :block(&b) }
    multi method is(&b: Mu \exp, *% ())    is test-assertion { &b.is.eq(exp) }
    multi method isn't(&b: *% ())                          { &b.is.not }
    multi method isn't(&b: Mu \exp, *% ()) is test-assertion { &b.is.not.eq(exp) }}
BEGIN Block.^set_name: 'Block';   # since `augment` in a module renames it to Test::Fluent::Block on new Rakudos
