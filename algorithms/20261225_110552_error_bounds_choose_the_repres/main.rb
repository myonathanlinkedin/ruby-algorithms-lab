# frozen_string_literal: true

require_relative 'core'
require 'minitest/autorun'

class TestErrorBoundCompressor < Minitest::Test
  def setup
    @compressor = ErrorBoundCompressor.new
  end

  def test_empty_array
    data = []
    eps = 0.01
    q = @compressor.compress(data, eps)
    assert_equal [], q
    recon = @compressor.decompress(q, eps)
    assert_equal [], recon
    assert_equal 0.0, @compressor.max_error(data, recon)
  end

  def test_single_value
    data = [3.14159]
    eps = 0.001
    q = @compressor.compress(data, eps)
    expected_q = [(3.14159 / eps).round]
    assert_equal expected_q, q
    recon = @compressor.decompress(q, eps)
    assert_in_delta data[0], recon[0], eps / 2.0 + 1e-12
    assert @compressor.max_error(data, recon) <= eps / 2.0 + 1e-12
  end

  def test_multiple_values
    data = [0.0, -1.234, 2.71828, 100.0, -0.0005]
    eps = 0.01
    q = @compressor.compress(data, eps)
    recon = @compressor.decompress(q, eps)
    max_err = @compressor.max_error(data, recon)
    assert max_err <= eps / 2.0 + 1e-12
  end

  def test_invalid_epsilon
    data = [1.0, 2.0]
    assert_raises(ArgumentError) { @compressor.compress(data, 0) }
    assert_raises(ArgumentError) { @compressor.decompress([1, 2], -0.1) }
  end

  def test_choose_representation
    data_small = [0.001, -0.002, 0.0005]
    eps = 0.001
    assert_equal :absolute, @compressor.choose_representation(data_small, eps)

    data_large = [10.0, -20.0, 30.0]
    assert_equal :relative, @compressor.choose_representation(data_large, eps)
  end
end

if __FILE__ == $0
  Minitest.run
end
