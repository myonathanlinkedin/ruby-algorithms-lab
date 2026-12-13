class Graph
  attr_reader :n, :adj

  def initialize(n)
    @n = n
    @adj = Array.new(n) { Array.new(n, false) }
  end

  def add_edge(u, v)
    raise ArgumentError, 'vertex out of range' unless valid_vertex?(u) && valid_vertex?(v)
    @adj[u][v] = @adj[v][u] = true
  end

  def edge?(u, v)
    @adj[u][v]
  end

  def vertices
    (0...@n).to_a
  end

  def induced_subgraph(vertex_set)
    index_map = {}
    vertex_set.each_with_index { |v, i| index_map[v] = i }
    sub = Graph.new(vertex_set.size)
    vertex_set.each do |u|
      vertex_set.each do |v|
        next if u >= v
        sub.add_edge(index_map[u], index_map[v]) if edge?(u, v)
      end
    end
    sub
  end

  # Returns true if the pattern appears as an induced subgraph.
  def contains_induced_subgraph?(pattern)
    return false if pattern.n > @n
    pattern_vertices = pattern.vertices
    vertices.combination(pattern.n) do |subset|
      match = true
      pattern_vertices.each_with_index do |pv_i, i|
        pattern_vertices.each_with_index do |pv_j, j|
          next if i >= j
          expected = pattern.edge?(pv_i, pv_j)
          actual = edge?(subset[i], subset[j])
          unless expected == actual
            match = false
            break
          end
        end
        break unless match
      end
      return true if match
    end
    false
  end

  # Returns true if none of the forbidden graphs appear as induced subgraphs.
  def f_free?(forbidden_set)
    forbidden_set.none? { |f| contains_induced_subgraph?(f) }
  end

  private

  def valid_vertex?(v)
    v.is_a?(Integer) && v.between?(0, @n - 1)
  end
end
