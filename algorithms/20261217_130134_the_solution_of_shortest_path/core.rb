class DirectedGraph
  Edge = Struct.new(:from, :to, :weight)

  def initialize
    @adj = Hash.new { |h, k| h[k] = [] }
    @vertices = {}
  end

  # Add a directed edge with non‑negative weight.
  def add_edge(from, to, weight = 1)
    raise ArgumentError, 'weight must be non‑negative' if weight < 0
    @adj[from] << Edge.new(from, to, weight)
    @vertices[from] = true
    @vertices[to] = true
    self
  end

  # Return an array of vertices reachable from the graph.
  def vertices
    @vertices.keys
  end

  # Dijkstra's algorithm – returns [distance, path] from source to target.
  # distance is Float::INFINITY if target unreachable.
  def shortest_path(source, target)
    raise ArgumentError, 'source unknown' unless @vertices.key?(source)
    raise ArgumentError, 'target unknown' unless @vertices.key?(target)

    dist = Hash.new(Float::INFINITY)
    prev = {}
    dist[source] = 0

    heap = MinHeap.new
    heap.push(0, source)

    until heap.empty?
      d, u = heap.pop
      next if d > dist[u] # stale entry

      break if u == target

      @adj[u].each do |e|
        alt = d + e.weight
        if alt < dist[e.to]
          dist[e.to] = alt
          prev[e.to] = u
          heap.push(alt, e.to)
        end
      end
    end

    path = []
    if dist[target] != Float::INFINITY
      cur = target
      while cur
        path.unshift(cur)
        cur = prev[cur]
      end
    end
    [dist[target], path]
  end

  # Critical Path Method for a DAG.
  # Returns a hash with:
  #   :duration   => total project duration (longest path length)
  #   :early      => earliest start times per vertex
  #   :late       => latest start times per vertex
  #   :critical   => array of vertices on a critical path
  def critical_path
    order = topological_sort
    raise ArgumentError, 'graph contains a cycle' unless order

    # Forward pass – longest distance from source(s)
    early = Hash.new(0)
    order.each do |v|
      @adj[v].each do |e|
        if early[e.to] < early[v] + e.weight
          early[e.to] = early[v] + e.weight
        end
      end
    end
    duration = early.values.max || 0

    # Backward pass – latest start times
    late = {}
    order.reverse_each do |v|
      if @adj[v].empty?
        late[v] = early[v]
      else
        min_late = @adj[v].map { |e| late[e.to] - e.weight }.min
        late[v] = min_late
      end
    end

    critical = order.select { |v| early[v] == late[v] }

    {
      duration: duration,
      early: early,
      late: late,
      critical: critical
    }
  end

  private

  # Kahn's algorithm – returns nil if a cycle exists.
  def topological_sort
    indeg = Hash.new(0)
    @vertices.each_key { |v| indeg[v] = 0 }
    @adj.each_value do |edges|
      edges.each { |e| indeg[e.to] += 1 }
    end

    queue = indeg.select { |_v, d| d.zero? }.map { |v, _| v }
    result = []

    until queue.empty?
      v = queue.shift
      result << v
      @adj[v].each do |e|
        indeg[e.to] -= 1
        queue << e.to if indeg[e.to].zero?
      end
    end

    result.size == @vertices.size ? result : nil
  end
end

# Simple binary min‑heap for Dijkstra.
class MinHeap
  def initialize
    @data = []
  end

  def push(key, value)
    @data << [key, value]
    sift_up(@data.size - 1)
    self
  end

  def pop
    raise IndexError, 'pop from empty heap' if @data.empty?
    min = @data[0]
    if @data.size == 1
      @data.pop
    else
      @data[0] = @data.pop
      sift_down(0)
    end
    min
  end

  def empty?
    @data.empty?
  end

  private

  def sift_up(idx)
    while idx > 0
      parent = (idx - 1) / 2
      break if @data[parent][0] <= @data[idx][0]
      @data[parent], @data[idx] = @data[idx], @data[parent]
      idx = parent
    end
  end

  def sift_down(idx)
    size = @data.size
    loop do
      left = idx * 2 + 1
      right = left + 1
      smallest = idx

      smallest = left if left < size && @data[left][0] < @data[smallest][0]
      smallest = right if right < size && @data[right][0] < @data[smallest][0]

      break if smallest == idx
      @data[smallest], @data[idx] = @data[idx], @data[smallest]
      idx = smallest
    end
  end
end
