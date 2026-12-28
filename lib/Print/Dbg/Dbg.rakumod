unit module Print::Dbg;
our proto dbg(|) is export {*}

#| Format the [$file:$line-num] header for the closest frame that is neither in this file nor in Rakudo
sub fmt-header() {
    my $i = 1;
    # (The frame of a statement with a `for` modifier has '' as its file; the frame around it has the real one)
    $i++ while ((try callframe($i).file) // 'none') ~~ callframe(0).file | '' | /^'SETTING::'/;
    # (There is no such frame when Rakudo itself calls &dbg in a new thread, as in `$promise.then(&dbg)`)
    with try callframe($i) { '[%s:%2u] '.sprintf: .file.IO.basename, .line } else { '[unknown caller] ' } }

#| Format a value, after its type and name if it's a variable (Rakudo may name an anonymous one $ANON_VAR_1)
sub fmt-arg(Mu $arg is raw, $equals) {
    # (Any other object isn't a variable, though it may have a .name of its own)
    my Str $name = (try { my Str $ = $arg.VAR.name if $arg.VAR ~~ Scalar | Array | Hash }) // '';
    ("$($arg.^name) $name.subst(/^ <[$@%&]> <( ANON_VAR_\d+ $/)$equals" if $name ~~ /^<[$@%&]>/) ~ $arg.raku }

multi dbg(Mu $_ is raw) is raw { note fmt-header() ~ fmt-arg($_, ' = ');
                                 $_ }
multi dbg(+args)               { my $arg-list = args.map({ fmt-arg($_, '=') });
                                 note fmt-header() ~“($arg-list.join(", "))”;
                                 args }
# (`a => 1` and `:$x` arrive as named arguments)
multi dbg(|args where *.hash.so) { given |args.list, |args.hash.pairs { dbg .elems == 1 ?? .head !! $_ } }
