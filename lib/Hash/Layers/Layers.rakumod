unit module Hash::Layers;

# The ** keeps each hash whole: a single * would flatten %a into its pairs
our sub merge-hashes(**@hashes --> Hash) is export {
    with @hashes.first(* !~~ Map:D, :k) {
        # Say why it failed, not its type.  (.defined marks the Failure as handled, or it would warn later)
        .exception.throw if !.defined && $_ ~~ Failure given @hashes[$_];
        die "merge-hashes takes only hashes, but argument {$_ + 1} is of type @hashes[$_].^name()" }

    my %merged;
    for @hashes».pairs.flat -> (:$key, :$value) {
        %merged{$key} = $value       !~~ Map:D ?? $value
                     !! %merged{$key} ~~ Map:D ?? merge-hashes(%merged{$key}, $value)
                     !!                           merge-hashes($value) }   # a copy
    %merged
}
