# Security policy

## Reporting a vulnerability

Please report suspected vulnerabilities by email to <daniel@codesections.com>, **not** in a public
issue or pull request.  Please include the versions of `_` and Rakudo that you used, a short piece of
code that shows the problem, and what an attacker could do with it.

Reports are kept private until a fix has been released.  The fix's release notes will credit you,
unless you'd rather they didn't.

## Supported versions

`_` is beta software: fixes go into the latest release only.

## Scope

`Test::Doctest::Markdown` *runs* the code in the Markdown files that you give it, including the code
in `<!-- doctest … -->` comments, which a rendered page doesn't show.  Only use it on files you trust.
That it runs their code is not a vulnerability.
