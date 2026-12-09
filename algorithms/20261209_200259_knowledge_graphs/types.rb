class Node
  attr_reader :id
  attr_accessor :properties

  def initialize(id, properties = {})
    @id = id.freeze
    @properties = properties.dup
  end
end

class Edge
  attr_reader :source_id, :target_id, :type
  attr_accessor :properties

  def initialize(source_id, target_id, type, properties = {})
    @source_id = source_id.freeze
    @target_id = target_id.freeze
    @type = type.freeze
    @properties = properties.dup
  end
end
