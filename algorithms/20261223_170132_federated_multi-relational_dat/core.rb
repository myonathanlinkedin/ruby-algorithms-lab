# frozen_string_literal: true

# Core implementation of a simplified federated multi‑relational data synthesis
# with differential privacy. The algorithm aggregates count queries across
# parties, adds Laplace noise, and samples synthetic tuples proportionally
# to the noisy counts.

module DP
  # Implements the Laplace mechanism for integer count queries.
  class LaplaceMechanism
    # Sensitivity of a count query is 1.
    SENSITIVITY = 1.0

    def initialize(epsilon, rng = Random.new)
      raise ArgumentError, 'Epsilon must be positive' unless epsilon.positive?

      @epsilon = epsilon.to_f
      @scale = SENSITIVITY / @epsilon
      @rng = rng
    end

    # Returns a Laplace‑distributed noise value (float).
    def noise
      # Inverse transform sampling.
      u = @rng.rand - 0.5 # uniform in (-0.5, 0.5)
      sign = u < 0 ? -1.0 : 1.0
      -@scale * sign * Math.log(1.0 - 2.0 * u.abs)
    end

    # Returns a noisy integer count, preserving non‑negativity.
    def noisy_count(true_count)
      noisy = true_count + noise
      noisy.round.clamp(0, Float::INFINITY).to_i
    end
  end
end

# Represents a federated collection of relational tables.
class FederatedDataset
  # parties_data is a hash:
  #   { party_id => { relation_name => [record_hash, ...], ... }, ... }
  def initialize(parties_data)
    @parties = deep_copy(parties_data)
    validate_structure!
  end

  # Returns a hash { relation_name => [record_hash, ...] } representing the
  # union of all parties' data for that relation.
  def aggregated_relations
    agg = Hash.new { |h, k| h[k] = [] }
    @parties.each_value do |relations|
      relations.each do |rel_name, rows|
        agg[rel_name].concat(rows.map { |r| deep_copy(r) })
      end
    end
    agg
  end

  private

  def deep_copy(obj)
    Marshal.load(Marshal.dump(obj))
  end

  def validate_structure!
    unless @parties.is_a?(Hash) && @parties.values.all? { |v| v.is_a?(Hash) }
      raise ArgumentError, 'Invalid parties data structure'
    end
  end
end

# Synthesizer that produces differentially private synthetic data.
class FederatedSynthesizer
  # Initialize with a FederatedDataset and an optional Random instance for
  # reproducibility.
  def initialize(federated_dataset, rng = Random.new)
    @dataset = federated_dataset
    @rng = rng
  end

  # Produces synthetic data for each relation.
  # Returns a hash { relation_name => [record_hash, ...] }.
  # epsilon: privacy budget (must be > 0).
  def synthesize(epsilon)
    mech = DP::LaplaceMechanism.new(epsilon, @rng)
    synthetic = {}

    @dataset.aggregated_relations.each do |rel_name, rows|
      # Compute true frequencies of distinct tuples.
      freq = Hash.new(0)
      rows.each { |row| freq[row] += 1 }

      # Apply Laplace noise to each count.
      noisy_freq = {}
      freq.each do |tuple, count|
        noisy = mech.noisy_count(count)
        noisy_freq[tuple] = noisy if noisy.positive?
      end

      # Sample synthetic rows proportionally to noisy counts.
      synthetic[rel_name] = sample_from_counts(noisy_freq)
    end

    synthetic
  end

  private

  # Given a hash { tuple => count }, returns an array of tuples where each
  # tuple appears exactly count times. Order is randomized.
  def sample_from_counts(counts_hash)
    result = []
    counts_hash.each do |tuple, cnt|
      cnt.times { result << deep_copy(tuple) }
    end
    @rng.shuffle(result)
  end

  def deep_copy(obj)
    Marshal.load(Marshal.dump(obj))
  end
end
