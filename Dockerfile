FROM pytorch/pytorch:2.7.1-cuda12.8-cudnn9-runtime

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1

# Install system packages and supervisor
RUN apt update -y && apt install -y \
    python3 python-is-python3 python3-pip \
    git wget aria2 curl netcat lsof supervisor && \
    apt clean && rm -rf /var/lib/apt/lists/*

# Clone and install ComfyUI
RUN cd /root && git clone https://github.com/comfyanonymous/ComfyUI && \
    cd ComfyUI && pip install -r requirements.txt && \
    pip install --no-cache-dir packaging

# Install custom nodes for Qwen workflow
WORKDIR /root/ComfyUI/custom_nodes
RUN git clone https://github.com/pythongosssss/ComfyUI-Custom-Scripts && \
    git clone https://github.com/rgthree/rgthree-comfy && \
    git clone https://github.com/Jonseed/ComfyUI-Detail-Daemon && \
    git clone https://github.com/ClownsharkBatwing/RES4LYF && \
    git clone https://github.com/digitaljohn/comfyui-propost && \
    git clone https://github.com/gseth/ControlAltAI-Nodes && \
    git clone https://github.com/WASasquatch/was-node-suite-comfyui && \
    git clone https://github.com/M1kep/ComfyLiterals

# Install requirements from each custom node
RUN for dir in */ ; do \
        if [ -f "$dir/requirements.txt" ]; then \
            pip install --no-cache-dir -r "$dir/requirements.txt" || true; \
        fi; \
        if [ -f "$dir/install.py" ]; then \
            cd "$dir" && python install.py && cd ..; \
        fi; \
    done

# Create necessary model directories
WORKDIR /root/ComfyUI
RUN mkdir -p models/diffusion_models models/loras models/vae models/text_encoders

# Download Qwen models (~20GB total)
RUN echo "Downloading Qwen models..." && \
    wget -q --show-progress -P models/diffusion_models/ \
        https://huggingface.co/Comfy-Org/Qwen-Image_ComfyUI/resolve/main/split_files/diffusion_models/qwen_image_bf16.safetensors && \
    wget -q --show-progress -P models/loras/ \
        https://huggingface.co/lightx2v/Qwen-Image-Lightning/resolve/main/Qwen-Image-Lightning-8steps-V2.0.safetensors && \
    wget -q --show-progress -P models/vae/ \
        https://huggingface.co/Comfy-Org/Qwen-Image_ComfyUI/resolve/main/split_files/vae/qwen_image_vae.safetensors && \
    wget -q --show-progress -P models/text_encoders/ \
        https://huggingface.co/Comfy-Org/Qwen-Image_ComfyUI/resolve/main/split_files/text_encoders/qwen_2.5_vl_7b.safetensors && \
    echo "Qwen models downloaded successfully"

# Copy workflow
COPY workflows/qwen_workflow_standard.json /root/ComfyUI/workflows/

# Copy comfyui-sync-handler project
COPY . /app/comfyui-sync-handler
WORKDIR /app/comfyui-sync-handler

# Install handler requirements
RUN pip install -r requirements.txt

# Copy supervisor configuration and entrypoint
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Set environment variables for ComfyUI server configuration
ENV COMFYUI_SERVER_HOST=0.0.0.0
ENV COMFYUI_SERVER_PORT=8188
ENV SERVER_HOST=0.0.0.0
ENV SERVER_PORT=18188
ENV DEFAULT_TIMEOUT=600
ENV LOG_LEVEL=INFO

# Expose ports
# 8188: ComfyUI server (internal)
# 18188: Handler API (external)
EXPOSE 8188 18188

# Health check on handler endpoint
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:18188/health || exit 1

# Start with supervisord (manages both ComfyUI and Handler)
CMD ["/usr/local/bin/entrypoint.sh", "supervisord"]
