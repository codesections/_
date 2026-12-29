# _::Hash::Layers

Provides a `merge-hashes` function that merges nested hashes.  It's meant for settings that come in
layers: the defaults, then a configuration file, then the command line.

With `%(|%defaults, |%config)`, a `server` in `%config` replaces the whole `server` in `%defaults`,
so a `host` that only the defaults had is lost.  `&merge-hashes` keeps it:

```raku
use _ <&merge-hashes>;

my %defaults = server => { host => 'localhost', port => 80 }, colors => <red blue>;
my %config   = server => { port => 8080 },                    colors => ('green',);

my %settings = merge-hashes %defaults, %config;
say %settings<server><host>; # OUTPUT: «localhost»
say %settings<server><port>; # OUTPUT: «8080»
say %settings<colors>;       # OUTPUT: «(green)»
```

Later values win, except that two hashes under the same key are merged in the same way.  Lists
aren't joined: the later one replaces the earlier one.

You can pass any number of hashes; if they're in an array, write `merge-hashes(|@layers)`.

**An undefined value wins too.**  So an option that wasn't given on the command line would wipe out
its default, unless you leave it out:

```raku
use _ <&merge-hashes>;

my %defaults = port => 80, host => 'localhost';
my %options  = port => Int, host => 'example.com';   # no --port was given

say merge-hashes(%defaults, %options)<port>;                            # OUTPUT: «(Int)»
say merge-hashes(%defaults, %options.grep(*.value.defined).Hash)<port>; # OUTPUT: «80»
```

That `.grep` looks only at the top level; an undefined value in a nested hash still wins.

## Good to know

  * The result and the hashes nested in it are new, so you can change them without changing the ones
    that you passed.  Other values are _not_ copied: if you push to an array in the result, you
    change the array in the input, and the same goes for a hash inside an array.
  * The keys of the result are strings, even if you pass a hash with keys of another type.
