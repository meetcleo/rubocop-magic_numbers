# frozen_string_literal: true

require 'minitest/autorun'
require 'test_helper'
require 'yaml'

module RuboCop
  module MagicNumbers
    class PluginTest < Minitest::Test
      COP_NAMES = %w[
        MagicNumbers/NoArgument
        MagicNumbers/NoAssignment
        MagicNumbers/NoDefault
        MagicNumbers/NoReturn
      ].freeze

      def test_about_describes_the_gem
        about = plugin.about

        assert_equal('rubocop-magic_numbers', about.name)
        assert_equal(RuboCop::MagicNumbers::VERSION, about.version)
      end

      def test_supports_rubocop
        assert(plugin.supported?(LintRoller::Context.new(engine: :rubocop)))
      end

      def test_does_not_support_other_engines
        refute(plugin.supported?(LintRoller::Context.new(engine: :standard)))
      end

      def test_rules_point_to_an_existing_default_config
        assert_equal(:path, rules.type)
        assert_equal(:rubocop, rules.config_format)
        assert_path_exists(rules.value)
      end

      def test_default_config_enables_every_cop
        COP_NAMES.each do |cop_name|
          assert(default_config.dig(cop_name, 'Enabled'), "#{cop_name} should be enabled by default")
        end
      end

      def test_default_config_only_configures_registered_cops
        assert_equal(COP_NAMES.sort, default_config.keys.sort)
        default_config.each_key do |cop_name|
          refute_nil(RuboCop::Cop::Registry.global.find_by_cop_name(cop_name), "#{cop_name} is not registered")
        end
      end

      private

      def plugin
        @plugin ||= Plugin.new
      end

      def rules
        plugin.rules(LintRoller::Context.new(engine: :rubocop))
      end

      def default_config
        YAML.safe_load_file(rules.value)
      end
    end
  end
end
