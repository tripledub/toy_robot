# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ToyRobot::Tabletop do
  subject(:tabletop) { described_class.new(width: 5, height: 5) }

  describe '#initialize' do
    it 'sets the width of the table top to 5' do
      expect(tabletop.width).to eq 5
    end

    it 'sets the height of the tabletop to 5' do
      expect(tabletop.height).to eq 5
    end
  end

  describe '#valid_position?' do
    [{ east: 0, north: 0 }, { east: 4, north: 4 }].each do |position|
      it "accepts #{position}" do
        expect(tabletop.valid_position?(**position)).to be(true)
      end
    end

    [{ east: -1, north: 0 }, { east: 5, north: 0 }, { east: 0, north: -1 }, { east: 0, north: 5 }].each do |position|
      it "rejects #{position}" do
        expect(tabletop.valid_position?(**position)).to be(false)
      end
    end
  end
end
