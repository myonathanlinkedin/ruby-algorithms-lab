# Domain models for the Program Dependence Graph (PDG)
# A PDG is a directed graph where nodes are statements and edges represent
# control dependence (CD) and data dependence (DD).

class Statement
  attr_reader :id, :text, :variables

  # @param id [Integer] unique identifier
  # @param text [String] source representation
  # @param variables [Hash] mapping of variable name => value (for data flow)
  def initialize(id, text, variables = {})
    @id = id
    @text = text
    @variables = variables
  end

  def to_s
    "S#{@id}: #{@text}"
  end

  def ==(other)
    other.is_a?(Statement) && @id == other.id
  end

  def hash
    @id.hash
  end
end

class DependenceEdge
  attr_reader :source, :target, :type

  # @param source [Statement]
  # @param target [Statement]
  # @param type [Symbol] :control or :data
  def initialize(source, target, type)
    @source = source
    @target = target
    @type = type
  end

  def to_s
    "#{source.id} -[#{@type}]-> #{target.id}"
  end

  def ==(other)
    other.is_a?(DependenceEdge) &&
      @source == other.source &&
      @target == other.target &&
      @type == other.type
  end

  def hash
    [@source, @target, @type].hash
  end
end

class PDGNode
  attr_reader :statement, :control_dependents, :data_dependents, :data_dependers

  # @param statement [Statement]
  def initialize(statement)
    @statement = statement
    @control_dependents = [] # nodes that are control-dependent on this node
    @data_dependents = []    # nodes that are data-dependent on this node
    @data_dependers = []     # nodes that this node is data-dependent on
  end

  def to_s
    "PDGNode(S#{@statement.id})"
  end
end

class ProgramDependenceGraph
  attr_reader :nodes, :edges

  # @param nodes [Array<Statement>]
  def initialize(nodes)
    @nodes = nodes
    @edges = []
    @node_map = {}
    nodes.each do |stmt|
      @node_map[stmt.id] = PDGNode.new(stmt)
    end
  end

  def node_for(id)
    @node_map[id]
  end

  def add_edge(source_id, target_id, type)
    src = @node_map[source_id]
    tgt = @node_map[target_id]
    raise "Unknown node" unless src && tgt
    edge = DependenceEdge.new(src.statement, tgt.statement, type)
    @edges << edge
    src.control_dependents << tgt if type == :control
    src.data_dependents << tgt if type == :data
    tgt.data_dependers << src if type == :data
    edge
  end

  def control_dependents_of(id)
    @node_map[id].control_dependents.map(&:statement)
  end

  def data_dependents_of(id)
    @node_map[id].data_dependents.map(&:statement)
  end

  def data_dependers_of(id)
    @node_map[id].data_dependers.map(&:statement)
  end

  def to_s
    lines = ["PDG with #{@nodes.size} nodes, #{@edges.size} edges:"]
    @edges.each do |e|
      lines << "  #{e}"
    end
    lines.join("\n")
  end
end

# Represents a basic block in the control flow graph
class BasicBlock
  attr_reader :id, :statements, :successors, :predecessors

  # @param id [Integer]
  # @param statements [Array<Statement>]
  def initialize(id, statements)
    @id = id
    @statements = statements
    @successors = []
    @predecessors = []
  end

  def add_successor(block)
    @successors << block
    block.predecessors << self
  end

  def to_s
    "BB#{@id}(#{@statements.map(&:id).join(',')})"
  end
end

# Control Flow Graph
class ControlFlowGraph
  attr_reader :blocks, :entry

  def initialize
    @blocks = []
    @entry = nil
  end

  def add_block(block)
    @blocks << block
    @entry = block if @entry.nil?
    block
  end

  def block_for(id)
    @blocks.find { |b| b.id == id }
  end

  def all_statements
    @blocks.flat_map(&:statements)
  end

  def to_s
    lines = ["CFG with #{@blocks.size} blocks:"]
    @blocks.each do |b|
      succs = b.successors.map(&:id).join(',')
      lines << "  #{b} -> [#{succs}]"
    end
    lines.join("\n")
  end
end
