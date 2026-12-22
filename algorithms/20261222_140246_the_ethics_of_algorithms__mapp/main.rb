# frozen_string_literal: true

require_relative 'core'
require 'minitest/autorun'

# Unit tests for ArgumentationFramework.
class TestArgumentationFramework < Minitest::Test
  def setup
    @af = ArgumentationFramework.new
    %i[a b c d].each { |arg| @af.add_argument(arg) }
    # Example from Dung's paper:
    # a attacks b, b attacks a, b attacks c, c attacks d
    @af.add_attack(:a, :b)
    @af.add_attack(:b, :a)
    @af.add_attack(:b, :c)
    @af.add_attack(:c, :d)
  end

  def test_conflict_free
    assert @af.conflict_free?(Set.new([:c, :d]))
    refute @af.conflict_free?(Set.new([:a, :b]))
  end

  def test_defended
    # In this framework, a is attacked by b, which is attacked by a.
    # Neither a nor b is defended by the empty set.
    refute @af.defended?(Set.new, :a)
    refute @af.defended?(Set.new, :b)

    # Set {a, b} defends both a and b (they attack each other)
    assert @af.defended?(Set.new([:a, :b]), :a)
    assert @af.defended?(Set.new([:a, :b]), :b)
  end

  def test_grounded_extension
    # Grounded extension for this example is {c, d}
    expected = Set.new([:c, :d])
    assert_equal expected, @af.grounded_extension
  end

  def test_admissible_extensions
    admissibles = @af.admissible_extensions.map { |s| s.to_a.sort }
    expected = [
      [],               # empty set
      [:c], [:d], [:c, :d]
    ].map { |arr| arr.sort }
    assert_equal expected.sort, admissibles.sort
  end

  def test_stable_extensions
    stable = @af.stable_extensions.map { |s| s.to_a.sort }
    expected = [[:c, :d]]
    assert_equal expected, stable
  end

  def test_error_on_unknown_argument
    assert_raises(ArgumentError) { @af.add_attack(:x, :a) }
    assert_raises(ArgumentError) { @af.add_attack(:a, :y) }
  end
end

# Demonstration when the file is executed directly.
if __FILE__ == $PROGRAM_NAME
  puts '--- Argumentation Framework Demo ---'
  demo = ArgumentationFramework.new
  %w[p q r].each { |arg| demo.add_argument(arg.to_sym) }
  demo.add_attack(:p, :q)
  demo.add_attack(:q, :p)
  demo.add_attack(:q, :r)

  puts "Arguments: #{demo.arguments.to_a}"
  puts "Attacks:"
  demo.attacks.each do |target, attackers|
    attackers.each { |att| puts "  #{att} → #{target}" }
  end

  puts "Grounded extension: #{demo.grounded_extension.to_a}"
  puts "Stable extensions: #{demo.stable_extensions.map { |s| s.to_a } }"
end
