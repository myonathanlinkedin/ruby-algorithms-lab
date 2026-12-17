require_relative 'core'

# Simple assertion helper – raises on failure.
def assert(condition, message = 'assertion failed')
  raise RuntimeError, message unless condition
end

# Unit tests for shortest path (Dijkstra)
def test_shortest_path
  g = DirectedGraph.new
  g.add_edge('A', 'B', 4)
  g.add_edge('A', 'C', 2)
  g.add_edge('C', 'B', 1)
  g.add_edge('B', 'D', 1)
  g.add_edge('C', 'D', 5)

  dist, path = g.shortest_path('A', 'D')
  assert(dist == 4, "expected distance 4, got #{dist}")
  assert(path == %w[A C B D], "expected path A->C->B->D, got #{path.inspect}")

  # Unreachable target
  dist2, path2 = g.shortest_path('D', 'A')
  assert(dist2 == Float::INFINITY, 'distance should be infinity for unreachable')
  assert(path2.empty?, 'path should be empty for unreachable')
end

# Unit tests for critical path on a DAG
def test_critical_path
  g = DirectedGraph.new
  # Example from project scheduling literature
  g.add_edge('Start', 'A', 3)
  g.add_edge('Start', 'B', 2)
  g.add_edge('A', 'C', 2)
  g.add_edge('B', 'C', 4)
  g.add_edge('C', 'D', 2)
  g.add_edge('D', 'End', 3)

  cp = g.critical_path
  assert(cp[:duration] == 10, "expected duration 10, got #{cp[:duration]}")
  # Critical vertices should be Start, B, C, D, End (longest path Start->B->C->D->End)
  expected_critical = %w[Start B C D End]
  assert(cp[:critical] == expected_critical, "expected critical #{expected_critical}, got #{cp[:critical]}")
  # Early start of 'End' must equal total duration
  assert(cp[:early]['End'] == 10, "early[End] should be 10")
  # Late start of 'Start' must be 0
  assert(cp[:late]['Start'] == 0, "late[Start] should be 0")
end

# Test detection of cycles for critical_path
def test_cycle_detection
  g = DirectedGraph.new
  g.add_edge(1, 2, 1)
  g.add_edge(2, 3, 1)
  g.add_edge(3, 1, 1) # creates a cycle
  raised = false
  begin
    g.critical_path
  rescue ArgumentError => e
    raised = true
    assert(e.message == 'graph contains a cycle', 'unexpected error message')
  end
  assert(raised, 'critical_path should raise on cyclic graph')
end

# Run all tests
def run_tests
  test_shortest_path
  test_critical_path
  test_cycle_detection
  puts 'All tests passed.'
end

if __FILE__ == $PROGRAM_NAME
  run_tests
end
