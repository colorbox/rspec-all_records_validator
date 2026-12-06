# frozen_string_literal: true

require "active_record"

require_relative "all_records_validator/version"
require_relative "all_records_validator/configuration"
require_relative "all_records_validator/invalid_records_error"
require_relative "all_records_validator/touched_tables_tracker"

module RSpec
  module AllRecordsValidator
    class << self
      def configuration
        @configuration ||= Configuration.new
      end

      def configure
        yield configuration
      end

      def reset_configuration!
        @configuration = Configuration.new
      end

      # Validates every record of every target model, and raises InvalidRecordsError
      # listing all invalid records when there is any.
      #
      # Models are searched in the descendants of base_class (a class or a class name),
      # which defaults to ApplicationRecord, or ActiveRecord::Base when the application
      # has no ApplicationRecord.
      #
      # ignored_models / except list the models to skip, and only limits the models
      # to validate. When a block is given, only the models for which the block
      # returns truthy are validated.
      #
      # context is the validation context passed to valid?. nil means the default
      # context (:update for persisted records).
      #
      # With only_touched, only the models whose table was written to since
      # start_tracking are validated.
      #
      # Each option falls back to the value in RSpec::AllRecordsValidator.configuration
      # when omitted.
      def validate!(ignored_models: nil, except: nil, only: nil, only_has_many: nil,
                    base_class: nil, context: nil, only_touched: nil, &filter)
        config = configuration
        only_touched = config.only_touched if only_touched.nil?
        if only_touched && !tracker.started?
          raise ArgumentError, "only_touched requires RSpec::AllRecordsValidator.start_tracking to be called " \
                               "before the records are written (e.g. in a before hook)"
        end

        models = target_models(
          base_class: resolve_base_class(base_class || config.base_class),
          ignored_models: Array(ignored_models || config.ignored_models) + Array(except || config.except),
          only: only || config.only,
          only_has_many: only_has_many.nil? ? config.only_has_many : only_has_many,
          only_touched: only_touched,
          filter: filter || config.filter
        )

        context ||= config.context

        invalid_records = []
        models.each do |klass|
          each_record(klass) do |record|
            invalid_records << record unless record.valid?(context)
          end
        end

        raise InvalidRecordsError.new(invalid_records) unless invalid_records.empty?

        true
      end

      # Starts recording the tables written to, for validate!(only_touched: true).
      # Tables recorded by a previous tracking are forgotten.
      def start_tracking
        tracker.start
      end

      def stop_tracking
        tracker.stop
      end

      # Names of the tables written to since start_tracking.
      def touched_tables
        tracker.tables
      end

      private

      def tracker
        @tracker ||= TouchedTablesTracker.new
      end

      def resolve_base_class(base_class)
        case base_class
        when nil then Object.const_defined?(:ApplicationRecord) ? ::ApplicationRecord : ActiveRecord::Base
        when String, Symbol then Object.const_get(base_class.to_s)
        else base_class
        end
      end

      def target_models(base_class:, ignored_models:, only:, only_has_many:, only_touched:, filter:)
        only = Array(only) unless only.nil?

        models = [base_class, *base_class.descendants].select do |klass|
          next false if klass.name.nil? || klass.abstract_class?
          # STI subclasses are skipped because their records are loaded through the base class.
          next false if klass.base_class != klass
          next false if ignored_models.include?(klass)
          next false if only && !only.include?(klass)
          next false if only_has_many && klass.reflect_on_all_associations(:has_many).blank?
          next false if filter && !filter.call(klass)
          next false if only_touched && !tracker.touched?(klass.table_name)

          klass.table_exists?
        end

        models.sort_by(&:name)
      end

      def each_record(klass, &block)
        # find_each needs a primary key to load records in batches
        if klass.primary_key
          klass.find_each(&block)
        else
          klass.all.each(&block)
        end
      end
    end
  end
end
