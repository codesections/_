unit module Text::Suggest;

our proto did-you-mean(|) is export {*}

#| The candidates within $max-distance edits of $word, closest first (ignoring case)
multi did-you-mean(Str:D $word, @candidates, Real:D :$max-distance = ($word.chars + 1) div 3 --> List:D) {
    @candidates.map(-> $candidate { edit-distance($word.fc, $candidate.Str.fc) => $candidate })
               .grep(*.key ≤ $max-distance)
               .sort(*.key)      # a stable sort: ties keep their order
               .map(*.value)
               .List
}

#| How many insertions, deletions, substitutions and swaps of neighbors turn one Str into the other
#| (the "optimal string alignment" distance: https://en.wikipedia.org/wiki/Damerau–Levenshtein_distance)
sub edit-distance(Str $from, Str $to) {
    my (@a, @b) := ($from.comb.List, $to.comb.List);
    my @d;       # @d[$i][$j] is the distance between the first $i characters of @a and the first $j of @b
    @d[$_][0] = $_ for 0..@a.elems;
    @d[0][$_] = $_ for 0..@b.elems;

    for 1..@a.elems -> $i { for 1..@b.elems -> $j {
        my $edit   = @a[$i-1] eq @b[$j-1] ?? 0 !! 1;
        @d[$i][$j] = (@d[$i-1][$j] + 1) min (@d[$i][$j-1] + 1) min (@d[$i-1][$j-1] + $edit);

        my $swapped = $i > 1 && $j > 1 && @a[$i-1] eq @b[$j-2] && @a[$i-2] eq @b[$j-1];
        @d[$i][$j]  = @d[$i][$j] min @d[$i-2][$j-2] + 1 if $swapped }}
    @d[@a.elems][@b.elems]
}
