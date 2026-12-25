# frozen_string_literal: true

class ErrorBoundCompressor
  # Compress an array of Float values using an absolute error bound epsilon.
  # Returns an Array of Integer quantized coefficients.
  def compress(data, epsilon)
    validate_epsilon(epsilon)
    data.map { |v| (v / epsilon).round }
  end

  # Decompress an array of Integer coefficients back to Float approximations.
  def decompress(q_data, epsilon)
    validate_epsilon(epsilon)
    q_data.map { |q| q * epsilon }
  end

  # Compute the maximum absolute error between the original and reconstructed arrays.
  def max_error(original, reconstructed)
    raise ArgumentError, 'Arrays must have the same length' unless original.length == reconstructed.length

    original.zip(reconstructed).map { |a, b| (a - b).abs }.max || 0.0
  end

  # Heuristic to choose a representation based on data magnitude.
  # Returns :absolute or :relative.
  def choose_representation(data, epsilon)
    validate_epsilon(epsilon)
    max_val = data.map(&:abs).max || 0.0
    max_val > 10 * epsilon ? :relative : :absolute
  end

  private

  def validate_epsilon(epsilon)
    raise ArgumentError, 'epsilon must be a positive number' unless epsilon.is_a?(Numeric) && epsilon.positive?
  end
end
