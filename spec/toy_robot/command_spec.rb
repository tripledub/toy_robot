# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::Command do
  describe '.parse' do
    {
      'PLACE 0,0,NORTH' => [:place, 0, 0, 'NORTH'],
      'PLACE 3, 4 ,WEST' => [:place, 3, 4, 'WEST'],
      'MOVE' => [:move],
      'LEFT' => [:turn_left],
      'RIGHT' => [:turn_right],
      'REPORT' => [:report]
    }.each do |input, expected|
      it "parses #{input.inspect} as #{expected.inspect}" do
        expect(described_class.parse(command: input)).to eq(expected)
      end
    end

    [
      'OOPS, 1,1, NORTHWARD',
      'PLACE 1,2,NORTHWEST',
      'PLACE -1,0,NORTH',
      'PLACE 0,0',
      ''
    ].each do |input|
      it "marks #{input.inspect} as invalid and keeps the original input" do
        expect(described_class.parse(command: input)).to eq([:invalid, input])
      end
    end
  end
end
