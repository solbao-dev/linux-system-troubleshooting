FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends bash ca-certificates unzip procps iproute2 psmisc util-linux tzdata && rm -rf /var/lib/apt/lists/*
RUN useradd --create-home --shell /bin/bash learner
ENV TZ=Asia/Seoul
USER learner
WORKDIR /work
CMD ["sleep", "infinity"]
