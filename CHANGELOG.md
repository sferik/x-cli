# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Security

- Strip control characters from everything printed, so a post, name, bio
  or message can't send escape sequences to your terminal. CSV written to
  a file or another program is left as it is. Reported by
  [张延坤 (Yankun Zhang)](https://github.com/Zykis1024).

## [6.0.0] - 2026-03-02

### Added

- Command-line interface for the X API
- X API client library (x-api) for HTTP, auth, and retry primitives
- OAuth 1.0a and OAuth 2.0 authentication support
- Automatic retry with backoff for transient API errors
- V1.1 and V2 X API support with automatic fallback
- Streaming support for filtered and sampled streams
- Column-aligned output formatting
- YAML configuration file support
- Bash completion support

[Unreleased]: https://github.com/sferik/x-cli/compare/6c8505f723000b4313d3d6d4554f6d6beaead4bc...HEAD
[6.0.0]: https://github.com/sferik/x-cli/tree/6c8505f723000b4313d3d6d4554f6d6beaead4bc
