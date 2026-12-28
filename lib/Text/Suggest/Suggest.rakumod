unit module Text::Suggest;

#| The candidates within $max-distance edits of $word, closest first (ignoring case)
our sub did-you-mean(
    Cool:D $word, @candidates, Real:D :$max-distance = ($word.chars + 1) div 3 --> List:D
) is export {
    @candidates.map(-> $candidate { edit-distance($word.fc, $candidate.Str.fc) => $candidate })
               .grep(*.key ≤ $max-distance)
               .sort(*.key)      # a stable sort: ties keep their order
               .map(*.value)
               .List
}

#| How many insertions, deletions, substitutions and swaps of neighbors turn one Str into the other
#| (the "optimal string alignment" distance: https://en.wikipedia.org/wiki/Damerau–Levenshtein_distance)
sub edit-distance(Str $from, Str $to) {
    my (@a, @b) := ('', |$from.comb), ('', |$to.comb);   # so that @a[1] is the first character
    my @d;   # @d[$i][$j] is the distance between the first $i characters of $from and the first $j of $to
    @d[$_][0] = $_ for ^@a;
    @d[0][$_] = $_ for ^@b;

    for 1..@a.end -> $i { for 1..@b.end -> $j {
        my $edit   = @a[$i] eq @b[$j] ?? 0 !! 1;
        @d[$i][$j] = (@d[$i-1][$j] + 1) min (@d[$i][$j-1] + 1) min (@d[$i-1][$j-1] + $edit);

        my $swapped = @a[$i] eq @b[$j-1] && @a[$i-1] eq @b[$j];   # (never true for the '' at the start)
        @d[$i][$j]  = @d[$i][$j] min @d[$i-2][$j-2] + 1 if $swapped }}
    @d[@a.end][@b.end]
}
