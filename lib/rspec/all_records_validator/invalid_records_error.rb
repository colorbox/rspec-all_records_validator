# frozen_string_literal: true

module RSpec
  module AllRecordsValidator
    # Raised by validate! when one or more invalid records are found.
    # Every invalid record is available through #records (with its #errors populated).
    class InvalidRecordsError < StandardError
      MAX_REPORTED_RECORDS = 20

      attr_reader :records

      def initialize(records)
        @records = records
        super(build_message)
      end

      private

      def build_message
        count = records.size
        lines = ["#{count} invalid #{count == 1 ? 'record' : 'records'} found:"]
        records.first(MAX_REPORTED_RECORDS).each do |record|
          lines << "  #{label(record)}: #{record.errors.full_messages.join(', ')}"
        end
        lines << "  ... and #{count - MAX_REPORTED_RECORDS} more" if count > MAX_REPORTED_RECORDS
        lines.join("\n")
      end

      def label(record)
        klass = record.class
        return klass.name unless klass.primary_key

        "#{klass.name}##{Array(record.id).join(',')}"
      end
    end
  end
end
