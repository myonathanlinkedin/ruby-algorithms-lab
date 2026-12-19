class Graph
  attr_reader :adjacency

  def initialize
    @adjacency = Hash.new { |h, k| h[k] = [] }
  end

  # Add an undirected edge between u and v
  def add_edge(u, v)
    @adjacency[u] << v unless @adjacency[u].include?(v)
    @adjacency[v] << u unless @adjacency[v].include?(u)
  end

  # Ensure a vertex exists even if isolated
  def add_vertex(v)
    @adjacency[v] ||= []
  end

  def vertices
    @adjacency.keys
  end

  # Breadth‑first search from a source vertex.
  # Returns a hash {vertex => distance} and a hash {vertex => predecessor}
  def bfs(source)
    distances = {}
    predecessors = {}
    queue = [source]
    distances[source] = 0
    while (v = queue.shift)
      @adjacency[v].each do |nbr|
        next if distances.key?(nbr)
        distances[nbr] = distances[v] + 1
        predecessors[nbr] = v
        queue << nbr
      end
    end
    [distances, predecessors]
  end

  # All‑pairs shortest‑path distances using BFS from each vertex.
  # Returns a hash of hashes: distances[u][v] = shortest distance.
  def all_pairs_distances
    d = {}
    vertices.each do |v|
      d[v], = bfs(v)
    end
    d
  end
end
