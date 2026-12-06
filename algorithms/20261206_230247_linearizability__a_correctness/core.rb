require 'thread'

# Thread‑safe stack that records operation intervals for linearizability checking.
class LinearizableStack
  Operation = Struct.new(:type, :value, :thread_id, :start_time, :end_time, :result)

  def initialize
    @stack   = []
    @mutex   = Mutex.new
    @history = [] # Array of Operation
  end

  # Pushes +value+ onto the stack.
  def push(value)
    start = Time.now.to_f
    @mutex.synchronize do
      @stack << value
    end
    finish = Time.now.to_f
    record(:push, value, start, finish, nil)
    self
  end

  # Pops the top element; returns nil if the stack is empty.
  def pop
    start = Time.now.to_f
    result = nil
    @mutex.synchronize do
      result = @stack.pop
    end
    finish = Time.now.to_f
    record(:pop, nil, start, finish, result)
    result
  end

  # Returns a deep copy of the recorded history.
  def history
    @history.map { |op| op.dup }
  end

  private

  def record(type, value, start_time, end_time, result)
    op = Operation.new(type, value, Thread.current.object_id, start_time, end_time, result)
    @mutex.synchronize { @history << op }
  end
end

# Verifier for linearizability of a stack based on recorded operation intervals.
module LinearizabilityVerifier
  # Returns true iff the given +history+ can be linearized to a correct stack execution.
  # The algorithm:
  #   1. Sort operations by their end_time to obtain a candidate sequential order.
  #   2. Simulate a stack using that order.
  #   3. Ensure every pop returns the value most recently pushed that has not been popped yet.
  #   4. Verify real‑time order: if op A ends before op B starts, A must precede B in the order.
  def self.linearizable?(history)
    # Step 1 – candidate order.
    ordered = history.sort_by { |op| op.end_time }

    # Step 2 – simulate stack.
    simulated = []
    # Mapping from operation object to its position in ordered list for quick lookup.
    position = {}
    ordered.each_with_index { |op, idx| position[op] = idx }

    ordered.each do |op|
      case op.type
      when :push
        simulated << op.value
      when :pop
        expected = simulated.pop
        # The pop must return the expected value (or nil if stack empty).
        return false unless expected == op.result
      else
        return false
      end
    end

    # Step 3 – real‑time order consistency.
    history.each do |a|
      history.each do |b|
        next if a == b
        # If a finishes before b starts, a must appear before b in the linearization.
        if a.end_time <= b.start_time
          return false if position[a] > position[b]
        end
      end
    end

    true
  end
end
