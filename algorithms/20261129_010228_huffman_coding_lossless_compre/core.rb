class Node
  attr_accessor :freq, :char, :left, :right

  def initialize(freq:, char: nil, left: nil, right: nil)
    @freq = freq
    @char = char
    @left = left
    @right = right
  end

  def leaf?
    @left.nil? && @right.nil?
  end
end

class HuffmanCoder
  attr_reader :root, :codes

  def initialize(text = '')
    @root = build_tree(frequency_map(text))
    @codes = {}
    generate_codes(@root, '', @codes)
  end

  def encode(text)
    return '' if text.empty?
    text.chars.map { |c| @codes[c] }.join
  end

  def decode(bits)
    return '' if bits.empty?
    result = +''
    node = @root
    bits.each_char do |bit|
      node = bit == '0' ? node.left : node.right
      if node.leaf?
        result << node.char
        node = @root
      end
    end
    result
  end

  private

  def frequency_map(text)
    freq = Hash.new(0)
    text.each_char { |c| freq[c] += 1 }
    freq
  end

  def build_tree(freq_map)
    nodes = freq_map.map { |char, f| Node.new(freq: f, char: char) }
    return nodes.first if nodes.size == 1
    while nodes.size > 1
      nodes.sort_by! { |n| n.freq }
      left = nodes.shift
      right = nodes.shift
      parent = Node.new(freq: left.freq + right.freq, left: left, right: right)
      nodes << parent
    end
    nodes.first
  end

  def generate_codes(node, prefix, codes)
    return if node.nil?
    if node.leaf?
      codes[node.char] = prefix.empty? ? '0' : prefix
    else
      generate_codes(node.left, prefix + '0', codes)
      generate_codes(node.right, prefix + '1', codes)
    end
  end
end
