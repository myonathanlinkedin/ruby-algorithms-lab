require 'minitest/autorun'
require_relative 'engine'

class TopicTrieTest < Minitest::Test
  def setup
    @trie = TopicTrie.new
    @sub_a = Subscription.new('clientA', 0, 'sensors/temperature')
    @sub_b = Subscription.new('clientB', 1, 'sensors/+/humidity')
    @sub_c = Subscription.new('clientC', 0, 'devices/#')
    @sub_d = Subscription.new('clientD', 2, '#')
    @sub_e = Subscription.new('clientE', 0, 'sensors/temperature')
  end

  def test_add_and_match_exact
    @trie.add_subscription(@sub_a)
    matches = @trie.match_topic('sensors/temperature')
    assert_includes(matches, @sub_a)
    refute_includes(matches, @sub_b)
  end

  def test_single_level_wildcard
    @trie.add_subscription(@sub_b)
    matches = @trie.match_topic('sensors/room1/humidity')
    assert_includes(matches, @sub_b)
    matches = @trie.match_topic('sensors/room2/humidity')
    assert_includes(matches, @sub_b)
    # Non‑matching topic
    matches = @trie.match_topic('sensors/room1/temperature')
    refute_includes(matches, @sub_b)
  end

  def test_multi_level_wildcard
    @trie.add_subscription(@sub_c)
    matches = @trie.match_topic('devices')
    assert_includes(matches, @sub_c)
    matches = @trie.match_topic('devices/thermostat')
    assert_includes(matches, @sub_c)
    matches = @trie.match_topic('devices/thermostat/status')
    assert_includes(matches, @sub_c)
  end

  def test_root_multi_level_wildcard
    @trie.add_subscription(@sub_d)
    matches = @trie.match_topic('any/thing/you/want')
    assert_includes(matches, @sub_d)
    matches = @trie.match_topic('')
    assert_includes(matches, @sub_d)
  end

  def test_duplicate_subscription_handling
    @trie.add_subscription(@sub_a)
    @trie.add_subscription(@sub_e) # same pattern, different client
    matches = @trie.match_topic('sensors/temperature')
    assert_equal(2, matches.count { |s| s.pattern == 'sensors/temperature' })
  end

  def test_remove_subscription
    @trie.add_subscription(@sub_a)
    @trie.add_subscription(@sub_c)
    assert @trie.remove_subscription(@sub_a)
    matches = @trie.match_topic('sensors/temperature')
    refute_includes(matches, @sub_a)
    # Ensure other subscription still works
    matches = @trie.match_topic('devices/xyz')
    assert_includes(matches, @sub_c)
  end

  def test_invalid_multi_level_position
    invalid_sub = Subscription.new('clientX', 0, 'sensors/#/status')
    assert_raises(ArgumentError) { @trie.add_subscription(invalid_sub) }
  end

  def test_edge_cases_empty_topic
    @trie.add_subscription(@sub_d)
    matches = @trie.match_topic('')
    assert_includes(matches, @sub_d)
  end

  def test_edge_cases_leading_trailing_slash
    sub = Subscription.new('clientF', 0, '/sensors/temperature/')
    @trie.add_subscription(sub)
    matches = @trie.match_topic('/sensors/temperature/')
    assert_includes(matches, sub)
    # Without leading slash should not match
    matches = @trie.match_topic('sensors/temperature')
    refute_includes(matches, sub)
  end
end

# Demonstration when executed directly
if __FILE__ == $0
  puts 'Running manual demo...'
  trie = TopicTrie.new
  demo_sub = Subscription.new('demoClient', 0, 'home/+/temperature')
  trie.add_subscription(demo_sub)
  topic = 'home/kitchen/temperature'
  puts "Matching topic '#{topic}' yields:"
  trie.match_topic(topic).each { |s| puts s }
end
