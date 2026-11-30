# frozen_string_literal: true

require 'minitest/autorun'
require 'test_helper'

module RuboCop
  module Cop
    module MagicNumbers
      class NoArgument
        class NestedArgumentsTest < Minitest::Test
          def test_nested_checks_default_to_ranges_and_arrays_only
            cop_config = described_class.new(build_config).cop_config

            assert(cop_config['CheckRanges'])
            assert(cop_config['CheckArrays'])
            refute(cop_config['CheckHashes'])
          end

          def test_detects_magic_numbers_in_range_arguments
            matched_numerics.each do |num|
              ["#{num}..foo", "foo...#{num}", "..#{num}", "#{num}..", "#{num}..#{num}"].each do |range|
                inspect_source(<<~RUBY)
                  collection.slice(#{range})
                RUBY

                assert_argument_offense
              end
            end
          end

          def test_detects_negative_magic_numbers_in_range_arguments
            inspect_source(<<~RUBY)
              collection.slice(..-2)
            RUBY

            assert_argument_offense
          end

          def test_detects_nested_magic_numbers_alongside_other_arguments
            inspect_source(<<~RUBY)
              collection.slice(foo, 1..10)
            RUBY

            assert_argument_offense
          end

          def test_allows_ranges_without_magic_numbers
            inspect_source(<<~RUBY)
              collection.slice(start..finish)
            RUBY

            assert_no_offenses
          end

          def test_allows_magic_numbers_in_ranges_for_ignored_methods
            inspect_source(<<~RUBY)
              collection[..-2]
            RUBY

            assert_no_offenses
          end

          def test_detects_nested_magic_numbers_assigned_with_square_brackets
            ['1..10', '[1, 5]'].each do |literal|
              inspect_source(<<~RUBY)
                collection[:key] = #{literal}
              RUBY

              assert_argument_offense
            end
          end

          def test_allows_magic_numbers_in_ranges_when_check_ranges_disabled
            @config = build_config('CheckRanges' => false)

            inspect_source(<<~RUBY)
              collection.slice(1..10)
            RUBY

            assert_no_offenses
          end

          def test_allows_permitted_values_in_ranges
            @config = build_config('PermittedValues' => [0, -1])

            inspect_source(<<~RUBY)
              collection.slice(0..-1)
            RUBY

            assert_no_offenses
          end

          def test_allows_magic_numbers_in_hashes_by_default
            inspect_source(<<~RUBY)
              client.get(url, timeout: 30)
              client.get(url, { timeout: 30 })
            RUBY

            assert_no_offenses
          end

          def test_detects_magic_numbers_in_hashes_when_check_hashes_enabled
            @config = build_config('CheckHashes' => true)

            matched_numerics.each do |num|
              ["timeout: #{num}", "{ timeout: #{num} }", "**opts, timeout: #{num}"].each do |hash|
                inspect_source(<<~RUBY)
                  client.get(url, #{hash})
                RUBY

                assert_argument_offense
              end
            end
          end

          def test_allows_magic_numbers_as_hash_keys_when_check_hashes_enabled
            @config = build_config('CheckHashes' => true)

            inspect_source(<<~RUBY)
              register_statuses({ 404 => :not_found })
            RUBY

            assert_no_offenses
          end

          def test_detects_magic_numbers_in_arrays_by_default
            inspect_source(<<~RUBY)
              retry_with_backoff([1, 5, 30])
            RUBY

            assert_argument_offense
          end

          def test_allows_magic_numbers_in_arrays_when_check_arrays_disabled
            @config = build_config('CheckArrays' => false)

            matched_numerics.each do |num|
              inspect_source(<<~RUBY)
                retry_with_backoff([foo, #{num}])
              RUBY

              assert_no_offenses
            end
          end

          def test_allows_permitted_values_in_arrays
            @config = build_config('CheckArrays' => true, 'PermittedValues' => [0, 1])

            inspect_source(<<~RUBY)
              pick([0, 1])
            RUBY

            assert_no_offenses
          end

          def test_does_not_inspect_nested_arrays_if_arrays_disabled
            @config = build_config('CheckHashes' => true, 'CheckArrays' => false)

            inspect_source(<<~RUBY)
              client.get(url, delays: [1, 5])
            RUBY

            assert_no_offenses
          end

          def test_does_not_inspect_nested_hashes_if_hashes_disabled
            @config = build_config('CheckHashes' => false, 'CheckArrays' => true)

            inspect_source(<<~RUBY)
              client.get(url, [{retries: 1, timeout: 5}])
            RUBY

            assert_no_offenses
          end

          def test_detects_deeply_nested_magic_numbers_when_all_checks_enabled
            @config = build_config('CheckHashes' => true, 'CheckArrays' => true)

            inspect_source(<<~RUBY)
              client.get(url, retry: { delays: [1, 5] })
            RUBY

            assert_argument_offense
          end

          private

          def assert_argument_offense
            assert_offense(
              cop_name: cop.name,
              violation_message: described_class::ARGUMENT_MSG
            )
          end

          def described_class
            RuboCop::Cop::MagicNumbers::NoArgument
          end

          def build_config(overrides = {})
            RuboCop::Config.new('MagicNumbers/NoArgument' => { 'Enabled' => true }.merge(overrides))
          end

          def cop
            described_class.new(config)
          end

          def config
            @config ||= build_config
          end
        end
      end
    end
  end
end
