require "test_helper"

class TestSafeOutput < TTestCase
  ESCAPES = "hi \e]0;title\a \e[2J\u009B31m end".freeze
  STRIPPED = "hi ]0;title [2J31m end".freeze

  def setup
    super
    @original_stdout = $stdout
    @original_stderr = $stderr
    $stdout = StringIO.new
    $stderr = StringIO.new
    @cli = T::CLI.new
    @cli.options = @cli.options.merge("color" => "never")
  end

  def teardown
    $stdout = @original_stdout
    $stderr = @original_stderr
    super
  end

  def tty(value)
    $stdout.define_singleton_method(:tty?) { value }
  end

  def tweet(text = ESCAPES)
    {"id" => 1, "created_at" => Time.utc(2011, 4, 6), "full_text" => text, "user" => {"screen_name" => "alice"}}
  end

  def print_tweet(options = {}, text = ESCAPES)
    @cli.options = @cli.options.merge(options)
    @cli.send(:print_tweets, [tweet(text)])
    $stdout.string
  end

  # strip

  def test_strip_keeps_newlines_tabs_and_other_text
    text = "one\ttwo\nñ \u00A0© あ 🎉"

    assert_equal(text, T::SafeOutput.strip(text))
  end

  def test_strip_drops_every_other_control_character
    controls = [*0..8, *11..31, *127..159].pack("U*")

    assert_equal("ab", T::SafeOutput.strip("a#{controls}b"))
  end

  def test_strip_replaces_invalid_bytes
    assert_equal("a\uFFFDb", T::SafeOutput.strip("a\xFFb"))
  end

  def test_strip_leaves_what_is_not_text
    assert_equal(1, T::SafeOutput.strip(1))
  end

  # tweets

  def test_tweets_are_stripped
    assert_includes(print_tweet, STRIPPED)
  end

  def test_tweets_are_stripped_once_their_entities_are_decoded
    assert_includes(print_tweet({}, "a&#27;[2Jb"), "a[2Jb")
  end

  def test_tweets_with_icons_are_stripped
    assert_includes(print_tweet("color" => "icon"), STRIPPED)
  end

  def test_tweets_in_long_format_are_stripped
    [true, false].each do |value|
      tty(value)

      assert_includes(print_tweet("long" => true), STRIPPED)
    end
  end

  def test_csv_is_stripped_in_a_terminal
    tty(true)

    assert_includes(print_tweet("csv" => true), STRIPPED)
  end

  def test_csv_is_exact_elsewhere
    tty(false)

    assert_includes(print_tweet("csv" => true), ESCAPES)
  end

  # the rest

  def test_columns_are_stripped
    tty(true)
    @cli.send(:print_attribute, [{"name" => ESCAPES}], "name")

    assert_includes($stdout.string, STRIPPED)
  end

  def test_say_strips_the_text_and_keeps_its_color
    @cli.shell = Thor::Shell::Color.new
    @cli.shell.stub(:can_display_colors?, true) { @cli.send(:say, ESCAPES, :green) }

    assert_equal("\e[32m#{STRIPPED}\e[0m\n", $stdout.string)
  end

  def test_questions_are_stripped
    asked = nil
    @cli.shell.stub(:yes?, ->(question) { asked = question }) { @cli.send(:yes?, ESCAPES) }

    assert_equal(STRIPPED, asked)
  end

  def test_warnings_are_stripped
    @cli.send(:warn, ESCAPES)

    assert_equal("#{STRIPPED}\n", $stderr.string)
  end

  def test_every_command_class_is_safe
    [T::CLI, T::Collection, T::Delete, T::List, T::Search, T::Set, T::Stream].each do |command|
      assert_operator(command, :<, T::SafeOutput)
    end
  end
end
