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

#| Whether &cur-fn can never run after &prior-fn, because that accepts everything &cur-fn does.  It says so
#| only where that is certain: a wrong yes would reject a correct program, a wrong no only leaves out an error.
sub shadows(&prior-fn, &cur-fn) {
    # A signature's parameters by what they take: the argument at a position, those of some names, or all others
    sub by-argument(&fn) {
        Map.new: &fn.signature.params.map: {
            (.capture ?? '|' !! .slurpy ?? (.named ?? '*%' !! '*@') !! .named ?? ~.named_names.sort !! $++) => $_ }}
    my (%prior, %cur) := (&prior-fn, &cur-fn).map: &by-argument;
    my $anything = (-> $? {}).signature.params.head;

    so !&prior-fn.?is_dispatcher   # The signature of a proto doesn't say what its multis accept
       && %prior.map({ .value.&accepts: %cur{.key} // $anything }).all
       && %cur.map({ %prior{.key} || %prior<|> || !.value.capture && %prior{.value.named ?? '*%' !! '*@'} }).all
}

#| Whether the parameter $_ accepts every argument that $cur does, and does without one if $cur does
sub accepts($_, $cur) {
    !(.sub_signature || .type_captures || .rw || .coercive || $cur.coercive)
    # A constraint is a literal, a subset or the code of a `where`; two pieces of code can't be compared
    && .constraint_list ⊆ $cur.constraint_list.grep(* !~~ Callable)
    && (.slurpy || .capture || (.optional || !$cur.optional) && .modifier eq '' | $cur.modifier
        && (.type =:= Mu || Metamodel::Primitives.is_type($cur.type, .type)
            # A role passes for Cool and Any, but a class that does the role needn't be either
            && (.type.HOW.archetypes.composable || !$cur.type.HOW.archetypes.composable)))
}

#| Run the first of the provided blocks with a signature that matches $on
our proto choose(|) is export {*}
multi choose(Mu :$on is raw = CALLER::CALLER::LEXICAL::<$_>, *@fns where .grep(Block) == +$_) {
    return $on.THREAD({ choose :on($_), |@fns }) if $on ~~ Junction;
    with @fns.combinations(2).first({ shadows |$_ }) -> (&prior-fn, &cur-fn) {
        die X::PatternMatch::Unreachable.new: :shadowed(&cur-fn.signature) :prior(&prior-fn.signature) }

    # Neither a Mu nor an endless list can be taken apart, so each is one argument
    my $args = $on ~~ Capture ?? $on !! $on !~~ Any || $on.is-lazy ?? \($on) !! $on.List.Capture;
    # Call &fn outside of any loop so that a `next` or `last` in it controls the caller's loop
    with @fns.first({ try .cando($args) }) -> &fn { fn |$args }
    else { die X::PatternMatch::NoMatch.new: :capture(($on ~~ Seq ?? $args.list !! $on).raku):branches[@fns] }
}
