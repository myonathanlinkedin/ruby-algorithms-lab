class LinearizableStack
  Operation = Struct.new(:thread_id, :type, :value, :result, :start, :finish)

  def initialize
    @stack = []
    @mutex = Mutex.new
    @history = []
    @counter = 0
  end

  # Push a value onto the stack.
  # Returns the value pushed (convenient for chaining).
  def push(val)
    start = next_counter
    @mutex.synchronize do
      @stack << val
    end
    finish = next_counter
    record(:push, val, nil, start, finish)
    val
  end

  # Pop a value from the stack.
  # Returns the popped value or nil if the stack is empty.
  def pop
    start = next_counter
    result = nil
    @mutex.synchronize do
      result = @stack.pop
    end
    finish = next_counter
    record(:pop, nil, result, start, finish)
    result
  end

  # Return a deep copy of the recorded history.
  def history
    @history.map { |op| op.dup }
  end

  private

  def next_counter
    @counter += 1
  end

  def record(type, value, result, start, finish)
    op = Operation.new(Thread.current.object_id, type, value, result, start, finish)
    @history << op
  end
end

module LinearizabilityChecker
  # Public entry point: returns true if the supplied history can be linearized.
  # History must be an array of LinearizableStack::Operation objects.
  def self.linearizable?(history)
    return true if history.empty?
    graph, indegree = build_precedence_graph(history)
    backtrack([], indegree, graph, history) { return true }
    false
  end

  # --------------------------------------------------------------------
  # Internal helpers
  # --------------------------------------------------------------------
  # Build a DAG where an edge A -> B means A must precede B in any linearization.
  def self.build_precedence_graph(history)
    n = history.size
    graph = Array.new(n) { [] }
    indegree = Array.new(n, 0)

    (0...n).each do |i|
      (0...n).each do |j|
        next if i == j
        if history[i].finish < history[j].start
          graph[i] << j
          indegree[j] += 1
        end
      end
    end
    [graph, indegree]
  end

  # Recursive backtracking over all topological sorts.
  # Yields when a complete order is found that satisfies the stack spec.
  def self.backtrack(order, indegree, graph, history, &found)
    if order.size == history.size
      found.call if simulate(order, history)
      return
    end

    # Candidates are nodes with indegree 0 that are not yet placed.
    (0...history.size).each do |i|
      next if indegree[i] != 0 || order.include?(i)

      # Choose i
      order << i
      # Decrease indegree of successors
      graph[i].each { |succ| indegree[succ] -= 1 }

      backtrack(order, indegree, graph, history, &found)

      # Undo choice
      graph[i].each { |succ| indegree[succ] += 1 }
      order.pop
    end
  end

  # Simulate a sequential stack execution following the given order.
  # Returns true iff every pop yields the recorded result.
  def self.simulate(order, history)
    stack = []
    order.each do |idx|
      op = history[idx]
      case op.type
      when :push
        stack << op.value
      when :pop
        expected = op.result
        actual = stack.pop
        return false unless actual == expected
      else
        raise "Unknown operation type #{op.type}"
      end
    end
    true
  end
end
