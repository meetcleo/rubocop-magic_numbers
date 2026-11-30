# frozen_string_literal: true

require 'lint_roller'
require 'pathname'

module RuboCop
  module MagicNumbers
    # Integrates rubocop-magic_numbers with RuboCop's plugin system
    # (https://docs.rubocop.org/rubocop/latest/plugins.html).
    class Plugin < LintRoller::Plugin
      def about
        LintRoller::About.new(
          name: 'rubocop-magic_numbers',
          version: VERSION,
          homepage: 'https://github.com/meetcleo/rubocop-magic_numbers',
          description: 'A RuboCop plugin for detecting the use of magic numbers.'
        )
      end

      def supported?(context)
        context.engine == :rubocop
      end

      def rules(_context)
        LintRoller::Rules.new(
          type: :path,
          config_format: :rubocop,
          value: Pathname.new(__dir__).join('../../../config/default.yml')
        )
      end
    end
  end
end
