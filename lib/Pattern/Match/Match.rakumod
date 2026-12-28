# &choose reads its caller's $_, but Rakudo optimizes away a $_ that the caller doesn't mention: with
# `for 1, 2 { choose -> 1 {…}, -> 2 {…} }`, &choose would see the $_ outside the `for`.  This turns that
# optimization off, as setting the environment variable would, for code this process compiles from now on.
sub keep-lexicals { use nqp; nqp::bindkey(nqp::getenvhash(), 'RAKUDO_NO_LEX2LOCAL', '1') }
sub EXPORT { keep-lexicals; Map.new }

unit module Pattern::Match;
our constant &keep-topics = &keep-lexicals;

#| Error for a shadowed pattern
class X::PatternMatch::Unreachable is Exception is export {
    has Signature $.shadowed is required;
    has Signature $.prior    is required;

    method message { "The pattern\n $.shadowed.gist() \nwill never be matched because it is entirely "
                     ~"shadowed by the prior pattern\n $.prior.gist()\n" }
}

#| Error for unmatched input – suggests a default case
class X::PatternMatch::NoMatch is Exception is export {
    has Str  $.capture  is required;
    has Code @.branches is required;

    method message { "Cannot match the pattern\n$.capture.gist.indent(4)\n"
                     ~"because none of these branches match:\n"
                     ~ @.branches.map(*.signature.gist).join("\n").indent(4)
                     ~"\nIf you would like to provide a default pattern, you "
                     ~"can do so with a capture:\n"  ~ '-> | { #`[code that handles default case] }'.indent(4) }
}

#| Detects whether &prior-fn totally shadows &cur-fn – that is, whether its signature accepts
#| anything that &cur-fn's signature accepts.  Because literal signatures aren't
#| introspectable, detecting literals uses crude textual heuristics.
sub shadows(&prior-fn, &cur-fn) {
    sub signature-with-literals($_ --> List()) {
        .signature.params.map: -> $param { given $param.raku {
            m/^\s?<( [ $<number>=[ '-'? \d+ ['.' \d+]? 'e0'? ]
                     | $<str>   =[ '"'  <-["]>*  '"'         ] ])> $/;

            with $/  { (val ~$_).WHAT }
            else     { $param.type    }}}}

    my @prior = &prior-fn.signature.params;
    sub takes-name($param) { @prior.first: { .capture || .named && (.slurpy || .named_names ∩ $param.named_names) }}

    # Signature smartmatches ignore these: how many arguments each takes, a `where` or sub-signature on a slurpy
    # or a capture, that a coercion accepts more than its type, and the names of optional parameters
    so &prior-fn.arity ≤ &cur-fn.arity && &prior-fn.count ≥ &cur-fn.count
       && !@prior.first({ (.slurpy || .capture) && (.constraint_list || .sub_signature) })
       && !&cur-fn.signature.params.first(*.coercive)
       && &cur-fn.signature.params.grep(*.named).map(&takes-name).all
       && (&cur-fn.signature ~~ &prior-fn.signature
           # Type objects can't test a `where` clause in &prior-fn, and `:U` accepts every one of them
           or !@prior.first({ .constraint_list || .modifier eq ':U' })
              && &cur-fn.signature.params.grep({ .sigil eq '$' && .type !=:= Any})
              && &cur-fn.&signature-with-literals ~~ &prior-fn.signature)
}

#| Run the first of the provided blocks with a signature that matches $topic
our proto choose(|) is export {*}
multi choose(:on($topic) is raw = CALLER::CALLER::LEXICAL::<$_>, *@fns where .grep(Block) == +$_) {
    for @fns.kv -> $i, &cur-fn {
        with @fns.head($i).first({ .&shadows: &cur-fn }) -> &prior-fn {
            die X::PatternMatch::Unreachable.new: :shadowed(&cur-fn.signature) :prior(&prior-fn.signature) }}

    my $args = $topic ~~ Capture ?? $topic !! $topic.List.Capture;
    # Call &fn outside of any loop so that a `next` or `last` in it controls the caller's loop
    with @fns.first({ try .cando($args) }) -> &fn { fn |$args }
    else { die X::PatternMatch::NoMatch.new: :capture($topic.raku):branches[@fns] }
}
