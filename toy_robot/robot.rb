# frozen_string_literal: true

module ToyRobot
  # The Robot class represents a robot that can move on a grid,
  # turn left or right, and report its current position and direction.
  # It is part of the ToyRobot module.
  class Robot
    # Constants
    # COMPASS defines the cardinal directions the robot can face in clockwise order.
    COMPASS = %w[NORTH EAST SOUTH WEST].freeze

    # Attributes
    # @east [Integer] The robot's current position on the east axis.
    # @north [Integer] The robot's current position on the north axis.
    # @facing [String] The robot's current direction (one of the COMPASS directions).
    attr_reader :east, :facing, :north

    # Initialize the Robot with a starting position and direction.
    #
    # @param east [Integer] The initial position on the east axis (default: nil).
    # @param north [Integer] The initial position on the north axis (default: nil).
    # @param facing [String] The initial direction the robot is facing (default: nil).
    def initialize(east: nil, north: nil, facing: nil)
      @east = east
      @facing = facing
      @north = north
    end

    # Calculates the next position the robot will move to based on its current position and direction.
    #
    # @return [Hash] A hash with the keys :east and :north.
    # @example
    #   robot.next_position
    #   # => {east: 0, north: 1}
    def next_position
      case facing
      when 'NORTH'
        { east: east, north: north + 1 }
      when 'EAST'
        { east: east + 1, north: north }
      when 'SOUTH'
        { east: east, north: north - 1 }
      when 'WEST'
        { east: east - 1, north: north }
      end
    end

    # Moves the robot one step forward in the direction it is facing.
    #
    # @return [void, String] Returns a message if the direction is invalid.
    # @example
    #   robot.move
    #   # => nil
    #   ToyRobot::Robot.new(east: 0, north: 0, facing: 'NORTHWEST').move
    #   # => "Invalid direction: NORTHWEST"
    def move
      return "Invalid direction: #{facing}" unless COMPASS.include?(facing)

      @east, @north = next_position.values_at(:east, :north)
      nil
    end

    # Sets the robot's orientation (position and facing direction).
    #
    # @param east [Integer] The position on the east axis.
    # @param north [Integer] The position on the north axis.
    # @param facing [String] The direction the robot is facing.
    # @return [void]
    def orientation(east:, north:, facing:)
      @east = east
      @north = north
      @facing = facing
    end

    # Returns true if the robot has been placed on the tabletop.
    #
    # @return [Boolean]
    def placed?
      east && north && facing
    end

    # Turns the robot 90 degrees to the left.
    #
    # @return [void]
    # @example
    #   robot.turn_left
    #   # => nil
    def turn_left
      turn(by: -1)
    end

    # Turns the robot 90 degrees to the right.
    #
    # @return [void]
    # @example
    #   robot.turn_right
    #   # => nil
    def turn_right
      turn(by: 1)
    end

    # Reports the robot's current position and direction.
    #
    # @return [Hash] A hash with the keys :east, :north, and :facing.
    # @example
    #   robot.report
    #   # => {east: 0, north: 0, facing: "NORTH"}
    def report
      { east:, north:, facing: }
    end

    private

    # Turns the robot by a number of quarter turns: positive is clockwise (right),
    # negative is anticlockwise (left). The modulo wraps around the compass.
    #
    # @param by [Integer] Quarter turns to make, e.g. 1 for right, -1 for left.
    # @return [String] The new facing direction.
    # @example
    #   robot.turn(by: -1) # from NORTH
    #   # => "WEST"
    def turn(by:)
      @facing = COMPASS[(COMPASS.index(facing) + by) % COMPASS.size]
    end
  end
end
