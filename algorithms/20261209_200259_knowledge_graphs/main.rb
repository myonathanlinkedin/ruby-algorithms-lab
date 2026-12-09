require 'test/unit'
require_relative 'engine'

class KnowledgeGraphTest < Test::Unit::TestCase
  def setup
    @g = KnowledgeGraph.new
    @g.add_node('Alice')
    @g.add_node('Bob')
    @g.add_node('Carol')
    @g.add_node('Dave')
    @g.add_edge('Alice', 'Bob', 'knows')
    @g.add_edge('Bob', 'Carol', 'knows')
    @g.add_edge('Carol', 'Dave', 'knows')
  end

  def test_node_addition_and_duplicate_handling
    assert_equal 4, @g.node_count
    @g.add_node('Alice', { age: 30 })
    assert_equal 4, @g.node_count
    assert_equal({ age: 30 }, @g.neighbors('Alice').empty? ? {} : @g.instance_variable_get(:@nodes)['Alice'].properties)
  end

  def test_edge_addition_and_type_filtering
    assert_equal 3, @g.edge_count
    @g.add_edge('Alice', 'Carol', 'likes')
    assert_equal 4, @g.edge_count
    assert_equal ['Bob'], @g.neighbors('Alice')
    assert_equal ['Carol'], @g.neighbors('Alice', 'likes')
  end

  def test_missing_node_error_on_edge_creation
    assert_raises(ArgumentError) { @g.add_edge('Alice', 'Eve', 'knows') }
    assert_raises(ArgumentError) { @g.add_edge('Eve', 'Bob', 'knows') }
  end

  def test_neighbors_method
    assert_equal ['Bob'], @g.neighbors('Alice')
    assert_equal [], @g.neighbors('Dave')
    assert_equal [], @g.neighbors('Alice', 'likes')
  end

  def test_shortest_path_basic
    path = @g.shortest_path('Alice', 'Dave')
    assert_equal ['Alice', 'Bob', 'Carol', 'Dave'], path
  end

  def test_shortest_path_with_type_filter
    @g.add_edge('Alice', 'Dave', 'likes')
    path = @g.shortest_path('Alice', 'Dave', 'likes')
    assert_equal ['Alice', 'Dave'], path
    # When filtered to a non‑existent type, path should be nil
    assert_nil @g.shortest_path('Alice', 'Dave', 'hates')
  end

  def test_shortest_path_no_connection
    @g.add_node('Eve')
    assert_nil @g.shortest_path('Eve', 'Alice')
  end

  def test_self_path
    assert_equal ['Bob'], @g.shortest_path('Bob', 'Bob')
  end
end

# Demo execution (runs when file is executed directly)
if __FILE__ == $PROGRAM_NAME
  puts 'Running KnowledgeGraph demo...'
  graph = KnowledgeGraph.new
  graph.add_node('Ruby')
  graph.add_node('Python')
  graph.add_node('Java')
  graph.add_edge('Ruby', 'Python', 'influences')
  graph.add_edge('Python', 'Java', 'influences')
  puts "Neighbors of Ruby: #{graph.neighbors('Ruby').inspect}"
  puts "Shortest path Ruby -> Java: #{graph.shortest_path('Ruby', 'Java').inspect}"
end
