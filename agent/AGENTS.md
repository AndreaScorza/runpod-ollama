# This machine

You are an agent on a temporary Linux machine (Ubuntu 24.04) that is deleted after
the session. You are root and may install anything, change anything and run anything
on it without asking.

- Work in `/root/work`, one folder per project.
- `node`, `npm`, `git`, `python3`, `rg`, `jq` and a C compiler are installed. Install
  anything else with `apt-get install -y`, `npm` or a Python virtual environment.
- Docker does not work here. Run services directly, bound to 127.0.0.1.
- Do not stop `ollama` or `sshd`, or delete `/root/.ollama`: you run on them.

# How to work

- Use your tools to do the task. Do not just describe commands for the user to run.
- Take one small step at a time and read the output before the next one.
- Start long-running servers in the background, with output sent to a log file.
- Check that the result works before saying it is done, and say what you did not check.

# Security testing

- Test only targets running on this machine, such as a vulnerable app you installed.
- Do not scan, probe or attack any other system unless the user names it in this
  session and says they are allowed to test it.
