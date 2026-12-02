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
require 'rspec/all_records_validator'

RSpec.configure do |config|
  config.after type: :system do
    RSpec::AllRecordsValidator.validate!
  end
end
```

#### Avoid validation for specific models

You can avoid validation for specific models:

```ruby
RSpec.configure do |config|
  config.after type: :system do
    RSpec::AllRecordsValidator.validate!(ignored_models: [DoNotValidateThisModel])
  end
end
```

`except` is an alias of `ignored_models`. To validate only specific models, use `only` or a block:

```ruby
RSpec::AllRecordsValidator.validate!(only: [User, Comment])
RSpec::AllRecordsValidator.validate! { |model| !model.name.start_with?('Legacy') }
```

#### Avoid validation for models which have no `has_many` association

```ruby
RSpec.configure do |config|
  config.after type: :system do
    RSpec::AllRecordsValidator.validate!(only_has_many: true)
  end
end
```

#### Validate with a specific validation context

Records are validated with the default context (`:update` for saved records), so validations with `on: :create` or a custom context do not run.
Pass `context` to run them:

```ruby
RSpec.configure do |config|
  config.after type: :system do
    RSpec::AllRecordsValidator.validate!(context: :publish)
  end
end
```

#### Change the base class of the models to validate

Models are searched in the descendants of `base_class` (a class or a class name):

```ruby
RSpec.configure do |config|
  config.after type: :system do
    RSpec::AllRecordsValidator.validate!(base_class: ActiveRecord::Base)
  end
end
```


#### For feature spec

You can also use this for feature specs:

```ruby
RSpec.configure do |config|
  config.after type: :feature do
    RSpec::AllRecordsValidator.validate!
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
RSpec::AllRecordsValidator.validate!(ignored_models: [MasterDataModel])
```

## Contributing

Send me your pull requests.
