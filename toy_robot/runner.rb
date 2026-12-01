# frozen_string_literal: true

module ToyRobot
  # The Runner class acts as a controller for the simulation,
  # managing the robot's placement and interactions with the tabletop.
  class Runner
    NOT_PLACED_HINT = 'The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH'

    # Attributes
    # @robot [Robot, nil] The current robot instance, if one is placed on the tabletop.
    attr_reader :robot, :tabletop

    # Initialize the Runner with a tabletop instance.
    #
    # @param tabletop [Tabletop] The tabletop on which the robot operates (default: a new 5x5 tabletop).
    def initialize(robot: Robot.new, tabletop: Tabletop.new)
      @robot = robot
      @tabletop = tabletop
    end

    # Checks if the robot is currently placed on the tabletop.
    #
    # @return [Boolean] Returns true if the robot is placed, false otherwise.
    # @example
    #   runner.robot_in_place?
    #   # => false
    def robot_in_place?
      robot&.placed?
    end

    # Places the robot on the tabletop at the specified position and facing direction.
    #
    # The robot is only placed if the position is within the tabletop's bounds.
    #
    # @param east [Integer] The east coordinate for the robot's position.
    # @param north [Integer] The north coordinate for the robot's position.
    # @param facing [String] The direction the robot should face (e.g., "NORTH", "EAST").
    # @return [String, nil] Why the robot was not placed, or nil if it was.
    # @example
    #   runner.place(east: 0, north: 0, facing: "NORTH")
    #   # => nil
    # @example
    #   runner.place(east: 5, north: 0, facing: "NORTH")
    #   # => "(5, 0) is off the table, which runs from (0, 0) to (4, 4)"
    def place(east:, north:, facing:)
      return off_table_message(east:, north:) unless tabletop.valid_position?(east:, north:)

      robot.orientation(east: east, north: north, facing: facing)
      nil
    end

    # Moves the robot one unit forward in the direction it is facing.
    #
    # A move that would take the robot off the table is ignored, and the robot stays put.
    #
    # @return [String, nil] Why the robot did not move, or nil if it did.
    def move
      when_placed do
        target = robot.next_position
        # `return` here leaves #move with the message, skipping when_placed's nil.
        return "Can't move #{robot.facing}: #{off_table_message(**target)}" unless tabletop.valid_position?(**target)

        robot.move
      end
    end

    # Turns the robot 90 degrees to the left.
    #
    # @return [String, nil] Why nothing happened if the robot is not placed, otherwise nil.
    def turn_left
      when_placed { robot.turn_left }
    end

    # Turns the robot 90 degrees to the right.
    #
    # @return [String, nil] Why nothing happened if the robot is not placed, otherwise nil.
    def turn_right
      when_placed { robot.turn_right }
    end

    # Outputs the robot's current position and facing direction to STDOUT.
    #
    # @return [String, nil] Why nothing happened if the robot is not placed, otherwise nil.
    # @example
    #   # When the robot is at position (0, 0) facing NORTH:
    #   runner.report
    #   # Output to STDOUT:
    #   # => "Robot is at (0, 0) facing NORTH"
    def report
      when_placed do
        orientation = robot.report
        puts "Robot is at (#{orientation[:east]}, #{orientation[:north]}) facing #{orientation[:facing]}"
      end
    end

    private

    # Runs the block if the robot is on the table.
    # Returns NOT_PLACED_HINT if it is not, otherwise nil.
    def when_placed
      return NOT_PLACED_HINT unless robot_in_place?

      yield
      nil
    end

    def off_table_message(east:, north:)
      "(#{east}, #{north}) is off the table, which runs from (0, 0) to " \
        "(#{tabletop.width - 1}, #{tabletop.height - 1})"
    end
  end
end
