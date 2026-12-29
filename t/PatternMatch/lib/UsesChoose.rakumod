unit module UsesChoose;
use Pattern::Match;
# (No $_ here: Rakudo must not optimize it away)
our sub topic-of-for { for 404 { return choose -> $seen { $seen } } }
