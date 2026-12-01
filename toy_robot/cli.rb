# frozen_string_literal: true

require 'optparse'

require_relative '../toy_robot'

module ToyRobot
  # CLI for the Toy Robot Simulator
  class CLI
    BANNER = 'Usage: toy_robot_simulator [options]'
    GREETING = "ToyRobot REPL started. Type commands or 'EXIT' to quit."
    NOT_PLACED_HINT = 'The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH'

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

        problem = execute(dispatcher, command)
        warn "#{file_path}:#{line}: #{problem}" if problem
      end
    rescue SystemCallError => e
      abort "Cannot read command file '#{file_path}': #{e.class.new.message}"
    end

    def self.run_repl_mode(dispatcher, input, output)
      output.puts GREETING
      while (entry = read_entry(input, output))
        problem = execute(dispatcher, dispatcher.parser.parse(command: entry))
        output.puts problem if problem
      end
    rescue Interrupt
      output.puts # leave the terminal on a fresh line after Ctrl-C
    end

    # Runs one parsed command unless there is a problem with it.
    # Returns a message for the user if it could not run, otherwise nil.
    def self.execute(dispatcher, command)
      problem = problem_with(dispatcher.runner, command)
      dispatcher.run(commands: [command]) unless problem
      problem
    end

    def self.problem_with(runner, command)
      action, *args = command
      case action
      when :invalid then "Invalid command: #{args.first}"
      when :place then off_table_message(runner.tabletop, *args)
      else NOT_PLACED_HINT unless runner.robot_in_place?
      end
    end

    def self.blank?(command)
      command.first == :invalid && command.last.strip.empty?
    end

    def self.off_table_message(tabletop, east, north, _facing)
      return if tabletop.valid_position?(east:, north:)

      "(#{east}, #{north}) is off the table, which runs from (0, 0) to (#{tabletop.width - 1}, #{tabletop.height - 1})"
    end

    # Prompts for and reads one line. Returns nil at end of input or on EXIT.
    def self.read_entry(input, output)
      output.print '> '
      line = input.gets
      if line.nil?
        output.puts # end the prompt line on Ctrl-D
        return
      end

      entry = line.chomp
      entry unless entry.upcase == 'EXIT'
    end
  end
end
