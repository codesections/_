unit module Test::Fluent;
use Test;

# These don't belong in a test chain; re-exported in _.rakumod
# (At BEGIN time because Rakudos before 2026.09 can't look up Test::EXPORT::DEFAULT at run time)
BEGIN OUR::{$_} := Test::EXPORT::DEFAULT::{$_}
    for <&plan &done-testing &subtest &diag &todo &skip &skip-rest &pass &flunk &bail-out &use-ok &eval-dies-ok &eval-lives-ok>;

# `is test-assertion` makes Test report a failure at the line that called the method
# `*% ()` refuses named arguments, which a method would otherwise ignore
class TestBlock {
    has      &.block is required;
    has Bool $.negated = False;

    method sink { die "{self!desc: {'…'}}: a chain without a test at its end checks nothing" }
    method not(*% ()) { self.clone: :negated(!$!negated) }

    method true(*% ()) is test-assertion {
        ($!negated ?? &nok !! &ok)(&!block(), self!desc: {'true'}) }
    method eq(Mu \exp, *% ()) is test-assertion {
        ($!negated ?? &isnt !! &is)(&!block(), exp, self!desc: {"eq({exp.raku})"}) }
    method like(Mu \exp, *% ()) is test-assertion {
        ($!negated ?? &unlike !! &like)(&!block(), exp, self!desc: {"like({exp.raku})"}) }
    method dies(*% ()) is test-assertion {
        ($!negated ?? &lives-ok !! &dies-ok)(&!block, self!desc: {'dies'}) }
    method lives(*% ()) is test-assertion {
        ($!negated ?? &dies-ok !! &lives-ok)(&!block, self!desc: {'lives'}) }
    method ok(*% ())              is test-assertion { self.true }
    method deeply(Mu \exp, *% ()) is test-assertion { self.eqv(exp) }

    method cmp($op, Mu \exp, *% ()) is test-assertion {
        my &op = $op ~~ Callable ?? $op !! (try "\&[$op]".EVAL)
            // die ".cmp takes a function or the name of a built-in operator, not $op.raku()";
        self!compare: &!block(), &op, exp, {"cmp({$op ~~ Str ?? $op.raku !! &op.name || '{ … }'}, {exp.raku})"} }
    method eqv(Mu \exp, *% ()) is test-assertion {
        self!compare: cached(&!block()), &[eqv], cached(exp), {"eqv({exp.raku})"} }
    my subset TypeOrName of Mu where { !.defined || $_ ~~ Str };   # (an object would be checked against its type)
    method isa(TypeOrName \type, *% ()) is test-assertion {
        my sub isa(Mu \a, Mu \b) { b ~~ Str:D ?? a.isa(b) !! Metamodel::Primitives.is_type(a, b) }
        self!compare: &!block(), &isa, type, {"isa({type.raku})"} }
    method does(Mu:U \role, *% ()) is test-assertion {
        self!compare: &!block(), sub does(Mu \a, Mu \b) { a.does(b) }, role, {"does({role.raku})"} }
    method can(Str \name, *% ()) is test-assertion {
        self!compare: &!block(), sub can(Mu \a, \b) { a.^can(b) }, name, {"can({name.raku})"} }

    method approx(\exp, *%tolerance) is test-assertion {
        die ".not.approx is not supported: use .isn't.cmp('≅', …), which compares within \$*TOLERANCE" if $!negated;
        is-approx &!block(), exp, self!desc({"approx({exp.raku})"}), |%tolerance }
    method throws(Mu \type = Exception, *%matchers) is test-assertion {
        die ".not.throws is ambiguous: use .is.lives" if $!negated;
        throws-like &!block, type, self!desc({"throws({type.raku})"}), |%matchers }
    method fails(Mu \type = Exception, *%matchers) is test-assertion {
        die ".not.fails is ambiguous: use .isn't.isa(Failure)" if $!negated;
        fails-like &!block, type, self!desc({"fails({type.raku})"}), |%matchers }

    method !desc(&call) { ~(&!block.WHY // "is{'.not' if $!negated}.&call()") }
    method !compare(Mu \got, &op, Mu \exp, &call) {
        my &not-op = -> Mu \a, Mu \b { not op(a, b) } but role { method name { "not &op.name()" } }
        cmp-ok got, ($!negated ?? &not-op !! &op), exp, self!desc(&call) }
}

multi cached(Seq:D \seq) { seq.cache }   # so that a Seq is eqv to a List, as in Test's is-deeply
multi cached(Mu    \obj) { obj }         # (multis leave a Junction alone; ~~ would look inside it)
use MONKEY-TYPING;
augment class Block {
    multi method is(&b: *% ())                             { TestBlock.new: :block(&b) }
    multi method is(&b: Mu \exp, *% ())    is test-assertion { &b.is.eq(exp) }
    multi method isn't(&b: *% ())                          { &b.is.not }
    multi method isn't(&b: Mu \exp, *% ()) is test-assertion { &b.is.not.eq(exp) }}
BEGIN Block.^set_name: 'Block';   # since `augment` in a module renames it to Test::Fluent::Block on new Rakudos
