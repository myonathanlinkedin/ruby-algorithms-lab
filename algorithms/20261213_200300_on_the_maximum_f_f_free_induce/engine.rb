require_relative 'types'

class MaxFFreeSolver
  def initialize(forbidden_set)
    @forbidden = forbidden_set
    @best_set = []
  end

  # Returns an array of vertex indices forming a maximum F‑free induced subgraph.
  def solve(graph)
    @best_set = []
    backtrack(graph, [], graph.vertices)
    @best_set
  end

  private

  # Recursive branch‑and‑bound search.
  def backtrack(graph, current_set, remaining)
    # Prune if even taking all remaining vertices cannot beat the best found.
    if current_set.size + remaining.size <= @best_set.size
      return
    end

    if remaining.empty?
      @best_set = current_set.dup if current_set.size > @best_set.size
      return
    end

    v = remaining.first
    rest = remaining[1..-1] || []

    # Branch 1: include v if the induced subgraph stays F‑free.
    new_set = current_set + [v]
    induced = graph.induced_subgraph(new_set)
    if induced.f_free?(@forbidden)
      backtrack(graph, new_set, rest)
    end

    # Branch 2: exclude v.
    backtrack(graph, current_set, rest)
  end
end
