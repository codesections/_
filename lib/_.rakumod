# The version and auth stop another author's `Text::Wrap` (or an older `_`) from being loaded instead.
# (`use`, since with `need` `use _; use Control::Retry` is an error on older Rakudos: two different &retry)
use Self::Recursion:ver<0.0.3+>:auth<zef:codesections>;
use Print::Dbg:ver<0.0.3+>:auth<zef:codesections>;
use Pattern::Match:ver<0.0.3+>:auth<zef:codesections>;
use Control::Retry:ver<0.0.3+>:auth<zef:codesections>;
use File::Atomic:ver<0.0.3+>:auth<zef:codesections>;
use File::Temporary:ver<0.0.3+>:auth<zef:codesections>;
use File::Walk:ver<0.0.3+>:auth<zef:codesections>;
use Function::Memoize:ver<0.0.3+>:auth<zef:codesections>;
use Hash::Layers:ver<0.0.3+>:auth<zef:codesections>;
use List::Adjacent:ver<0.0.3+>:auth<zef:codesections>;
use Proc::Output:ver<0.0.3+>:auth<zef:codesections>;
use Text::Align:ver<0.0.3+>:auth<zef:codesections>;
use Text::Paragraphs:ver<0.0.3+>:auth<zef:codesections>;
use Text::Suggest:ver<0.0.3+>:auth<zef:codesections>;
use Text::Wrap:ver<0.0.3+>:auth<zef:codesections>;
use Test::Fluent:ver<0.0.3+>:auth<zef:codesections>;
use Test::Doctest::Markdown:ver<0.0.3+>:auth<zef:codesections>;

package EXPORT::DEFAULT {
    OUR::{"&{.name}"} := $_ for &term:<&_>, &dbg, &choose, &retry, &spurt-atomically, &with-tempdir, &find-files,
                                &memoize, &merge-hashes, &group-adjacent, &output-of, &align-columns,
                                &paragraphs, &did-you-mean, &wrap-words }
package EXPORT::Test {   # (Test::Fluent has the functions of Test)
    OUR::{.key} := .value for '&doctest' => &Test::Doctest::Markdown::doctest,
                              |Test::Fluent::.pairs.grep(*.key.starts-with: '&') }
package EXPORT::ALL {
    OUR::{.key} := .value for |EXPORT::DEFAULT::.pairs, |EXPORT::Test::.pairs }

class X::Import::InvalidPos is X::Import::Positional {
    has %.exports;  has @.invalid;
    method message {
        my @names = %!exports.keys.map(*.subst: 'term:<&_>', '_').sort;
        my @close = @!invalid.map({ |did-you-mean("&{.subst: /^ '&'/}", @names).head(1) }).unique;
        "Cannot import '@!invalid.join("', '")' from _.{" Did you mean '@close.join("', '")'?" if @close}\n"
        ~ "_ exports: @names[]" }
}

sub EXPORT(*@requested) {
    # &choose needs this in each file that imports it
    Pattern::Match::keep-topics if !@requested || '&choose' ∈ @requested;
    my %exports = EXPORT::ALL::;
    my @symbols = @requested.map({ $_ eq '&_' ?? '&term:<&_>' !! $_ });
    my @invalid = @symbols.grep({ %exports{$_}:!exists });
    die X::Import::InvalidPos.new(:%exports, :@invalid) if @invalid;
    Map.new: @symbols.map({ $_ => %exports{$_}<> })   # <>, or older Rakudos see a clash with `use Control::Retry`
}
