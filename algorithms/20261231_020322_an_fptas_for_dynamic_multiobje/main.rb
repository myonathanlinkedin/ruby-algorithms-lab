require 'minitest/autorun'
require_relative 'core'

class TestMultiObjectiveShortestPath < Minitest::Test
  def setup
    @g = Graph.new(4)
    # Edge weights: [cost, time]
    @g.add_edge(0, 1, [1, 5])
    @g.add_edge(0, 2, [2, 2])
    @g.add_edge(1, 3, [3, 1])
    @g.add_edge(2, 3, [1, 4])
    @g.add_edge(1, 2, [1, 1])
    @mosp = MultiObjectiveShortestPath.new(@g, 2)
  end

  def test_exact_pareto_frontier
    # With epsilon = 1, scaling is trivial, algorithm should return exact frontier
    frontier = @mosp.approximate(0, 3, 1.0)
    expected = [
      [4, 6], # 0->1->3
      [4, 6], # 0->2->3
      [4, 6]  # 0->1->2->3 (dominated)
    ]
    # Since algorithm may return duplicates, we deduplicate
    frontier = frontier.uniq
    assert_includes frontier, [4, 6]
    assert_equal 1, frontier.size
  end

  def test_approximation
    frontier = @mosp.approximate(0, 3, 0.5)
    # With epsilon 0.5, scaling may merge labels; still should contain a feasible path
    assert_includes frontier, [4, 6]
  end

  def test_no_path
    g = Graph.new(2)
    mosp = MultiObjectiveShortestPath.new(g, 2)
    frontier = mosp.approximate(0, 1, 0.5)
    assert_empty frontier
  end

  def test_invalid_epsilon
    assert_raises(ArgumentError) { @mosp.approximate(0, 3, 0) }
    assert_raises(ArgumentError) { @mosp.approximate(0, 3, 1.5) }
  end

  def test_multiple_objectives
    g = Graph.new(3)
    g.add_edge(0, 1, [1, 2, 3])
    g.add_edge(1, 2, [4, 5, 6])
    g.add_edge(0, 2, [10, 10, 10])
    mosp = MultiObjectiveShortestPath.new(g, 3)
    frontier = mosp.approximate(0, 2, 0.5)
    assert_includes frontier, [5, 7, 9]
  end
end

# Demonstration block
if __FILE__ == $0
  g = Graph.new(5)
  g.add_edge(0, 1, [1, 4])
  g.add_edge(0, 2, [2, 2])
  g.add_edge(1, 3, [3, 1])
  g.add_edge(2, 3, [1, 3])
  g.add_edge(3, 4, [2, 2])
  g.add_edge(1, 2, [1, 1])
  mosp = MultiObjectiveShortestPath.new(g, 2)
  puts 'Approximate Pareto frontier from 0 to 4 (epsilon=0.5):'
  frontier = mosp.approximate(0, 4, 0.5)
  frontier.each do |vec|
    puts vec.inspect
  end
end
