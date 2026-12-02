# frozen_string_literal: true

require 'rspec/core/sandbox'
require 'rspec/all_records_validator/rspec'

RSpec.describe RSpec::AllRecordsValidator::RSpecIntegration do
  after do
    [Foo, Bar, Baz].each(&:delete_all)
    RSpec::AllRecordsValidator.stop_tracking
    RSpec::AllRecordsValidator.reset_configuration!
  end

  # Runs an example group in an isolated RSpec, and returns the exception of its only example
  def run_example(*group_args, &example_block)
    RSpec::Core::Sandbox.sandboxed do |config|
      described_class.install(config)
      group = RSpec.describe('sandboxed group', *group_args) { it('example', &example_block) }
      group.run
      group.examples.first.execution_result.exception
    end
  end

  def create_invalid(klass)
    klass.new(name: 'n' * 11).save(validate: false)
  end

  it 'passes a system spec which leaves only valid records' do
    exception = run_example(type: :system) { Foo.create }

    expect(exception).to be_nil
  end

  it 'fails a system spec which leaves an invalid record' do
    exception = run_example(type: :system) { Foo.new(name: 'n' * 11).save(validate: false) }

    expect(exception).to be_a(RSpec::AllRecordsValidator::InvalidRecordsError)
  end

  it 'validates feature specs' do
    exception = run_example(type: :feature) { Foo.new(name: 'n' * 11).save(validate: false) }

    expect(exception).to be_a(RSpec::AllRecordsValidator::InvalidRecordsError)
  end

  it 'does not validate other spec types' do
    exception = run_example(type: :model) { Foo.new(name: 'n' * 11).save(validate: false) }

    expect(exception).to be_nil
  end

  it 'validates the spec types in the configuration' do
    RSpec::AllRecordsValidator.configure { |config| config.spec_types = [:request] }

    expect(run_example(type: :request) { Foo.new(name: 'n' * 11).save(validate: false) }).to be_a(RSpec::AllRecordsValidator::InvalidRecordsError)
    expect(run_example(type: :system) { Foo.new(name: 'n' * 11).save(validate: false) }).to be_nil
  end

  it 'skips examples with all_records_validation: false' do
    exception = run_example(type: :system, all_records_validation: false) { Foo.new(name: 'n' * 11).save(validate: false) }

    expect(exception).to be_nil
  end

  it 'validates examples with all_records_validation: true regardless of the type' do
    exception = run_example(all_records_validation: true) { Foo.new(name: 'n' * 11).save(validate: false) }

    expect(exception).to be_a(RSpec::AllRecordsValidator::InvalidRecordsError)
  end

  it 'keeps the original failure of an already failed example' do
    exception = run_example(type: :system) do
      Foo.new(name: 'n' * 11).save(validate: false)
      raise 'original failure'
    end

    expect(exception).to be_a(RuntimeError).and have_attributes(message: 'original failure')
  end

  it 'uses the configuration' do
    RSpec::AllRecordsValidator.configure { |config| config.ignored_models = [Foo] }
    exception = run_example(type: :system) { Foo.new(name: 'n' * 11).save(validate: false) }

    expect(exception).to be_nil
  end

  context 'when only_touched is enabled' do
    before do
      RSpec::AllRecordsValidator.configure { |config| config.only_touched = true }
    end

    it 'ignores invalid records of the tables the example did not write to' do
      create_invalid(Baz)
      exception = run_example(type: :system) { Foo.create }

      expect(exception).to be_nil
    end

    it 'fails when the example writes an invalid record' do
      exception = run_example(type: :system) { Foo.new(name: 'n' * 11).save(validate: false) }

      expect(exception).to be_a(RSpec::AllRecordsValidator::InvalidRecordsError)
    end

    it 'stops tracking after the example' do
      run_example(type: :system) { Foo.create }
      Bar.create

      expect(RSpec::AllRecordsValidator.touched_tables).to contain_exactly('foos')
    end
  end

  context 'when only_touched is disabled (default)' do
    it 'validates every table' do
      create_invalid(Baz)
      exception = run_example(type: :system) { Foo.create }

      expect(exception).to be_a(RSpec::AllRecordsValidator::InvalidRecordsError)
    end
  end
end
