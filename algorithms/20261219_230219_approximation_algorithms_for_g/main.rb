require 'minitest/autorun'
require_relative 'engine'

class TestGraphBurningApproximation < Minitest::Test
  # Helper to build a path graph with n vertices (0..n-1)
  def build_path(n)
    g = Graph.new
    (0...n).each { |i| g.add_vertex(i) }
    (0...n - 1).each { |i| g.add_edge(i, i + 1) }
    g
  end

  # Helper to build a star graph with centre 0 and leaves 1..n-1
  def build_star(n)
    g = Graph.new
    (0...n).each { |i| g.add_vertex(i) }
    (1...n).each { |i| g.add_edge(0, i) }
    g
  end

  # Helper to build a cycle graph with n vertices (0..n-1)
  def build_cycle(n)
    g = Graph.new
    (0...n).each { |i| g.add_vertex(i) }
    (0...n).each { |i| g.add_edge(i, (i + 1) % n) }
    g
  end

  # Brute‑force optimal burning number for tiny graphs (n ≤ 6)
  def optimal_burning_number(graph)
    verts = graph.vertices
    max_len = verts.size
    distances = graph.all_pairs_distances

    (1..max_len).each do |len|
      verts.repeated_permutation(len) do |seq|
        # compute burning time for this sequence
        max_time = 0
        verts.each do |v|
          best = Float::INFINITY
          seq.each_with_index do |src, idx|
            dist = distances[src][v] || Float::INFINITY
            time = dist + (idx + 1)
            best = time if time < best
          end
          max_time = best if best > max_time
        end
        return len if max_time <= len
      end
    end
    max_len
  end

  def test_single_vertex
    g = Graph.new
    g.add_vertex(0)
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    assert_equal [0], seq
    assert_equal 1, bn
    assert_equal 1, optimal_burning_number(g)
  end

  def test_path_graph_small
    g = build_path(5) # vertices 0..4, diameter 4
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    # Expected: diameter=4 (even) → seq length = 3, bn = 3
    assert_equal 3, seq.length
    assert_equal 3, bn
    opt = optimal_burning_number(g)
    assert bn <= 2 * opt, "Approximation factor exceeded"
  end

  def test_path_graph_odd
    g = build_path(6) # diameter 5 (odd)
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    # diameter odd → extra step
    assert_equal 3, seq.length
    assert_equal 4, bn
    opt = optimal_burning_number(g)
    assert bn <= 2 * opt
  end

  def test_star_graph
    g = build_star(7) # centre 0, leaves 1..6, diameter 2
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    # diameter even (2) → seq length = 2, bn = 2
    assert_equal 2, seq.length
    assert_equal 2, bn
    opt = optimal_burning_number(g)
    assert bn <= 2 * opt
  end

  def test_cycle_graph_even
    g = build_cycle(8) # diameter 4
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    assert_equal 3, seq.length
    assert_equal 3, bn
    opt = optimal_burning_number(g)
    assert bn <= 2 * opt
  end

  def test_cycle_graph_odd
    g = build_cycle(7) # diameter 3
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    # diameter odd → extra step
    assert_equal 2, seq.length
    assert_equal 3, bn
    opt = optimal_burning_number(g)
    assert bn <= 2 * opt
  end

  def test_complete_graph
    g = Graph.new
    (0...4).each { |i| g.add_vertex(i) }
    (0...4).each { |i| (i + 1...4).each { |j| g.add_edge(i, j) } }
    burner = GraphBurner.new(g)
    seq, bn = burner.approximate_burning
    # Complete graph diameter 1 (odd) → seq length = 1, bn = 2
    assert_equal 1, seq.length
    assert_equal 2, bn
    opt = optimal_burning_number(g)
    assert bn <= 2 * opt
  end
end

# Demo execution (runs when file is executed directly)
if __FILE__ == $0
  puts 'Running demonstration on a path graph with 9 vertices...'
  demo_graph = build_path(9)
  burner = GraphBurner.new(demo_graph)
  seq, bn = burner.approximate_burning
  puts "Ignition sequence: #{seq.inspect}"
  puts "Approximate burning number: #{bn}"
end
