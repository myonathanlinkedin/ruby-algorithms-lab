require 'minitest/autorun'
require_relative 'core'

# frozen_string_literal: true

class TestDebateGraph < Minitest::Test
  def setup
    @graph = DebateGraph.new
    @graph.add_node('A', 'Algorithms must be transparent')
    @graph.add_node('B', 'Transparency improves trust')
    @graph.add_node('C', 'Too much transparency harms privacy')
    @graph.add_node('D', 'Privacy is a fundamental right')
  end

  def test_add_node_duplicate
    assert_raises(ArgumentError) { @graph.add_node('A', 'Duplicate') }
  end

  def test_add_edge_and_neighbors
    @graph.add_edge('A', 'B', :supports)
    @graph.add_edge('A', 'C', :contradicts)
    assert_equal(['B'], @graph.neighbors('A', :supports))
    assert_equal(['C'], @graph.neighbors('A', :contradicts))
    assert_equal(['B', 'C'].sort, @graph.neighbors('A').sort)
  end

  def test_invalid_edge_type
    assert_raises(ArgumentError) { @graph.add_edge('A', 'B', :invalid) }
  end

  def test_path_exists
    @graph.add_edge('A', 'B')
    @graph.add_edge('B', 'D')
    assert @graph.path_exists?('A', 'D')
    refute @graph.path_exists?('D', 'A')
  end

  def test_cycle_detection
    @graph.add_edge('A', 'B')
    @graph.add_edge('B', 'C')
    @graph.add_edge('C', 'A')
    assert @graph.cyclic?
  end

  def test_topological_sort_acyclic
    @graph.add_edge('A', 'B')
    @graph.add_edge('B', 'D')
    @graph.add_edge('A', 'C')
    order = @graph.topological_sort
    # Verify that each edge respects ordering
    assert order.index('A') < order.index('B')
    assert order.index('A') < order.index('C')
    assert order.index('B') < order.index('D')
  end

  def test_topological_sort_cycle_raises
    @graph.add_edge('A', 'B')
    @graph.add_edge('B', 'A')
    assert_raises(RuntimeError) { @graph.topological_sort }
  end

  def test_degree_centrality
    @graph.add_edge('A', 'B')
    @graph.add_edge('C', 'A')
    assert_equal(2, @graph.degree_centrality('A')) # one out, one in
    assert_equal(1, @graph.degree_centrality('B')) # one in
    assert_equal(1, @graph.degree_centrality('C')) # one out
  end

  def test_invalid_node_operations
    assert_raises(ArgumentError) { @graph.neighbors('Z') }
    assert_raises(ArgumentError) { @graph.add_edge('A', 'Z') }
    assert_raises(ArgumentError) { @graph.path_exists?('Z', 'A') }
    assert_raises(ArgumentError) { @graph.degree_centrality('Z') }
  end
end

# Demonstration entrypoint (runs tests when executed directly)
if __FILE__ == $0
  Minitest.run
end
