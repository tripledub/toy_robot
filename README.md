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

### Scope and history

I built the core simulator in December 2024 (the commits up to `873cb46`): placement, movement, turning, reporting, the boundary rules, file input and a basic REPL, with tests written alongside each feature. There was little left to improve in the core, so my later work (November–December 2026) went into the command-line experience: readable errors for bad options and files, explanations for ignored commands, file-mode warnings on stderr, up-arrow history and clean Ctrl-C/Ctrl-D handling. That work also tidied the tests and fixed a few code-quality issues. The git history shows the two phases separately.

### Design

I split the problem into small objects, each with one job, so the rules can be tested without the command line and vice versa:

| Class        | Responsibility                                                                                     |
| ------------ | -------------------------------------------------------------------------------------------------- |
| `CLI`        | Reads options and input (file or REPL) and prints results. No game rules.                          |
| `Command`    | Turns a line of text into a structured command, e.g. `"PLACE 1,2,EAST"` → `[:place, 1, 2, "EAST"]`. |
| `Dispatcher` | Sends each structured command to the runner and passes back the result.                            |
| `Runner`     | Enforces the rules: nothing before `PLACE`, no move off the table.                                 |
| `Robot`      | Holds position and direction and knows how to move and turn.                                       |
| `Tabletop`   | Knows its size and whether a position is on it.                                                    |

How a command flows through them:

```text
line of text → Command.parse → Dispatcher#execute → Runner (asks Robot + Tabletop)
                                                  ← nil, or a message explaining why not
CLI prints the message: on screen in the REPL, on stderr (file:line) in file mode
```

Key decisions:

- **Every command returns `nil` when it runs, or a message saying why it didn't.** The rules live in one place (`Runner`), and the CLI only decides where a message is shown.
- **Ignored commands explain themselves.** The brief says a move that would make the robot fall "must be ignored", and commands before the first valid `PLACE` are "discarded". They still are: the robot never moves for them. Unrecognised input is skipped the same way. A silent "nothing happened" was confusing in the REPL, though, so each skipped command now gets a short reason. In file mode those reasons go to stderr, so stdout holds only the REPORT output.
- **The CLI takes its input and output as arguments** (`CLI.run(argv:, input:, output:)`), so tests drive it with plain strings instead of stubbing `ARGV` and `$stdin`.
- **Tested at two levels.** Unit specs check each class, with table-driven examples for each direction and edge. Acceptance specs run the real executable against the test data files, so the pieces are proven to work together.
- **Small, focused commits**, with RuboCop and RubyCritic used to keep the code readable as features were added.

## Future Improvements

Given more time, I would:

- **Make the table size configurable** from the command line (`Tabletop` already accepts a width and height).
- **Accept lower-case commands** such as `place 1,2,east`, which are currently rejected as invalid.
- **Exit with a non-zero status** when a command file contains lines that couldn't run, so scripts can detect bad input.
- **Send REPORT through the CLI's output stream** rather than printing directly from `Runner`, so every line of output can be redirected and tested the same way.
- **Simplify the larger spec files.** The table-driven specs are thorough but score as complex in RubyCritic. Some could share helpers or custom matchers.
- **Support obstacles or multiple robots**, which the `Runner`/`Tabletop` split would make straightforward to add.
