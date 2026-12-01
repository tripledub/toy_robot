# Toy Robot Simulator

A command-line simulation of a toy robot moving on a 5×5 tabletop. The robot can be placed, moved, turned and asked to report its position, and it never falls off the table. Commands can be typed interactively or run from a file.

## Setup

### Requirements

- Ruby **4.0.10** (pinned in `.ruby-version` and the `Gemfile`), for example via `rbenv install 4.0.10`
- Bundler (ships with Ruby)

### Install

```bash
git clone <this repository>
cd toy_robot
bundle install
```

There is no build step: Ruby runs the source directly.

### Run

```bash
./toy_robot_simulator                      # interactive mode (REPL)
./toy_robot_simulator --file commands.txt  # run commands from a file
./toy_robot_simulator --help
```

### Test

```bash
bundle exec rspec      # full test suite, with a coverage summary
bundle exec rubocop    # code style
```

## Usage

### Commands

| Command       | Description                                                                         |
| ------------- | ----------------------------------------------------------------------------------- |
| `PLACE X,Y,F` | Put the robot at `(X, Y)` facing `F` (`NORTH`, `EAST`, `SOUTH` or `WEST`).          |
| `MOVE`        | Move one square forward in the direction the robot is facing.                       |
| `LEFT`        | Turn 90° left without moving.                                                       |
| `RIGHT`       | Turn 90° right without moving.                                                      |
| `REPORT`      | Print the robot's position and direction, e.g. `Robot is at (0, 1) facing NORTH`.   |

`(0, 0)` is the south-west corner. Commands are upper case. Nothing happens until the first valid `PLACE`, and a later `PLACE` moves the robot again.

### Interactive mode (REPL)

```text
$ ./toy_robot_simulator
ToyRobot REPL started. Type commands or 'EXIT' to quit.
> MOVE
The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH
> PLACE 0,4,NORTH
> MOVE
Can't move NORTH: (0, 5) is off the table, which runs from (0, 0) to (4, 4)
> RIGHT
> MOVE
> REPORT
Robot is at (1, 4) facing EAST
> EXIT
```

- Up and down arrows recall earlier commands.
- `EXIT` (any case), Ctrl-D or Ctrl-C quits.
- Blank lines are ignored.

### File mode

The file holds one command per line:

```bash
./toy_robot_simulator --file commands.txt
```

REPORT output goes to **stdout**. Any command that can't run is still skipped as the rules require, but a warning naming the file and line goes to **stderr**. Stdout therefore contains only the robot's reports:

```text
$ ./toy_robot_simulator --file commands.txt
commands.txt:1: The robot is not on the table yet. Start with PLACE X,Y,F, e.g. PLACE 0,0,NORTH
Robot is at (0, 1) facing NORTH
Robot is at (0, 0) facing WEST
Robot is at (3, 3) facing NORTH

$ ./toy_robot_simulator --file commands.txt 2>/dev/null
Robot is at (0, 1) facing NORTH
Robot is at (0, 0) facing WEST
Robot is at (3, 3) facing NORTH
```

## Test Data and Results

### Test data

The files in `spec/fixtures/acceptance/` are run end to end through the real executable by `spec/toy_robot/cli_run_acceptance_spec.rb`:

| File                   | What it exercises                                              | Expected stdout                      |
| ---------------------- | -------------------------------------------------------------- | ------------------------------------ |
| `scenario_a.txt`       | Scenario A from the brief: `PLACE 0,0,NORTH` → `MOVE` → `REPORT` | `Robot is at (0, 1) facing NORTH`    |
| `scenario_b.txt`       | Scenario B from the brief: `PLACE 0,0,NORTH` → `LEFT` → `REPORT` | `Robot is at (0, 0) facing WEST`     |
| `scenario_c.txt`       | Scenario C from the brief: `PLACE 1,2,EAST` → `MOVE` ×2 → `LEFT` → `MOVE` → `REPORT` | `Robot is at (3, 3) facing NORTH`    |
| `around_the_edges.txt` | Walks the whole edge; a move off each of the four sides is blocked | `Robot is at (0, 3) facing SOUTH` (plus 4 warnings) |
| `mistakes.txt`         | Commands before PLACE, unknown and lower-case commands, a bad direction, off-table PLACEs, blank lines | `Robot is at (2, 3) facing WEST` twice (plus 7 warnings) |

`commands.txt` in the project root is a mixed sample, shown under [File mode](#file-mode). Try any of the files with `./toy_robot_simulator --file <file>`.

### Test suite

| Spec                          | Examples | Covers                                                                  |
| ----------------------------- | -------: | ----------------------------------------------------------------------- |
| `cli_run_acceptance_spec.rb`  | 7        | The real executable against the test data above, in file and REPL mode |
| `cli_spec.rb`                 | 14       | Options, usage errors, REPL input handling, file-mode warnings, Ctrl-C/Ctrl-D |
| `command_spec.rb`             | 11       | Parsing valid and invalid command text                                  |
| `dispatcher_spec.rb`          | 11       | Routing commands to the runner and returning its explanations           |
| `runner_spec.rb`              | 23       | The game rules: placement, moves, turns, reports, edges, explanations   |
| `robot_spec.rb`               | 22       | Position and direction changes for every facing                         |
| `tabletop_spec.rb`            | 8        | Table bounds                                                            |

### Results

```text
$ bundle exec rspec
96 examples, 0 failures
Line coverage: 163 / 163 (100.00%)

$ bundle exec rubocop
17 files inspected, no offenses detected
```

## Approach

See [APPROACH.md](APPROACH.md) for how I approached the problem: the scope and history of the work, the design, and the key decisions.

## Future Improvements

Given more time, I would:

- **Make the table size configurable** from the command line (`Tabletop` already accepts a width and height).
- **Accept lower-case commands** such as `place 1,2,east`, which are currently rejected as invalid.
- **Exit with a non-zero status** when a command file contains lines that couldn't run, so scripts can detect bad input.
- **Send REPORT through the CLI's output stream** rather than printing directly from `Runner`, so every line of output can be redirected and tested the same way.
- **Simplify the larger spec files.** The table-driven specs are thorough but score as complex in RubyCritic. Some could share helpers or custom matchers.
- **Support obstacles or multiple robots**, which the `Runner`/`Tabletop` split would make straightforward to add.
