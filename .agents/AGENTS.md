# Agent Instructions

## Must Do At The End Of Every Task/Step
- **ALWAYS create a zip file** containing the changed files or project and provide it to the user. The user relies on this zip file to manually verify or backup the progress.
- To create the zip, identify the files that were modified during the task and use PowerShell's `Compress-Archive` to package them into a zip file named appropriately (e.g. `step5_completed_files.zip`).
- Inform the user exactly what the zip file is named and where it is located.
