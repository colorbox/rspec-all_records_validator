# RSpec::AllRecordsValidator

Check all ActiveRecord object validation after system spec.

This gem is designed for: [rspec-rails](https://github.com/rspec/rspec-rails)

It validates every record of the loaded models that inherit from `ApplicationRecord` (or from `ActiveRecord::Base` when the application has no `ApplicationRecord`), and raises `RSpec::AllRecordsValidator::InvalidRecordsError` listing every invalid record.
Abstract classes and models without a table are skipped, and records of STI subclasses are validated through their base class.

## Setup

### Install

Add this line to your application's Gemfile in test group:

```ruby
group :test do
  gem 'rspec-all_records_validator'
end
```

And then execute:

```
$ bundle install
```

### Configure

Add below to your `spec_helper.rb`

```ruby
require 'rspec/all_records_validator/rspec'
```

All records are validated after each system spec and feature spec.
An example which has already failed is not validated.

Options are set with `RSpec::AllRecordsValidator.configure`.

#### Avoid validation for specific models

You can avoid validation for specific models:

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.ignored_models = [DoNotValidateThisModel]
end
```

`except` is an alias of `ignored_models`. To validate only specific models, use `only` or `filter`:

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.only = [User, Comment]
  config.filter = ->(model) { !model.name.start_with?('Legacy') }
end
```

#### Avoid validation for models which have no `has_many` association

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.only_has_many = true
end
```

#### Validate with a specific validation context

Records are validated with the default context (`:update` for saved records), so validations with `on: :create` or a custom context do not run.
Set `context` to run them:

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.context = :publish
end
```

#### Change the base class of the models to validate

Models are searched in the descendants of `base_class` (a class or a class name):

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.base_class = 'ActiveRecord::Base'
end
```

#### Change the spec types to validate

System specs and feature specs are validated by default:

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.spec_types = [:system, :feature, :request]
end
```

#### Avoid validation for specific examples

Use the `all_records_validation: false` metadata for examples or groups which create invalid records on purpose:

```ruby
it 'shows legacy data', all_records_validation: false do
  # ...
end
```

`all_records_validation: true` enables the validation regardless of the spec type.

#### Validate only the tables written to during the example

By default every record of every model is validated after each example, including fixtures and master data.
With `only_touched`, only the models whose table received an `INSERT` or `UPDATE` during the example are validated:

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.only_touched = true
end
```

Notes:

- Every record of a written table is validated, not only the written rows.
- Records which became invalid because of a change in another table (e.g. a deleted parent record) are not detected.
- Records created before the `before` hook of this gem runs (e.g. in `before(:all)`) are not regarded as written.

### Manual setup

Instead of requiring `rspec/all_records_validator/rspec`, you can call `validate!` wherever you like:

```ruby
require 'rspec/all_records_validator'

RSpec.configure do |config|
  config.after type: :system do
    RSpec::AllRecordsValidator.validate!
  end
end
```

`validate!` accepts the same options as `configure` (they take precedence over the configuration), and a block as a filter:

```ruby
RSpec::AllRecordsValidator.validate!(ignored_models: [DoNotValidateThisModel])
RSpec::AllRecordsValidator.validate!(only: [User, Comment])
RSpec::AllRecordsValidator.validate!(only_has_many: true)
RSpec::AllRecordsValidator.validate!(context: :publish)
RSpec::AllRecordsValidator.validate!(base_class: ActiveRecord::Base)
RSpec::AllRecordsValidator.validate! { |model| !model.name.start_with?('Legacy') }
```

To use `only_touched` manually, start tracking before the example:

```ruby
RSpec.configure do |config|
  config.before type: :system do
    RSpec::AllRecordsValidator.start_tracking
  end

  config.after type: :system do
    RSpec::AllRecordsValidator.validate!(only_touched: true)
    RSpec::AllRecordsValidator.stop_tracking
  end
end
```

### Error

When invalid records are found, the example fails with a list of them:

```
RSpec::AllRecordsValidator::InvalidRecordsError:
  2 invalid records found:
    Comment#3: Body can't be blank
    User#12: Name is too long (maximum is 10 characters)
```

The invalid records are available through the error:

```ruby
begin
  RSpec::AllRecordsValidator.validate!
rescue RSpec::AllRecordsValidator::InvalidRecordsError => e
  e.records # => [#<User id: 12, ...>, ...]
end
```

### Pro Tip

If you use fixtures or master data, ignoring those models speeds things up.

```ruby
RSpec::AllRecordsValidator.configure do |config|
  config.ignored_models = [MasterDataModel]
end
```

Or enable `only_touched` to skip the tables your examples do not write to.

## Contributing

Send me your pull requests.
