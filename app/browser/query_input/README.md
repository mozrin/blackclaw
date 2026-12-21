# Query input

`query_input.gd` parses newline-separated Census filters. It splits at the
first equals sign, keeps repeated fields, and leaves pagination to the browser
controller. Invalid lines return a one-based line number for feedback.
