# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::CLI do
  describe '.run' do
    let(:dispatcher) { instance_double(ToyRobot::Dispatcher, parser: ToyRobot::Command) }
    let(:out) { StringIO.new }
    let(:executed) { [] }
    let(:problems) { {} } # command => the message the dispatcher returns when it can't run it

    before do
      allow(ToyRobot::Dispatcher).to receive(:new).and_return(dispatcher)
      allow(dispatcher).to receive(:execute) do |command|
        executed << command
        problems[command]
      end
    end

    def run_cli(*argv, input: '')
      described_class.run(argv:, input: StringIO.new(input), output: out)
    end

    def exit_with(status)
      raise_error(an_object_having_attributes(class: SystemExit, status:))
    end

    context 'when run with --file option' do
      before do
        allow(dispatcher).to receive(:read_commands_from_file).and_return([[:move], [:invalid, ' '], [:report]])
        problems[[:report]] = 'not yet'
      end

      it 'reads the file and executes each non-blank line', :aggregate_failures do
        expect { run_cli('--file', 'commands.txt') }.to output.to_stderr
        expect(dispatcher).to have_received(:read_commands_from_file).with(file_path: 'commands.txt')
        expect(executed).to eq([[:move], [:report]])
      end

      it 'warns on stderr with the file and line of each command that was not run' do
        expect { run_cli('--file', 'commands.txt') }.to output("commands.txt:3: not yet\n").to_stderr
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
      let(:banner) { "#{described_class::GREETING}\n" }

      {
        'runs each command until EXIT' => ["MOVE\nEXIT\n", {}, '> > ', [[:move]]],
        'stops at exit typed in lowercase' => ["exit\nMOVE\n", {}, '> ', []],
        'ends the prompt line when input ends' => ["MOVE\n", {}, "> > \n", [[:move]]],
        'skips blank lines without a message' => ["\n   \nMOVE\nEXIT\n", {}, '> > > > ', [[:move]]],
        'prints why a command was not run and carries on' => [
          "JUMP\nMOVE\nEXIT\n", { [:invalid, 'JUMP'] => 'Invalid command: JUMP' },
          "> Invalid command: JUMP\n> > ", [[:invalid, 'JUMP'], [:move]]
        ]
      }.each do |behaviour, (input, row_problems, transcript, commands)|
        it behaviour do
          problems.merge!(row_problems)
          run_cli(input:)
          expect([out.string, executed]).to eq([banner + transcript, commands])
        end
      end

      it 'reads lines with history through Reline when input is a terminal' do
        input = StringIO.new
        allow(input).to receive(:tty?).and_return(true)
        allow(Reline).to receive(:readline).with('> ', true).and_return('MOVE', 'EXIT')

        described_class.run(argv: [], input:, output: out)
        expect([out.string, executed]).to eq([banner, [[:move]]])
      end

      it 'quits on a fresh line when interrupted with Ctrl-C' do
        input = StringIO.new
        allow(input).to receive(:gets).and_raise(Interrupt)

        described_class.run(argv: [], input:, output: out)
        expect(out.string).to eq("#{banner}> \n")
      end
    end
  end
end
