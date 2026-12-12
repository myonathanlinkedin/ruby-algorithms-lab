module FederatedLearning
  # Simple linear regression model: y = w * x + b
  class LinearModel
    attr_reader :weight, :bias

    def initialize(weight = 0.0, bias = 0.0)
      @weight = weight.to_f
      @bias = bias.to_f
    end

    # Predict a single input or an array of inputs
    def predict(x)
      if x.is_a?(Array)
        x.map { |xi| @weight * xi + @bias }
      else
        @weight * x + @bias
      end
    end

    # Apply a delta (another LinearModel) to this model
    def apply_delta(delta)
      @weight += delta.weight
      @bias += delta.bias
      self
    end

    # Return a new model that is the average of an array of models
    def self.average(models)
      raise ArgumentError, 'models must be non‑empty' if models.empty?
      sum_w = models.map(&:weight).reduce(0.0, :+)
      sum_b = models.map(&:bias).reduce(0.0, :+)
      count = models.size.to_f
      new(sum_w / count, sum_b / count)
    end

    # Deep copy
    def dup
      self.class.new(@weight, @bias)
    end

    def ==(other)
      other.is_a?(self.class) &&
        @weight == other.weight &&
        @bias == other.bias
    end

    def to_s
      format('LinearModel(weight=%.4f, bias=%.4f)', @weight, @bias)
    end
  end

  # Simulated client that holds local data and performs local SGD
  class Client
    attr_reader :data, :model, :learning_rate

    # data: array of [x, y] pairs
    def initialize(data, global_model, learning_rate = 0.1)
      raise ArgumentError, 'data must be an array' unless data.is_a?(Array)
      @data = data.map { |pair| [pair[0].to_f, pair[1].to_f] }
      @model = global_model.dup
      @learning_rate = learning_rate.to_f
    end

    # Perform a fixed number of local epochs of SGD
    def local_train(epochs = 1)
      epochs.times do
        @data.each do |x, y|
          prediction = @model.predict(x)
          error = prediction - y
          # Gradient for weight and bias
          grad_w = 2.0 * error * x
          grad_b = 2.0 * error
          @model.apply_delta(LinearModel.new(-@learning_rate * grad_w,
                                             -@learning_rate * grad_b))
        end
      end
    end
  end

  # Server that aggregates client models
  class Server
    attr_reader :global_model, :clients

    def initialize(clients, initial_model = LinearModel.new)
      raise ArgumentError, 'clients must be an array' unless clients.is_a?(Array)
      @clients = clients
      @global_model = initial_model.dup
    end

    # One round: send global model, let each client train, then aggregate
    def run_round(epochs = 1)
      raise RuntimeError, 'no clients to aggregate' if @clients.empty?
      # Distribute current global model
      @clients.each { |c| c.model = @global_model.dup }
      # Local training
      @clients.each { |c| c.local_train(epochs) }
      # Aggregate
      new_global = LinearModel.average(@clients.map(&:model))
      @global_model = new_global
    end
  end

  # Helper to allow assignment of model in Client (used by Server)
  class Client
    attr_writer :model
  end
end
