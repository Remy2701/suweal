# Changelog

## Version 0.12.1
Released on January 1st, 2027

### Improvements
- Added support for `live` queries using WSS.

## Version 0.12.0
Released on December 31st, 2026

### New features
- Added support for the `kill` operation in SurrealDB WebSocket connections.
- Added `live` support for `SELECT` queries in SurrealQL.

### Bug fixes
- Fixed discarded socket errors in SurrealDB WebSocket connections.

## Version 0.11.0
Released on December 9th, 2026

### New features
- Added support for `Duration` type in SurrealQL.
- Added duration configuration for `DefineAccess` nodes.

## Version 0.10.0
Released on December 5th, 2026

### New features
- Added support for `Contains`, `ContainsAll`, and `ContainsNone` operators in SurrealQL.
- Added support for `Casting` nodes in SurrealQL.

### Bug fixes
- Replaced `None` with `Null` in SurrealQL value handling.

## Version 0.9.0
Released on November 27th, 2026.

### Dependencies
- Upgraded omcg to v0.4.0
- Upgraded pont to v1.3.0

### New features
- Added support for `Bytes` type in SurrealQL

## Version 0.8.1
Released on November 22nd 2026

### Bug fixes
- Replaced /sql endpoint with /rpc endpoint in `run_sql` function to support improve parameter support.

## Version 0.8.0
Released on November 21st 2026.

### Improvements
- **[BREAKING]** Changed `JWTConfiguration` fields to use `Node` instead of `String`
- Updated `replace_variables` function to handle `JWTConfiguration`
- Added node namespace's with modifier functions for future backward compatibility

## Previous Versions
Previous versions are not documented, please refer to the version control history for details.