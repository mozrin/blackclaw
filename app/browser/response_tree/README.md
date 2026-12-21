# Response tree

`response_tree.gd` adapts the SDK response dictionary to a native Godot
`Tree`. It creates child rows when a branch is opened so large nested
documents remain practical to browse. The controller retains the original
document for copying.
