## [Unreleased]

- Validate models that inherit from `ApplicationRecord` through an intermediate abstract class. They were silently skipped before
- Test against Ruby 4.0 on CI (matrix is now 3.2, 3.3, 3.4, 4.0 and head)
- **Breaking:** `validate!` now checks every record and raises `RSpec::AllRecordsValidator::InvalidRecordsError` (instead of `ActiveRecord::RecordInvalid` for the first invalid record). The message lists the model, id and errors of each invalid record, and the records are available through `#records`
- Add the `base_class` option to change the class whose descendants are validated. It defaults to `ApplicationRecord`, and falls back to `ActiveRecord::Base` when the application has no `ApplicationRecord` (`validate!` raised `NameError` before)
- Skip models whose table does not exist, and support models without a primary key
- Add `activerecord` as a runtime dependency
- Add the `only` and `except` options and a block filter to `validate!`
- Add the `context` option to validate with a specific validation context
- Add `RSpec::AllRecordsValidator.configure` for the default options of `validate!`
- Add `rspec/all_records_validator/rspec`, which sets up the hook for system and feature specs. Examples can opt out with `all_records_validation: false` metadata, and already failed examples are not validated
- Add the opt-in `only_touched` option (with `start_tracking` / `stop_tracking`) to validate only the tables written to during the example. It is disabled by default

## [0.1.0] - 2022-07-12

- Use `find_each` instead of `each` to load records in batches

## [0.0.9] - 2022-06-23

- Add the `only_has_many` option. Models without a `has_many` association are validated again by default

## [0.0.8] - 2022-05-29

- Skip models without a `has_many` association

## [0.0.7] - 2022-05-13

- First tagged release
