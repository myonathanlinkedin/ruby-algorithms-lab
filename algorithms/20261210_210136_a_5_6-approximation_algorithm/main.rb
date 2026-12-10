require_relative 'core'

require 'test/unit'

class TestMaxSATAlgorithm < Test::Unit::TestCase
  def test_small_instances
    (1..3).each do |vars|
      (1..3).each do |clauses_count|
        literals_pool = (1..vars).flat_map { |v| [v, -v] }
        10.times do
          clauses = []
          clauses_count.times do
            lits = literals_pool.sample(rand(1..2))
            weight = rand(1..3)
            clauses << Clause.new(lits, weight)
          end
          instance = MaxSATInstance.new(clauses, vars)
          algo = MaxSATAlgorithm.new(instance)
          assignment, weight = algo.solve
          optimum = brute_force_optimum(instance)
          assert(weight * 6 >= 5 * optimum, "Algorithm failed on instance: #{instance.inspect}")
        end
      end
    end
  end

  def test_random_instances
    5.times do
      vars = rand(5..10)
      clauses_count = rand(5..15)
      literals_pool = (1..vars).flat_map { |v| [v, -v] }
      clauses = []
      clauses_count.times do
        lits = literals_pool.sample(rand(1..3))
        weight = rand(1..5)
        clauses << Clause.new(lits, weight)
      end
      instance = MaxSATInstance.new(clauses, vars)
      algo = MaxSATAlgorithm.new(instance)
      assignment, weight = algo.solve
      optimum = brute_force_optimum(instance)
      assert(weight * 6 >= 5 * optimum, "Algorithm failed on random instance")
    end
  end

  private

  def brute_force_optimum(instance)
    best = 0
    total_assignments = 1 << instance.num_vars
    total_assignments.times do |mask|
      assignment = Array.new(instance.num_vars) { |i| (mask & (1 << i)) != 0 }
      w = instance.evaluate(assignment)
      best = w if w > best
    end
    best
  end
end

if __FILE__ == $0
  clauses = [
    Clause.new([1, -2], 3),
    Clause.new([-1, 3], 2),
    Clause.new([2, 3], 1)
  ]
  instance = MaxSATInstance.new(clauses, 3)
  algo = MaxSATAlgorithm.new(instance)
  assignment, weight = algo.solve
  puts "Assignment: #{assignment.map.with_index { |v, i| "x#{i+1}=#{v}" }.join(', ')}"
  puts "Satisfied weight: #{weight}"
end
