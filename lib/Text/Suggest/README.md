# _::Text::Suggest

Provides a `did-you-mean` function that finds the closest matches for a misspelled word.  It is
intended for helpful error messages:

```raku
use _ <&did-you-mean>;

my @commands = <add commit push status>;
my $command  = 'comit';

if $command ne any @commands {
    say "Unknown command '$command'.";
    say "Did you mean '$_'?" with did-you-mean($command, @commands).head;
}
# OUTPUT: «Unknown command 'comit'.␤Did you mean 'commit'?␤»
```

`&did-you-mean` takes a word and a list of candidates (`%commands.keys` works too), and returns a
`List` of the candidates that are close to the word, best first.  If nothing is close, the `List` is
empty:

```raku
use _ <&did-you-mean>;

say did-you-mean 'stats', <stash push status>; # OUTPUT: «(status stash)␤»
say did-you-mean 'fetch', <stash push status>; # OUTPUT: «()␤»
```

## What is close?

By default, a candidate is close if it is within about one edit for every three characters of the
word.  An edit inserts, deletes, or replaces one character, or swaps two neighboring ones (this is a
simple form of the
[Damerau–Levenshtein distance](https://en.wikipedia.org/wiki/Damerau–Levenshtein_distance)).
Differences in case are ignored.

Even a two-letter word is allowed one edit, so `rm` suggests `rs`.  To be stricter or more lenient,
pass the maximum number of edits as `:max-distance`.
