require 'set'

# frozen_string_literal: true

# DebateGraph models a directed argument graph for ethical algorithm debates.
# Nodes represent positions or statements, edges represent support or contradiction.
class DebateGraph
  EdgeType = [:supports, :contradicts].freeze

  # Node stores identifier and textual content.
  Node = Struct.new(:id, :text)

  def initialize
    @nodes = {}                     # id => Node
    @outgoing = Hash.new { |h, k| h[k] = { supports: Set.new, contradicts: Set.new } }
    @incoming = Hash.new { |h, k| h[k] = Set.new } # target_id => Set of source_ids
  end

  # Adds a node with a unique identifier.
  # Raises ArgumentError if id already exists.
  def add_node(id, text)
    raise ArgumentError, 'Node id must be provided' if id.nil? || id.to_s.empty?
    raise ArgumentError, "Node #{id} already exists" if @nodes.key?(id)

    @nodes[id] = Node.new(id, text)
    self
  end

  # Adds a directed edge from source to target.
  # type must be :supports or :contradicts.
  # Raises ArgumentError for invalid conditions.
  def add_edge(source_id, target_id, type = :supports)
    validate_node_exists!(source_id)
    validate_node_exists!(target_id)
    raise ArgumentError, "Invalid edge type #{type}" unless EdgeType.include?(type)

    @outgoing[source_id][type] << target_id
    @incoming[target_id] << source_id
    self
  end

  # Retrieves the node object for a given id.
  def node(id)
    @nodes[id]
  end

  # Returns an array of neighbor ids.
  # If type is nil, returns both supports and contradicts neighbors.
  def neighbors(id, type = nil)
    validate_node_exists!(id)
    if type
      raise ArgumentError, "Invalid edge type #{type}" unless EdgeType.include?(type)

      @outgoing[id][type].to_a
    else
      (@outgoing[id][:supports] + @outgoing[id][:contradicts]).to_a
    end
  end

  # Determines whether a directed path exists from source to target using BFS.
  def path_exists?(source_id, target_id)
    validate_node_exists!(source_id)
    validate_node_exists!(target_id)
    return true if source_id == target_id

    visited = Set.new
    queue = [source_id]

    until queue.empty?
      current = queue.shift
      next if visited.include?(current)

      visited << current
      neighbors(current).each do |nbr|
        return true if nbr == target_id
        queue << nbr unless visited.include?(nbr)
      end
    end
    false
  end

  # Detects any cycle in the graph using DFS.
  def cyclic?
    visited = Set.new
    rec_stack = Set.new

    @nodes.keys.each do |node_id|
      return true if dfs_cycle?(node_id, visited, rec_stack)
    end
    false
  end

  # Returns a topological ordering of nodes if the graph is acyclic.
  # Raises RuntimeError if a cycle exists.
  def topological_sort
    raise RuntimeError, 'Graph contains a cycle' if cyclic?

    indegree = Hash.new(0)
    @nodes.keys.each { |id| indegree[id] = 0 }
    @incoming.each { |target, sources| indegree[target] = sources.size }

    queue = indegree.select { |_k, v| v.zero? }.keys
    order = []

    until queue.empty?
      n = queue.shift
      order << n
      neighbors(n).each do |m|
        indegree[m] -= 1
        queue << m if indegree[m].zero?
      end
    end

    order
  end

  # Simple degree centrality: sum of in-degree and out-degree.
  def degree_centrality(id)
    validate_node_exists!(id)
    out_deg = @outgoing[id][:supports].size + @outgoing[id][:contradicts].size
    in_deg = @incoming[id].size
    out_deg + in_deg
  end

  private

  def validate_node_exists!(id)
    raise ArgumentError, "Node #{id} does not exist" unless @nodes.key?(id)
  end

  def dfs_cycle?(node_id, visited, rec_stack)
    return false if visited.include?(node_id)

    visited << node_id
    rec_stack << node_id

    neighbors(node_id).each do |nbr|
      if !visited.include?(nbr) && dfs_cycle?(nbr, visited, rec_stack)
        return true
      elsif rec_stack.include?(nbr)
        return true
      end
    end

    rec_stack.delete(node_id)
    false
  end
end
