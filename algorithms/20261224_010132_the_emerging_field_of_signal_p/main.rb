# Verification driver and demonstration

require_relative 'engine'
require 'test/unit'

class TestGraphSignalProcessing < Test::Unit::TestCase
  def test_degree_vector
    g = Graph.new(3, [[0, 1, 1.0], [1, 2, 2.0]])
    assert_equal([1.0, 3.0, 2.0], g.degree_vector)
  end

  def test_laplacian_basic
    # Triangle graph with unit weights
    g = Graph.new(3, [[0, 1, 1.0], [1, 2, 1.0], [2, 0, 1.0]])
    l = GraphSignalProcessing.laplacian_matrix(g)
    expected = [
      [ 2.0, -1.0, -1.0],
      [-1.0,  2.0, -1.0],
      [-1.0, -1.0,  2.0]
    ]
    assert_equal(expected, l)
  end

  def test_normalized_adjacency
    g = Graph.new(2, [[0, 1, 3.0]])
    n_adj = GraphSignalProcessing.normalized_adjacency(g)
    # Degrees are [3,3]; sqrt inverse = 1/√3
    inv = 1.0 / Math.sqrt(3.0)
    expected = [
      [0.0, 3.0 * inv * inv],
      [3.0 * inv * inv, 0.0]
    ]
    assert_in_delta(expected[0][1], n_adj[0][1], 1e-12)
    assert_in_delta(expected[1][0], n_adj[1][0], 1e-12)
  end

  def test_diffusion_preserves_constant_signal
    g = Graph.new(4, [[0,1,1],[1,2,1],[2,3,1],[3,0,1]])
    const_signal = Signal.new([5.0, 5.0, 5.0, 5.0])
    result = GraphSignalProcessing.diffusion_filter(g, const_signal, 0.5, 3)
    # Constant signal should remain unchanged (within numerical tolerance)
    result.each { |v| assert_in_delta(5.0, v, 1e-12) }
  end

  def test_diffusion_smooths_high_frequency_signal
    # Path graph 0-1-2 with unit weights
    g = Graph.new(3, [[0,1,1],[1,2,1]])
    # Signal: high at ends, low in middle
    signal = Signal.new([10.0, 0.0, 10.0])
    result = GraphSignalProcessing.diffusion_filter(g, signal, 0.5, 2)
    # After diffusion the middle value should increase, ends should decrease
    assert(result[1] > 0.0, 'middle vertex should gain value')
    assert(result[0] < 10.0 && result[2] < 10.0, 'end vertices should lose value')
  end

  def test_empty_graph
    g = Graph.new(0, [])
    assert_nothing_raised { GraphSignalProcessing.laplacian_matrix(g) }
    assert_nothing_raised { GraphSignalProcessing.normalized_adjacency(g) }
  end

  def test_single_node_graph
    g = Graph.new(1, [])
    l = GraphSignalProcessing.laplacian_matrix(g)
    assert_equal([[0.0]], l)
    n_adj = GraphSignalProcessing.normalized_adjacency(g)
    assert_equal([[0.0]], n_adj)
    signal = Signal.new([42.0])
    result = GraphSignalProcessing.diffusion_filter(g, signal, 0.5, 5)
    assert_equal([42.0], result)
  end
end

# Demonstration when file is executed directly
if __FILE__ == $0
  puts 'Running simple demonstration of graph diffusion...'
  # Simple 5‑node star graph (node 0 connected to all others)
  edges = (1..4).map { |i| [0, i, 1.0] }
  g = Graph.new(5, edges)
  # Initial signal: impulse at leaf node 4
  signal = Signal.new([0.0, 0.0, 0.0, 0.0, 1.0])
  puts "Initial signal: #{signal.values.inspect}"
  filtered = GraphSignalProcessing.diffusion_filter(g, signal, 0.4, 4)
  puts "After diffusion (4 steps, alpha=0.4): #{filtered.map { |v| v.round(4) }.inspect}"
end
