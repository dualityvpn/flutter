#ifndef RUNNER_CHILD_PROCESS_JOB_H_
#define RUNNER_CHILD_PROCESS_JOB_H_

// Puts this process into a job object that terminates every process in it when the
// last handle to the job closes. Processes the app starts later (xray.exe, which owns
// the tunnel adapter) inherit the job, so when the app ends in any way, a crash or
// "End task" included, the tunnel process ends with it and Windows removes the
// adapter together with its routes and DNS servers.
//
// Returns false when the process could not be put into the job; the app still runs,
// and the tunnel then outlives a crash of the app until the next connect stops it.
bool BindChildProcessesToThisProcess();

#endif  // RUNNER_CHILD_PROCESS_JOB_H_
