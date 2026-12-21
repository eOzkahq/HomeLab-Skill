# 03 — Purely Free Online GPUs & Tailscale Homelab Bridge

## 1. Purely Free Online GPU Platforms (No Credit Card / No Hidden Charges)

| Platform | GPU Hardware | Free Quota & Session Limits | Verification | Best Use Case |
| :--- | :--- | :--- | :--- | :--- |
| **Kaggle Notebooks** | **Dual NVIDIA T4** (2× 16 GB VRAM) or P100 | **~30 GPU hrs/week**, max 12 hrs/session | Phone verification (no card) | **Best overall** for training, fine-tuning, and predictable weekly GPU hours |
| **Google Colab (Free)** | **NVIDIA T4** (16 GB VRAM, dynamic) | Dynamic quota (~90 min idle disconnect, 12 hr max) | Google account only (no card) | Quick prototyping, notebooks, and short inference runs |
| **Hugging Face ZeroGPU** | Dynamic slices (up to RTX PRO 6000 class) | Throttled to a **few minutes/day** | HF account only (no card) | Hosting lightweight Gradio inference demos |

### Platforms with Catches (Avoid if You Want 100% Free GPU Compute)
- **Lightning AI Studios**: Permanently free tier is **CPU-only**; GPUs require monthly credits or paid plans.
- **Modal**: Offers free monthly credits, but requires a **credit card on file**.
- **Paperspace Gradient**: Free tier is heavily constrained (older 8 GB Quadro M4000, frequent out-of-capacity).
- **AWS SageMaker Studio Lab**: **Closed to new sign-ups** (legacy accounts only).

---

## 2. Bridging Free Cloud GPUs to `NAS-NODE` via Tailscale

Cloud notebooks (Colab/Kaggle) run in restricted containers without `/dev/net/tun` or kernel CIFS mount permissions. Attempting `tailscaled` normally or `mount -t cifs` will fail.

**Solution:** Run `tailscaled` in **userspace networking mode** with a local **SOCKS5 proxy** (`localhost:1055`), authenticated via an **ephemeral Tailscale Auth Key**.

### Step A: Generate an Ephemeral Auth Key
1. Go to [Tailscale Admin → Settings → Keys](https://login.tailscale.com/admin/settings/keys).
2. Generate an Auth Key with **Ephemeral** checked (auto-removes dead notebook nodes from your Tailnet).
3. Store it in **Colab Secrets** (`userdata.get('TS_AUTHKEY')`) or **Kaggle Secrets** (`UserSecretsClient().get_secret('TS_AUTHKEY')`)—never hardcode it in a shared notebook.

### Step B: Connect the Notebook to Your Tailnet
```python
!curl -fsSL https://tailscale.com/install.sh | sh

import subprocess, time
subprocess.run(["pkill", "-f", "tailscaled"])
subprocess.Popen([
    "tailscaled",
    "--tun=userspace-networking",
    "--socks5-server=localhost:1055",
    "--state=mem:"
], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(3)

!tailscale up --auth-key={TS_AUTHKEY} --hostname=cloud-gpu-node
!tailscale ip -4
```

---

## 3. Reading & Writing `NAS-NODE` Files from the Cloud GPU

### Option 1: `rclone` over SFTP via Tailscale SOCKS5 (Fastest for Datasets & Checkpoints)
Install `rclone` in the notebook and route SFTP through `ALL_PROXY=socks5://localhost:1055`:
```bash
!curl -fsSL https://rclone.org/install.sh | sudo bash
```
Or use `smbprotocol` directly in Python over the SOCKS5 proxy, or `curl`/`rsync`/`scp` via `ssh -o ProxyCommand="nc -X 5 -x 127.0.0.1:1055 %h %p"`!

Example **SSH/SCP/rsync over Tailscale SOCKS5** (zero extra config):
```bash
# Install netcat-openbsd if needed
!apt-get install -y -qq netcat-openbsd rsync

# Pull dataset from NAS-NODE to Colab/Kaggle local NVMe
!rsync -avz --progress \
  -e "ssh -o StrictHostKeyChecking=no -o ProxyCommand='nc -X 5 -x 127.0.0.1:1055 %h %p'" \
  nasadmin@100.64.0.10:/srv/shared/org/07-Projects/ProjectAlpha/02-Research/dataset/ ./dataset/

# Push trained model checkpoints back to NAS-NODE
!rsync -avz --progress \
  -e "ssh -o StrictHostKeyChecking=no -o ProxyCommand='nc -X 5 -x 127.0.0.1:1055 %h %p'" \
  ./outputs/ nasadmin@100.64.0.10:/srv/shared/org/07-Projects/ProjectAlpha/06-Deliverables/
```

---

## 4. Exposing a Free Cloud GPU API Privately to Your Homelab

Run **Ollama**, **vLLM**, **ComfyUI**, or **FastAPI** inside Colab/Kaggle and access it privately from your laptop or `NAS-NODE` without public `ngrok` URLs:

1. Start your server on the notebook (e.g., `uvicorn app:app --host 0.0.0.0 --port 8000` or `ollama serve`).
2. Get the notebook's Tailscale IP (`!tailscale ip -4`, e.g., `100.x.y.z`).
3. From your laptop or `NAS-NODE` (on the same Tailnet), call `http://100.x.y.z:8000` directly—traffic is end-to-end encrypted over WireGuard.

See [colab-kaggle-tailscale-gpu.ipynb](../examples/colab-kaggle-tailscale-gpu.ipynb) for a ready-to-run notebook template.
