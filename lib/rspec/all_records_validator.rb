# frozen_string_literal: true

require_relative "all_records_validator/version"
require_relative "all_records_validator/invalid_records_error"

module RSpec
  module AllRecordsValidator
    # Validates every record of every target model, and raises InvalidRecordsError
    # listing all invalid records when there is any.
    def self.validate!(ignored_models: [], only_has_many: false)
      # STI subclasses are skipped because their records are loaded through the base class.
      target_classes = ApplicationRecord.descendants.reject do |klass|
        klass.abstract_class? ||
          klass.base_class != klass ||
          ignored_models.include?(klass) ||
          (only_has_many && klass.reflect_on_all_associations(:has_many).blank?)
      end

      invalid_records = []
      target_classes.sort_by(&:name).each do |klass|
        klass.find_each do |record|
          invalid_records << record unless record.valid?
        end
      end

      raise InvalidRecordsError.new(invalid_records) unless invalid_records.empty?

      true
    end
  end
end
