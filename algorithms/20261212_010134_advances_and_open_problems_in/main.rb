require 'minitest/autorun'
require_relative 'core'

class TestFederatedLearning < Minitest::Test
  def setup
    srand 42
    @global = FederatedLearning::LinearModel.new(0.0, 0.0)
    @client_data = [
      [[1.0, 3.0], [2.0, 5.0]],               # y = 2x + 1 approx
      [[-1.0, -1.0], [0.0, 1.0]],             # y = 2x + 1 approx
      [[3.0, 7.0], [4.0, 9.0]]                # y = 2x + 1 approx
    ]
    @clients = @client_data.map do |data|
      FederatedLearning::Client.new(data, @global, 0.05)
    end
    @server = FederatedLearning::Server.new(@clients, @global)
  end

  def test_model_prediction
    model = FederatedLearning::LinearModel.new(2.0, 1.0)
    assert_in_delta 5.0, model.predict(2.0), 1e-9
    assert_equal [3.0, 5.0, 7.0], model.predict([1.0, 2.0, 3.0])
  end

  def test_local_training_improves_client
    client = @clients.first
    before = client.model.dup
    client.local_train(10)
    after = client.model
    refute_equal before, after
    # After training, weight should be closer to 2.0
    assert (after.weight - 2.0).abs < (before.weight - 2.0).abs
  end

  def test_aggregation_is_average
    # Manually set client models
    @clients[0].model = FederatedLearning::LinearModel.new(1.0, 2.0)
    @clients[1].model = FederatedLearning::LinearModel.new(3.0, 4.0)
    @clients[2].model = FederatedLearning::LinearModel.new(5.0, 6.0)
    @server.run_round(0) # No local training
    expected = FederatedLearning::LinearModel.new(3.0, 4.0)
    assert_equal expected, @server.global_model
  end

  def test_full_federated_learning_converges
    20.times { @server.run_round(5) }
    final = @server.global_model
    # True underlying relationship is y = 2x + 1
    assert_in_delta 2.0, final.weight, 0.1
    assert_in_delta 1.0, final.bias, 0.2
  end

  def test_zero_clients_error
    empty_server = FederatedLearning::Server.new([], @global)
    assert_raises(RuntimeError) { empty_server.run_round }
  end
end

if __FILE__ == $0
  puts '--- Federated Learning Simulation ---'
  srand 123
  # Create synthetic data for three clients
  client_datas = [
    (0..9).map { |i| [i.to_f, 2.0 * i + 1.0 + rand(-0.5..0.5)] },
    (0..9).map { |i| [i.to_f, 2.0 * i + 1.0 + rand(-0.5..0.5)] },
    (0..9).map { |i| [i.to_f, 2.0 * i + 1.0 + rand(-0.5..0.5)] }
  ]
  global_model = FederatedLearning::LinearModel.new
  clients = client_datas.map { |d| FederatedLearning::Client.new(d, global_model, 0.01) }
  server = FederatedLearning::Server.new(clients, global_model)

  30.times do |round|
    server.run_round(3)
    puts format('Round %2d: %s', round + 1, server.global_model)
  end
  puts 'Simulation complete.'
end
