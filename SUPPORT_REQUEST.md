# Support Request: No Logs Appearing on Novita AI

## Issue Description

Container deploys successfully but logs show as a black screen on Novita AI dashboard. Unable to debug deployment issues.

## What Works ✅

- Docker image builds successfully (~70GB)
- Image runs locally on Ubuntu server
- Logs appear correctly when running locally
- Supervisord starts both processes (ComfyUI + Handler)
- Health endpoint `/health` returns 200 OK locally
- Handler API starts on port 18188
- All pre-flight checks pass

## What Doesn't Work ❌

- No logs visible in Novita AI dashboard (black screen)
- Cannot debug what's happening during deployment
- Unknown if container is starting, failing, or running

## Local Test Results

```bash
ubuntu@ip-172-31-89-8:~$ sudo docker run --rm -p 18188:18188 diobrando0/comfyui-qwen-novita:v1

[INFO] === ComfyUI Worker Starting ===
[INFO] Container environment:
[INFO]   ComfyUI: 0.0.0.0:8188
[INFO]   Handler: 0.0.0.0:18188
[INFO]   Timeout: 600s
[INFO]   Log Level: INFO
[INFO] Pre-flight checks passed
[INFO] Starting with supervisord (default)
2025-11-24 12:32:44,993 INFO supervisord started with pid 1
2025-11-24 12:32:46,000 INFO spawned: 'comfyui' with pid 6
2025-11-24 12:32:46,002 INFO spawned: 'handler' with pid 7

INFO:     Started server process [7]
INFO:     Waiting for application startup.
2025-11-24 12:32:47,150 - server - INFO - ComfyUI Handler started, connected to: 0.0.0.0:8188
INFO:     Application startup complete.
INFO:     Uvicorn running on http://0.0.0.0:18188 (Press CTRL+C to quit)
INFO:     127.0.0.1:54538 - "GET /health HTTP/1.1" 200 OK
```

*(ComfyUI crashes due to no GPU on test server, which is expected)*

## Docker Image Details

- **Image**: `diobrando0/comfyui-qwen-novita:v1`
- **Base**: `pytorch/pytorch:2.7.1-cuda12.8-cudnn9-runtime`
- **Size**: 69.6GB
- **Public**: Yes (Docker Hub)
- **Repository**: https://github.com/YOUR-USERNAME/comfyui-qwen-novita

## Novita AI Configuration Used

### Worker Config:
- Workers Min: 0
- Workers Max: 3
- Idle Timeout: 300s
- Max Concurrency: 1
- GPUs/Worker: 1
- CUDA Version: 12.1
- Queue Timeout: 600s
- Type: sync

### Image Config:
- Container Image: `diobrando0/comfyui-qwen-novita:v1`
- Container Registry Credential: (empty - public image)
- HTTP Port: **18188**
- Container Start Command: **(EMPTY)** - Uses Dockerfile CMD

### Storage:
- Container Disk: 60GB

### Health Check:
- Health Check Path: `/health`
- Expected Port: 18188

### Environment:
- Using default environment variables from Dockerfile

## Architecture

This deployment uses the worker-comfyui framework with:
- **Supervisord** managing two processes:
  1. ComfyUI server (port 8188, internal)
  2. FastAPI handler (port 18188, external)
- **Entrypoint script**: `/usr/local/bin/entrypoint.sh`
- **CMD**: `["/usr/local/bin/entrypoint.sh", "supervisord"]`

## Questions for Novita AI Support

1. **Is there a logs delay?** Should I wait longer for logs to appear?
2. **Where are logs located?** Is there a different logs view (real-time vs historical)?
3. **Container status?** How can I check if the container is actually running?
4. **Health check status?** Can I see if health checks are passing?
5. **Alternative debugging?** Is there a way to access container console or shell?
6. **Log output format?** Does Novita capture stdout/stderr from supervisord?

## Expected Behavior

When deployed on Novita AI with GPU:
1. Container starts
2. Entrypoint script runs pre-flight checks
3. Supervisord launches both processes
4. ComfyUI loads models (~30s)
5. Handler API becomes available
6. Health check passes
7. Logs should show all startup messages

## Files Structure

```
novita-comfyui/
├── Dockerfile              # Main build file
├── server.py               # FastAPI server (from worker-comfyui)
├── config.py               # Configuration
├── supervisord.conf        # Process manager
├── entrypoint.sh          # Startup script
├── comfyui/               # Handler package
│   ├── handler.py
│   ├── client.py
│   └── exceptions.py
├── workflows/
│   └── qwen_workflow_standard.json
└── requirements.txt
```

## Request

Please help identify:
1. Why logs aren't appearing in the dashboard
2. How to properly view container logs
3. If there's a configuration issue preventing log capture
4. Alternative ways to debug the deployment

Thank you!
