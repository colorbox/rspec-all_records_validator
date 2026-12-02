# frozen_string_literal: true

require_relative "all_records_validator/version"

module RSpec
  module AllRecordsValidator
    def self.validate!(ignored_models: [], only_has_many: false)
      # STI subclasses are skipped because their records are loaded through the base class.
      target_classes = ApplicationRecord.descendants.reject do |klass|
        klass.abstract_class? ||
          klass.base_class != klass ||
          ignored_models.include?(klass) ||
          (only_has_many && klass.reflect_on_all_associations(:has_many).blank?)
      end

      target_classes.each do |klass|
        klass.find_each(&:validate!)
      end
    end
  end
end
