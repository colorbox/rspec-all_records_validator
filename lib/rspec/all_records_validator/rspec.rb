# frozen_string_literal: true

require "rspec/core"
require_relative "../all_records_validator"

module RSpec
  module AllRecordsValidator
    # Hook which runs validate! after each example of the configured spec types.
    #
    #   require 'rspec/all_records_validator/rspec'
    #
    # An example (or group) can opt out with `all_records_validation: false`
    # metadata, and opt in regardless of its type with `all_records_validation: true`.
    module RSpecIntegration
      METADATA_KEY = :all_records_validation

      class << self
        def install(config)
          config.after(:each) { |example| RSpecIntegration.after_example(example) }
        end

        def enabled?(example)
          flag = example.metadata[METADATA_KEY]
          return flag ? true : false unless flag.nil?

          AllRecordsValidator.configuration.spec_types.include?(example.metadata[:type])
        end

        def after_example(example)
          return unless enabled?(example)

          # An already failed example is not validated, to keep its failure readable.
          AllRecordsValidator.validate! unless example.exception
        end
      end
    end
  end
end

RSpec.configure do |config|
  RSpec::AllRecordsValidator::RSpecIntegration.install(config)
end
