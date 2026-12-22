# frozen_string_literal: true

require 'set'

# ArgumentationFramework implements Dung's abstract argumentation framework.
# It supports adding arguments, defining attack relations, and computing
# grounded, admissible, and stable extensions using exact algorithms.
class ArgumentationFramework
  attr_reader :arguments, :attacks

  def initialize
    @arguments = Set.new
    # attacks maps each argument to a Set of arguments that attack it
    @attacks = Hash.new { |h, k| h[k] = Set.new }
  end

  # Adds a new argument to the framework.
  # Raises ArgumentError if the argument already exists.
  def add_argument(arg)
    raise ArgumentError, 'Argument already present' if @arguments.include?(arg)

    @arguments.add(arg)
    # Ensure entry in attacks hash
    @attacks[arg] = Set.new unless @attacks.key?(arg)
    self
  end

  # Declares that +attacker+ attacks +target+.
  # Both arguments must already be present.
  def add_attack(attacker, target)
    validate_presence!(attacker)
    validate_presence!(target)
    @attacks[target].add(attacker)
    self
  end

  # Returns true if the set of arguments is conflict‑free
  # (no argument attacks another within the set).
  def conflict_free?(arg_set)
    arg_set.each do |a|
      @attacks.each do |target, attackers|
        next unless arg_set.include?(target) && attackers.include?(a)

        return false
      end
    end
    true
  end

  # Returns true if +arg+ is defended by +arg_set+.
  # An argument is defended if every attacker of it is attacked by some member of +arg_set+.
  def defended?(arg_set, arg)
    @attacks[arg].all? { |attacker| arg_set.any? { |defender| attacks?(defender, attacker) } }
  end

  # Helper: true if +a+ attacks +b+.
  def attacks?(a, b)
    @attacks[b].include?(a)
  end

  # Computes the grounded extension using the characteristic function
  # iteratively until a fixed point is reached.
  def grounded_extension
    extension = Set.new
    loop do
      newly_accepted = Set.new
      @arguments.each do |arg|
        next if extension.include?(arg)
        # arg is acceptable w.r.t. current extension if all its attackers are attacked by extension
        if @attacks[arg].all? { |attacker| extension.any? { |defender| attacks?(defender, attacker) } }
          newly_accepted.add(arg)
        end
      end
      break if newly_accepted.empty?

      extension.merge(newly_accepted)
    end
    extension
  end

  # Returns all admissible extensions (conflict‑free and defend all members).
  def admissible_extensions
    power_set(@arguments).select do |subset|
      conflict_free?(subset) && subset.all? { |arg| defended?(subset, arg) }
    end
  end

  # Returns all stable extensions (admissible and attack every argument not in the set).
  def stable_extensions
    admissible_extensions.select do |subset|
      (@arguments - subset).all? do |outside|
        subset.any? { |member| attacks?(member, outside) }
      end
    end
  end

  private

  def validate_presence!(arg)
    raise ArgumentError, "Argument #{arg.inspect} not defined" unless @arguments.include?(arg)
  end

  # Generates the power set of a given set (as an array of Sets).
  # For n arguments the result size is 2ⁿ; suitable only for modest n used in tests.
  def power_set(set)
    elements = set.to_a
    (0..(1 << elements.size) - 1).map do |mask|
      subset = Set.new
      elements.each_with_index do |el, idx|
        subset.add(el) if (mask & (1 << idx)) != 0
      end
      subset
    end
  end
end
