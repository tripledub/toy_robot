# frozen_string_literal: true

require 'optparse'
require 'reline'

require_relative '../toy_robot'

module ToyRobot
  # CLI for the Toy Robot Simulator
  class CLI
    BANNER = 'Usage: toy_robot_simulator [options]'
    GREETING = "ToyRobot REPL started. Type commands or 'EXIT' to quit."

    def self.run(argv: ARGV, input: $stdin, output: $stdout)
      args = argv.dup
      options = parse_options(args, output)
      abort "Unexpected argument(s): #{args.join(' ')}. Did you mean --file?" unless args.empty?

      dispatcher = ToyRobot::Dispatcher.new

      if (file = options[:file])
        run_file_mode(file, dispatcher)
      else
        run_repl_mode(dispatcher, input, output)
      end
    end

    def self.parse_options(args, output)
      options = {}
      option_parser(output).parse!(args, into: options)
      options
    rescue OptionParser::ParseError => e
      abort "#{e.message}\n#{BANNER}"
    end

    def self.option_parser(output)
      OptionParser.new(BANNER) do |opts|
        opts.on('-f', '--file FILE', 'Run commands from a file')
        opts.on('-h', '--help', 'Prints this help') do
          output.puts opts
          exit
        end
      end
    end

    def self.run_file_mode(file_path, dispatcher)
      commands = dispatcher.read_commands_from_file(file_path: file_path)
      commands.each.with_index(1) do |command, line|
        next if blank?(command)

        problem = dispatcher.execute(command)
        warn "#{file_path}:#{line}: #{problem}" if problem
      end
    rescue SystemCallError => e
      abort "Cannot read command file '#{file_path}': #{e.class.new.message}"
    end

    def self.run_repl_mode(dispatcher, input, output)
      output.puts GREETING
      while (entry = read_entry(input, output))
        command = dispatcher.parser.parse(command: entry)
        next if blank?(command)

        problem = dispatcher.execute(command)
        output.puts problem if problem
      end
    rescue Interrupt
      output.puts # leave the terminal on a fresh line after Ctrl-C
    end

    def self.blank?(command)
      command.first == :invalid && command.last.strip.empty?
    end

    # Prompts for and reads one line. Returns nil at end of input or on EXIT.
    def self.read_entry(input, output)
      line = read_line(input, output)
      if line.nil?
        output.puts # end the prompt line on Ctrl-D
        return
      end

      entry = line.chomp
      entry unless entry.upcase == 'EXIT'
    end

    # In a terminal, Reline gives arrow-key editing and history. When input is piped
    # or redirected, read plainly so no terminal escape codes end up in the output.
    def self.read_line(input, output)
      return Reline.readline('> ', true) if input.tty?

      output.print '> '
      input.gets
    end
  end
end
