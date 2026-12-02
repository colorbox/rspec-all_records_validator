# frozen_string_literal: true

RSpec.describe RSpec::AllRecordsValidator do
  after do
    Foo.delete_all
    Bar.delete_all
  end

  context 'With golden path' do
    before do
      Foo.create
      Bar.create
    end

    it 'All Records are valid' do
      expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
    end
  end

  context 'With invalid data' do
    context 'With invalid non-abstract record' do
      before do
        foo = Foo.new(name: 'n'*11)
        foo.save(validate: false)
        Bar.create
      end

      it 'One record is invalid' do
        expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It ignores models in ignored_models' do
        expect { RSpec::AllRecordsValidator.validate!(ignored_models: [Foo]) }.not_to raise_error
      end

      it 'It ignores models in except' do
        expect { RSpec::AllRecordsValidator.validate!(except: [Foo]) }.not_to raise_error
        expect { RSpec::AllRecordsValidator.validate!(except: [Bar]) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It validates only models in only' do
        expect { RSpec::AllRecordsValidator.validate!(only: [Bar, Baz]) }.not_to raise_error
        expect { RSpec::AllRecordsValidator.validate!(only: [Foo]) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It validates only models for which the block returns truthy' do
        expect { RSpec::AllRecordsValidator.validate! { |klass| klass != Foo } }.not_to raise_error
        expect { RSpec::AllRecordsValidator.validate! { |klass| klass == Foo } }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end
    end

    context 'With invalid abstract record' do
      before do
        bar = Bar.new(name: 'n'*11)
        bar.save(validate: false)
        Bar.abstract_class = true
      end

      after do
        Bar.abstract_class = false
      end

      it 'It ignores an abstract class records' do
        expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
      end
    end

    context 'With invalid non-has_many model records' do
      before do
        baz = Baz.new(name: 'n'*11)
        baz.save(validate: false)
      end

      after do
        Baz.first.destroy!
      end

      it 'It ignores when only_has_many is true' do
        expect { RSpec::AllRecordsValidator.validate!(only_has_many: true) }.not_to raise_error
      end

      it 'It raise validation error when only_has_many is false' do
        expect { RSpec::AllRecordsValidator.validate!(only_has_many: false) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end
    end

    context 'With invalid record of a model behind an intermediate abstract class' do
      before do
        Qux.new(name: 'n'*11).save(validate: false)
      end

      after do
        Qux.delete_all
      end

      it 'It raise validation error' do
        expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end
    end

    context 'With invalid STI subclass record' do
      before do
        Dog.new(name: 'n'*11).save(validate: false)
        Dog.validation_count = 0
      end

      after do
        Animal.delete_all
      end

      it 'It raise validation error' do
        expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It validates the record only once' do
        expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
        expect(Dog.validation_count).to eq 1
      end

      it 'It ignores the record when the STI base class is ignored' do
        expect { RSpec::AllRecordsValidator.validate!(ignored_models: [Animal]) }.not_to raise_error
      end
    end

    context 'With invalid record of a model without a primary key' do
      before do
        Event.new(name: 'n'*11).save(validate: false)
      end

      after do
        Event.delete_all
      end

      it 'It raise validation error' do
        expect { RSpec::AllRecordsValidator.validate! }.to raise_error(/^  Event: Name is too long/)
      end
    end

    context 'With invalid record of a model which does not inherit from ApplicationRecord' do
      before do
        Standalone.new(name: 'n'*11).save(validate: false)
      end

      after do
        Standalone.delete_all
      end

      it 'It ignores the record by default' do
        expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
      end

      it 'It raise validation error when base_class is ActiveRecord::Base' do
        expect { RSpec::AllRecordsValidator.validate!(base_class: ActiveRecord::Base) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It accepts base_class as a class name' do
        expect { RSpec::AllRecordsValidator.validate!(base_class: 'ActiveRecord::Base') }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It raise validation error when base_class is the model itself' do
        expect { RSpec::AllRecordsValidator.validate!(base_class: Standalone) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end

      it 'It raise validation error when the application has no ApplicationRecord' do
        hide_const('ApplicationRecord')

        expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
      end
    end
  end

  context 'With a model without a table' do
    it 'It ignores the model' do
      expect(Tableless.table_exists?).to be false
      expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
    end
  end

  context 'With a record which is invalid only in a specific validation context' do
    before do
      Baz.create
    end

    after do
      Baz.delete_all
    end

    it 'It uses the default validation context by default' do
      expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
    end

    it 'It raise validation error when the context is given' do
      expect { RSpec::AllRecordsValidator.validate!(context: :publish) }.to raise_error(/Baz#\d+: Name can't be blank/)
    end
  end

  describe 'error report' do
    def create_invalid(klass)
      klass.new(name: 'n'*11).tap { |record| record.save(validate: false) }
    end

    it 'It collects every invalid record of every model' do
      foo = create_invalid(Foo)
      bar = create_invalid(Bar)
      Foo.create

      expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError) { |error|
        expect(error.records).to contain_exactly(foo, bar)
        expect(error.message).to eq(<<~MESSAGE.chomp)
          2 invalid records found:
            Bar##{bar.id}: Name is too long (maximum is 10 characters)
            Foo##{foo.id}: Name is too long (maximum is 10 characters)
        MESSAGE
      }
    end

    it 'It uses the singular form for one record' do
      create_invalid(Foo)

      expect { RSpec::AllRecordsValidator.validate! }.to raise_error(/\A1 invalid record found:/)
    end

    it 'It truncates a long list' do
      limit = RSpec::AllRecordsValidator::InvalidRecordsError::MAX_REPORTED_RECORDS
      (limit + 2).times { create_invalid(Foo) }

      expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError) { |error|
        expect(error.records.size).to eq(limit + 2)
        expect(error.message.lines.size).to eq(limit + 2)
        expect(error.message).to end_with('... and 2 more')
      }
    end
  end

  describe 'only_touched' do
    def create_invalid(klass)
      klass.new(name: 'n'*11).tap { |record| record.save(validate: false) }
    end

    after do
      Baz.delete_all
      RSpec::AllRecordsValidator.stop_tracking
    end

    it 'is disabled by default' do
      expect(RSpec::AllRecordsValidator.configuration.only_touched).to be false
    end

    it 'raises when tracking was not started' do
      expect { RSpec::AllRecordsValidator.validate!(only_touched: true) }.to raise_error(ArgumentError, /start_tracking/)
    end

    it 'validates only the tables written to since start_tracking' do
      create_invalid(Baz)
      RSpec::AllRecordsValidator.start_tracking
      Foo.create

      expect(RSpec::AllRecordsValidator.touched_tables).to contain_exactly('foos')
      expect { RSpec::AllRecordsValidator.validate!(only_touched: true) }.not_to raise_error
      expect { RSpec::AllRecordsValidator.validate! }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
    end

    it 'detects records inserted while tracking' do
      RSpec::AllRecordsValidator.start_tracking
      foo = create_invalid(Foo)

      expect { RSpec::AllRecordsValidator.validate!(only_touched: true) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError) { |error|
        expect(error.records).to eq([foo])
      }
    end

    it 'detects records updated while tracking' do
      foo = Foo.create
      RSpec::AllRecordsValidator.start_tracking
      foo.update_column(:name, 'n' * 11)

      expect { RSpec::AllRecordsValidator.validate!(only_touched: true) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
    end

    it 'detects writes made by another thread' do
      RSpec::AllRecordsValidator.start_tracking
      Thread.new { create_invalid(Foo) }.join

      expect { RSpec::AllRecordsValidator.validate!(only_touched: true) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
    end

    it 'forgets the tables of the previous tracking' do
      RSpec::AllRecordsValidator.start_tracking
      create_invalid(Foo)
      RSpec::AllRecordsValidator.start_tracking

      expect(RSpec::AllRecordsValidator.touched_tables).to be_empty
      expect { RSpec::AllRecordsValidator.validate!(only_touched: true) }.not_to raise_error
    end

    it 'does not record after stop_tracking' do
      RSpec::AllRecordsValidator.start_tracking
      RSpec::AllRecordsValidator.stop_tracking
      Foo.create

      expect(RSpec::AllRecordsValidator.touched_tables).to be_empty
    end
  end

  describe '.configure' do
    before do
      Foo.new(name: 'n'*11).save(validate: false)
    end

    after do
      RSpec::AllRecordsValidator.reset_configuration!
    end

    it 'It provides the default options of validate!' do
      RSpec::AllRecordsValidator.configure { |config| config.ignored_models = [Foo] }

      expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
    end

    it 'It is overridden by the options of validate!' do
      RSpec::AllRecordsValidator.configure { |config| config.ignored_models = [Foo] }

      expect { RSpec::AllRecordsValidator.validate!(ignored_models: []) }.to raise_error(RSpec::AllRecordsValidator::InvalidRecordsError)
    end

    it 'It accepts a filter' do
      RSpec::AllRecordsValidator.configure { |config| config.filter = ->(klass) { klass != Foo } }

      expect { RSpec::AllRecordsValidator.validate! }.not_to raise_error
    end
  end
end
