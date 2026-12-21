# frozen_string_literal: true
module Caracal
  module Core

    # Ruby 3 no longer converts a trailing positional Hash into keyword
    # arguments, so `p 'x', { align: :center }` stopped working once the DSL
    # moved to `**options`. This module restores that calling style.
    #
    # It is installed once, after every DSL module has been mixed in (see
    # lib/caracal.rb). For each public method that takes `**options` on
    # Caracal::Document and on the model classes, it prepends a thin wrapper
    # that pops a trailing Hash and passes it on as keywords. Model
    # constructors are covered by overriding BaseModel.new.
    #
    # Hashes are never a valid value for the leading positional parameters
    # (content, href, data, show, url), so a trailing Hash is always an
    # options hash. Without this, `p({ align: :center })` would silently bind
    # the Hash to `content` instead of raising.
    #
    module PositionalHash

      # Merges a trailing positional Hash into the keyword options.
      def self.normalize(args, options)
        return [args, options] unless args.last.is_a?(Hash)

        args = args.dup
        [args, args.pop.merge(options)]
      end

      # Wraps BaseModel.new so `SomeModel.new({ ... })` keeps working.
      module ModelConstructor
        def new(*args, **options, &block)
          args, options = PositionalHash.normalize(args, options)
          super(*args, **options, &block)
        end
      end

      # Builds a module that wraps the given instance methods.
      def self.shim_for(names)
        Module.new do
          names.each do |name|
            define_method(name) do |*args, **options, &block|
              args, options = PositionalHash.normalize(args, options)
              super(*args, **options, &block)
            end
          end
        end
      end

      # Public methods defined directly on klass that accept **options.
      def self.option_methods(klass)
        klass.public_instance_methods(false).select do |name|
          klass.instance_method(name).parameters.any? { |type, _| type == :keyrest }
        end
      end

      def self.classes
        collect = ->(klass) { [klass] + klass.subclasses.flat_map(&collect) }
        [Caracal::Document] + collect.call(Caracal::Core::Models::BaseModel)
      end

      def self.install!
        return if @installed

        Caracal::Core::Models::BaseModel.singleton_class.prepend(ModelConstructor)
        classes.each do |klass|
          names = option_methods(klass)
          klass.prepend(shim_for(names)) unless names.empty?
        end
        @installed = true
      end

    end
  end
end
