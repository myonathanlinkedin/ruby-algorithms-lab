class PancakeStack
  attr_reader :stack, :flips

  def initialize(elements)
    @stack = elements.dup
    @flips = []
  end

  def flip(k)
    raise ArgumentError, 'k must be between 1 and stack size' unless k.between?(1, @stack.size)
    @stack[0, k] = @stack[0, k].reverse
    @flips << k
  end

  def sorted?
    @stack == @stack.sort
  end
end
