require_relative 'core'
require 'test/unit'

class TestLinearizableStack < Test::Unit::TestCase
  def test_sequential_operations
    stack = LinearizableStack.new
    stack.push(1).push(2).push(3)
    assert_equal 3, stack.pop
    assert_equal 2, stack.pop
    assert_equal 1, stack.pop
    assert_nil   stack.pop
    assert_true LinearizabilityVerifier.linearizable?(stack.history)
  end

  def test_concurrent_push_pop
    stack = LinearizableStack.new
    threads = []

    # Thread A pushes 1..5
    threads << Thread.new do
      (1..5).each { |i| stack.push(i) }
    end

    # Thread B pushes 6..10
    threads << Thread.new do
      (6..10).each { |i| stack.push(i) }
    end

    # Thread C pops 10 times
    popped = Queue.new
    threads << Thread.new do
      10.times { popped << stack.pop }
    end

    threads.each(&:join)

    # All values 1..10 must have been popped exactly once (order may vary).
    results = []
    10.times { results << popped.pop }
    assert_equal (1..10).to_a.sort, results.compact.sort
    assert_true LinearizabilityVerifier.linearizable?(stack.history)
  end

  def test_non_linearizable_scenario
    # Manually craft a history that violates stack semantics.
    op1 = LinearizableStack::Operation.new(:push, 42, 1, 0.0, 0.5, nil)
    op2 = LinearizableStack::Operation.new(:pop,  nil, 2, 0.6, 1.0, 99) # returns wrong value
    history = [op1, op2]

    assert_false LinearizabilityVerifier.linearizable?(history)
  end
end

# Entry point – runs the test suite when executed directly.
if __FILE__ == $0
  Test::Unit::AutoRunner.run
end
