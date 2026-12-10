class Clause
  attr_reader :literals, :weight
  def initialize(literals, weight)
    @literals = literals
    @weight = weight
  end
  def satisfied?(assignment)
    @literals.any? do |lit|
      var = lit.abs - 1
      val = assignment[var]
      (lit > 0 && val) || (lit < 0 && !val)
    end
  end
end

class MaxSATInstance
  attr_reader :clauses, :num_vars
  def initialize(clauses, num_vars)
    @clauses = clauses
    @num_vars = num_vars
  end
  def evaluate(assignment)
    @clauses.reduce(0) { |sum, c| sum + (c.satisfied?(assignment) ? c.weight : 0) }
  end
end

class MaxSATAlgorithm
  def initialize(instance)
    @instance = instance
  end
  def solve
    assignment = random_assignment
    current_weight = @instance.evaluate(assignment)
    improved = true
    while improved
      improved = false
      @instance.num_vars.times do |i|
        new_assignment = assignment.dup
        new_assignment[i] = !new_assignment[i]
        new_weight = @instance.evaluate(new_assignment)
        if new_weight > current_weight
          assignment = new_assignment
          current_weight = new_weight
          improved = true
        end
      end
    end
    [assignment, current_weight]
  end
  private
  def random_assignment
    Array.new(@instance.num_vars) { rand < 0.5 }
  end
end
