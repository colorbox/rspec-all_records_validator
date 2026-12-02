# frozen_string_literal: true

ENV['DB'] ||= 'sqlite3'
require 'active_record/railtie'

module RSpec::AllRecordsValidatorTestApp
  Application = Class.new(Rails::Application) do
    # Rails.root
    config.root = __dir__

    config.eager_load = false
    config.active_support.deprecation = :log

    rake_tasks do
      load 'active_record/railties/databases.rake'
    end
  end.initialize!
end

ActiveRecord::Tasks::DatabaseTasks.root ||= Rails.root
ActiveRecord::Tasks::DatabaseTasks.drop_current 'test'
ActiveRecord::Tasks::DatabaseTasks.create_current 'test'

# models
class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true
end

class Foo < ApplicationRecord
  validates :name, length: {maximum: 10}
  has_many :foo_children
end

class FooChild < ApplicationRecord
  belongs_to :foo
end

class Bar < ApplicationRecord
  validates :name, length: {maximum: 10}
  has_many :bar_children
end

class BarChild < ApplicationRecord
  belongs_to :bar
end

class Baz < ApplicationRecord
  validates :name, length: {maximum: 10}
  validates :name, presence: true, on: :publish
end

# a model behind an intermediate abstract class
class AbstractBase < ApplicationRecord
  self.abstract_class = true
end

class Qux < AbstractBase
  validates :name, length: {maximum: 10}
end

# STI
class Animal < ApplicationRecord
end

class Dog < Animal
  cattr_accessor :validation_count, default: 0

  validates :name, length: {maximum: 10}
  after_validation { self.class.validation_count += 1 }
end

# a model whose table has no primary key
class Event < ApplicationRecord
  validates :name, length: {maximum: 10}
end

# a model whose table does not exist
class Tableless < ApplicationRecord
end

# a model which does not inherit from ApplicationRecord
class Standalone < ActiveRecord::Base
  validates :name, length: {maximum: 10}
end

# migrations
class CreateAllTables < ActiveRecord::Migration[5.0]
  def self.up
    ActiveRecord::Base.establish_connection :test
    create_table(:foos) {|t| t.string :name; t.references :bar, foreign_key: true }
    create_table(:foo_children) {|t| t.references :foo }
    create_table(:bars) {|t| t.references :foo; t.string :name; t.index :name, unique: true }
    create_table(:bar_children) {|t| t.references :bar }
    create_table(:bazs) {|t| t.string :name; t.index :name, unique: true }
    create_table(:quxes) {|t| t.string :name }
    create_table(:animals) {|t| t.string :type; t.string :name }
    create_table(:events, id: false) {|t| t.string :name }
    create_table(:standalones) {|t| t.string :name }

    ActiveRecord::Base.establish_connection :test
  end

  def self.down
    drop_table(:foos)
    drop_table(:foo_children)
    drop_table(:bars)
    drop_table(:bar_children)
    drop_table(:bazs)
    drop_table(:quxes)
    drop_table(:animals)
    drop_table(:events)
    drop_table(:standalones)

    ActiveRecord::Base.establish_connection :test
  end
end
