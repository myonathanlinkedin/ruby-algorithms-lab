# Core algorithmic implementation

require_relative 'types'

# A fixed‑size circular buffer queue.
class BoundedQueue
  attr_reader :capacity

  def initialize(capacity)
    raise ArgumentError, 'capacity must be positive' unless capacity.is_a?(Integer) && capacity > 0

    @capacity = capacity
    @buffer   = Array.new(capacity)
    @head     = 0
    @tail     = 0
    @size     = 0
  end

  # Enqueue an element; raises if the queue is full.
  def enqueue(item)
    raise RuntimeError, 'queue is full' if full?

    @buffer[@tail] = item
    @tail = (@tail + 1) % @capacity
    @size += 1
    self
  end

  # Dequeue an element; returns nil if the queue is empty.
  def dequeue
    return nil if empty?

    item = @buffer[@head]
    @buffer[@head] = nil
    @head = (@head + 1) % @capacity
    @size -= 1
    item
  end

  def size
    @size
  end

  def empty?
    @size.zero?
  end

  def full?
    @size == @capacity
  end

  # For debugging / inspection.
  def to_a
    result = []
    idx = @head
    @size.times do
      result << @buffer[idx]
      idx = (idx + 1) % @capacity
    end
    result
  end
end

# Scheduler that distributes CT scan jobs across multiple bounded queues.
class CTQueueScheduler
  attr_reader :queues

  def initialize(num_scanners, queue_capacity)
    raise ArgumentError, 'num_scanners must be positive' unless num_scanners.is_a?(Integer) && num_scanners > 0
    raise ArgumentError, 'queue_capacity must be positive' unless queue_capacity.is_a?(Integer) && queue_capacity > 0

    @queues = Array.new(num_scanners) { BoundedQueue.new(queue_capacity) }
  end

  # Schedule a job onto the least‑loaded queue.
  # Returns the index of the queue used.
  # Raises RuntimeError if every queue is full.
  def schedule(job)
    idx = least_loaded_queue_index
    raise RuntimeError, 'all queues are full' if idx.nil?

    @queues[idx].enqueue(job)
    idx
  end

  # Process (dequeue) a job from a specific scanner queue.
  # Returns the job or nil if the queue is empty.
  def process(scanner_index)
    validate_scanner_index(scanner_index)
    @queues[scanner_index].dequeue
  end

  # Total number of jobs across all queues.
  def total_jobs
    @queues.map(&:size).reduce(0, :+)
  end

  # Current load per scanner as an array of integers.
  def loads
    @queues.map(&:size)
  end

  private

  def validate_scanner_index(idx)
    unless idx.is_a?(Integer) && idx.between?(0, @queues.size - 1)
      raise ArgumentError, "invalid scanner index #{idx}"
    end
  end

  # Returns the index of the queue with the smallest size.
  # If multiple queues share the minimum size, the first one is chosen.
  # Returns nil if every queue is full.
  def least_loaded_queue_index
    min_size = @queues.map(&:size).min
    return nil if min_size.nil? || min_size == @queues.first.capacity

    @queues.each_with_index do |q, i|
      return i if q.size == min_size
    end
    nil
  end
end
