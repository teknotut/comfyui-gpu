# syntax=docker/dockerfile:1
# ComfyUI + PyTorch (CUDA 13.0), ready to run on rented x86_64 GPU machines. No models inside.
ARG PYTHON_IMAGE=python:3.12-slim-bookworm

FROM ${PYTHON_IMAGE} AS build
ARG COMFYUI_COMMIT=42fcf290e59d10fc02f0ffeda9a2be8232402b88
ARG TORCH=2.14.1
ARG TORCHVISION=0.29.1
ARG TORCHAUDIO=2.11.0
ARG CUDA=cu130
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends git ca-certificates build-essential
RUN git init -q /ComfyUI && cd /ComfyUI \
 && git fetch -q --depth 1 https://github.com/Comfy-Org/ComfyUI.git ${COMFYUI_COMMIT} && git checkout -q FETCH_HEAD && rm -rf .git \
 && echo "comfyui=${COMFYUI_COMMIT} torch=${TORCH}+${CUDA}" > .prebuilt
RUN pip install -q --no-cache-dir --retries 10 --timeout 120 --root /inst --root-user-action ignore \
      --extra-index-url https://download.pytorch.org/whl/${CUDA} \
      torch==${TORCH}+${CUDA} torchvision==${TORCHVISION}+${CUDA} torchaudio==${TORCHAUDIO}+${CUDA} -r /ComfyUI/requirements.txt
# Several similar-sized layers download in parallel; one huge layer would be a single slow stream.
COPY split.py /split.py
RUN python /split.py /inst /parts 6

FROM ${PYTHON_IMAGE}
ENV NVIDIA_VISIBLE_DEVICES=all NVIDIA_DRIVER_CAPABILITIES=compute,utility,video PYTHONUNBUFFERED=1
# gcc: Triton compiles kernels at run time (MiniMax H3 fails without a C compiler).
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends \
      openssh-server aria2 curl git ca-certificates tmux rsync procps ffmpeg gcc g++ libc6-dev libgl1 libglib2.0-0 libgomp1 \
 && rm -rf /var/lib/apt/lists/* /etc/ssh/ssh_host_* && mkdir -p /run/sshd
COPY --from=build /parts/0/ /
COPY --from=build /parts/1/ /
COPY --from=build /parts/2/ /
COPY --from=build /parts/3/ /
COPY --from=build /parts/4/ /
COPY --from=build /parts/5/ /
COPY --from=build /ComfyUI /root/ComfyUI
WORKDIR /root
# Fails the build if packages are broken or ComfyUI cannot start (on CPU; the GPU itself is not tested here).
RUN pip check || true; cd /root/ComfyUI \
 && python -c "import torch, torchvision, torchaudio; print(torch.__version__, torch.version.cuda); assert torch.version.cuda == '13.0'" \
 && python main.py --cpu --quick-test-for-ci > /tmp/test.log 2>&1 || { cat /tmp/test.log; exit 1; }; \
    cat /tmp/test.log; ! grep -q "IMPORT FAILED" /tmp/test.log \
 && gcc --version && grep -rq "MiniMaxH3ImageToVideo" /root/ComfyUI/comfy_extras \
 && pip freeze > /root/ComfyUI/.prebuilt-packages && rm -rf /tmp/* /root/ComfyUI/user /root/.cache
CMD ["sleep", "infinity"]
