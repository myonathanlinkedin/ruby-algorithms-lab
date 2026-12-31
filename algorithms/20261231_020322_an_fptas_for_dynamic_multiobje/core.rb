class Graph
  attr_reader :adj

  def initialize(n)
    @adj = Array.new(n) { [] }
  end

  # weights is an array of integers, one per objective
  def add_edge(u, v, weights)
    @adj[u] << [v, weights]
  end
end

class MultiObjectiveShortestPath
  def initialize(graph, k)
    @graph = graph
    @k = k
  end

  # Returns an array of objective vectors (arrays) approximating the Pareto frontier
  # between source and target. epsilon is the approximation parameter (0 < epsilon < 1).
  def approximate(source, target, epsilon)
    raise ArgumentError, 'epsilon must be between 0 and 1' unless epsilon > 0 && epsilon < 1
    scale = epsilon
    n = @graph.adj.size
    labels = Array.new(n) { [] }
    init_label = Array.new(@k, 0)
    labels[source] << init_label
    queue = [[source, init_label]]

    until queue.empty?
      node, label = queue.shift
      @graph.adj[node].each do |nbr, weights|
        new_label = label.zip(weights).map { |l, w| l + w }
        scaled = new_label.map { |w| (w / scale).ceil }
        next if dominated?(labels[nbr], scaled)
        labels[nbr].reject! { |l| dominates?(scaled, l) }
        labels[nbr] << scaled
        queue << [nbr, scaled]
      end
    end

    # Convert back to original scale
    labels[target].map { |l| l.map { |w| w * scale } }
  end

  private

  # Returns true if a dominates b
  def dominates?(a, b)
    less = false
    a.each_with_index do |ai, i|
      bi = b[i]
      return false if ai > bi
      less = true if ai < bi
    end
    less
  end

  # Returns true if any label in labels dominates candidate
  def dominated?(labels, candidate)
    labels.any? { |l| dominates?(l, candidate) }
  end
end
