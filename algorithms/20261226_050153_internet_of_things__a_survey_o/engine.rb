require_relative 'types'

class TopicTrieNode
  attr_accessor :children, :subscriptions

  def initialize
    @children = {}          # key => TopicTrieNode
    @subscriptions = []    # Array of Subscription
  end
end

class TopicTrie
  WILDCARD_SINGLE = '+'.freeze
  WILDCARD_MULTI = '#'.freeze

  def initialize
    @root = TopicTrieNode.new
  end

  # Insert a subscription pattern into the trie.
  # Raises ArgumentError if pattern is malformed.
  def add_subscription(subscription)
    parts = split_topic(subscription.pattern)
    node = @root
    parts.each_with_index do |part, idx|
      if part == WILDCARD_MULTI && idx != parts.size - 1
        raise ArgumentError, "Multi-level wildcard must be last segment"
      end
      node.children[part] ||= TopicTrieNode.new
      node = node.children[part]
    end
    node.subscriptions << subscription unless node.subscriptions.include?(subscription)
    true
  end

  # Remove a subscription from the trie.
  # Returns true if removed, false otherwise.
  def remove_subscription(subscription)
    path = []
    node = @root
    parts = split_topic(subscription.pattern)
    parts.each do |part|
      child = node.children[part]
      return false unless child
      path << [node, part]
      node = child
    end
    removed = node.subscriptions.delete(subscription)
    prune(path)
    !!removed
  end

  # Return an array of subscriptions whose patterns match the given topic.
  def match_topic(topic)
    parts = split_topic(topic)
    matches = []
    match_recursive(@root, parts, 0, matches)
    matches.uniq
  end

  private

  def split_topic(topic)
    # Preserve empty levels (e.g., leading/trailing slashes)
    topic.split('/')
  end

  # Recursively traverse the trie to collect matching subscriptions.
  def match_recursive(node, parts, index, collector)
    # If we have consumed all topic parts, collect subscriptions at this node
    if index == parts.size
      collector.concat(node.subscriptions)
      # Also collect subscriptions under a trailing multi-level wildcard child
      if node.children.key?(WILDCARD_MULTI)
        collector.concat(node.children[WILDCARD_MULTI].subscriptions)
      end
      return
    end

    part = parts[index]

    # Exact match child
    if node.children.key?(part)
      match_recursive(node.children[part], parts, index + 1, collector)
    end

    # Single-level wildcard child
    if node.children.key?(WILDCARD_SINGLE)
      match_recursive(node.children[WILDCARD_SINGLE], parts, index + 1, collector)
    end

    # Multi-level wildcard child matches remaining parts
    if node.children.key?(WILDCARD_MULTI)
      collector.concat(node.children[WILDCARD_MULTI].subscriptions)
    end
  end

  # Remove empty nodes from the bottom up after a deletion.
  def prune(path)
    path.reverse_each do |parent, key|
      child = parent.children[key]
      if child.subscriptions.empty? && child.children.empty?
        parent.children.delete(key)
      else
        break
      end
    end
  end
end
