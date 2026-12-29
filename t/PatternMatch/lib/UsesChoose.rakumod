unit module UsesChoose;
use Pattern::Match;
# (No $_ here: Rakudo must not optimize it away)
our sub names { eager gather for 400, 404 { take choose -> 400 { 'bad' }, -> 404 { 'lost' }, -> | { 'other' } } }
