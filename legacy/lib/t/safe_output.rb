module T
  # Prints text without its control characters, apart from newlines and tabs.
  #
  # Tweets, names, bios and messages are written by other people, and a
  # terminal acts on the escape sequences in them: one can clear the screen,
  # change the window's title or, in some terminals, set the clipboard.
  # Without its escape character, the rest of a sequence is only text.
  module SafeOutput
    CONTROL_CHARACTERS = /[\u0000-\u0008\u000B-\u001F\u007F-\u009F]/

    def self.strip(value)
      value.is_a?(String) ? value.scrub.gsub(CONTROL_CHARACTERS, "") : value
    end

  private

    def say(message = "", *)
      super(SafeOutput.strip(message), *)
    end

    # Prints a row of CSV: as it is to a file or another program, whose data
    # should be exact, and safely to a terminal
    def say_csv(row)
      line = row.to_csv
      $stdout.tty? ? say(line) : shell.say(line)
    end

    def yes?(statement, *)
      super(SafeOutput.strip(statement), *)
    end

    def warn(*messages, **)
      super(*messages.map { |message| SafeOutput.strip(message) }, **)
    end

    def print_wrapped(message, *)
      super(SafeOutput.strip(message), *)
    end

    def print_in_columns(array)
      super(array.map { |element| SafeOutput.strip(element) })
    end

    def print_table(array, *)
      super(array.map { |row| row.map { |element| SafeOutput.strip(element) } }, *)
    end
  end
end
