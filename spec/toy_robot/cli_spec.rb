# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::CLI do
  describe '.run' do
    let(:runner) { instance_double(ToyRobot::Runner, robot_in_place?: true, tabletop: ToyRobot::Tabletop.new) }
    let(:dispatcher) { instance_double(ToyRobot::Dispatcher, parser: ToyRobot::Command, runner:) }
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

    context 'when the command file has commands that cannot run' do
      let(:warnings) do
        "commands.txt:1: #{described_class::NOT_PLACED_HINT}\n" \
          "commands.txt:2: Invalid command: JUMP\n" \
          "commands.txt:3: (9, 9) is off the table, which runs from (0, 0) to (4, 4)\n"
      end

      before do
        allow(runner).to receive(:robot_in_place?).and_return(false)
        allow(dispatcher).to receive_messages(
          read_commands_from_file: [[:move], [:invalid, 'JUMP'], [:place, 9, 9, 'NORTH'], [:invalid, ' '],
                                    [:place, 0, 0, 'NORTH']],
          run: nil
        )
      end

      it 'warns on stderr with the file and line of each one, skipping blank lines' do
        expect { run_cli('--file', 'commands.txt') }.to output(warnings).to_stderr
      end

      it 'still runs the commands that can run', :aggregate_failures do
        expect { run_cli('--file', 'commands.txt') }.to output.to_stderr
        expect(dispatcher).to have_received(:run).once.with(commands: [[:place, 0, 0, 'NORTH']])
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
      let(:commands_run) { [] }

      before do
        allow(dispatcher).to receive(:run) { |commands:| commands_run.concat(commands) }
      end

      {
        'runs each command until EXIT' => ["MOVE\nEXIT\n", '> > ', [[:move]]],
        'stops at exit typed in lowercase' => ["exit\nMOVE\n", '> ', []],
        'ends the prompt line when input ends' => ["MOVE\n", "> > \n", [[:move]]],
        'reports an invalid command and carries on' => [
          "JUMP\nMOVE\nEXIT\n", "> Invalid command: JUMP\n> > ", [[:move]]
        ],
        'explains a PLACE off the table and leaves the robot where it is' => [
          "PLACE 5,0,NORTH\nEXIT\n", "> (5, 0) is off the table, which runs from (0, 0) to (4, 4)\n> ", []
        ]
      }.each do |behaviour, (input, transcript, commands)|
        it behaviour do
          run_cli(input:)
          expect([out.string, commands_run]).to eq([banner + transcript, commands])
        end
      end

      it 'explains why commands are ignored before the robot is placed' do
        allow(runner).to receive(:robot_in_place?).and_return(false)
        hint = "The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH\n"

        run_cli(input: "MOVE\nREPORT\nEXIT\n")
        expect([out.string, commands_run]).to eq(["#{banner}> #{hint}> #{hint}> ", []])
      end

      it 'explains a PLACE off the table before the robot is placed' do
        allow(runner).to receive(:robot_in_place?).and_return(false)

        run_cli(input: "PLACE 0,9,EAST\nEXIT\n")
        expect([out.string, commands_run]).to eq(
          ["#{banner}> (0, 9) is off the table, which runs from (0, 0) to (4, 4)\n> ", []]
        )
      end

      it 'runs PLACE when the robot is not on the table yet' do
        allow(runner).to receive(:robot_in_place?).and_return(false)

        run_cli(input: "PLACE 0,0,NORTH\nEXIT\n")
        expect([out.string, commands_run]).to eq(["#{banner}> > ", [[:place, 0, 0, 'NORTH']]])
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
