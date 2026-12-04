// Screen-recording build switch. Always false in git: only
// `Claude outputs\aab-install.ps1 -Demo` sets it to true for its build and
// puts it back right after. A Play build with it true would fill a user's
// app with demo history, so that script also refuses such an AAB.
const bool kDemoDataFlag = false;
