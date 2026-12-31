#!/usr/bin/env ruby
# frozen_string_literal: true

# Removes string length and pattern limits from every schema a response can contain.
#
# The spec copies its write limits (for example original_name <= 140 characters) onto the
# response schemas, and the generator turns them into setters that raise ArgumentError.
# Data the server already stores can exceed them (Plaid sends long original names), and one
# such transaction makes the whole list call fail. A schema that is also used in a request
# (childTransactionObject, categoryObject, insertTransactionObject) is relaxed too, because the
# same generated class parses the response. Schemas used only in requests keep their limits,
# and the API validates every write on its side.
#
# Usage: relax-response-constraints.rb IN_SPEC OUT_SPEC

require "json"

RELAXED_KEYS = %w[maxLength minLength pattern].freeze

def refs_in(node, found = [])
  case node
  when Hash
    found << node["$ref"].split("/").last if node["$ref"].is_a?(String) && node["$ref"].start_with?("#/components/schemas/")
    node.each_value { |value| refs_in(value, found) }
  when Array
    node.each { |value| refs_in(value, found) }
  end
  found
end

def reachable(names, schemas)
  seen = {}
  queue = names.dup
  until queue.empty?
    name = queue.shift
    next if seen[name] || !schemas.key?(name)

    seen[name] = true
    queue.concat(refs_in(schemas[name]))
  end
  seen.keys
end

def relax(node)
  case node
  when Hash
    RELAXED_KEYS.each { |key| node.delete(key) } if node["type"] == "string" || node["type"]&.include?("string")
    node.each_value { |value| relax(value) }
  when Array
    node.each { |value| relax(value) }
  end
end

input, output = ARGV
abort "usage: #{$PROGRAM_NAME} IN_SPEC OUT_SPEC" unless input && output

spec = JSON.parse(File.read(input))
schemas = spec.dig("components", "schemas") || {}

response_roots = []
(spec["paths"] || {}).each_value do |item|
  item.each do |verb, operation|
    next unless operation.is_a?(Hash)

    response_roots.concat(refs_in(operation["responses"])) unless verb == "parameters"
  end
end

readable = reachable(response_roots, schemas).sort
readable.each { |name| relax(schemas[name]) }
warn "Relaxed string limits on #{readable.size} response schemas: #{readable.join(", ")}"

File.write(output, JSON.pretty_generate(spec))
