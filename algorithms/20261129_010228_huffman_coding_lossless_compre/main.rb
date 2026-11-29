require_relative 'core'
require 'minitest/autorun'

class TestHuffmanCoding < Minitest::Test
  def test_empty_string
    coder = HuffmanCoder.new('')
    assert_equal '', coder.encode('')
    assert_equal '', coder.decode('')
  end

  def test_single_char
    coder = HuffmanCoder.new('aaaa')
    assert_equal '0000', coder.encode('aaaa')
    assert_equal 'aaaa', coder.decode('0000')
  end

  def test_simple_string
    text = 'abacabad'
    coder = HuffmanCoder.new(text)
    encoded = coder.encode(text)
    decoded = coder.decode(encoded)
    assert_equal text, decoded
    # Ensure encoded string is not longer than original in bits
    assert_operator encoded.length, :<=, text.length * 8
  end

  def test_roundtrip
    text = 'The quick brown fox jumps over the lazy dog'
    coder = HuffmanCoder.new(text)
    encoded = coder.encode(text)
    decoded = coder.decode(encoded)
    assert_equal text, decoded
  end

  def test_code_lengths
    text = 'abcde'
    coder = HuffmanCoder.new(text)
    # All characters appear once, so codes should be of equal length
    lengths = coder.codes.values.map(&:length).uniq
    assert_equal 1, lengths.size
  end
end

# Demonstration
if __FILE__ == $0
  sample = 'hello world'
  coder = HuffmanCoder.new(sample)
  encoded = coder.encode(sample)
  decoded = coder.decode(encoded)
  puts "Sample text: #{sample}"
  puts "Encoded bits: #{encoded}"
  puts "Decoded text: #{decoded}"
end
