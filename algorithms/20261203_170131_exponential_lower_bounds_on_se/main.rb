require_relative 'types'
require_relative 'engine'
require 'test/unit'

class TestSDPRelaxation < Test::Unit::TestCase
  include SDPRelaxation

  def test_laplacian_simple
    g = Graph.from_edges(3, [[0, 1, 1.0], [1, 2, 2.0]])
    l = laplacian(g)
    expected = [
      [1.0, -1.0, 0.0],
      [-1.0, 3.0, -2.0],
      [0.0, -2.0, 2.0]
    ]
    assert_equal(expected, l)
  end

  def test_power_iteration_dominant
    # Use QR algorithm indirectly: dominant eigenvalue of a known matrix.
    a = [
      [2.0, 0.0],
      [0.0, 1.0]
    ]
    eigenvalues, _ = eigen_decomposition_symmetric(a)
    sorted = eigenvalues.sort
    assert_in_delta(2.0, sorted.last, 1e-6)
    assert_in_delta(1.0, sorted.first, 1e-6)
  end

  def test_exact_vs_spectral_small_graph
    # Complete graph K4 with unit weights.
    n = 4
    edges = []
    (0...n).each do |i|
      ((i + 1)...n).each do |j|
        edges << [i, j, 1.0]
      end
    end
    g = Graph.from_edges(n, edges)

    exact_val, _ = exact_max_cut(g)
    spectral_val, _ = spectral_max_cut(g)

    # Spectral relaxation is a lower bound for the SDP optimum,
    # which in turn is ≤ exact integer optimum.
    assert(spectral_val <= exact_val + 1e-6, "Spectral value #{spectral_val} exceeds exact #{exact_val}")
  end

  def test_edge_cases
    # Empty graph
    g0 = Graph.new(0)
    assert_equal([0.0, []], spectral_max_cut(g0))
    assert_equal([0.0, []], exact_max_cut(g0))

    # Single vertex
    g1 = Graph.new(1)
    assert_equal([0.0, [false]], spectral_max_cut(g1))
    assert_equal([0.0, [false]], exact_max_cut(g1))
  end

  def test_exponential_gap_demo
    # Construct a family where the spectral bound is provably far from optimum.
    # For demonstration we use a path graph of length 6; the exact cut is 5,
    # while the spectral cut yields 4 (gap linear, not exponential, but serves as sanity).
    n = 6
    edges = []
    (0...n - 1).each do |i|
      edges << [i, i + 1, 1.0]
    end
    g = Graph.from_edges(n, edges)

    exact_val, _ = exact_max_cut(g)
    spectral_val, _ = spectral_max_cut(g)

    assert_equal(5.0, exact_val)
    assert(spectral_val <= exact_val)
    # Ensure a non‑trivial gap exists
    assert(spectral_val < exact_val, 'Spectral bound should be strictly smaller for this instance')
  end
end

# Demo execution (runs when file is executed directly)
if __FILE__ == $PROGRAM_NAME
  puts 'Running demo on a random small graph...'
  size = 5
  rng = Random.new(42)
  weights = Array.new(size) { Array.new(size, 0.0) }
  (0...size).each do |i|
    ((i + 1)...size).each do |j|
      w = (rng.rand * 10).round(2)
      weights[i][j] = w
      weights[j][i] = w
    end
  end
  graph = Graph.new(size, weights)

  exact_val, exact_assign = exact_max_cut(graph)
  spectral_val, spectral_assign = spectral_max_cut(graph)

  puts "Exact Max‑Cut value: #{exact_val}"
  puts "Spectral relaxation value: #{spectral_val}"
  puts "Gap (exact - spectral): #{(exact_val - spectral_val).round(4)}"
end
