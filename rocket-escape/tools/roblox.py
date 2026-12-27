#!/usr/bin/env python3
"""Roblox Open Cloud: publish the built place and test it on a real Roblox server.

  python3 tools/roblox.py publish   build RocketEscape.rbxl first (rojo build)
  python3 tools/roblox.py test      runs tests/cloud.luau in the published place

The API key is never kept here: set ROBLOX_API_KEY, or let a proxy add the x-api-key header.
"""
import json, os, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIVERSE, PLACE = 10795597637, 126770486912450
API = "https://apis.roblox.com/"


def call(path, *args):
    command = ["curl", "-sS", "-m", "120", API + path, *args]
    key = os.environ.get("ROBLOX_API_KEY")
    if key:  # through stdin, so the key is not visible in the process list
        command += ["-H", "@-"]
    text = subprocess.run(command, input=f"x-api-key: {key}" if key else None, capture_output=True, text=True, check=True).stdout
    data = json.loads(text)
    if data.get("errors") or "code" in data:
        sys.exit(f"Roblox refused {path}: {text}")
    return data


def publish():
    request = json.dumps({"assetId": PLACE, "assetType": "Place", "published": True})
    file = os.path.join(ROOT, "RocketEscape.rbxl")
    operation = call(f"assets/v1/assets/{PLACE}", "-X", "PATCH", "--form-string", f"request={request}",
                     "-F", f"fileContent=@{file};type=application/octet-stream")
    for _ in range(30):
        if operation.get("done"):
            break
        time.sleep(2)
        operation = call(f"assets/v1/operations/{operation['operationId']}")
    result = operation.get("response")
    if not result or not result.get("isPublished"):
        sys.exit(f"not published: {operation}")
    print("published, version", result["revisionId"])


def test():
    with open(os.path.join(ROOT, "tests/cloud.luau"), encoding="utf-8") as file:
        script = file.read()
    task = call(f"cloud/v2/universes/{UNIVERSE}/places/{PLACE}/luau-execution-session-tasks",
                "-X", "POST", "-H", "Content-Type: application/json", "-d", json.dumps({"script": script, "timeout": "60s"}))
    path = task["path"]
    for _ in range(30):
        if task["state"] not in ("QUEUED", "PROCESSING"):
            break
        time.sleep(3)
        task = call("cloud/v2/" + path)
    if task["state"] != "COMPLETE":
        sys.exit(f"{task['state']}: {task.get('error')}")
    result = task["output"]["results"][0]
    print(json.dumps(result, indent=2, ensure_ascii=False))
    if result["errors"] or result["logs"] or result["meshFails"]:
        sys.exit(1)


if __name__ == "__main__":
    {"publish": publish, "test": test}[sys.argv[1]]()
