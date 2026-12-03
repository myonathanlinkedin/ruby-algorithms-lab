# frozen_string_literal: true

# Simple undirected graph implementation using adjacency sets.
class Graph
  attr_reader :adjacency

  def initialize
    @adjacency = Hash.new { |h, k| h[k] = {} }
  end

  # Adds an undirected edge between u and v.
  def add_edge(u, v)
    raise ArgumentError, 'Self‑loops are not allowed' if u == v

    @adjacency[u][v] = true
    @adjacency[v][u] = true
    self
  end

  # Returns an array of vertices.
  def vertices
    @adjacency.keys
  end

  # Returns true if there is an edge between u and v.
  def adjacent?(u, v)
    @adjacency[u].key?(v)
  end

  # Returns the neighbors of vertex v as an array.
  def neighbors(v)
    @adjacency[v].keys
  end
end

# Solver for the Longest Induced Path problem.
# Provides both an exact exponential‑time solver and a simple greedy heuristic.
class LongestInducedPathSolver
  # Initialize with a Graph instance.
  def initialize(graph)
    @graph = graph
    @best_path = []
  end

  # Public method: returns the longest induced path (exact).
  # Path is returned as an array of vertices in order.
  def longest_induced_path
    @best_path = []
    @graph.vertices.each do |start|
      dfs([start], Set.new([start]))
    end
    @best_path.dup
  end

  # Public method: returns a greedy induced path starting from an arbitrary vertex.
  def greedy_induced_path
    return [] if @graph.vertices.empty?

    start = @graph.vertices.first
    path = [start]
    used = Set.new([start])

    loop do
      candidates = @graph.neighbors(path.last).reject do |nbr|
        used.include?(nbr) || violates_induced?(path, nbr)
      end
      break if candidates.empty?

      # Choose the neighbor with smallest degree (heuristic to keep path extendable)
      nxt = candidates.min_by { |v| @graph.neighbors(v).size }
      path << nxt
      used << nxt
    end
    path
  end

  private

  # Depth‑first search with backtracking for exact solution.
  # current_path: array of vertices in order.
  # used: Set of vertices already in the path.
  def dfs(current_path, used)
    if current_path.size > @best_path.size
      @best_path = current_path.dup
    end

    last = current_path.last
    @graph.neighbors(last).each do |nbr|
      next if used.include?(nbr)
      next if violates_induced?(current_path, nbr)

      used << nbr
      current_path << nbr
      dfs(current_path, used)
      current_path.pop
      used.delete(nbr)
    end
  end

  # Returns true if adding vertex v to current_path would break the induced property.
  # The induced property forbids edges between non‑consecutive vertices.
  def violates_induced?(current_path, v)
    # v may be adjacent only to the last vertex of the path.
    last = current_path.last
    @graph.neighbors(v).any? do |adj|
      adj != last && current_path.include?(adj)
    end
  end
end
