# The version and auth stop another author's `Text::Wrap` (or an older `_`) from being loaded instead
need Self::Recursion:ver<0.0.3+>:auth<zef:codesections>;
need Print::Dbg:ver<0.0.3+>:auth<zef:codesections>;
need Pattern::Match:ver<0.0.3+>:auth<zef:codesections>;
need Control::Retry:ver<0.0.3+>:auth<zef:codesections>;
need File::Atomic:ver<0.0.3+>:auth<zef:codesections>;
need File::Temporary:ver<0.0.3+>:auth<zef:codesections>;
need File::Walk:ver<0.0.3+>:auth<zef:codesections>;
need Function::Memoize:ver<0.0.3+>:auth<zef:codesections>;
need Hash::Layers:ver<0.0.3+>:auth<zef:codesections>;
need List::Adjacent:ver<0.0.3+>:auth<zef:codesections>;
need Proc::Output:ver<0.0.3+>:auth<zef:codesections>;
need Text::Align:ver<0.0.3+>:auth<zef:codesections>;
need Text::Paragraphs:ver<0.0.3+>:auth<zef:codesections>;
need Text::Suggest:ver<0.0.3+>:auth<zef:codesections>;
need Text::Wrap:ver<0.0.3+>:auth<zef:codesections>;
need Test::Fluent:ver<0.0.3+>:auth<zef:codesections>;
need Test::Doctest::Markdown:ver<0.0.3+>:auth<zef:codesections>;

my constant &_ = &Self::Recursion::term:<&_>;

my constant @default-export-pairs = ('&term:<&_>'        => &Self::Recursion::term:<&_>,
                                     '&dbg'              => &Print::Dbg::dbg,
                                     '&choose'           => &Pattern::Match::choose,
                                     '&retry'            => &Control::Retry::retry,
                                     '&spurt-atomically' => &File::Atomic::spurt-atomically,
                                     '&with-tempdir'     => &File::Temporary::with-tempdir,
                                     '&find-files'       => &File::Walk::find-files,
                                     '&memoize'          => &Function::Memoize::memoize,
                                     '&merge-hashes'     => &Hash::Layers::merge-hashes,
                                     '&group-adjacent'   => &List::Adjacent::group-adjacent,
                                     '&output-of'        => &Proc::Output::output-of,
                                     '&align-columns'    => &Text::Align::align-columns,
                                     '&paragraphs'       => &Text::Paragraphs::paragraphs,
                                     '&did-you-mean'     => &Text::Suggest::did-you-mean,
                                     '&wrap-words'       => &Text::Wrap::wrap-words);

my constant @test-fluent-exports = <&plan &done-testing &subtest &diag &todo &skip &skip-rest &pass &flunk
                                    &bail-out &use-ok &eval-dies-ok &eval-lives-ok>;
my constant @test-doctest-exports = <&doctest>;

package EXPORT::DEFAULT { OUR::{.key} := .value           for @default-export-pairs }
package EXPORT::Test    { OUR::{$_} := Test::Fluent::{$_} for @test-fluent-exports;
                          OUR::{$_} := Test::Doctest::Markdown::{$_} for @test-doctest-exports; }
package EXPORT::ALL     { OUR::{.key} := .value           for @default-export-pairs;
                          OUR::{$_} := Test::Doctest::Markdown::{$_} for @test-doctest-exports;
                          OUR::{$_} := Test::Fluent::{$_} for @test-fluent-exports}

class X::Import::InvalidPos is X::Import::Positional {
    has %.exports;  has @.invalid;
    method message {
        "Error while importing from '_':\n"
        ~ “Cannot import '@.invalid.join("', '")' from _.\n”
        ~"_ exports:\n" ~%.exports.keys.sort.join("\n").indent(4) }
}

proto EXPORT(|) {*}
multi EXPORT { Pattern::Match::keep-topics; %().Map}
multi EXPORT(*@requested-symbols where * > 0, *%n) {
    Pattern::Match::keep-topics if '&choose' ∈ @requested-symbols;
    my %exports = (|OUR::EXPORT::ALL::.pairs, '&term:<&_>' => &_);
    my (@valid, @invalid);
    for @requested-symbols.map({ $_ eq '&_' ?? '&term:<&_>' !! $_}) -> $sym {
        if %exports{$sym}:p -> $_ { @valid.push:   $_   }
        else                      { @invalid.push: $sym }}
    when ?@invalid { die X::Import::InvalidPos.new: :%exports:@invalid}
    default        { @valid.Map }
}
