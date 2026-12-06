# frozen_string_literal: true

module RSpec
  module AllRecordsValidator
    # Default options for RSpec::AllRecordsValidator.validate!.
    # Options passed to validate! take precedence over these.
    class Configuration
      # Models that are never validated.
      attr_accessor :ignored_models
      # Additional models to skip (merged with ignored_models).
      attr_accessor :except
      # When set, only these models are validated.
      attr_accessor :only
      # Validate only models which have a has_many association.
      attr_accessor :only_has_many
      # Callable which receives a model class; the model is validated only when it returns truthy.
      attr_accessor :filter
      # Models are searched in the descendants of this class (class or class name).
      # Defaults to ApplicationRecord, or ActiveRecord::Base when it is not defined.
      attr_accessor :base_class
      # Validation context passed to valid?. nil means the default context (:update for persisted records).
      attr_accessor :context
      # Validate only models whose table was written to since start_tracking was called.
      attr_accessor :only_touched
      # Spec types validated by the RSpec integration (rspec/all_records_validator/rspec).
      attr_accessor :spec_types

      def initialize
        @ignored_models = []
        @except = []
        @only = nil
        @only_has_many = false
        @filter = nil
        @base_class = nil
        @context = nil
        @only_touched = false
        @spec_types = %i[system feature]
      end
    end
  end
end
