# Chengou — optional, dev-only sandbox image for the Pi coding agent.
#
# Adapted from Pi's official "Plain Docker" recipe
# (.private/Pi/containerized_pi.md). This image exists ONLY so an orchestrator
# (Pi) can edit this repo isolated from the rest of the host. It is NEVER a
# requirement to build or run Chengou itself (see docs/adr/0001).
#
# `curl` is added on top of Pi's sample so the test plan can probe host ollama
# from inside the container (README test step 3).

FROM node:24-bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
       bash ca-certificates curl git ripgrep \
  && rm -rf /var/lib/apt/lists/*

# --ignore-scripts mirrors Pi's sample (no post-install scripts run).
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent

WORKDIR /workspace

ENTRYPOINT ["pi"]
