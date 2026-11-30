# frozen_string_literal: true

require 'optparse'

require_relative '../toy_robot'

module ToyRobot
  # CLI for the Toy Robot Simulator
  class CLI
    BANNER = 'Usage: toy_robot_simulator [options]'

    def self.run
      options = parse_options
      abort "Unexpected argument(s): #{ARGV.join(' ')}. Did you mean --file?" unless ARGV.empty?

      dispatcher = ToyRobot::Dispatcher.new

      if (file = options[:file])
        run_file_mode(file, dispatcher)
      else
        run_repl_mode(dispatcher)
      end
    end

    # rubocop:disable Metrics/MethodLength
    def self.parse_options
      options = {}
      OptionParser.new do |opts|
        opts.banner = BANNER

        opts.on('-f', '--file FILE', 'Run commands from a file') do |file|
          options[:file] = file
        end

        opts.on('-h', '--help', 'Prints this help') do
          puts opts
          exit
        end
      end.parse!
      options
    rescue OptionParser::ParseError => e
      abort "#{e.message}\n#{BANNER}"
    end
    # rubocop:enable Metrics/MethodLength

    def self.run_file_mode(file_path, dispatcher)
      commands = dispatcher.read_commands_from_file(file_path: file_path)
      dispatcher.run(commands: commands)
    rescue SystemCallError => e
      abort "Cannot read command file '#{file_path}': #{e.class.new.message}"
    end

    # rubocop:disable Metrics/MethodLength
    def self.run_repl_mode(dispatcher)
      puts "ToyRobot REPL started. Type commands or 'EXIT' to quit."
      loop do
        print '> '
        line = $stdin.gets
        unless line
          puts # end the prompt line on Ctrl-D
          break
        end

        input = line.chomp
        break if input.upcase == 'EXIT'

        command = dispatcher.parser.parse(command: input)
        if command.first == :invalid
          puts "Invalid command: #{command.last}"
        else
          dispatcher.run(commands: [command])
        end
      end
    end
    # rubocop:enable Metrics/MethodLength
  end
end
