class Edge
  attr_reader :from, :to, :weight

  def initialize(from, to, weight = 1)
    @from = from
    @to = to
    @weight = weight
  end
end

class MinHeap
  def initialize
    @data = []
  end

  def push(item, priority)
    @data << [priority, item]
    sift_up(@data.size - 1)
  end

  def pop
    return nil if @data.empty?
    min = @data[0][1]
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

class Graph
  attr_reader :vertices, :edges

  def initialize(num_vertices)
    @vertices = num_vertices
    @adj = Array.new(num_vertices) { [] }
    @edges = []
  end

  def add_edge(u, v, w = 1)
    raise ArgumentError, 'vertex out of range' if u >= @vertices || v >= @vertices
    edge = Edge.new(u, v, w)
    @adj[u] << edge
    @edges << edge
    self
  end

  def adjacency(u)
    @adj[u]
  end

  # Density heuristic: dense if edges > V*(V-1)/4
  def dense?
    @edges.size > @vertices * (@vertices - 1) / 4
  end

  # Public API: shortest_path(source, target, algorithm: nil)
  # Returns array of distances from source to all vertices; target distance is distances[target]
  def shortest_path(source, target = nil, algorithm: nil)
    raise ArgumentError, 'source out of range' if source >= @vertices
    alg = algorithm || auto_select_algorithm
    distances =
      case alg
      when :dijkstra_heap
        dijkstra_heap(source)
      when :dijkstra_array
        dijkstra_array(source)
      when :bellman_ford
        bellman_ford(source)
      when :bfs
        bfs_unweighted(source)
      else
        raise ArgumentError, "unknown algorithm #{alg}"
      end
    target ? distances[target] : distances
  end

  # Returns a symbol indicating the automatically selected algorithm
  def auto_select_algorithm
    return :bfs if unweighted?
    return :bellman_ford if has_negative_edge?
    dense? ? :dijkstra_array : :dijkstra_heap
  end

  # Helper predicates
  def unweighted?
    @edges.all? { |e| e.weight == 1 }
  end

  def has_negative_edge?
    @edges.any? { |e| e.weight < 0 }
  end

  # Dijkstra with binary heap (O(E log V))
  def dijkstra_heap(src)
    dist = Array.new(@vertices, Float::INFINITY)
    dist[src] = 0
    heap = MinHeap.new
    heap.push(src, 0)

    until heap.empty?
      u = heap.pop
      next if dist[u] == Float::INFINITY # stale entry
      adjacency(u).each do |e|
        v = e.to
        alt = dist[u] + e.weight
        if alt < dist[v]
          dist[v] = alt
          heap.push(v, alt)
        end
      end
    end
    dist
  end

  # Dijkstra with simple array (O(V^2)), better for dense graphs
  def dijkstra_array(src)
    dist = Array.new(@vertices, Float::INFINITY)
    visited = Array.new(@vertices, false)
    dist[src] = 0

    @vertices.times do
      u = nil
      min = Float::INFINITY
      @vertices.times do |i|
        if !visited[i] && dist[i] < min
          min = dist[i]
          u = i
        end
      end
      break if u.nil?
      visited[u] = true
      adjacency(u).each do |e|
        v = e.to
        alt = dist[u] + e.weight
        dist[v] = alt if alt < dist[v]
      end
    end
    dist
  end

  # Bellman-Ford (O(VE)), detects negative cycles
  def bellman_ford(src)
    dist = Array.new(@vertices, Float::INFINITY)
    dist[src] = 0

    (@vertices - 1).times do
      updated = false
      @edges.each do |e|
        next if dist[e.from] == Float::INFINITY
        alt = dist[e.from] + e.weight
        if alt < dist[e.to]
          dist[e.to] = alt
          updated = true
        end
      end
      break unless updated
    end

    # Check for negative cycles
    @edges.each do |e|
      next if dist[e.from] == Float::INFINITY
      if dist[e.from] + e.weight < dist[e.to]
        raise RuntimeError, 'graph contains a negative-weight cycle'
      end
    end
    dist
  end

  # BFS for unweighted graphs (O(V+E))
  def bfs_unweighted(src)
    dist = Array.new(@vertices, Float::INFINITY)
    queue = []
    dist[src] = 0
    queue << src

    until queue.empty?
      u = queue.shift
      adjacency(u).each do |e|
        v = e.to
        if dist[v] == Float::INFINITY
          dist[v] = dist[u] + 1
          queue << v
        end
      end
    end
    dist
  end

  # Rough memory estimate (bytes) for a given algorithm on this graph
  def memory_estimate(algorithm)
    case algorithm
    when :dijkstra_heap
      # heap stores at most V entries, each entry ~ 2 objects
      (@vertices * 2 * 40) + (@vertices * 8) # rough
    when :dijkstra_array
      # distance and visited arrays
      (@vertices * 2 * 8) + 100
    when :bellman_ford
      # distance array + edge list reference
      (@vertices * 8) + (@edges.size * 40)
    when :bfs
      # distance array + queue (max V)
      (@vertices * 2 * 8) + 200
    else
      0
    end
  end
end
