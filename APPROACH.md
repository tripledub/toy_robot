Approach

Scope and history

I built the core simulator in December 2024 (the commits up to 873cb46): placement, movement, turning, reporting, the boundary rules, file input and a basic REPL, test-driven throughout. There was little left to improve in the core, so my later work (November–December 2026) went into the command-line experience: readable errors for bad options and files, explanations for ignored commands, file-mode warnings on stderr, up-arrow history and clean Ctrl-C/Ctrl-D handling. That work also tidied the tests and fixed a few code-quality issues. The git history shows the two phases separately.

Design

I split the problem into small objects, each with one job, so the rules can be tested without the command line and vice versa:

- CLI: reads options and input (a file or the interactive REPL) and prints results. It has no game rules.
- Command: turns a line of text into a structured command, e.g. "PLACE 1,2,EAST" becomes [:place, 1, 2, "EAST"].
- Dispatcher: sends each structured command to the runner and passes back the result.
- Runner: enforces the rules: nothing happens before a valid PLACE, and the robot can't move or be placed off the table.
- Robot: holds its position and direction, and knows how to move and turn.
- Tabletop: knows its size and whether a position is on it.

A line of text is parsed by Command and handed to Dispatcher, which runs it on the Runner. The Runner checks with the Robot and Tabletop and returns nil if the command ran, or a short message saying why it didn't. The CLI shows that message on screen in the REPL, or as a file:line warning on stderr in file mode.

Key decisions

- Every command returns nil when it runs, or a message saying why it didn't. The rules live in one place (Runner), and the CLI only decides where a message is shown.
- Ignored commands explain themselves. The brief says a move that would make the robot fall "must be ignored", and commands before the first valid PLACE are "discarded". They still are: the robot never moves for them, and unrecognised input is skipped the same way. A silent "nothing happened" was confusing in the REPL, though, so each skipped command now gets a short reason. In file mode those reasons go to stderr, so stdout holds only the REPORT output.
- The CLI takes its input and output as arguments (CLI.run(argv:, input:, output:)), so tests drive it with plain strings instead of stubbing ARGV and $stdin.
- Tested at two levels. Unit specs check each class, with table-driven examples for every direction and edge. Acceptance specs run the real executable against the test data files (including Scenarios A, B and C from the brief), so the pieces are proven to work together.
- Small, focused commits, with RuboCop and RubyCritic used to keep the code readable as features were added.
