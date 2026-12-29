# Rakudo optimizes away a $_ that its block doesn't mention, but &choose needs it.  This turns that optimization off
# for code compiled from now on, if the source being compiled mentions &choose or, in the REPL, may do so later.
sub EXPORT {
    use nqp; nqp::bindkey(nqp::getenvhash(), 'RAKUDO_NO_LEX2LOCAL', '1')
                 if $*PROGRAM-NAME eq 'interactive' || ((try $*LANG.orig.Str) // 'choose').contains('choose');
    Map.new }

unit module Pattern::Match;
our constant &keep-topics = &EXPORT;

class X::PatternMatch::Unreachable is Exception is export {
    has Signature $.shadowed is required;
    has Signature $.prior    is required;

    method message { "The pattern\n    $.shadowed.gist()\nwill never be matched because it is entirely "
                     ~"shadowed by the prior pattern\n    $.prior.gist()" }
}

class X::PatternMatch::NoMatch is Exception is export {
    has Capture $.capture  is required;
    has Code    @.branches is required;

    method message { "Cannot match the arguments\n$.capture.raku.indent(4)\nbecause none of these branches match:\n"
                     ~ @.branches.map(*.signature.gist.indent(4)).join("\n")
                     ~ "\nTo provide a default pattern, write a capture:\n    -> | \{ #`[code that handles default case] }" }
}

#| A block's parameters by what they take: the argument at a position, those of some names, or all others
sub by-argument(&fn) {
    Map.new: &fn.signature.params.map: {
        (.slurpy || .capture ?? .&rest-key !! .named ?? ~.named_names.sort !! $++) => $_ }}
#| The key of the slurpy that could take what the parameter $_ takes (for a slurpy, its own)
sub rest-key($_) { .capture ?? '|' !! .named ?? '*%' !! '*@' }

#| Whether the second block can never run, because the first accepts everything it does.  It says so only
#| where that is certain: a wrong yes would reject a correct program, a wrong no only leaves out an error.
sub shadows((&prior-fn, %prior), (&, %cur)) {
    so !&prior-fn.?is_dispatcher   # The signature of a proto doesn't say what its multis accept
       # Each prior parameter accepts what the current block has in its place (if nothing, it must be optional)
       && %prior.map({ .value.&accepts: %cur{.key} // :(Mu $?).params.head }).all
       # Each current parameter has a prior one in its place, or a slurpy one that takes its arguments
       && %cur.map({ %prior{.key, '|', .value.&rest-key}.any }).all
}

#| Whether the parameter $_ accepts every argument that $cur does, and does without one if $cur does
sub accepts($_, $cur) {
    return False if .sub_signature || .type_captures || .rw || .coercive || $cur.coercive;
    # A constraint is a literal, a subset or the code of a `where`; two pieces of code can't be compared
    return False unless .constraint_list ⊆ $cur.constraint_list.grep(* !~~ Callable);
    return True  if .slurpy || .capture;
    return False unless (.optional || !$cur.optional) && .modifier eq '' | $cur.modifier;
    # A role passes for Cool and Any, but a class that does the role needn't be either
    .type =:= Mu || Metamodel::Primitives.is_type($cur.type, .type)
                    && (.type.HOW.archetypes.composable || !$cur.type.HOW.archetypes.composable)
}

#| Run the first of the provided blocks with a signature that matches $on
our sub choose(Mu :$on is raw = CALLER::CALLER::LEXICAL::<$_>, *@fns) is export {
    die X::TypeCheck.new: :operation<&choose> :got($_) :expected(Block) for @fns.grep: * !~~ Block;
    die 'choose cannot see $_ here: pass it with :on($_)' if $on =:= Rakudo::Internals::LoweredAwayLexical;   # before 2026.09
    return $on.THREAD({ choose :on($_), |@fns }) if $on ~~ Junction;
    # (`.so`, because the combinations(2) of no blocks at all are one empty list)
    with @fns.map({ ($_, .&by-argument) }).combinations(2).first({ .so && shadows |$_ }) -> ((&prior, %), (&later, %)) {
        die X::PatternMatch::Unreachable.new: :shadowed(&later.signature) :prior(&prior.signature) }
    # Neither a Mu, a type object nor an endless list can be taken apart, so each is one argument
    my $args = $on ~~ Capture:D ?? $on !! $on ~~ Any:D && !$on.is-lazy ?? $on.List.Capture !! \($on);
    # Call &fn outside of any loop so that a `next` or `last` in it controls the caller's loop
    with @fns.first({ try .cando($args) }) -> &fn { fn |$args }
    else { die X::PatternMatch::NoMatch.new: :capture($args) :branches(@fns) }
}
