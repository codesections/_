unit module File::Atomic;

#| Replaces what the file at $path holds with $contents, in one step: whoever reads the file meanwhile, or after
#| this program was killed, finds the old contents or the new ones, and never a part of either.  A problem is
#| thrown, and then the file is as it was
our sub spurt-atomically(IO() $path, $contents where Str|Blob, Str:D :$enc = ‘utf8’ --> True) is export {
    my $bytes = $contents ~~ Blob ?? $contents !! $contents.encode($enc);   # while an error still leaves no file
    my $file  = $path.l && $path.e ?? $path.resolve !! $path;               # what a link leads to: the link stays
    die “Cannot replace $path: it is a link that leads to no file” if $file.l;
    die “Cannot replace $path: it is write-protected”              if $file.e && !$file.w;

    # The new file is beside the old one, because a rename cannot cross to another file system
    my $new    = $file.sibling(‘.spurt-atomically-’ ~ (‘a’..‘z’, 0..9).flat.roll(16).join ~ ‘.tmp’);
    my $handle = $new.open(:x, :bin).self;   # :x fails if something has the name.  (.self throws a quiet Failure)
    CATCH { with $handle { try .close; try $new.unlink.so } }   # It has no `default`, so the error is thrown on
    $new.chmod($file.mode +& 0o777).self if $file.e;   # before the contents are in it, since they may be private
    $handle.write($bytes);
    $handle.close;
    $new.rename($file).self
}
