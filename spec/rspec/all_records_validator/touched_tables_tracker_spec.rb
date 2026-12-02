# frozen_string_literal: true

RSpec.describe RSpec::AllRecordsValidator::TouchedTablesTracker do
  subject(:tracker) { described_class.new }

  {
    'INSERT INTO "foos" ("name") VALUES (?)' => 'foos',
    'INSERT INTO `foos` (`name`) VALUES (1)' => 'foos',
    'insert into foos (name) values (1)' => 'foos',
    'INSERT OR IGNORE INTO "foos" ("name") VALUES (1)' => 'foos',
    'INSERT IGNORE INTO `foos` (`name`) VALUES (1)' => 'foos',
    'REPLACE INTO `foos` (`name`) VALUES (1)' => 'foos',
    'UPDATE "foos" SET "name" = ? WHERE "foos"."id" = ?' => 'foos',
    "  \n UPDATE [foos] SET [name] = 1" => 'foos',
    '/* controller:foos */ UPDATE "foos" SET "name" = 1' => 'foos',
    'UPDATE "foos" SET "name" = 1 /* controller:foos */' => 'foos',
  }.each do |sql, table|
    it "records #{table} for #{sql.inspect}" do
      tracker.record(sql)

      expect(tracker.tables).to contain_exactly(table)
    end
  end

  it 'records both the qualified and the bare name of a schema qualified table' do
    tracker.record('INSERT INTO "public"."foos" ("name") VALUES (1)')

    expect(tracker.tables).to contain_exactly('public.foos', 'foos')
    expect(tracker.touched?('foos')).to be true
    expect(tracker.touched?('public.foos')).to be true
  end

  it 'matches a schema qualified table_name against a bare table name' do
    tracker.record('INSERT INTO "foos" ("name") VALUES (1)')

    expect(tracker.touched?('public.foos')).to be true
    expect(tracker.touched?('bars')).to be false
  end

  [
    'SELECT "foos".* FROM "foos"',
    'DELETE FROM "foos"',
    'BEGIN',
    "SELECT * FROM foos WHERE name = 'UPDATE bars SET'",
    nil,
  ].each do |sql|
    it "ignores #{sql.inspect}" do
      tracker.record(sql)

      expect(tracker.tables).to be_empty
    end
  end
end
