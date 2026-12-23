require 'test/unit'
require_relative 'engine'

class TestGraphSignalProcessing < Test::Unit::TestCase
  def setup
    # Simple triangle graph (3 nodes, fully connected)
    @triangle = Graph.new(3, [[0, 1], [1, 2], [2, 0]])
    # Path graph with an isolated node (4 nodes)
    @path_with_isolated = Graph.new(4, [[0, 1], [1, 2]])
    @processor_triangle = GraphSignalProcessor.new(@triangle)
    @processor_path = GraphSignalProcessor.new(@path_with_isolated)
  end

  def test_adjacency_and_degree
    assert_equal([1, 2], @triangle.neighbors(0).sort)
    assert_equal(2, @triangle.degree(0))
    assert_equal([], @path_with_isolated.neighbors(3))
    assert_equal(0, @path_with_isolated.degree(3))
  end

  def test_laplacian_matrix_triangle
    l = @processor_triangle.laplacian_matrix
    expected = Matrix[
      [2, -1, -1],
      [-1, 2, -1],
      [-1, -1, 2]
    ]
    assert_equal(expected, l)
  end

  def test_laplacian_matrix_path_with_isolated
    l = @processor_path.laplacian_matrix
    expected = Matrix[
      [1, -1, 0, 0],
      [-1, 2, -1, 0],
      [0, -1, 1, 0],
      [0, 0, 0, 0]
    ]
    assert_equal(expected, l)
  end

  def test_smoothing_reduces_variance
    # Signal: high value on node 0, low elsewhere.
    signal = Signal.new(@triangle, {0 => 10.0, 1 => 0.0, 2 => 0.0})
    smoothed = @processor_triangle.smooth(signal, alpha: 0.5, iterations: 2)
    vals = smoothed.to_a
    # After diffusion the values should be more balanced.
    variance_before = variance(signal.to_a)
    variance_after = variance(vals)
    assert(variance_after < variance_before, 'variance should decrease after smoothing')
  end

  def test_isolated_node_unchanged_by_smoothing
    signal = Signal.new(@path_with_isolated, {0 => 5.0, 1 => 5.0, 2 => 5.0, 3 => 100.0})
    smoothed = @processor_path.smooth(signal, alpha: 0.7, iterations: 3)
    assert_equal(100.0, smoothed[3], 'isolated node must retain its original value')
  end

  def test_high_pass_residual
    signal = Signal.new(@triangle, {0 => 3.0, 1 => 3.0, 2 => 3.0})
    high = @processor_triangle.high_pass(signal, alpha: 0.5, iterations: 1)
    # Uniform signal should be completely removed by low‑pass, leaving zero residual.
    assert_equal([0.0, 0.0, 0.0], high.to_a.map { |v| v.round(6) })
  end

  private

  def variance(arr)
    mean = arr.sum / arr.size
    arr.map { |x| (x - mean)**2 }.sum / arr.size
  end
end

# Demonstration when the file is executed directly.
if __FILE__ == $PROGRAM_NAME
  puts 'Running basic demonstration...'
  g = Graph.new(5, [[0,1],[1,2],[2,3],[3,4]])
  sig = Signal.new(g, {0=>1.0,1=>2.0,2=>3.0,3=>4.0,4=>5.0})
  processor = GraphSignalProcessor.new(g)
  puts "Original signal: #{sig.to_a.inspect}"
  smoothed = processor.smooth(sig, alpha:0.6, iterations:4)
  puts "Smoothed signal: #{smoothed.to_a.map { |v| v.round(4) }.inspect}"
  high = processor.high_pass(sig, alpha:0.6, iterations:4)
  puts "High‑pass residual: #{high.to_a.map { |v| v.round(4) }.inspect}"
end
