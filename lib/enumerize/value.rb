# frozen_string_literal: true

require 'i18n'
require 'active_support/inflector'

module Enumerize
  class Value < String
    include Predicatable

    attr_reader :value

    def initialize(attr, name, value=nil)
      @attr  = attr
      # Deduplicate the frozen string for plain-symbol enums so every value
      # named e.g. "active" across the whole app shares one String object. It
      # stays a plain (non-Value) String, so it's still safe to feed to
      # write_attribute and friends.
      @value = value.nil? ? -name.to_s : value

      super(name.to_s)
    end

    def text
      keys = i18n_keys
      I18n.t(keys[0], :default => keys[1..-1])
    end

    def ==(other)
      super(other.to_s) || value == other
    end

    def encode_with(coder)
      coder.represent_object(self.class.superclass, @value)
    end

    def as_json(*)
      to_s
    end

    private

    # Built lazily (and not memoized) so that values whose +text+ is never
    # rendered don't retain an array of i18n keys plus a humanized fallback
    # string. Recomputing here is cheap relative to the I18n.t lookup it feeds,
    # and keeps frozen Value instances free of per-instance mutation.
    def i18n_keys
      keys = @attr.i18n_scopes.map do |s|
        scope = Utils.call_if_callable(s, @value)

        :"#{scope}.#{self}"
      end
      keys << :"enumerize.defaults.#{@attr.name}.#{self}"
      keys << :"enumerize.#{@attr.name}.#{self}"
      keys << ActiveSupport::Inflector.humanize(ActiveSupport::Inflector.underscore(self)) # humanize value if there are no translations
      keys
    end

    def predicate_call(value)
      value == self
    end
  end
end
