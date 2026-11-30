# frozen_string_literal: true

require_relative 'base'

module RuboCop
  module Cop
    module MagicNumbers
      # Adds violations for magic numbers when used as the argument to a method
      #
      # BAD: object.bottles_on_the_wall(100)
      #
      # GOOD: object.bottles_on_the_wall(DEFAULT_BOTTLE_COUNT)
      #
      # Numbers nested inside range, hash (including keyword argument), and
      # array literal arguments can also be detected, each controlled by its own
      # config option.
      #
      # CheckRanges (default true)
      #
      # BAD: object.bottles_up_to(..100)
      #
      # GOOD: Object.bottles_up_to(..DEFAULT_BOTTLE_COUNT)
      #
      # CheckArrays (default false)
      #
      # BAD: object.bottles_on_the_wall([95, 97, 100])
      #
      # GOOD: Object.bottles_on_the_wall(verse_numbers)
      #
      # CheckHashes (default false)
      #
      # Defaults to false as a keyword argument
      # parameter may describe the function of a magic number.
      #
      # BAD: object.bottles_on_the_wall(count: 100)
      #
      # GOOD: Object.bottles_on_the_wall(count: DEFAULT_BOTTLE_COUNT)
      class NoArgument < RuboCop::Cop::MagicNumbers::Base
        MAGIC_NUMBER_ARGUMENT_PATTERN = <<-PATTERN
          (send
            {
              _
              _
              (%<illegal_scalar_pattern>s $_)
              | # This is a union of lhs and rhs literal
              (%<illegal_scalar_pattern>s $_)
              _
              _
            }
          )
        PATTERN

        ARGUMENT_MSG = 'Do not use magic number arguments to methods'

        CONFIG_IGNORED_METHODS_NAME = 'IgnoredMethods'
        CONFIG_CHECK_RANGES_NAME = 'CheckRanges'
        CONFIG_CHECK_HASHES_NAME = 'CheckHashes'
        CONFIG_CHECK_ARRAYS_NAME = 'CheckArrays'

        # The config option enabling checks inside each literal node type
        NESTED_LITERAL_CONFIG_NAMES = {
          irange: CONFIG_CHECK_RANGES_NAME,
          erange: CONFIG_CHECK_RANGES_NAME,
          hash: CONFIG_CHECK_HASHES_NAME,
          array: CONFIG_CHECK_ARRAYS_NAME
        }.freeze

        # By default, don't raise an offense for magic numbers arguments
        # for these methods, and only look inside range literal arguments
        DEFAULT_CONFIG = {
          CONFIG_IGNORED_METHODS_NAME => ['[]'],
          CONFIG_CHECK_ARRAYS_NAME => true,
          CONFIG_CHECK_RANGES_NAME => true,
          CONFIG_CHECK_HASHES_NAME => false
        }.freeze

        def cop_config
          DEFAULT_CONFIG.merge(super)
        end

        def on_message_send(node)
          return unless illegal_argument?(node) || illegal_nested_argument?(node)
          return if ignored_method?(node)

          add_offense(node, message: ARGUMENT_MSG)
        end
        alias on_send on_message_send # rubocop API method name

        private

        def ignored_method?(node)
          return false unless node.respond_to?(:method_name)

          ignored_methods.include?(node.method_name)
        end

        def ignored_methods
          Array(cop_config[CONFIG_IGNORED_METHODS_NAME]).map(&:to_sym)
        end

        def illegal_argument?(node)
          captured_value = node_matches_pattern?(
            node: node,
            pattern: format(
              MAGIC_NUMBER_ARGUMENT_PATTERN,
              illegal_scalar_pattern: illegal_scalar_pattern
            )
          )
          captured_value && !permitted_values.include?(captured_value)
        end

        # Check whether any argument is a range, hash, or array literal (as
        # enabled by config) containing a magic number, at any depth
        def illegal_nested_argument?(node)
          node.arguments.any? { |argument| contains_illegal_number?(argument) }
        end

        def contains_illegal_number?(node)
          nested_values(node).any? do |value|
            illegal_number?(value) || contains_illegal_number?(value)
          end
        end

        # The child nodes of a literal that should be checked for magic numbers,
        # or none if that literal type isn't enabled by config. For hashes only
        # the values are checked, since numeric keys are usually the meaning of
        # the mapping (e.g. { 404 => :not_found }).
        def nested_values(node)
          return [] unless node.is_a?(RuboCop::AST::Node)

          config_name = NESTED_LITERAL_CONFIG_NAMES[node.type]
          return [] unless config_name && cop_config[config_name]

          node.hash_type? ? node.pairs.map(&:value) : node.children.compact
        end

        def illegal_number?(node)
          return false unless node.is_a?(RuboCop::AST::Node)
          return false unless forbidden_numerics.include?(node.type)

          !permitted_values.include?(node.value)
        end

        def permitted_values
          Array(cop_config['PermittedValues'])
        end
      end
    end
  end
end
