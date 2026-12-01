# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::Runner do
  subject(:runner) { described_class.new(robot: robot_instance, tabletop: tabletop) }

  let(:tabletop) { ToyRobot::Tabletop.new(width: 5, height: 5) }
  let(:robot_instance) { instance_double(ToyRobot::Robot) }

  before do
    allow(robot_instance).to receive_messages(
      orientation: nil,
      move: nil,
      turn_left: nil,
      turn_right: nil,
      report: { east: 0, north: 0, facing: 'NORTH' },
      next_position: { east: 0, north: 1 },
      placed?: false
    )
  end

  describe 'placing the robot on the tabletop' do
    context 'with a valid position' do
      it "sets the robot's orientation" do
        runner.place(east: 0, north: 0, facing: 'NORTH')
        expect(robot_instance).to have_received(:orientation).with(
          east: 0, north: 0, facing: 'NORTH'
        )
      end

      it 'sets the robot in place' do
        allow(robot_instance).to receive(:placed?).and_return(true)

        runner.place(east: 0, north: 0, facing: 'NORTH')
        expect(runner.robot_in_place?).to be true
      end
    end

    context 'with an invalid position' do
      it 'can not be placed' do
        runner.place(east: -1, north: 0, facing: 'NORTH')
        expect(robot_instance).not_to have_received(:orientation)
      end

      it 'does not set the robot in place' do
        runner.place(east: -1, north: 0, facing: 'NORTH')
        expect(runner.robot_in_place?).to be false
      end
    end
  end

  describe 'robot actions' do
    context 'when the robot is placed' do
      before do
        allow(robot_instance).to receive(:placed?).and_return(true)
      end

      %i[move turn_left turn_right].each do |action|
        it "delegates #{action} to the robot" do
          runner.public_send(action)
          expect(robot_instance).to have_received(action)
        end
      end

      it 'prints the robot position and facing direction in a readable form' do
        expect { runner.report }.to output("Robot is at (0, 0) facing NORTH\n").to_stdout
      end
    end

    context 'when the robot is not placed' do
      %i[move turn_left turn_right report].each do |action|
        it "ignores #{action}" do
          runner.public_send(action)
          expect(robot_instance).not_to have_received(action)
        end
      end
    end
  end

  describe 'at the edge of the tabletop' do
    subject(:runner) { described_class.new(robot: ToyRobot::Robot.new, tabletop: tabletop) }

    {
      'north' => [0, 4, 'NORTH'],
      'east' => [4, 0, 'EAST'],
      'south' => [0, 0, 'SOUTH'],
      'west' => [0, 2, 'WEST']
    }.each do |edge, (east, north, facing)|
      it "ignores a move off the #{edge} edge" do
        runner.place(east:, north:, facing:)
        runner.move
        expect { runner.report }.to output("Robot is at (#{east}, #{north}) facing #{facing}\n").to_stdout
      end
    end
  end
end
