# Verification driver, edge‑case assertions, and demo

require 'minitest/autorun'
require_relative 'engine'

class TestBoundedQueue < Minitest::Test
  def test_basic_operations
    q = BoundedQueue.new(3)
    assert q.empty?
    assert_equal 0, q.size

    q.enqueue('a')
    q.enqueue('b')
    assert_equal 2, q.size
    refute q.empty?
    refute q.full?

    q.enqueue('c')
    assert q.full?
    assert_equal 3, q.size

    assert_raises(RuntimeError) { q.enqueue('d') }

    assert_equal 'a', q.dequeue
    assert_equal 2, q.size
    assert_equal 'b', q.dequeue
    assert_equal 'c', q.dequeue
    assert q.empty?
    assert_nil q.dequeue
  end

  def test_circular_behavior
    q = BoundedQueue.new(2)
    q.enqueue(1)
    q.enqueue(2)
    assert q.full?
    assert_equal 1, q.dequeue
    assert_equal 1, q.size
    q.enqueue(3)
    assert q.full?
    assert_equal [2, 3], q.to_a
  end
end

class TestCTQueueScheduler < Minitest::Test
  def setup
    @scheduler = CTQueueScheduler.new(3, 2) # 3 scanners, each queue capacity 2
  end

  def test_schedule_balancing
    jobs = (1..6).map { |i| Job.new(i, "data#{i}") }
    assigned = jobs.map { |job| @scheduler.schedule(job) }

    # With 6 jobs and 3 queues of capacity 2, each queue should receive exactly 2 jobs.
    expected_loads = [2, 2, 2]
    assert_equal expected_loads, @scheduler.loads
    assert_equal 6, @scheduler.total_jobs

    # The assignment order should be round‑robin because of equal loads.
    assert_equal [0, 1, 2, 0, 1, 2], assigned
  end

  def test_overflow_error
    6.times { |i| @scheduler.schedule(Job.new(i, nil)) }
    assert_raises(RuntimeError) { @scheduler.schedule(Job.new(99, nil)) }
  end

  def test_process_and_load_updates
    job_a = Job.new(1, 'A')
    job_b = Job.new(2, 'B')
    idx = @scheduler.schedule(job_a)
    @scheduler.schedule(job_b) # goes to next least loaded queue

    assert_equal [1, 1, 0], @scheduler.loads

    processed = @scheduler.process(idx)
    assert_equal job_a, processed
    assert_equal [0, 1, 0], @scheduler.loads
  end

  def test_invalid_scanner_index
    assert_raises(ArgumentError) { @scheduler.process(-1) }
    assert_raises(ArgumentError) { @scheduler.process(3) }
  end
end

# Demo execution (runs only when file is executed directly)
if __FILE__ == $PROGRAM_NAME
  puts 'Demo: High‑Throughput CT Queue Scheduler'
  scheduler = CTQueueScheduler.new(2, 3)

  5.times do |i|
    job = Job.new(i + 1, "patient#{i + 1}")
    queue_idx = scheduler.schedule(job)
    puts "Enqueued #{job} to scanner ##{queue_idx}"
  end

  puts "Current loads per scanner: #{scheduler.loads.inspect}"
  puts 'Processing jobs:'

  2.times do |scanner|
    while (job = scheduler.process(scanner))
      puts "Scanner ##{scanner} processed #{job}"
    end
  end

  puts "All jobs processed. Total remaining: #{scheduler.total_jobs}"
end
