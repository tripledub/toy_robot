# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::Robot do
  {
    'NORTH' => { next_position: { east: 2, north: 3 }, left: 'WEST', right: 'EAST' },
    'EAST' => { next_position: { east: 3, north: 2 }, left: 'NORTH', right: 'SOUTH' },
    'SOUTH' => { next_position: { east: 2, north: 1 }, left: 'EAST', right: 'WEST' },
    'WEST' => { next_position: { east: 1, north: 2 }, left: 'SOUTH', right: 'NORTH' }
  }.each do |facing, expected|
    context "when at (2, 2) facing #{facing}" do
      subject(:robot) { described_class.new(east: 2, north: 2, facing:) }

      it "gives #{expected[:next_position]} as the next position" do
        expect(robot.next_position).to eq(expected[:next_position])
      end

      it "moves to #{expected[:next_position]}" do
        robot.move
        expect(robot.report).to eq(expected[:next_position].merge(facing:))
      end

      it "turns left to face #{expected[:left]}" do
        robot.turn_left
        expect(robot.facing).to eq(expected[:left])
      end

      it "turns right to face #{expected[:right]}" do
        robot.turn_right
        expect(robot.facing).to eq(expected[:right])
      end
    end
  end

  describe '#move with an invalid direction' do
    it 'returns a friendly message' do
      robot = described_class.new(east: 0, north: 0, facing: 'NORTHWEST')
      expect(robot.move).to eq('Invalid direction: NORTHWEST')
    end
  end

  describe '#move with a valid direction but no position' do
    it 'raises the underlying error instead of calling the direction invalid' do
      robot = described_class.new(facing: 'NORTH')
      expect { robot.move }.to raise_error(NoMethodError)
    end
  end

  describe '#report' do
    it 'gives a hash with the current location and facing direction' do
      robot = described_class.new(east: 1, north: 3, facing: 'SOUTH')
      expect(robot.report).to eq({ east: 1, north: 3, facing: 'SOUTH' })
    end
  end

  describe '#placed?' do
    subject(:robot) { described_class.new }

    it 'returns false when the robot is not placed' do
      expect(robot).not_to be_placed
    end

    it 'returns true when the robot is placed' do
      robot.orientation(east: 1, north: 1, facing: 'NORTH')
      expect(robot).to be_placed
    end
  end

  describe '#orientation' do
    subject(:robot) { described_class.new }

    it 'sets the position and facing direction' do
      robot.orientation(east: 1, north: 0, facing: 'EAST')
      expect(robot.report).to eq({ east: 1, north: 0, facing: 'EAST' })
    end
  end
end
