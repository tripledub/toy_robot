# frozen_string_literal: true

require 'spec_helper'
require 'open3'

# End-to-end tests: run the real toy_robot_simulator executable against the test data in
# spec/fixtures/acceptance and check exactly what it prints. No test doubles.
RSpec.describe ToyRobot::CLI, '.run' do
  def simulate(*, stdin: '')
    stdout, stderr, status = Open3.capture3(
      'ruby', 'toy_robot_simulator', *, stdin_data: stdin, chdir: File.expand_path('../..', __dir__)
    )
    [stdout, stderr, status.exitstatus]
  end

  not_placed = 'The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH'
  table = 'is off the table, which runs from (0, 0) to (4, 4)'

  describe 'file mode' do
    # data file => [what it prints to stdout, the warnings it prints to stderr (file:line: message)]
    {
      'scenario_a.txt' => ['Robot is at (0, 1) facing NORTH', []],
      'scenario_b.txt' => ['Robot is at (0, 0) facing WEST', []],
      'scenario_c.txt' => ['Robot is at (3, 3) facing NORTH', []],
      'around_the_edges.txt' => [
        'Robot is at (0, 3) facing SOUTH',
        ["2: Can't move SOUTH: (0, -1) #{table}",
         "8: Can't move EAST: (5, 0) #{table}",
         "14: Can't move NORTH: (4, 5) #{table}",
         "20: Can't move WEST: (-1, 4) #{table}"]
      ],
      'mistakes.txt' => [
        "Robot is at (2, 3) facing WEST\nRobot is at (2, 3) facing WEST",
        ["1: #{not_placed}",
         "2: #{not_placed}",
         '3: Invalid command: JUMP',
         '4: Invalid command: place 1,1,north',
         "5: (9, 9) #{table}",
         '7: Invalid command: PLACE 1,1,NORTHWEST',
         "10: (7, 7) #{table}"]
      ]
    }.each do |file, (stdout, warnings)|
      it "prints the expected results for #{file}" do
        path = "spec/fixtures/acceptance/#{file}"
        stderr = warnings.map { |warning| "#{path}:#{warning}\n" }.join

        expect(simulate('--file', path)).to eq(["#{stdout}\n", stderr, 0])
      end
    end

    it 'runs the sample commands.txt described in the README' do
      expect(simulate('--file', 'commands.txt')).to eq(
        ["Robot is at (0, 1) facing NORTH\nRobot is at (0, 0) facing WEST\nRobot is at (3, 3) facing NORTH\n",
         "commands.txt:1: The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH\n",
         0]
      )
    end
  end

  describe 'REPL mode with piped input' do
    let(:transcript) do
      "ToyRobot REPL started. Type commands or 'EXIT' to quit.\n" \
        "> The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH\n" \
        "> > > > > > Robot is at (3, 3) facing NORTH\n" \
        '> '
    end

    it 'prompts for each line, explains problems on screen and reports' do
      input = "MOVE\nPLACE 1,2,EAST\nMOVE\nMOVE\nLEFT\nMOVE\nREPORT\nEXIT\n"
      expect(simulate(stdin: input)).to eq([transcript, '', 0])
    end
  end
end
