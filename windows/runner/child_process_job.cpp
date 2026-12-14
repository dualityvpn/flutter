#include "child_process_job.h"

#include <windows.h>

bool BindChildProcessesToThisProcess() {
  // The handle is never closed on purpose: it closes when the process ends, and that
  // is what terminates the processes of the job.
  HANDLE job = ::CreateJobObjectW(nullptr, nullptr);
  if (job == nullptr) {
    return false;
  }

  JOBOBJECT_EXTENDED_LIMIT_INFORMATION limits = {};
  limits.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
  if (!::SetInformationJobObject(job, JobObjectExtendedLimitInformation, &limits,
                                 sizeof(limits))) {
    ::CloseHandle(job);
    return false;
  }

  if (!::AssignProcessToJobObject(job, ::GetCurrentProcess())) {
    ::CloseHandle(job);
    return false;
  }
  return true;
}
