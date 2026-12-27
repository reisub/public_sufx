# Changelog
All notable changes to this project will be documented in this file.

Releases that update only the public suffix list won't be listed in the changelog.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.10.20261223] - 2026-12-28

### Fixed

- Invalid UTF-8 right after a character like `©`, `®` or an emoji is invalid input like any other invalid UTF-8. Before, `public_suffix/1`, `public_suffix?/1` and `prevailing_rule/1` raised an `ArgumentError` for it

## [0.9.20261223] - 2026-12-27

### Fixed

- Empty input and input that ends with more than one dot are invalid: `public_suffix/1` and `prevailing_rule/1` return `nil` and `public_suffix?/1` returns `false`. Before, `public_suffix?("")` returned `true` and `public_suffix("com..")` returned `""`

### Changed

- Updated the bundled public suffix list

## [0.8.20261117] - 2026-11-19

### Security

- Require idna 8.0, which rejects over-long domain labels right away; before, a single long label could keep the CPU busy for seconds or minutes. public_sufx only passes the bundled public suffix list to idna at compile time, but depending on it no longer holds a project's idna at an affected version

### Changed

- Updated the bundled public suffix list

## [0.8.20261106] - 2026-11-07

### Fixed

- `public_suffix?/1` canonicalizes its input like `public_suffix/1` does, so upper-case letters, a trailing dot, IDNA dot variants (`。`, `．`, `｡`) and non-NFC Unicode no longer make a public suffix look like a regular domain
- Matching takes linear time; it used to take quadratic time, so a long input could take seconds
- `download_data_on_compile` verifies the server certificate explicitly (httpc only does by default since OTP 26), times out instead of hanging, and refuses an incomplete download
- Wildcard rules no longer add bogus rules such as `*ck`

### Changed

- OTP 26 is now the minimum supported version
- Updated the bundled public suffix list
- A trailing dot is ignored: `public_suffix("foo.github.io.")` returns `"github.io"` instead of `""`
- Inputs longer than 4096 bytes or with invalid UTF-8 are invalid: `public_suffix/1` and `prevailing_rule/1` return `nil` and `public_suffix?/1` returns `false`

## [0.7.20260507] - 2026-05-10

### Changed

- Elixir 1.15 is now the minimum supported version

## [0.6.20250722] - 2025-07-30

### Changed

- automated monthly updates for the public suffix list we ship

## [0.6.0] - 2025-04-20

### Changed

- `download_data_on_compile` is now false by default, see [reasons](https://github.com/reisub/public_sufx/issues/1)
- support Elixir 1.14
- upate cached rules list

## [0.5.0] - 2025-04-09

### Changed

- Forked `axelson/publicsuffix-elixir`
- Rewrote parsing and rule storage logic
