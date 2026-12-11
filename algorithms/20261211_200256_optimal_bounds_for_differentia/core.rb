class Graph
  attr_reader :n, :adj

  def initialize(n)
    @n = n
    @adj = Array.new(n) { Array.new(n, Float::INFINITY) }
    n.times { |i| @adj[i][i] = 0 }
  end

  def add_edge(u, v, w)
    @adj[u][v] = w
    @adj[v][u] = w
  end

  def apsp
    dist = @adj.map(&:dup)
    @n.times do |k|
      @n.times do |i|
        next if dist[i][k] == Float::INFINITY
        @n.times do |j|
          next if dist[k][j] == Float::INFINITY
          new_dist = dist[i][k] + dist[k][j]
          dist[i][j] = new_dist if new_dist < dist[i][j]
        end
      end
    end
    dist
  end
end

class LaplaceNoise
  def initialize(scale)
    @scale = scale
  end

  def sample
    u = rand - 0.5
    return 0 if u == 0
    -@scale * Math.signbit(u) * Math.log(1 - 2 * u.abs)
  end
end

class DPAPSP
  attr_reader :epsilon, :sensitivity, :noise_scale

  def initialize(graph, epsilon)
    @graph = graph
    @epsilon = epsilon
    @sensitivity = max_edge_weight
    @noise_scale = @sensitivity / @epsilon
    @noise = LaplaceNoise.new(@noise_scale)
  end

  def max_edge_weight
    max = 0
    @graph.n.times do |i|
      @graph.n.times do |j|
        w = @graph.adj[i][j]
        max = w if w.is_a?(Numeric) && w > max
      end
    end
    max
  end

  def compute
    true_dist = @graph.apsp
    noisy_dist = Array.new(@graph.n) { Array.new(@graph.n, 0) }
    @graph.n.times do |i|
      @graph.n.times do |j|
        noisy_dist[i][j] = true_dist[i][j] + @noise.sample
      end
    end
    noisy_dist
  end
end
