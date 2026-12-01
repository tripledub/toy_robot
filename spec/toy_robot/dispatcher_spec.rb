# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::Dispatcher do
  subject(:dispatcher) { described_class.new(runner: runner) }

  let(:runner) { instance_double(ToyRobot::Runner) }

  describe '#read_commands_from_file' do
    it 'parses each line of the file into a command' do
      expect(dispatcher.read_commands_from_file(file_path: 'spec/fixtures/commands.txt')).to eq(
        [[:place, 0, 0, 'NORTH'], [:move], [:turn_left], [:turn_right], [:report]]
      )
    end
  end

  describe '#run' do
    before do
      allow(runner).to receive_messages(place: nil, move: nil, turn_left: nil, turn_right: nil, report: nil)
    end

    it 'sends PLACE to the runner with named coordinates' do
      dispatcher.run(commands: [[:place, 1, 2, 'EAST']])
      expect(runner).to have_received(:place).with(east: 1, north: 2, facing: 'EAST')
    end

    %i[move turn_left turn_right report].each do |action|
      it "sends #{action} to the runner" do
        dispatcher.run(commands: [[action]])
        expect(runner).to have_received(action)
      end
    end

    it 'runs several commands in order', :aggregate_failures do
      dispatcher.run(commands: [[:place, 0, 0, 'NORTH'], [:move], [:report]])

      expect(runner).to have_received(:place).ordered
      expect(runner).to have_received(:move).ordered
      expect(runner).to have_received(:report).ordered
    end

    it 'ignores commands the runner does not understand' do
      expect { dispatcher.run(commands: [[:invalid, 'JUMP']]) }.not_to raise_error
    end
  end
end
