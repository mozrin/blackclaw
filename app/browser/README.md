# Browser scene

`census_browser.tscn` is the application entry point.
`census_browser.gd` owns the session inputs, last submitted query, and paging
state. The scene creates a single SDK node for all reads and disables
request-producing controls while a response is pending. Query results stay
attached to the submitted filters even if the next inputs are edited.

The query and results panels sit side by side at wider widths and stack
vertically on smaller screens. The same controls are used on each platform.
