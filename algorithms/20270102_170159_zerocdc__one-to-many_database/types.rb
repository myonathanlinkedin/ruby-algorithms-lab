class Table
  attr_reader :name, :primary_key, :rows

  def initialize(name, primary_key)
    @name = name
    @primary_key = primary_key
    @rows = []
  end

  def add_row(row)
    raise 'Row must be a Hash' unless row.is_a?(Hash)
    raise 'Missing primary key' unless row.key?(@primary_key)
    if find_row(row[@primary_key])
      raise 'Duplicate primary key'
    end
    @rows << row.dup
  end

  def find_row(pk)
    @rows.find { |r| r[@primary_key] == pk }
  end

  def delete_row(pk)
    @rows.reject! { |r| r[@primary_key] == pk }
  end

  def update_row(pk, new_data)
    row = find_row(pk)
    raise 'Row not found' unless row
    row.merge!(new_data)
  end

  def rows_by_pk
    @rows.map { |r| [r[@primary_key], r] }.to_h
  end
end

class Database
  attr_reader :tables

  def initialize
    @tables = {}
  end

  def add_table(name, primary_key)
    raise 'Table already exists' if @tables.key?(name)
    @tables[name] = Table.new(name, primary_key)
  end

  def table(name)
    @tables[name]
  end
end
