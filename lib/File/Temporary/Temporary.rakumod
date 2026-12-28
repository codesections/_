unit module File::Temporary;

# `our`, since the sub that `_` exports and this END don't see the same `my` variables on Rakudos before 2026
our %inodes;            # of the directories whose blocks are running, by path: after `exit`, END removes these
our $lock = Lock.new;   # for %inodes, since the blocks may run in several threads
# (A block in another thread is still running then: if it adds a file meanwhile, its directory can't be removed)
END { discard($_, :note) for $lock.protect({ %inodes.keys.eager }) }

#| Calls &block with a new, empty directory that belongs to this user alone, and returns what the block returns.
#| The directory goes when the block ends, with all that is in it, however the block ends
our sub with-tempdir(&block, Str:D :$prefix = ‘tmp-’, IO() :$in = $*TMPDIR) is export {
    $prefix ~~ /^ <[\w.-]>* $/ or die “with-tempdir: :prefix($prefix.raku()) has more than letters, digits, _, . and -”;
    # Absolute, since the block may change $*CWD.  (.self throws what would otherwise be a quiet Failure)
    my $dir = $in.absolute.IO.add($prefix ~ (‘a’..‘z’, 0..9).flat.roll(16).join);
    LEAVE discard($_, :note) with $dir;   # after a `return` or a `last`; in any other case there is nothing left to do

    $in.d            or die “with-tempdir: $in is not a directory”;    # mkdir would make it as well
    $dir.e || $dir.l and die “with-tempdir: $dir is there already”;    # mkdir would take it for a new one
    $dir.mkdir(0o700).self;
    $dir.l           and die “with-tempdir: $dir has been replaced by a link”;
    $dir.chmod(0o700).self;               # fails on a directory of another user's, and undoes a umask
    $lock.protect({ %inodes{~$dir} = $dir.inode.self });

    # An exception is caught and thrown again below, so that the directory goes when the block's own LEAVEs have
    # run.  (A LEAVE here can't do it: if it has trouble while an exception passes, Rakudo loses the value of a `try`)
    my $died;
    my \value = do { CATCH { default { $died = $_ } }; block($dir) };
    discard($dir, :note($died.defined));
    .rethrow with $died;
    value
}

#| Removes a directory that with-tempdir made, if its path still leads to a directory with its inode number.  (One
#| that the block made there after removing the first can have that number, and goes too: ext4 reuses it at once.)
#| What goes wrong is thrown, or with :note is only printed to STDERR
sub discard(IO() $dir, :$note) {
    CATCH { default { $note ?? note(“with-tempdir left $dir behind: {.message}”) !! .rethrow } }
    my $inode = $lock.protect({ %inodes{~$dir}:delete }) // return;   # it was never made, or is discarded already
    $dir.e || $dir.l                                     or return;   # the block has removed it or renamed it
    !$dir.l && $dir.d && $dir.inode == $inode or die “$dir is no longer the directory that with-tempdir made”;
    delete-tree($dir)
}

#| Removes $_ and, if it is a directory, all that is in it.  A link is removed and never followed
sub delete-tree(IO::Path $_) {
    if    .l  { .unlink or .rmdir.self }  # Windows wants rmdir for a link to a directory.  Neither follows a link
    elsif !.d { .unlink.self }
    else      { .chmod(0o700).so;         # so that a directory that the block has protected can be emptied
                delete-tree($_) for .dir.eager;   # all of the names first: some systems skip one after a removal
                .rmdir.self }
}
