require_relative 'engine'
require 'minitest/autorun'

class TestReplicationEngine < Minitest::Test
  def setup
    @source = Database.new
    @target = Database.new
  end

  def test_empty_databases
    engine = ReplicationEngine.new(@source, @target)
    summary = engine.replicate!
    assert_empty summary
  end

  def test_insert_all_rows
    @source.add_table('users', 'id')
    @source.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    @source.table('users').add_row({ 'id' => 2, 'name' => 'Bob' })
    engine = ReplicationEngine.new(@source, @target)
    summary = engine.replicate!
    assert_equal 2, @target.table('users').rows.size
    assert_equal 2, summary['users'].size
    actions = summary['users'].map { |h| h[:action] }.sort
    assert_equal ['insert', 'insert'], actions
  end

  def test_no_changes
    @source.add_table('users', 'id')
    @source.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    @target.add_table('users', 'id')
    @target.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    engine = ReplicationEngine.new(@source, @target)
    summary = engine.replicate!
    assert_empty summary
  end

  def test_update_row
    @source.add_table('users', 'id')
    @source.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    @target.add_table('users', 'id')
    @target.table('users').add_row({ 'id' => 1, 'name' => 'Alicia' })
    engine = ReplicationEngine.new(@source, @target)
    summary = engine.replicate!
    assert_equal 'Alice', @target.table('users').find_row(1)['name']
    assert_equal 1, summary['users'].size
    assert_equal 'update', summary['users'].first[:action]
  end

  def test_delete_row
    @source.add_table('users', 'id')
    @source.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    @target.add_table('users', 'id')
    @target.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    @target.table('users').add_row({ 'id' => 2, 'name' => 'Bob' })
    engine = ReplicationEngine.new(@source, @target)
    summary = engine.replicate!
    assert_nil @target.table('users').find_row(2)
    assert_equal 1, summary['users'].size
    assert_equal 'delete', summary['users'].first[:action]
  end

  def test_create_missing_table
    @source.add_table('orders', 'order_id')
    @source.table('orders').add_row({ 'order_id' => 101, 'amount' => 50 })
    engine = ReplicationEngine.new(@source, @target)
    summary = engine.replicate!
    assert @target.table('orders')
    assert_equal 1, @target.table('orders').rows.size
    assert_equal 1, summary['orders'].size
    assert_equal 'insert', summary['orders'].first[:action]
  end

  def test_idempotent_replication
    @source.add_table('users', 'id')
    @source.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    engine = ReplicationEngine.new(@source, @target)
    first = engine.replicate!
    second = engine.replicate!
    assert_empty second
  end

  def test_duplicate_primary_key_in_source
    @source.add_table('users', 'id')
    @source.table('users').add_row({ 'id' => 1, 'name' => 'Alice' })
    assert_raises(RuntimeError) do
      @source.table('users').add_row({ 'id' => 1, 'name' => 'Bob' })
    end
  end

  def test_missing_primary_key_in_row
    @source.add_table('users', 'id')
    assert_raises(RuntimeError) do
      @source.table('users').add_row({ 'name' => 'Alice' })
    end
  end
end

if __FILE__ == $0
  source = Database.new
  target = Database.new
  source.add_table('products', 'sku')
  source.table('products').add_row({ 'sku' => 'ABC', 'price' => 10 })
  source.table('products').add_row({ 'sku' => 'XYZ', 'price' => 20 })
  engine = ReplicationEngine.new(source, target)
  puts 'Initial replication summary:'
  puts engine.replicate!.inspect
  puts 'Target state after replication:'
  puts target.table('products').rows.inspect
end
