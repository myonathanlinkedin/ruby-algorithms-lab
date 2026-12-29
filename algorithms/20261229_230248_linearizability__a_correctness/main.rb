require 'minitest/autorun'
require_relative 'core'

class TestLinearizableStack < Minitest::Test
  def test_sequential_operations
    s = LinearizableStack.new
    s.push(1)
    s.push(2)
    assert_equal 2, s.pop
    assert_equal 1, s.pop
    assert_nil s.pop
    assert LinearizabilityChecker.linearizable?(s.history)
  end

  def test_concurrent_non_overlapping
    s = LinearizableStack.new
    t1 = Thread.new { s.push('a') }
    t2 = Thread.new { s.push('b') }
    t1.join
    t2.join
    t3 = Thread.new { s.pop }
    t4 = Thread.new { s.pop }
    t3.join
    t4.join
    # The exact order of pops is nondeterministic but must be a valid LIFO sequence.
    assert LinearizabilityChecker.linearizable?(s.history)
  end

  def test_concurrent_overlapping_non_linearizable
    # Manually craft a history that cannot be linearized:
    # Two pushes of distinct values, followed by two pops both returning the same value.
    ops = []
    ops << LinearizableStack::Operation.new(1, :push, 10, nil, 1, 2)
    ops << LinearizableStack::Operation.new(2, :push, 20, nil, 3, 4)
    ops << LinearizableStack::Operation.new(1, :pop, nil, 10, 5, 6)
    ops << LinearizableStack::Operation.new(2, :pop, nil, 10, 7, 8) # duplicate result
    refute LinearizabilityChecker.linearizable?(ops)
  end

  def test_stack_history_is_linearizable
    s = LinearizableStack.new
    threads = []
    4.times do |i|
      threads << Thread.new { s.push(i) }
    end
    threads.each(&:join)

    pop_threads = []
    4.times { pop_threads << Thread.new { s.pop } }
    pop_threads.each(&:join)

    assert LinearizabilityChecker.linearizable?(s.history)
  end

  def test_linearizability_checker_performance_small
    # Generate a random but small history and ensure the checker terminates quickly.
    s = LinearizableStack.new
    3.times { s.push(1) }
    3.times { s.pop }
    start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    assert LinearizabilityChecker.linearizable?(s.history)
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
    assert_operator elapsed, :<, 0.5
  end
end

# Entry point for manual execution
if __FILE__ == $PROGRAM_NAME
  puts 'Running simple demonstration...'
  stack = LinearizableStack.new
  threads = []
  threads << Thread.new { stack.push('x') }
  threads << Thread.new { stack.push('y') }
  threads.each(&:join)
  puts "Pop result: #{stack.pop.inspect}"
  puts "History linearizable? #{LinearizabilityChecker.linearizable?(stack.history)}"
end
