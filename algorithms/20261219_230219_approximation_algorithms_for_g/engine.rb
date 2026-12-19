require_relative 'types'

class GraphBurner
  # Approximation algorithm based on a diametral path.
  # Returns [ignition_sequence, burning_number]
  def initialize(graph)
    @graph = graph
    @distances = graph.all_pairs_distances
  end

  # Find a pair of vertices with maximum distance (the diameter) and one shortest path between them.
  def diametral_path
    max_dist = -1
    pair = [nil, nil]
    @graph.vertices.each do |u|
      @distances[u].each do |v, d|
        if d > max_dist
          max_dist = d
          pair = [u, v]
        end
      end
    end
    u, v = pair
    # Re‑run BFS from u to retrieve predecessors for path reconstruction.
    _, preds = @graph.bfs(u)
    path = []
    cur = v
    while cur != u
      path << cur
      cur = preds[cur]
    end
    path << u
    path.reverse! # now from u to v
    [max_dist, path]
  end

  # Build the ignition sequence by taking every second vertex on the diametral path.
  def build_sequence(path)
    seq = []
    i = 0
    while i < path.length
      seq << path[i]
      i += 2
    end
    seq
  end

  # Compute the burning number for a given sequence using pre‑computed distances.
  def burning_number(sequence)
    # step indices are 1‑based
    max_time = 0
    @graph.vertices.each do |v|
      best = Float::INFINITY
      sequence.each_with_index do |src, idx|
        dist = @distances[src][v] || Float::INFINITY
        time = dist + (idx + 1) # ignition at step idx+1
        best = time if time < best
      end
      max_time = best if best > max_time
    end
    max_time
  end

  def approximate_burning
    diameter, path = diametral_path
    seq = build_sequence(path)
    # For odd diameter we may need one extra step after the last ignition.
    extra = diameter.odd? ? 1 : 0
    burn_num = seq.length + extra
    [seq, burn_num]
  end
end
