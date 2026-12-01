# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::CLI do
  describe '.run' do
    let(:dispatcher) { instance_double(ToyRobot::Dispatcher, parser: ToyRobot::Command) }
    let(:out) { StringIO.new }

    before do
      allow(ToyRobot::Dispatcher).to receive(:new).and_return(dispatcher)
    end

    def run_cli(*argv, input: '')
      described_class.run(argv:, input: StringIO.new(input), output: out)
    end

    def exit_with(status)
      raise_error(an_object_having_attributes(class: SystemExit, status:))
    end

    context 'when run with --file option' do
      before do
        allow(dispatcher).to receive_messages(read_commands_from_file: [[:move]], run: nil)
        run_cli('--file', 'commands.txt')
      end

      it 'reads commands from the file' do
        expect(dispatcher).to have_received(:read_commands_from_file).with(file_path: 'commands.txt')
      end

      it 'runs the commands from the file' do
        expect(dispatcher).to have_received(:run).with(commands: [[:move]])
      end
    end

    it 'aborts with a readable error when the command file cannot be read' do
      allow(dispatcher).to receive(:read_commands_from_file).and_raise(Errno::ENOENT)

      expect { run_cli('--file', 'nope.txt') }
        .to output(/\ACannot read command file 'nope.txt': No such file or directory\n\z/).to_stderr
        .and exit_with(1)
    end

    {
      %w[--verbose] => /\Ainvalid option: --verbose\nUsage: toy_robot_simulator/,
      %w[--file] => /\Amissing argument: --file\nUsage: toy_robot_simulator/,
      %w[commands.txt] => /\AUnexpected argument\(s\): commands.txt. Did you mean --file\?/
    }.each do |argv, message|
      it "aborts with a usage error for #{argv.join(' ')}" do
        expect { run_cli(*argv) }.to output(message).to_stderr.and exit_with(1)
      end
    end

    it 'prints help and exits successfully for --help', :aggregate_failures do
      expect { run_cli('--help') }.to exit_with(0)
      expect(out.string).to start_with('Usage: toy_robot_simulator')
    end

    context 'when run without arguments (REPL mode)' do
      banner = "ToyRobot REPL started. Type commands or 'EXIT' to quit.\n"
      let(:commands_run) { [] }

      before do
        allow(dispatcher).to receive(:run) { |commands:| commands_run.concat(commands) }
      end

      {
        'runs each command until EXIT' => ["MOVE\nEXIT\n", "#{banner}> > ", [[:move]]],
        'stops at exit typed in lowercase' => ["exit\nMOVE\n", "#{banner}> ", []],
        'ends the prompt line when input ends' => ["MOVE\n", "#{banner}> > \n", [[:move]]],
        'reports an invalid command and carries on' => [
          "JUMP\nMOVE\nEXIT\n", "#{banner}> Invalid command: JUMP\n> > ", [[:move]]
        ]
      }.each do |behaviour, (input, transcript, commands)|
        it behaviour do
          run_cli(input:)
          expect([out.string, commands_run]).to eq([transcript, commands])
        end
      end
    end
  end
end
