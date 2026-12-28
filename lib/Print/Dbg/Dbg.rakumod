unit module Print::Dbg;
our proto dbg(|) is export {*}

#| Format the [$file:$line-num] header for the closest frame that is neither in this file nor in Rakudo
sub fmt-header() {
    my $i = 1;
    $i++ while ((try callframe($i).file) // '') ~~ callframe(0).file | /^'SETTING::'/;
    # (There is no such frame when Rakudo itself calls &dbg in a new thread, as in `$promise.then(&dbg)`)
    with try callframe($i) { '[%s:%2u] '.sprintf: .file.IO.basename, .line } else { '[unknown caller] ' } }

#| Format a value, after its type and name if it's a variable (Rakudo names an anonymous one $ANON_VAR_1)
sub fmt-arg(Mu $arg is raw, $equals) {
    # (Calling a method on a Failure would mark it as handled; a value that isn't a variable has no .name)
    my Str $name = (try { my Str $ = $arg.VAR.name unless $arg.VAR ~~ Failure }) // '';
    ("$($arg.^name) $name.subst(/^'$ANON_VAR_'\d+$/, '$')$equals" if $name ~~ /^<[$@%&]>/) ~ $arg.raku }

multi dbg(Mu $_ is raw) is raw { note fmt-header() ~ fmt-arg($_, ' = ');
                                 $_ }
multi dbg(+args)               { my $arg-list = args.map({ fmt-arg($_, '=') });
                                 note fmt-header() ~“($arg-list.join(", "))”;
                                 args }
