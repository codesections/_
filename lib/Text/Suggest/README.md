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

`&did-you-mean` takes a word and a list of candidates, and returns a `List` of the candidates that
are close to the word, best first.  Equally close candidates keep the order in which you passed them.
If nothing is close, the `List` is empty:

```raku
use _ <&did-you-mean>;

say did-you-mean 'stats', <stash push status>; # OUTPUT: «(status stash)␤»
say did-you-mean 'fetch', <stash push status>; # OUTPUT: «()␤»
```

(As always in Raku, a list with a _single_ word needs a trailing comma: `('commit',)`, not `<commit>`.)

## What is close?

The distance between two words is the number of edits that turn one into the other.  An edit
inserts, deletes, or replaces one character, or swaps two neighboring characters.  (This is the
[Damerau–Levenshtein distance](https://en.wikipedia.org/wiki/Damerau–Levenshtein_distance) in its
"optimal string alignment" form.)  Differences in case are ignored: `Commit` and `commit` are equally
close to `comit`.

By default, the maximum distance grows with the length of the word: it is `($word.chars + 1) div 3`.
That is 1 edit for a word of 2 to 4 characters, 2 edits for 5 to 7 characters, 3 edits for 8 to 10,
and so on (and for a single character, 0).  You can set another maximum with `:max-distance`; with
`:max-distance(∞)`, you get every candidate, sorted by its distance:

```raku
use _ <&did-you-mean>;

say did-you-mean 'psuh', <pull push>;                   # OUTPUT: «(push)␤»
say did-you-mean 'psuh', <pull push>, :max-distance(∞); # OUTPUT: «(push pull)␤»
```

`&did-you-mean` is a public alternative to Rakudo's `StrDistance`, a class that is marked as an
`implementation-detail` and thus generally should not be relied on in production code.
