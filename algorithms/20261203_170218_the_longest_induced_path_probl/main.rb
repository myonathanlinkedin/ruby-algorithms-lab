# frozen_string_literal: true

require_relative 'core'
require 'minitest/autorun'
require 'set'

class TestLongestInducedPath < Minitest::Test
  def test_empty_graph
    g = Graph.new
    solver = LongestInducedPathSolver.new(g)
    assert_equal [], solver.longest_induced_path
    assert_equal [], solver.greedy_induced_path
  end

  def test_single_vertex
    g = Graph.new
    g.add_edge(:a, :a) rescue nil # ignore self‑loop attempt
    # Manually add isolated vertex
    g.adjacency[:a] = {}
    solver = LongestInducedPathSolver.new(g)
    assert_equal [:a], solver.longest_induced_path
    assert_equal [:a], solver.greedy_induced_path
  end

  def test_path_graph
    # 1 - 2 - 3 - 4
    g = Graph.new
    g.add_edge(1, 2).add_edge(2, 3).add_edge(3, 4)
    solver = LongestInducedPathSolver.new(g)
    assert_equal [1, 2, 3, 4], solver.longest_induced_path
    # Greedy may start at 1 and succeed
    assert_includes [[1, 2, 3, 4], [4, 3, 2, 1]], solver.greedy_induced_path
  end

  def test_cycle_graph
    # 1 - 2 - 3 - 1 (triangle)
    g = Graph.new
    g.add_edge(1, 2).add_edge(2, 3).add_edge(3, 1)
    solver = LongestInducedPathSolver.new(g)
    # Longest induced path in a triangle is any two vertices
    longest = solver.longest_induced_path
    assert_equal 2, longest.size
    assert longest.all? { |v| [1, 2, 3].include?(v) }

    greedy = solver.greedy_induced_path
    assert_equal 2, greedy.size
  end

  def test_star_graph
    #   2
    #   |
    # 1-0-3
    #   |
    #   4
    g = Graph.new
    g.add_edge(0, 1).add_edge(0, 2).add_edge(0, 3).add_edge(0, 4)
    solver = LongestInducedPathSolver.new(g)
    # Any leaf‑center‑leaf forms an induced path of length 3
    longest = solver.longest_induced_path
    assert_equal 3, longest.size
    assert_includes longest, 0
    assert longest.all? { |v| [0, 1, 2, 3, 4].include?(v) }

    greedy = solver.greedy_induced_path
    assert_equal 3, greedy.size
  end

  def test_complex_graph
    # Graph:
    # 1-2-3-4
    # |   |
    # 5   6
    # Longest induced path is 5-1-2-3-4-6 (size 6)
    g = Graph.new
    g.add_edge(1, 2).add_edge(2, 3).add_edge(3, 4)
    g.add_edge(1, 5).add_edge(4, 6)
    solver = LongestInducedPathSolver.new(g)
    longest = solver.longest_induced_path
    assert_equal 6, longest.size
    assert_equal [5, 1, 2, 3, 4, 6], longest

    greedy = solver.greedy_induced_path
    # Greedy may not reach optimal size but must be a valid induced path
    assert(greedy.size <= 6)
    assert induced_path_valid?(g, greedy)
  end

  private

  # Helper to verify induced property of a path.
  def induced_path_valid?(graph, path)
    return true if path.empty? || path.size == 1

    path.each_with_index do |v, i|
      ((i + 2)...path.size).each do |j|
        return false if graph.adjacent?(v, path[j])
      end
    end
    true
  end
end

# Entry point for manual execution.
if __FILE__ == $PROGRAM_NAME
  puts 'Running a quick demonstration...'
  g = Graph.new
  g.add_edge('A', 'B').add_edge('B', 'C').add_edge('C', 'D')
  g.add_edge('B', 'E')
  solver = LongestInducedPathSolver.new(g)
  puts "Exact longest induced path: #{solver.longest_induced_path.inspect}"
  puts "Greedy induced path: #{solver.greedy_induced_path.inspect}"
end
