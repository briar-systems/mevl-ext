#!/usr/bin/env ruby
# frozen_string_literal: true
# a comment with a "quote" and a :symbol

=begin
A block comment runs on until its end,
with a "quote" and def and end inside.
=end
require "json"
require_relative 'lib/shapes'

module Geometry
  MAX_SIDES = 0xFF_FF + 0b1010 + 0o17
  RATE = 1_000.5e-3 + 2E+10 + 3r + 2i
  UNITS = %w[mm cm
             m km].freeze
  KINDS = %i(open closed) + %I[a#{1} b]
  SLUG = %r{^/shapes/(\d+)$}
  LIMIT = Float::INFINITY

  class Error < StandardError; end

  class Polygon < Shapes::Base
    include Comparable
    attr_reader :sides, :name
    attr_accessor :unit
    @@made = 0

    def initialize(sides, name: "shape", unit: :mm, **rest)
      super(**rest)
      raise Error, "too many sides: #{sides}" if sides > MAX_SIDES
      @sides, @name, @unit = sides, name, unit
      @@made += 1
      $stderr.puts 'made \'one\' more' if $DEBUG
    end

    def regular?(tolerance = 1.5e-3) = angles.uniq.size == 1 && !tolerance.nil?

    def scale!(by)
      @sides = @sides.map { |side| side * by }
      self
    end

    def <=>(other) = area <=> other.area

    def to_h
      { :name => @name, sides: @sides.size, "unit": @unit, kind: closed? ? :closed : :open }
    end

    def tag(range = 3..8)
      li name, class: "shape", if: range.begin <= sides.size && sides.size <= range.end
    end

    def self.parse(text)
      data = JSON.parse(text, symbolize_names: true)
      return nil unless data in { sides: Array => sides, name: String => name }
      new(sides, name:, unit: data.fetch(:unit, :mm).to_sym)
    rescue JSON::ParserError, ::KeyError => e
      warn "bad shape (#{e.message}), see #{h["help"]}" and retry
    ensure
      yield self if block_given?
    end
  end
end

square = Geometry::Polygon.new([2, 2, 2, 2], name: %q(a "square"))
label = square.sides.sum > 5 ? "big" : `uname -s`.chomp
(1..3).each_with_index do |n, index|
  next if n.even? or not defined?(label)
  printf("%d: %s\n", index, label * n)
end
puts <<~TEXT
  A heredoc is read as code, so this text isn't a string
  and the words if and end are colored in it.
TEXT
abort $!.message if $! && !$?.success?
half = square.sides.size / 2 unless square.nil? || square.sides =~ /["#]/
