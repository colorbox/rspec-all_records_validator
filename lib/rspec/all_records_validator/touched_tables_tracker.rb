# frozen_string_literal: true

require "set"
require "active_support"
require "active_support/notifications"

module RSpec
  module AllRecordsValidator
    # Records the names of the tables which received INSERT / UPDATE statements,
    # by listening to the sql.active_record notification.
    #
    # Notifications are process wide, so writes made by the application server
    # thread of a system spec are recorded too.
    class TouchedTablesTracker
      IDENTIFIER = /[`"\[]?[\w$]+[`"\]]?/.freeze
      WRITE_SQL = %r{
        \A(?:\s|/\*.*?\*/)*
        (?:INSERT(?:\s+OR\s+\w+|\s+IGNORE)?\s+INTO|REPLACE\s+INTO|UPDATE)\s+
        ((?:#{IDENTIFIER}\.)*#{IDENTIFIER})
      }imx.freeze

      def initialize
        @tables = Set.new
        @mutex = Mutex.new
        @subscriber = nil
      end

      # Forgets previously recorded tables and starts recording.
      def start
        stop
        @mutex.synchronize { @tables.clear }
        @subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
          record(args.last[:sql])
        end
      end

      def stop
        return unless @subscriber

        ActiveSupport::Notifications.unsubscribe(@subscriber)
        @subscriber = nil
      end

      def started?
        !@subscriber.nil?
      end

      def tables
        @mutex.synchronize { @tables.dup }
      end

      def touched?(table_name)
        name = table_name.to_s
        @mutex.synchronize { @tables.include?(name) || @tables.include?(name.split(".").last) }
      end

      def record(sql)
        match = WRITE_SQL.match(sql.to_s)
        return unless match

        name = match[1].delete('`"[]')
        @mutex.synchronize do
          @tables << name
          # Also keep the bare name so that schema qualified names match Model.table_name
          @tables << name.split(".").last
        end
      end
    end
  end
end
