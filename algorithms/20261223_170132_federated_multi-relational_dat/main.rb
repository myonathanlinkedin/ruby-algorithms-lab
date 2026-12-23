# frozen_string_literal: true

require_relative 'core'
require 'minitest/autorun'

# Helper to build simple relational data.
def build_party_data(party_id, relation_name, records)
  { party_id => { relation_name => records } }
end

class FederatedSynthesizerTest < Minitest::Test
  def setup
    @rng = Random.new(42) # deterministic seed for reproducibility
    # Party A data
    @party_a = build_party_data(
      :a,
      :users,
      [
        { id: 1, age: 25, city: 'NY' },
        { id: 2, age: 30, city: 'SF' },
        { id: 3, age: 22, city: 'NY' }
      ]
    )
    # Party B data
    @party_b = build_party_data(
      :b,
      :users,
      [
        { id: 4, age: 35, city: 'LA' },
        { id: 5, age: 28, city: 'SF' },
        { id: 6, age: 22, city: 'NY' }
      ]
    )
    @federated = FederatedDataset.new(@party_a.merge(@party_b))
  end

  def test_high_epsilon_approximates_original_counts
    synth = FederatedSynthesizer.new(@federated, @rng)
    synthetic = synth.synthesize(1_000_000.0) # effectively no noise

    original_counts = count_tuples(@federated.aggregated_relations[:users])
    synthetic_counts = count_tuples(synthetic[:users])

    assert_equal original_counts, synthetic_counts
  end

  def test_low_epsilon_introduces_noise_but_preserves_non_negative_counts
    synth = FederatedSynthesizer.new(@federated, @rng)
    synthetic = synth.synthesize(0.5)

    synthetic_counts = count_tuples(synthetic[:users])
    # All counts must be non‑negative integers.
    synthetic_counts.values.each { |c| assert c.is_a?(Integer) && c >= 0 }
    # At least one count should differ from the true count.
    original_counts = count_tuples(@federated.aggregated_relations[:users])
    diff = synthetic_counts.any? { |k, v| original_counts[k] != v }
    assert diff, 'Expected some noisy deviation with low epsilon'
  end

  def test_empty_relation_returns_empty_synthetic
    empty_dataset = FederatedDataset.new({ a: { empty_rel: [] } })
    synth = FederatedSynthesizer.new(empty_dataset, @rng)
    synthetic = synth.synthesize(1.0)
    assert_equal [], synthetic[:empty_rel]
  end

  def test_zero_epsilon_raises_error
    synth = FederatedSynthesizer.new(@federated, @rng)
    assert_raises(ArgumentError) { synth.synthesize(0.0) }
  end

  private

  # Returns a hash mapping tuple (hash) to its frequency.
  def count_tuples(rows)
    freq = Hash.new(0)
    rows.each { |row| freq[row] += 1 }
    freq
  end
end

# Simple benchmark when the file is executed directly.
if __FILE__ == $PROGRAM_NAME
  puts 'Running a quick benchmark...'
  rng = Random.new(123)
  dataset = FederatedDataset.new(
    {
      a: {
        orders: Array.new(10_000) { |i| { order_id: i, amount: rng.rand(100..500) } }
      },
      b: {
        orders: Array.new(8_000) { |i| { order_id: i + 10_000, amount: rng.rand(100..500) } }
      }
    }
  )
  synth = FederatedSynthesizer.new(dataset, rng)
  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  synthetic = synth.synthesize(1.0)
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
  total_rows = synthetic[:orders].size
  puts "Synthetic rows: #{total_rows} generated in #{format('%.3f', elapsed)} seconds"
end
