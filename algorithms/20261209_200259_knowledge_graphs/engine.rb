require_relative 'types'

class KnowledgeGraph
  # Public: Create a new, empty knowledge graph.
  def initialize
    @nodes = {}            # id => Node
    @adjacency = {}        # source_id => Array<Edge>
    @edges = []            # All edges (for enumeration if needed)
  end

  # Public: Add a node with the given identifier.
  #
  # id         - String identifier of the node.
  # properties - Optional Hash of properties (default: {}).
  #
  # Returns the Node instance.
  # Raises ArgumentError if id is nil or empty.
  def add_node(id, properties = {})
    raise ArgumentError, 'node id must be a non‑empty String' unless id.is_a?(String) && !id.empty?

    node = @nodes[id] ||= Node.new(id, properties)
    node.properties.merge!(properties) unless properties.empty?
    node
  end

  # Public: Add a directed edge from source to target.
  #
  # source_id  - String identifier of the source node.
  # target_id  - String identifier of the target node.
  # type       - String describing the relationship type.
  # properties - Optional Hash of edge properties (default: {}).
  #
  # Returns the Edge instance.
  # Raises ArgumentError if either node does not exist.
  def add_edge(source_id, target_id, type, properties = {})
    raise ArgumentError, "source node '#{source_id}' does not exist" unless @nodes.key?(source_id)
    raise ArgumentError, "target node '#{target_id}' does not exist" unless @nodes.key?(target_id)
    raise ArgumentError, 'edge type must be a non‑empty String' unless type.is_a?(String) && !type.empty?

    edge = Edge.new(source_id, target_id, type, properties)
    @edges << edge
    (@adjacency[source_id] ||= []) << edge
    edge
  end

  # Public: Return an array of target node identifiers reachable from +node_id+.
  #
  # node_id - String identifier of the source node.
  # type    - Optional String to filter edges by relationship type.
  #
  # Returns an Array of String identifiers (may be empty).
  # Raises ArgumentError if the node does not exist.
  def neighbors(node_id, type = nil)
    raise ArgumentError, "node '#{node_id}' does not exist" unless @nodes.key?(node_id)

    edges = @adjacency[node_id] || []
    edges = edges.select { |e| e.type == type } if type
    edges.map(&:target_id)
  end

  # Public: Compute the shortest directed path between two nodes using BFS.
  #
  # source_id - String identifier of the start node.
  # target_id - String identifier of the destination node.
  # type      - Optional String to restrict traversal to a single edge type.
  #
  # Returns an Array of node identifiers representing the path,
  #   or nil if no path exists.
  # Raises ArgumentError if either node does not exist.
  def shortest_path(source_id, target_id, type = nil)
    raise ArgumentError, "source node '#{source_id}' does not exist" unless @nodes.key?(source_id)
    raise ArgumentError, "target node '#{target_id}' does not exist" unless @nodes.key?(target_id)

    return [source_id] if source_id == target_id

    visited = {}
    predecessor = {}
    queue = [source_id]
    visited[source_id] = true

    until queue.empty?
      current = queue.shift
      neighbors(current, type).each do |nbr|
        next if visited.key?(nbr)

        visited[nbr] = true
        predecessor[nbr] = current
        return reconstruct_path(predecessor, source_id, nbr) if nbr == target_id

        queue << nbr
      end
    end
    nil
  end

  # Public: Return the number of distinct nodes in the graph.
  def node_count
    @nodes.size
  end

  # Public: Return the number of edges in the graph.
  def edge_count
    @edges.size
  end

  private

  # Internal: Reconstruct the path from source to target using the predecessor map.
  def reconstruct_path(predecessor, source_id, target_id)
    path = [target_id]
    while (prev = predecessor[path.first])
      path.unshift(prev)
    end
    path
  end
end
