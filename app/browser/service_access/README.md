# Service ID storage

Blackclaw keeps the selected ID in memory for the current run. If the player
chooses to remember it, Web saves it in a first-party cookie at the app's path
and native exports save it in the user's local app settings. Continuing without
an ID clears the saved value. The app asks for a choice on every launch that
starts without a saved ID.
