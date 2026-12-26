class Subscription
  attr_reader :client_id, :qos, :pattern

  def initialize(client_id, qos, pattern)
    @client_id = client_id.freeze
    @qos = qos
    @pattern = pattern.freeze
  end

  def ==(other)
    other.is_a?(Subscription) &&
      client_id == other.client_id &&
      qos == other.qos &&
      pattern == other.pattern
  end

  def eql?(other)
    self == other
  end

  def hash
    [client_id, qos, pattern].hash
  end

  def to_s
    "Subscription(client_id=#{client_id}, qos=#{qos}, pattern=#{pattern})"
  end
end
