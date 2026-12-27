#!/usr/bin/env python3
"""Roblox Open Cloud: publish the built place and run Luau on a real Roblox server.

  python3 tools/roblox.py save      uploads RocketEscape.rbxl as a new version without publishing it
  python3 tools/roblox.py publish   the same, but players get it
  python3 tools/roblox.py test [version]   runs tests/cloud.luau in the published (or the given) version

The API key is never kept here: set ROBLOX_API_KEY, or let a proxy add the x-api-key header.
"""
import json, os, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIVERSE, PLACE = 10795597637, 126770486912450
API = "https://apis.roblox.com/"


def curl(*args, data=None, **more):
    return subprocess.run(["curl", "-sS", "-m", "180", *args], input=data, capture_output=True, check=True, **more).stdout


def call(path, *args, body=None):
    command = [API + path, "-w", "\n%{http_code}", *args]
    if body is not None:
        command += ["-X", "POST", "-H", "Content-Type: application/json", "-d", "@-"]
    sent = json.dumps(body).encode() if body is not None else None
    key = os.environ.get("ROBLOX_API_KEY")
    for _ in range(12):
        if key:  # as a file, so the key is not visible in the process list
            read, write = os.pipe()
            os.write(write, f"x-api-key: {key}".encode())
            os.close(write)
            answer = curl(*command, "-H", f"@/dev/fd/{read}", data=sent, pass_fds=(read,))
            os.close(read)
        else:
            answer = curl(*command, data=sent)
        text, _, status = answer.rpartition(b"\n")
        if status != b"429":
            break
        time.sleep(10)  # only a few calls a minute are allowed
    data = json.loads(text or b"{}")
    if data.get("errors") or "code" in data or not status.startswith(b"2"):
        sys.exit(f"Roblox refused {path}: {status.decode()} {text.decode()}")
    return data


def upload(published):
    request = json.dumps({"assetId": PLACE, "assetType": "Place", "published": published})
    file = os.path.join(ROOT, "RocketEscape.rbxl")
    operation = call(f"assets/v1/assets/{PLACE}", "-X", "PATCH", "--form-string", f"request={request}",
                     "-F", f"fileContent=@{file};type=application/octet-stream")
    for _ in range(60):
        if operation.get("done"):
            break
        time.sleep(2)
        operation = call(f"assets/v1/operations/{operation['operationId']}")
    result = operation.get("response")
    if not result:
        sys.exit(f"not uploaded: {operation}")
    print("published" if result.get("isPublished") else "saved, not published", "- version", result["revisionId"])
    return result["revisionId"]


def run(script, version=None, data=None, output=None, timeout="120s"):
    """Runs Luau in the place. data: bytes for the script, output: file for the bytes it returns."""
    body = {"script": script, "timeout": timeout}
    place = f"cloud/v2/universes/{UNIVERSE}/"
    if data is not None:
        slot = call(place + "luau-execution-session-task-binary-inputs", body={"size": len(data)})
        curl("-X", "PUT", "-H", "Content-Type: application/octet-stream", "--data-binary", "@-", slot["uploadUri"], data=data)
        body["binaryInput"] = slot["path"]
    if output:
        body["enableBinaryOutput"] = True
    place += f"places/{PLACE}/" + (f"versions/{version}/" if version else "")
    task = call(place + "luau-execution-session-tasks", body=body)
    path = "cloud/v2/" + task["path"]
    for _ in range(150):
        if task["state"] not in ("QUEUED", "PROCESSING"):
            break
        time.sleep(2)
        task = call(path)
    if task["state"] != "COMPLETE":
        sys.exit(f"{task['state']}: {task.get('error')}")
    if output:
        with open(output, "wb") as file:
            file.write(curl(task["binaryOutputUri"]))
    return task["output"]["results"]


def test(version=None):
    with open(os.path.join(ROOT, "tests/cloud.luau"), encoding="utf-8") as file:
        result = run(file.read(), version)[0]
    print(json.dumps(result, indent=2, ensure_ascii=False))
    if result["errors"] or result["logs"]:
        sys.exit(1)


if __name__ == "__main__":
    command, *rest = sys.argv[1:]
    if command == "test":
        test(*rest)
    else:
        upload({"save": False, "publish": True}[command])
