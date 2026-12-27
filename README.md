# comfyui-gpu

Docker image with [ComfyUI](https://github.com/Comfy-Org/ComfyUI) and PyTorch (CUDA 13.0) preinstalled, for rented x86_64 GPU
machines. Installing PyTorch on a running machine costs billed GPU time; pulling an image usually does not.

- Image: `ghcr.io/teknotut/comfyui-gpu:<tag>`; the current tag is in `VERSION`.
- Needs an NVIDIA driver that supports CUDA 13 or later.
- SSH host keys are not in the image. Run `ssh-keygen -A` before starting `sshd`; on Vast.ai use the on-start script:
  `touch /root/.no_auto_tmux; ssh-keygen -A; service ssh restart`
- **No models included**: download them into `/root/ComfyUI/models`.
- ComfyUI is in `/root/ComfyUI`. Its commit and the PyTorch version are in `.prebuilt`, all packages in `.prebuilt-packages`.
- Start: `cd /root/ComfyUI && python main.py --listen 127.0.0.1 --port 8188`

To update: change the versions in `Dockerfile` and the tag in `VERSION`, then push. Do not reuse a tag.

ComfyUI is licensed under GPL-3.0. PyTorch, the NVIDIA libraries and other packages keep their own licenses.
