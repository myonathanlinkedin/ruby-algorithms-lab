require 'minitest/autorun'
require_relative 'core'

class TestShortestPathAlgorithms < Minitest::Test
  def test_unweighted_bfs_vs_dijkstra
    g = Graph.new(5)
    g.add_edge(0, 1).add_edge(0, 2).add_edge(1, 3).add_edge(2, 3).add_edge(3, 4)
    bfs_dist = g.shortest_path(0, algorithm: :bfs)
    dijkstra_dist = g.shortest_path(0, algorithm: :dijkstra_heap)
    assert_equal bfs_dist, dijkstra_dist
  end

  def test_dense_graph_array_vs_heap
    v = 30
    g = Graph.new(v)
    v.times do |i|
      (i + 1...v).each do |j|
        w = 1 + ((i * j) % 10)
        g.add_edge(i, j, w)
        g.add_edge(j, i, w)
      end
    end
    src = 0
    dist_array = g.shortest_path(src, algorithm: :dijkstra_array)
    dist_heap = g.shortest_path(src, algorithm: :dijkstra_heap)
    assert_equal dist_array, dist_heap
  end

  def test_bellman_ford_negative_weights
    g = Graph.new(4)
    g.add_edge(0, 1, 4)
    g.add_edge(0, 2, 5)
    g.add_edge(1, 2, -3)
    g.add_edge(2, 3, 2)
    distances = g.shortest_path(0, algorithm: :bellman_ford)
    expected = [0, 4, 1, 3]
    assert_equal expected, distances
  end

  def test_negative_cycle_detection
    g = Graph.new(3)
    g.add_edge(0, 1, 1)
    g.add_edge(1, 2, -2)
    g.add_edge(2, 0, -2)
    assert_raises(RuntimeError) { g.shortest_path(0, algorithm: :bellman_ford) }
  end

  def test_auto_selection_sparse
    g = Graph.new(6)
    g.add_edge(0, 1, 2)
    g.add_edge(1, 2, 3)
    g.add_edge(2, 3, 4)
    g.add_edge(3, 4, 5)
    g.add_edge(4, 5, 6)
    assert_equal :dijkstra_heap, g.auto_select_algorithm
    distances = g.shortest_path(0)
    expected = [0, 2, 5, 9, 14, 20]
    assert_equal expected, distances
  end

  def test_auto_selection_dense
    v = 20
    g = Graph.new(v)
    v.times do |i|
      (i + 1...v).each do |j|
        g.add_edge(i, j, 1)
        g.add_edge(j, i, 1)
      end
    end
    assert_equal :dijkstra_array, g.auto_select_algorithm
    distances = g.shortest_path(0)
    expected = Array.new(v, 0)
    (1...v).each { |i| expected[i] = 1 }
    assert_equal expected, distances
  end

  def test_memory_estimates
    g = Graph.new(10)
    15.times { |i| g.add_edge(i % 10, (i + 3) % 10, 1) }
    assert_in_delta 800, g.memory_estimate(:dijkstra_heap), 500
    assert_in_delta 200, g.memory_estimate(:dijkstra_array), 100
    assert_in_delta 600, g.memory_estimate(:bellman_ford), 300
    assert_in_delta 300, g.memory_estimate(:bfs), 150
  end
end

if __FILE__ == $PROGRAM_NAME
  puts 'Running basic demonstration...'
  g = Graph.new(4)
  g.add_edge(0, 1, 1).add_edge(0, 2, 4).add_edge(1, 2, 2).add_edge(2, 3, 1)
  puts "Auto-selected algorithm: #{g.auto_select_algorithm}"
  puts "Shortest distances from 0: #{g.shortest_path(0).inspect}"
end
