require_relative 'types'
require_relative 'engine'
require 'test/unit'

# Helper to build a triangle (K3).
def build_triangle
  g = Graph.new(3)
  g.add_edge(0, 1)
  g.add_edge(1, 2)
  g.add_edge(0, 2)
  g
end

# Helper to build a path of length 3 (P4).
def build_path4
  g = Graph.new(4)
  g.add_edge(0, 1)
  g.add_edge(1, 2)
  g.add_edge(2, 3)
  g
end

# Helper to build a 5‑cycle (C5).
def build_cycle5
  g = Graph.new(5)
  (0...5).each { |i| g.add_edge(i, (i + 1) % 5) }
  g
end

# Helper to build K4 (complete graph on 4 vertices).
def build_complete4
  g = Graph.new(4)
  (0...4).each do |i|
    ((i + 1)...4).each { |j| g.add_edge(i, j) }
  end
  g
end

class MaxFFreeSolverTest < Test::Unit::TestCase
  def test_triangle_free_path
    g = build_path4
    forbidden = [build_triangle] # forbid triangles
    solver = MaxFFreeSolver.new(forbidden)
    result = solver.solve(g)
    assert_equal(4, result.size, 'Path P4 should be entirely triangle‑free')
  end

  def test_triangle_free_cycle5
    g = build_cycle5
    forbidden = [build_triangle]
    solver = MaxFFreeSolver.new(forbidden)
    result = solver.solve(g)
    assert_equal(5, result.size, 'C5 contains no triangle, whole graph is optimal')
  end

  def test_triangle_free_complete4
    g = build_complete4
    forbidden = [build_triangle]
    solver = MaxFFreeSolver.new(forbidden)
    result = solver.solve(g)
    # In K4 any three vertices form a triangle, so max triangle‑free set has size 2.
    assert_equal(2, result.size, 'Maximum triangle‑free induced subgraph of K4 has size 2')
  end

  def test_empty_graph
    g = Graph.new(0)
    forbidden = [build_triangle]
    solver = MaxFFreeSolver.new(forbidden)
    result = solver.solve(g)
    assert_equal(0, result.size, 'Empty graph should yield empty solution')
  end

  def test_isolated_vertices
    g = Graph.new(3) # three isolated vertices
    forbidden = [build_triangle]
    solver = MaxFFreeSolver.new(forbidden)
    result = solver.solve(g)
    assert_equal(3, result.size, 'All isolated vertices are trivially triangle‑free')
  end
end

# Demonstration driver (executed when file is run directly)
if __FILE__ == $PROGRAM_NAME
  puts 'Running demonstration on a 5‑cycle (C5) with triangle forbidden...'
  graph = build_cycle5
  forbidden = [build_triangle]
  solver = MaxFFreeSolver.new(forbidden)
  best = solver.solve(graph)
  puts "Maximum F‑free induced subgraph size: #{best.size}"
  puts "Vertices kept: #{best.inspect}"
end
