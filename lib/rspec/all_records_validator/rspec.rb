# frozen_string_literal: true

require "rspec/core"
require_relative "../all_records_validator"

module RSpec
  module AllRecordsValidator
    # Hooks which run validate! after each example of the configured spec types.
    #
    #   require 'rspec/all_records_validator/rspec'
    #
    # An example (or group) can opt out with `all_records_validation: false`
    # metadata, and opt in regardless of its type with `all_records_validation: true`.
    module RSpecIntegration
      METADATA_KEY = :all_records_validation

      class << self
        def install(config)
          config.before(:each) { |example| RSpecIntegration.before_example(example) }
          config.after(:each) { |example| RSpecIntegration.after_example(example) }
        end

        def enabled?(example)
          flag = example.metadata[METADATA_KEY]
          return flag ? true : false unless flag.nil?

          AllRecordsValidator.configuration.spec_types.include?(example.metadata[:type])
        end

        def before_example(example)
          return unless enabled?(example)

          AllRecordsValidator.start_tracking if AllRecordsValidator.configuration.only_touched
        end

        def after_example(example)
          return unless enabled?(example)

          begin
            # An already failed example is not validated, to keep its failure readable.
            AllRecordsValidator.validate! unless example.exception
          ensure
            AllRecordsValidator.stop_tracking
          end
        end
      end
    end
  end
end

RSpec.configure do |config|
  RSpec::AllRecordsValidator::RSpecIntegration.install(config)
end
