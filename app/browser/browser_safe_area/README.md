# Mobile safe area and scrolling

The outer MarginContainer applies native safe-area and keyboard insets. On
the Web export it watches the browser visual viewport during editing. It
keeps the active input in view as the keyboard opens.

Primary pointer input is resolved as either a quick click or a drag. A brief tap uses the control's
existing behavior on release. A hold without movement has no effect. Dragging scrolls the page from any visible
control and dismisses text focus, including when the drag starts inside a
text field. Wheel scrolling and keyboard navigation use Godot's usual control behavior.
