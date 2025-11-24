# ComfyUI Qwen Worker for Novita AI

Production-ready ComfyUI worker with Qwen image generation models, designed for Novita AI serverless deployment.

## Architecture

This deployment uses the **worker-comfyui** framework with proper process management:

```
Docker Container
├── Supervisord (Process Manager)
│   ├── ComfyUI Server (Port 8188 - Internal)
│   └── Handler API (Port 18188 - External)
│       ├── POST /prompt_sync (Main endpoint)
│       ├── GET /health (Health check)
│       ├── POST /prompt (Async endpoint)
│       └── GET /queue, /history, POST /interrupt
```

## Features

- ✅ **Production-Ready**: Uses supervisord for robust process management
- ✅ **Qwen Models**: Includes Qwen 2.5 VL 7B image generation models (~20GB)
- ✅ **8 Custom Nodes**: All nodes needed for Qwen workflow pre-installed
- ✅ **Synchronous API**: `/prompt_sync` endpoint waits for completion
- ✅ **Health Checks**: Proper health endpoint for Novita AI auto-scaling
- ✅ **Base64 Support**: Optional base64 image encoding in responses
- ✅ **Error Handling**: Comprehensive error handling and logging

## Directory Structure

```
novita-comfyui/
├── Dockerfile              # Multi-stage build with Qwen models
├── server.py               # FastAPI server (production-ready)
├── config.py               # Environment configuration
├── requirements.txt        # Python dependencies
├── supervisord.conf        # Process manager config
├── entrypoint.sh          # Container startup script
├── comfyui/               # Handler package
│   ├── __init__.py
│   ├── handler.py         # Sync wrapper for ComfyUI
│   ├── client.py          # ComfyUI API client
│   └── exceptions.py      # Custom exceptions
└── workflows/
    └── qwen_workflow_standard.json  # Qwen workflow template
```

## Build Instructions

### 1. Build the Docker Image

```bash
cd novita-comfyui

# Build (takes 20-30 minutes due to model downloads)
docker build -t your-username/comfyui-qwen-novita:v1 .
```

### 2. Push to Registry

```bash
# Tag for your registry
docker tag your-username/comfyui-qwen-novita:v1 your-registry/comfyui-qwen-novita:v1

# Login and push
docker login
docker push your-registry/comfyui-qwen-novita:v1
```

## Novita AI Deployment

### Configuration

When deploying on Novita AI, use these settings:

#### Image Configuration
- **Container Image**: `your-registry/comfyui-qwen-novita:v1`
- **HTTP Port**: `18188` (Handler API, NOT 8188!)
- **Container Start Command**: Leave empty (uses entrypoint.sh)
- **Container Registry Credential**: Add if using private registry

#### Health Check
- **Endpoint**: `/health`
- **Port**: `18188`
- **Initial Delay**: `60` seconds
- **Timeout**: `10` seconds
- **Interval**: `30` seconds

#### Resources
- **GPU**: 16GB+ VRAM required
  - Recommended: A100 (40GB), A10G (24GB), RTX 4090 (24GB)
- **Disk**: 60GB minimum (for models + outputs)
- **Memory**: 32GB RAM recommended
- **CPU**: 4+ cores

#### Scaling
- **Min Replicas**: `0` (serverless)
- **Max Replicas**: `5` (adjust based on load)
- **Request Timeout**: `600` seconds (10 minutes)

#### Environment Variables (Optional)
- `COMFYUI_SERVER_HOST`: Default `0.0.0.0`
- `COMFYUI_SERVER_PORT`: Default `8188`
- `SERVER_HOST`: Default `0.0.0.0`
- `SERVER_PORT`: Default `18188`
- `DEFAULT_TIMEOUT`: Default `600`
- `LOG_LEVEL`: Default `INFO`

## API Usage

### Health Check

```bash
curl http://your-novita-url/health
```

**Response:**
```json
{
  "status": "healthy",
  "comfyui_server": "0.0.0.0:8188",
  "queue_running": 0,
  "queue_pending": 0
}
```

### Generate Image (Main Endpoint)

```bash
curl -X POST http://your-novita-url/prompt_sync \
  -H "Content-Type: application/json" \
  -d '{
    "prompt": {
      "231": {"inputs": {"String": "a beautiful mountain landscape"}},
      "91": {"inputs": {"Number": "1080"}},
      "92": {"inputs": {"Number": "1920"}},
      "75": {"inputs": {"steps": 25, "seed": 12345}}
    },
    "return_image_base64": true
  }'
```

**Response:**
```json
{
  "prompt_id": "abc-123-def",
  "status": "success",
  "execution_time": 45.2,
  "outputs": {
    "60": {
      "images": [
        {
          "filename": "Qwen_00001_.png",
          "subfolder": "",
          "type": "output"
        }
      ]
    }
  },
  "images": {
    "60": [
      {
        "filename": "Qwen_00001_.png",
        "data": "iVBORw0KGgoAAAANSUhEUg..."
      }
    ]
  },
  "node_errors": {}
}
```

### Python Client Example

```python
import requests
import base64
import json

# Configuration
api_url = "http://your-novita-url/prompt_sync"

# Build the workflow prompt
prompt_data = {
    "prompt": {
        "231": {"inputs": {"String": "a cyberpunk city at night"}},
        "91": {"inputs": {"Number": "1080"}},
        "92": {"inputs": {"Number": "1920"}},
        "75": {"inputs": {"steps": 25, "seed": -1}}  # -1 for random seed
    },
    "return_image_base64": True
}

# Submit request
response = requests.post(api_url, json=prompt_data, timeout=600)
result = response.json()

# Save the generated image
if result["status"] == "success" and "images" in result:
    image_data = result["images"]["60"][0]["data"]
    image_bytes = base64.b64decode(image_data)

    with open("generated_image.png", "wb") as f:
        f.write(image_bytes)

    print(f"Image generated in {result['execution_time']}s")
    print(f"Prompt ID: {result['prompt_id']}")
```

## Workflow Customization

The workflow template is at `workflows/qwen_workflow_standard.json`. Key nodes you can modify:

- **Node 231** (String): Prompt text input
- **Node 91** (Int): Image width
- **Node 92** (Int): Image height
- **Node 75** (ClownsharKSampler_Beta): Steps, seed, sampler settings

## Troubleshooting

### Container won't start
- Check logs: `docker logs <container-id>`
- Verify all models downloaded during build
- Ensure GPU is available and has sufficient VRAM

### Health check failing
- Increase initial delay to 90-120 seconds for slower GPUs
- Check ComfyUI is running: `curl http://localhost:8188/system_stats`
- Verify supervisord is running both processes

### Generation fails or times out
- Increase timeout beyond 600s for complex generations
- Check GPU memory (16GB+ required)
- Review ComfyUI logs for node errors

### Out of memory errors
- Use GPU with more VRAM (24GB+ recommended)
- Reduce image dimensions (width/height)
- Check no other processes are using GPU memory

### Slow cold starts
- Cold start time: 15-30 seconds (model loading)
- Use min replicas > 0 to keep warm instances
- Models are baked into image for faster startup

## Models Included

| Model | Size | Location |
|-------|------|----------|
| qwen_image_bf16.safetensors | ~5GB | `/root/ComfyUI/models/diffusion_models/` |
| Qwen-Image-Lightning-8steps-V2.0.safetensors | ~1GB | `/root/ComfyUI/models/loras/` |
| qwen_image_vae.safetensors | ~200MB | `/root/ComfyUI/models/vae/` |
| qwen_2.5_vl_7b.safetensors | ~14GB | `/root/ComfyUI/models/text_encoders/` |

**Total**: ~20GB

## Custom Nodes Installed

1. ComfyUI-Custom-Scripts (pythongosssss)
2. rgthree-comfy (Power Lora Loader)
3. ComfyUI-Detail-Daemon
4. RES4LYF (ClownsharKSampler)
5. comfyui-propost
6. ControlAltAI-Nodes
7. was-node-suite-comfyui
8. ComfyLiterals

## Ports

- **8188**: ComfyUI server (internal only, not exposed)
- **18188**: Handler API (external, exposed to Novita AI)

## Process Management

Supervisord manages two processes:

1. **ComfyUI** (priority 100)
   - Starts first
   - Runs `python main.py --listen 0.0.0.0 --port 8188`
   - Auto-restarts on failure

2. **Handler** (priority 200)
   - Starts after ComfyUI
   - Runs `python server.py`
   - Depends on ComfyUI being healthy
   - Auto-restarts on failure

## Cost Optimization

1. **Scale to Zero**: Use min replicas = 0 when not in use
2. **Right-size GPU**: Test with different GPU tiers
3. **Monitor Usage**: Track execution times to optimize resources
4. **Batch Requests**: Queue multiple requests when possible

## Support & References

- ComfyUI: https://github.com/comfyanonymous/ComfyUI
- Worker Framework: https://github.com/your-repo/worker-comfyui
- Novita AI Docs: https://novita.ai/docs
- FastAPI: https://fastapi.tiangolo.com

---

**Built with ❤️ using worker-comfyui framework**
